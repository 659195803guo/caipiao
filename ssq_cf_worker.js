/**
 * Cloudflare Workers - 双色球全量历史开奖数据同步接口 (永久免费、零账单)
 * 每日免费 100,000 次请求，无需绑定银行卡。
 */

const DATA_SOURCE_URL = "https://datachart.500.com/ssq/history/newinc/history.php?start=03001&end=99999";

export default {
  async fetch(request) {
    const corsHeaders = {
      "Content-Type": "application/json; charset=utf-8",
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "GET, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type",
    };

    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: corsHeaders });
    }

    try {
      const resp = await fetch(DATA_SOURCE_URL, {
        headers: {
          "User-Agent":
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.0.0 Safari/537.36",
          Referer: "https://datachart.500.com/ssq/history/history.shtml",
          "Accept-Language": "zh-CN,zh;q=0.9",
        },
      });

      const buffer = await resp.arrayBuffer();
      let html = new TextDecoder("utf-8").decode(buffer);
      if (!html.includes("tdata") && !html.includes("t_tr")) {
        try {
          html = new TextDecoder("gbk").decode(buffer);
        } catch (e) {
          // ignore if gbk decoder unavailable
        }
      }

      const rowChunks = html.split(/<tr\b/i);
      const cellRegex = /<t[dh][^>]*>([\s\S]*?)<\/t[dh]>/gi;
      const dateRegex = /\d{4}-\d{2}-\d{2}/;

      const draws = [];
      for (let idx = 1; idx < rowChunks.length; idx++) {
        // 先剔除 <!--<td>2</td>--> 这类 HTML 注释，避免列序号错位
        const rowHtml = rowChunks[idx]
          .split(/<\/tr>/i)[0]
          .replace(/<!--[\s\S]*?-->/g, "");
        if (!rowHtml) continue;

        const cells = [];
        cellRegex.lastIndex = 0;
        let cellMatch;
        while ((cellMatch = cellRegex.exec(rowHtml)) !== null) {
          cells.push(
            cellMatch[1]
              .replace(/<[^>]+>/g, "")
              .replace(/&nbsp;/gi, " ")
              .trim()
          );
        }
        if (cells.length < 9) continue;

        const issueRaw = cells[0].replace(/[^0-9]/g, "");
        if (issueRaw.length !== 5 && issueRaw.length !== 7) continue;
        const issue = issueRaw.length === 5 ? "20" + issueRaw : issueRaw;

        const reds = cells
          .slice(1, 7)
          .map((n) => parseInt(n.replace(/[^0-9]/g, ""), 10))
          .sort((a, b) => a - b);
        const blue = parseInt(cells[7].replace(/[^0-9]/g, ""), 10);

        const validReds =
          reds.length === 6 &&
          new Set(reds).size === 6 &&
          reds.every((n) => n >= 1 && n <= 33);
        if (!validReds || !(blue >= 1 && blue <= 16)) continue;

        let drawDate = "";
        for (let i = cells.length - 1; i >= 8; i--) {
          const dm = cells[i].match(dateRegex);
          if (dm) {
            drawDate = dm[0];
            break;
          }
        }

        draws.push({ issue, date: drawDate, reds, blue });
      }

      draws.sort((a, b) => b.issue.localeCompare(a.issue));

      return new Response(
        JSON.stringify({ count: draws.length, data: draws }),
        { status: 200, headers: corsHeaders }
      );
    } catch (err) {
      return new Response(
        JSON.stringify({ error: err.message || String(err) }),
        { status: 500, headers: corsHeaders }
      );
    }
  },
};