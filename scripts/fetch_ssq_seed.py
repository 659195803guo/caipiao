#!/usr/bin/env python3
"""Zero-dependency SSQ historical draw scraper & 2026 hysteresis state initializer.

Primary source: datachart.500.com full history table (03001 -> latest)
Fallback source: cwl.gov.cn official lottery API (recent draws)
Outputs clean JSON to SSQApp/Resources/SSQSeedData.json and data/ssq.json.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import ssl
import sys
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

PRIMARY_URL = (
    "https://datachart.500.com/ssq/history/newinc/history.php?start=03001&end=99999"
)
CWL_URL = (
    "https://www.cwl.gov.cn/cwl_admin/front/cwlkj/search/kjxx/findDrawNotice"
    "?name=ssq&issueCount=100&issueStart=&issueEnd=&dayStart=&dayEnd="
)

SPECIAL_PROVISION_CUTOFF_ISSUE = "2026014"
SPECIAL_ON_THRESHOLD = 1_500_000_000.0
SPECIAL_OFF_THRESHOLD = 300_000_000.0

DEFAULT_HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
        "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.0.0 Safari/537.36"
    ),
    "Accept-Language": "zh-CN,zh;q=0.9",
}

BASELINE_DRAWS: list[dict[str, Any]] = [
    {"issue": "2026130", "date": "2026-11-12", "reds": [1, 2, 6, 16, 20, 28], "blue": 2, "poolAmount": None},
    {"issue": "2026129", "date": "2026-11-10", "reds": [3, 9, 16, 20, 25, 30], "blue": 5, "poolAmount": None},
    {"issue": "2026126", "date": "2026-11-03", "reds": [9, 10, 13, 22, 29, 32], "blue": 12, "poolAmount": None},
    {"issue": "2026125", "date": "2026-11-01", "reds": [4, 6, 10, 15, 26, 27], "blue": 11, "poolAmount": None},
    {"issue": "2026124", "date": "2026-10-29", "reds": [3, 11, 17, 22, 23, 29], "blue": 9, "poolAmount": None},
]


def fetch_bytes(url: str, referer: str, timeout: int = 20) -> bytes:
    headers = dict(DEFAULT_HEADERS)
    headers["Referer"] = referer
    req = urllib.request.Request(url, headers=headers)
    ctx = ssl.create_default_context()
    with urllib.request.urlopen(req, timeout=timeout, context=ctx) as resp:
        return resp.read()


def decode_html(raw: bytes) -> str:
    text = raw.decode("utf-8", errors="ignore")
    if "tdata" not in text and "t_tr" not in text:
        try:
            text_gbk = raw.decode("gb18030", errors="ignore")
            if "tdata" in text_gbk or "t_tr" in text_gbk:
                return text_gbk
        except LookupError:
            pass
    return text


def parse_pool_amount(text: str) -> float | None:
    cleaned = re.sub(r"[,\s元￥]", "", text)
    if not cleaned:
        return None
    m = re.search(r"(\d+(?:\.\d+)?)", cleaned)
    if not m:
        return None
    val = float(m.group(1))
    if "亿" in text:
        val *= 1e8
    elif "万" in text:
        val *= 1e4
    return val if val >= 0 else None


def parse_500com_html(html: str) -> list[dict[str, Any]]:
    row_chunks = re.split(r"<tr\b", html, flags=re.IGNORECASE)
    cell_re = re.compile(r"<t[dh][^>]*>([\s\S]*?)</t[dh]>", re.IGNORECASE)
    tag_re = re.compile(r"<[^>]+>")
    comment_re = re.compile(r"<!--[\s\S]*?-->")
    date_re = re.compile(r"\d{4}-\d{2}-\d{2}")

    draws: list[dict[str, Any]] = []
    for chunk in row_chunks[1:]:
        row_html = re.split(r"</tr>", chunk, maxsplit=1, flags=re.IGNORECASE)[0]
        row_html = comment_re.sub("", row_html)
        if not row_html:
            continue

        cells = [
            tag_re.sub("", m.group(1)).replace("&nbsp;", " ").strip()
            for m in cell_re.finditer(row_html)
        ]
        if len(cells) < 9:
            continue

        issue_raw = re.sub(r"[^0-9]", "", cells[0])
        if len(issue_raw) == 5:
            issue = "20" + issue_raw
        elif len(issue_raw) == 7:
            issue = issue_raw
        else:
            continue

        try:
            reds = sorted(int(re.sub(r"[^0-9]", "", c)) for c in cells[1:7])
            blue = int(re.sub(r"[^0-9]", "", cells[7]))
        except ValueError:
            continue

        if len(reds) != 6 or len(set(reds)) != 6 or not all(1 <= r <= 33 for r in reds):
            continue
        if not (1 <= blue <= 16):
            continue

        draw_date = ""
        date_idx = -1
        for i in range(len(cells) - 1, 7, -1):
            dm = date_re.search(cells[i])
            if dm:
                draw_date = dm.group(0)
                date_idx = i
                break

        # 500.com 常见列序: 期号(0), 红1..6(1..6), 蓝(7), 快乐星期天(8), 奖池奖金(9)...
        pool_amount: float | None = None
        for idx in range(8, len(cells)):
            if idx == date_idx:
                continue
            cand = cells[idx]
            if re.search(r"\d", cand) and len(re.sub(r"[^0-9]", "", cand)) >= 6:
                parsed = parse_pool_amount(cand)
                if parsed is not None and parsed > 1_000_000:
                    pool_amount = parsed
                    break

        draws.append(
            {
                "issue": issue,
                "date": draw_date,
                "reds": reds,
                "blue": blue,
                "poolAmount": pool_amount,
            }
        )
    return draws


def parse_cwl_json(raw_text: str) -> list[dict[str, Any]]:
    payload = json.loads(raw_text)
    rows = payload.get("result") or []
    draws: list[dict[str, Any]] = []
    for item in rows:
        issue = str(item.get("code", "")).strip()
        date_str = str(item.get("date", ""))[:10]
        red_str = str(item.get("red", ""))
        blue_str = str(item.get("blue", ""))
        try:
            reds = sorted(int(x) for x in re.split(r"[\s,]+", red_str.strip()) if x)
            blue = int(blue_str.strip())
        except ValueError:
            continue
        if len(issue) == 5:
            issue = "20" + issue
        if len(reds) == 6 and len(set(reds)) == 6 and all(1 <= r <= 33 for r in reds) and 1 <= blue <= 16:
            pool_raw = item.get("poolmoney") or item.get("poolAmount")
            pool = parse_pool_amount(str(pool_raw)) if pool_raw is not None else None
            draws.append(
                {
                    "issue": issue,
                    "date": date_str,
                    "reds": reds,
                    "blue": blue,
                    "poolAmount": pool,
                }
            )
    return draws


def apply_hysteresis_and_sort(draws: list[dict[str, Any]]) -> list[dict[str, Any]]:
    dedup: dict[str, dict[str, Any]] = {}
    for d in draws:
        dedup[str(d["issue"])] = d

    asc = sorted(dedup.values(), key=lambda x: str(x["issue"]))
    active = False
    for d in asc:
        issue = str(d["issue"])
        if issue < SPECIAL_PROVISION_CUTOFF_ISSUE:
            active = False
        else:
            pool = d.get("poolAmount")
            if isinstance(pool, (int, float)):
                if pool >= SPECIAL_ON_THRESHOLD:
                    active = True
                elif pool < SPECIAL_OFF_THRESHOLD:
                    active = False
        d["isSpecialProvisionActive"] = active
        if d.get("poolAmount") is None:
            d.pop("poolAmount", None)

    return sorted(asc, key=lambda x: str(x["issue"]), reverse=True)


def write_outputs(draws: list[dict[str, Any]], repo_root: Path, source_label: str) -> None:
    payload = {
        "updatedAt": dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "source": source_label,
        "count": len(draws),
        "data": draws,
    }
    encoded = json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
    for rel in ("SSQApp/Resources/SSQSeedData.json", "data/ssq.json"):
        target = repo_root / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(encoded, encoding="utf-8")
        print(f"Wrote {len(draws)} draws -> {target} ({target.stat().st_size} bytes)")


def validate_json(path: Path) -> int:
    obj = json.loads(path.read_text(encoding="utf-8"))
    rows = obj.get("data", [])
    if not isinstance(rows, list) or not rows:
        raise ValueError(f"{path} contains no draw records")
    for r in rows:
        reds = r["reds"]
        blue = r["blue"]
        if len(reds) != 6 or len(set(reds)) != 6 or not all(1 <= x <= 33 for x in reds):
            raise ValueError(f"Invalid reds in {r}")
        if not (1 <= blue <= 16):
            raise ValueError(f"Invalid blue in {r}")
        if "isSpecialProvisionActive" not in r:
            raise ValueError(f"Missing isSpecialProvisionActive in {r}")
    print(f"Validated {path}: {len(rows)} records OK (latest: {rows[0]['issue']})")
    return len(rows)


def main() -> int:
    parser = argparse.ArgumentParser(description="Fetch SSQ historical draws and build seed JSON.")
    parser.add_argument("--repo-root", default=str(Path(__file__).resolve().parent.parent))
    parser.add_argument("--validate-only", action="store_true")
    parser.add_argument("--allow-baseline-fallback", action="store_true")
    args = parser.parse_args()

    repo_root = Path(args.repo_root)
    seed_path = repo_root / "SSQApp/Resources/SSQSeedData.json"
    if args.validate_only:
        validate_json(seed_path)
        return 0

    all_draws: list[dict[str, Any]] = []
    sources: list[str] = []

    try:
        raw = fetch_bytes(PRIMARY_URL, referer="https://datachart.500.com/ssq/history/history.shtml")
        parsed_500 = parse_500com_html(decode_html(raw))
        if parsed_500:
            all_draws.extend(parsed_500)
            sources.append(f"500.com({len(parsed_500)})")
    except (urllib.error.URLError, TimeoutError, OSError) as exc:
        print(f"[warn] Primary source 500.com failed: {exc}", file=sys.stderr)

    try:
        raw_cwl = fetch_bytes(CWL_URL, referer="https://www.cwl.gov.cn/")
        parsed_cwl = parse_cwl_json(raw_cwl.decode("utf-8", errors="ignore"))
        if parsed_cwl:
            all_draws.extend(parsed_cwl)
            sources.append(f"cwl.gov.cn({len(parsed_cwl)})")
    except (urllib.error.URLError, TimeoutError, OSError, json.JSONDecodeError) as exc:
        print(f"[warn] Fallback source cwl.gov.cn failed: {exc}", file=sys.stderr)

    if not all_draws:
        if args.allow_baseline_fallback:
            all_draws = list(BASELINE_DRAWS)
            sources.append("baseline-sample(5)")
        else:
            print("[error] Failed to fetch from all remote sources.", file=sys.stderr)
            return 1

    final_draws = apply_hysteresis_and_sort(all_draws)
    write_outputs(final_draws, repo_root, "+".join(sources))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
