# 双色球定量研究与自进化选号 App（SSQQuant）

面向 **iPhone 17 Pro** 的个人原生 SwiftUI 双色球定量研究、博弈论期望收益优化与闭环自适应学习系统（基于 2003 年至今全量历史开奖数据）。

---

## 1. 核心架构一览

- **`Packages/SSQCore`**：纯 Swift 6 零第三方依赖定量计算引擎（支持 Mac CLI 本地校验与 iOS 原生运行），涵盖五大数学模块与 2026 年 2 月 1 日（第 `2026014` 期）双色球最新规则：
  1. **全量历史统计显著性与随机性检验**：含不放回抽样 `32/27` 红球卡方协方差修正、高精度正则不完全伽马 $p$ 值、纳入右删失现期连冷的 Kaplan-Meier 生存估计、游程/重号/$\pm 1$ 鞅差斜连检验、以及消除 $\phi_0 = -1/32$ 伪相关陷阱的 `5/176` 共现 + BH-FDR 过滤。
  2. **单号多因子贝叶斯融合**：显式均匀锚点、全量冷偏、遗漏分位、EWMA+Dirichlet 平滑、经验贝叶斯一阶马尔可夫转移、FDR 休眠共现专家（及蓝球全量 Dirichlet 因子），对数线性概率融合。
  3. **6+1 宏观结构似然与毫秒级组合优化**：枚举全部 $C(33,6)=1,107,568$ 组合精确建立 10 项指标查找表，逆 VIF 折扣加权 `StructureScore` + 零分支 `UInt64` 位运算 + Efraimidis-Spirakis 采样 + 多起点模拟退火 + 汉明多样性束筛选（Top-5）。
  4. **博弈论「反大众拥挤」EV 模型**：15 对差值香农熵 + 日历/中华尾数/几何对称/历史原号/数论质数偏误惩罚，搭配 2026 新规平分制税后 EV 泊松仿真器。
  5. **月度复盘与自我优化闭环**：严格适当评分规则（Log-Loss / Brier / LLSS / ECE）、休眠专家正则化 Fixed-Share Hedge / dTS 学习器、严格无未来函数 Causal Walk-Forward 回测沙盒、Newey-West Diebold-Mariano 四门限版本升级审计与自动熔断回滚。
- **`SSQApp`**：专为 iPhone 17 Pro 设计的 **Neo-Fintech Bento + 实体票根** 原生 SwiftUI 应用与 WidgetKit 桌面小组件（支持端侧国内直连 `500.com`/中彩网 + 静态 JSON 镜像兜底 + 选号本自动验奖与理性月预算账本 + 开奖日提醒）。
- **`.github/workflows/`**：`build-ipa.yml` 云端免费自动打包未签名 `.ipa` 并生成带完整权限声明的 `altstore-source.json`（主力支持 **SideStore 手机免电脑续签** 与 AltStore OTA 无线更新）；`sync-data.yml` 定时同步 `data/ssq.json`。
- **`scripts/xcode_emergency.sh`**：Xcode 免费个人账号一键应急原地保数据过渡脚本（苹果接口异常时原地续签，恢复后切回 SideStore）。
- **`scripts/fetch_ssq_seed.py`**：零依赖全量历史抓取与 2026 滞回状态初始化脚本（已预置最新 3,540 期至 `SSQApp/Resources/SSQSeedData.json`）。

---

## 2. 本机快速验证（Mac 命令行，无需完整 Xcode）

```bash
# 1) 运行全部 SSQCore 数学、蒙特卡洛、防未来函数及解析器校验，并对真实 3,540 期跑全量审计
swift run --package-path Packages/SSQCore -c release SSQCoreRunner --audit SSQApp/Resources/SSQSeedData.json

# 2) 在已安装完整 Xcode 的环境（或 GitHub Actions macos-15-intel）运行标准 swift test
swift test --package-path Packages/SSQCore

# 3) 校验并更新历史种子数据
python3 scripts/fetch_ssq_seed.py --validate-only

# 4) 纯随机原假设 Monte Carlo 蒙特卡洛闭环误报校验（500 期）
swift run --package-path Packages/SSQCore -c release SSQCoreRunner --simulate-null 500

# 5) Mac 端输出五维偏差分析与闭环自进化 Markdown 报告
swift run --package-path Packages/SSQCore -c release SSQCoreRunner --deviation-report /path/to/ssq_vault.json SSQApp/Resources/SSQSeedData.json --out-md deviation_report.md
```

---

## 3. 详细文档

- 软件使用说明（每期实战、5 大页面图解、2026 新规与常见问题）：[docs/USER_GUIDE.md](docs/USER_GUIDE.md)
- 偏差分析与自动闭环融合理论知识库：[docs/deviation_kb_final.md](docs/deviation_kb_final.md)（[Antigravity 版](docs/deviation_kb_antigravity.md) · [Gemini 版](docs/deviation_kb_gemini.md)）
- 无线应用内更新与免费云端同步备份指南（AltStore OTA + 私有云/iCloud + Mac 归档）：[docs/CLOUD_SYNC_GUIDE.md](docs/CLOUD_SYNC_GUIDE.md)
- iPhone 17 Pro 打包、AltStore 安装与桌面小组件教程：[docs/INSTALL_GUIDE.md](docs/INSTALL_GUIDE.md)
- 定量数学架构规范：[docs/research_report.md](docs/research_report.md)
