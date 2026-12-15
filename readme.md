# 双色球定量研究与自进化选号 App（SSQQuant）

面向 **iPhone 17 Pro** 的个人原生 SwiftUI 双色球定量研究、博弈论期望收益优化与闭环自适应学习系统（基于 2003 年至今全量历史开奖数据）。

---

## 1. 核心架构一览

- **`Packages/SSQCore`**：纯 Swift 6 零第三方依赖定量计算引擎（支持 Mac CLI 本地校验与 iOS 原生运行），涵盖五大数学模块与 2026 年 2 月 1 日（第 `2026014` 期）双色球最新规则：
  1. **全量历史统计显著性与随机性检验**：含不放回抽样 `32/27` 红球卡方协方差修正、高精度正则不完全伽马 $p$ 值、纳入右删失现期连冷的 Kaplan-Meier 生存估计、游程/重号/$\pm 1$ 鞅差斜连检验、以及消除 $\phi_0 = -1/32$ 伪相关陷阱的 `5/176` 共现 + BH-FDR 过滤。
  2. **单号多因子贝叶斯融合**：显式均匀锚点、全量冷偏、遗漏分位、EWMA+Dirichlet 平滑、经验贝叶斯一阶马尔可夫转移、FDR 休眠共现专家（及蓝球全量 Dirichlet 因子），对数线性概率融合。
  3. **6+1 宏观结构似然与毫秒级组合优化**：枚举全部 $C(33,6)=1,107,568$ 组合精确建立 10 项指标查找表，逆 VIF 折扣加权 `StructureScore` + 零分支 `UInt64` 位运算 + Efraimidis-Spirakis 采样 + 多起点模拟退火 + 汉明多样性束筛选（Top-5）。
  4. **博弈论「反大众拥挤」EV 模型**：15 对差值香农熵 + 日历/中华尾数/几何对称/历史原号/数论质数偏误惩罚，搭配 2026 新规平分制税后 EV 泊松仿真器。
  5. **月度复盘与自我优化闭环**：严格适当评分规则（Log-Loss / Brier / LLSS / ECE）、休眠专家正则化 Fixed-Share Hedge & dTS 学习器、严格无未来函数 Causal Walk-Forward 回测沙盒、Newey-West Diebold-Mariano 四门限版本升级审计与自动熔断回滚。
- **`SSQApp`**：专为 iPhone 17 Pro 设计的 **Neo-Fintech Bento + 实体票根** 原生 SwiftUI 应用与 WidgetKit 桌面小组件（支持端侧国内直连 `500.com`/中彩网 + 静态 JSON 镜像兜底 + 选号本自动验奖与理性月预算账本 + 开奖日提醒）。
- **`.github/workflows/`**：`build-ipa.yml` 云端免费自动打包未签名 `.ipa`（供 SideStore 安装与 7 天快捷指令自动续签）；`sync-data.yml` 定时同步 `data/ssq.json`。
- **`scripts/fetch_ssq_seed.py`**：零依赖全量历史抓取与 2026 滞回状态初始化脚本（已预置最新 3,540 期至 `SSQApp/Resources/SSQSeedData.json`）。

---

## 2. 本机快速验证（Mac 命令行，无需完整 Xcode）

```bash
# 1) 运行全部 SSQCore 数学、蒙特卡洛、防未来函数及解析器校验，并对真实 3,540 期跑全量审计
swift run --package-path Packages/SSQCore -c release SSQCoreRunner --audit SSQApp/Resources/SSQSeedData.json

# 2) 在已安装完整 Xcode 的环境（或 GitHub Actions macos-latest）运行标准 swift test
swift test --package-path Packages/SSQCore

# 3) 校验并更新历史种子数据
python3 scripts/fetch_ssq_seed.py --validate-only
```

---

## 3. 详细文档与旧版保留文件

- 定量数学架构规范：[docs/research_report.md](file:///Users/gzg/Desktop/caopiao/docs/research_report.md)
- iPhone 17 Pro 打包与 SideStore 7 天自动续签教程：[docs/SIDESTORE_INSTALL_GUIDE.md](file:///Users/gzg/Desktop/caopiao/docs/SIDESTORE_INSTALL_GUIDE.md)
- 原版网页工具（保留兼容，可直接导出 JSON 导入新版 App 选号同步设置）：[ssq_cold_tracker.html](file:///Users/gzg/Desktop/caopiao/ssq_cold_tracker.html)、[ssq_cf_worker.js](file:///Users/gzg/Desktop/caopiao/ssq_cf_worker.js)
