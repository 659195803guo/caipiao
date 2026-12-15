#!/usr/bin/env python3
"""
SSQQuant Mac 端私有保险库双向同步、备份与实盘研究报告生成器（零第三方依赖）

支持双轨同步：
  1. GitHub 私有仓库 Contents API（例如 caipiao-vault）
  2. 本地 / iCloud 云盘 JSON 文件路径（例如 ~/Library/Mobile Documents/com~apple~CloudDocs/SSQQuantVault.json）

所有私人数据仅保存在本地 gitignored 目录 `vault_backups/` 与 `.vault_config.json`，严禁推送到公开仓库。
"""

import argparse
import base64
import json
import os
import shutil
import socket
import subprocess
import sys
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, Optional, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
CONFIG_PATH = ROOT_DIR / ".vault_config.json"
BACKUP_DIR = ROOT_DIR / "vault_backups"
SNAPSHOT_DIR = BACKUP_DIR / "snapshots"
CURRENT_VAULT_PATH = BACKUP_DIR / "current_vault.json"
REPORT_MD_PATH = BACKUP_DIR / "latest_report.md"
SEED_DATA_PATH = ROOT_DIR / "SSQApp" / "Resources" / "SSQSeedData.json"


def load_config() -> Dict[str, Any]:
    if CONFIG_PATH.exists():
        return json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    return {}


def save_config(cfg: Dict[str, Any]) -> None:
    CONFIG_PATH.write_text(json.dumps(cfg, ensure_ascii=False, indent=2), encoding="utf-8")


def github_api_get(owner: str, repo: str, path: str, branch: str, token: str) -> Tuple[Optional[Dict[str, Any]], Optional[str]]:
    clean_path = path.strip("/")
    url = f"https://api.github.com/repos/{owner}/{repo}/contents/{clean_path}?ref={branch}"
    req = urllib.request.Request(
        url,
        headers={
            "Authorization": f"Bearer {token}",
            "Accept": "application/vnd.github+json",
            "User-Agent": "SSQQuant-Mac",
        },
        method="GET",
    )
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            payload = json.loads(resp.read().decode("utf-8"))
            sha = payload.get("sha")
            content_b64 = (payload.get("content") or "").replace("\n", "")
            raw = base64.b64decode(content_b64).decode("utf-8")
            return json.loads(raw), sha
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None, None
        raise RuntimeError(f"GitHub GET 失败 HTTP {e.code}: {e.read().decode('utf-8', 'ignore')[:200]}")


def github_api_put(owner: str, repo: str, path: str, branch: str, token: str, vault: Dict[str, Any], sha: Optional[str], message: str) -> None:
    clean_path = path.strip("/")
    url = f"https://api.github.com/repos/{owner}/{repo}/contents/{clean_path}"
    encoded = base64.b64encode(json.dumps(vault, ensure_ascii=False, indent=2).encode("utf-8")).decode("ascii")
    body: Dict[str, Any] = {
        "message": message,
        "content": encoded,
        "branch": branch,
    }
    if sha:
        body["sha"] = sha
    req = urllib.request.Request(
        url,
        data=json.dumps(body).encode("utf-8"),
        headers={
            "Authorization": f"Bearer {token}",
            "Accept": "application/vnd.github+json",
            "Content-Type": "application/json",
            "User-Agent": "SSQQuant-Mac",
        },
        method="PUT",
    )
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            if not (200 <= resp.status < 300):
                raise RuntimeError(f"GitHub PUT 状态异常: {resp.status}")
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"GitHub PUT 失败 HTTP {e.code}: {e.read().decode('utf-8', 'ignore')[:200]}")


def parse_iso(ts: Optional[str]) -> str:
    return ts or "1970-01-01T00:00:00Z"


def merge_vaults(local: Dict[str, Any], remote: Dict[str, Any], device_name: str) -> Dict[str, Any]:
    ticket_map: Dict[str, Dict[str, Any]] = {}
    for t in remote.get("tickets", []):
        tid = t["id"]
        if tid not in ticket_map or parse_iso(t.get("updatedAt") or t.get("createdAt")) >= parse_iso(ticket_map[tid].get("updatedAt") or ticket_map[tid].get("createdAt")):
            ticket_map[tid] = t
    for t in local.get("tickets", []):
        tid = t["id"]
        if tid not in ticket_map or parse_iso(t.get("updatedAt") or t.get("createdAt")) >= parse_iso(ticket_map[tid].get("updatedAt") or ticket_map[tid].get("createdAt")):
            ticket_map[tid] = t
    merged_tickets = sorted(ticket_map.values(), key=lambda x: (parse_iso(x.get("createdAt")), x["id"]), reverse=True)

    policy_map: Dict[str, Dict[str, Any]] = {}
    for p in remote.get("policies", []):
        policy_map[p["id"]] = p
    for p in local.get("policies", []):
        policy_map[p["id"]] = p
    merged_policies = sorted(policy_map.values(), key=lambda x: (parse_iso(x.get("createdAt")), x.get("versionTag", "")))

    journal_map: Dict[str, Dict[str, Any]] = {}
    for j in remote.get("journal", []):
        journal_map[j["id"]] = j
    for j in local.get("journal", []):
        journal_map[j["id"]] = j
    merged_journal = sorted(journal_map.values(), key=lambda x: (parse_iso(x.get("createdAt")), x["id"]), reverse=True)

    local_newer = parse_iso(local.get("updatedAt")) >= parse_iso(remote.get("updatedAt"))
    src = local if local_newer else remote
    active_pid = src.get("activePolicyID")
    if merged_policies and active_pid not in {p["id"] for p in merged_policies}:
        active_pid = merged_policies[-1]["id"]

    return {
        "schemaVersion": max(local.get("schemaVersion", 1), remote.get("schemaVersion", 1)),
        "updatedAt": max(parse_iso(local.get("updatedAt")), parse_iso(remote.get("updatedAt"))),
        "deviceName": device_name,
        "tickets": merged_tickets,
        "policies": merged_policies,
        "activePolicyID": active_pid,
        "budgetConfig": src.get("budgetConfig", {"monthlyLimitYuan": 200.0}),
        "journal": merged_journal,
    }


def run_swift_report(vault_path: Path, report_path: Path) -> None:
    env = os.environ.copy()
    env.setdefault("CLANG_MODULE_CACHE_PATH", "/tmp/ssq_clang_cache")
    env.setdefault("SWIFTPM_MODULECACHE_OVERRIDE", "/tmp/ssq_clang_cache")
    cmd = [
        "swift", "run",
        "--package-path", str(ROOT_DIR / "Packages" / "SSQCore"),
        "--scratch-path", "/tmp/ssq_spm",
        "--disable-sandbox",
        "-c", "release",
        "SSQCoreRunner",
        "--analyze-vault", str(vault_path), str(SEED_DATA_PATH),
        "--out-md", str(report_path),
    ]
    subprocess.run(cmd, env=env, check=True)


def cmd_init(args: argparse.Namespace) -> None:
    cfg = load_config()
    if args.owner:
        cfg["owner"] = args.owner
    if args.repo:
        cfg["repo"] = args.repo
    if args.path:
        cfg["file_path"] = args.path
    if args.branch:
        cfg["branch"] = args.branch
    if args.token:
        cfg["token"] = args.token
    if args.icloud_file:
        cfg["icloud_file"] = os.path.expanduser(args.icloud_file)
    cfg.setdefault("owner", "659195803guo")
    cfg.setdefault("repo", "caipiao-vault")
    cfg.setdefault("file_path", "vault/ssq_vault.json")
    cfg.setdefault("branch", "main")
    save_config(cfg)
    print(f"配置已保存至 {CONFIG_PATH}（已加入 .gitignore，不会上传到公开库）")


def fetch_remote(cfg: Dict[str, Any], icloud_override: Optional[str]) -> Tuple[Optional[Dict[str, Any]], Optional[str], str]:
    icloud = icloud_override or cfg.get("icloud_file")
    if icloud and Path(os.path.expanduser(icloud)).exists():
        p = Path(os.path.expanduser(icloud))
        return json.loads(p.read_text(encoding="utf-8")), None, f"iCloud 文件 ({p})"

    token = args_or_env_token(cfg)
    if not token:
        raise RuntimeError("未找到私有库 PAT（也未找到本地 iCloud 导出文件）。请先运行 `python3 scripts/vault_sync.py init --token <PAT>` 或 `--icloud-file <路径>`。")
    remote, sha = github_api_get(cfg["owner"], cfg["repo"], cfg["file_path"], cfg.get("branch", "main"), token)
    return remote, sha, f"GitHub 私有库 ({cfg['owner']}/{cfg['repo']})"


def args_or_env_token(cfg: Dict[str, Any]) -> str:
    return (os.environ.get("SSQ_VAULT_TOKEN") or cfg.get("token") or "").strip()


def cmd_pull(args: argparse.Namespace) -> None:
    cfg = load_config()
    BACKUP_DIR.mkdir(parents=True, exist_ok=True)
    SNAPSHOT_DIR.mkdir(parents=True, exist_ok=True)

    remote, _, source_desc = fetch_remote(cfg, args.icloud_file)
    if remote is None:
        print(f"云端 {source_desc} 尚无数据文件，请先在手机 App 点击一次「一键云端双向同步」。")
        return

    stamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    snap_path = SNAPSHOT_DIR / f"vault_{stamp}.json"
    snap_path.write_text(json.dumps(remote, ensure_ascii=False, indent=2), encoding="utf-8")

    if CURRENT_VAULT_PATH.exists():
        local = json.loads(CURRENT_VAULT_PATH.read_text(encoding="utf-8"))
        merged = merge_vaults(local, remote, device_name=f"Mac-{socket.gethostname()}")
    else:
        merged = remote

    CURRENT_VAULT_PATH.write_text(json.dumps(merged, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"已从 {source_desc} 拉取并备份到 {snap_path.name}（共 {len(merged.get('tickets', []))} 条选号记录）")

    if not args.skip_report:
        run_swift_report(CURRENT_VAULT_PATH, REPORT_MD_PATH)
        print(f"已生成实盘研究与升级评估报告：{REPORT_MD_PATH}")


def cmd_push(args: argparse.Namespace) -> None:
    cfg = load_config()
    if not CURRENT_VAULT_PATH.exists():
        raise RuntimeError(f"本地尚未拉取过保险库文件：{CURRENT_VAULT_PATH}")
    local = json.loads(CURRENT_VAULT_PATH.read_text(encoding="utf-8"))

    if args.journal_note:
        policies = local.get("policies", [])
        ver = policies[-1]["versionTag"] if policies else "v1.0"
        entry = {
            "id": str(__import__("uuid").uuid4()).upper(),
            "createdAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "action": "电脑端迭代",
            "fromVersion": ver,
            "toVersion": ver,
            "summary": args.journal_note,
            "livePurchasedBets": sum(t.get("multiplier", 1) for t in local.get("tickets", []) if not t.get("isDeleted") and t.get("isPurchased")),
            "deviceName": f"Mac-{socket.gethostname()}",
        }
        local.setdefault("journal", []).insert(0, entry)
        local["updatedAt"] = entry["createdAt"]

    icloud = args.icloud_file or cfg.get("icloud_file")
    if icloud and not args.force_github:
        target = Path(os.path.expanduser(icloud))
        if target.exists():
            remote = json.loads(target.read_text(encoding="utf-8"))
            merged = merge_vaults(local, remote, device_name=f"Mac-{socket.gethostname()}")
        else:
            merged = local
        target.write_text(json.dumps(merged, ensure_ascii=False, indent=2), encoding="utf-8")
        CURRENT_VAULT_PATH.write_text(json.dumps(merged, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"已合并并写入 iCloud 文件：{target}")
        return

    token = args_or_env_token(cfg)
    if not token:
        raise RuntimeError("未配置 GitHub PAT，无法推送到私有仓库。")
    remote, sha = github_api_get(cfg["owner"], cfg["repo"], cfg["file_path"], cfg.get("branch", "main"), token)
    merged = merge_vaults(local, remote, device_name=f"Mac-{socket.gethostname()}") if remote else local
    msg = f"sync(ssq): {datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')} from Mac"
    github_api_put(cfg["owner"], cfg["repo"], cfg["file_path"], cfg.get("branch", "main"), token, merged, sha, msg)
    CURRENT_VAULT_PATH.write_text(json.dumps(merged, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"已合并并安全备份至 GitHub 私有库 {cfg['owner']}/{cfg['repo']}")


def main() -> None:
    parser = argparse.ArgumentParser(description="SSQQuant Mac 端保险库同步与实盘研究报告工具")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_init = sub.add_parser("init", help="配置私有仓库 PAT 或 iCloud 文件路径")
    p_init.add_argument("--owner", default=None)
    p_init.add_argument("--repo", default=None)
    p_init.add_argument("--path", default=None)
    p_init.add_argument("--branch", default=None)
    p_init.add_argument("--token", default=None)
    p_init.add_argument("--icloud-file", default=None)

    p_pull = sub.add_parser("pull", help="拉取手机记录、存档快照并生成实盘研究报告")
    p_pull.add_argument("--icloud-file", default=None)
    p_pull.add_argument("--skip-report", action="store_true")

    p_push = sub.add_parser("push", help="将电脑端升级结果与备份日志推回云端供手机同步")
    p_push.add_argument("--icloud-file", default=None)
    p_push.add_argument("--force-github", action="store_true")
    p_push.add_argument("--journal-note", default=None)

    args = parser.parse_args()
    if args.cmd == "init":
        cmd_init(args)
    elif args.cmd == "pull":
        cmd_pull(args)
    elif args.cmd == "push":
        cmd_push(args)


if __name__ == "__main__":
    main()
