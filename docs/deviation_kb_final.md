# 购彩偏差分析与全自动闭环系统 · 融合理论知识库（最终定稿）

> 本文档由 [deviation_kb_antigravity.md](file:///Users/gzg/Desktop/caopiao/docs/deviation_kb_antigravity.md) 与 [deviation_kb_gemini.md](file:///Users/gzg/Desktop/caopiao/docs/deviation_kb_gemini.md) 对照融合而成，作为 `SSQCore` 偏差分析引擎、序贯证据门控、`AutoTuner` 与 `SSQApp` 反偏误 UI 的唯一工程实现规范。

---

## 0. 核心数学前提与双源对照融合矩阵

### 0.1 核心数学前提（不可逾越定理）
在公证监督下物理摇奖满足独立均匀随机原假设 $H_0$ 时（样本空间 $|\Omega| = \binom{33}{6}\times 16 = 17{,}721{,}088$），由条件期望迭代律及对称群 $S_{33}\times S_{16}$ 不变性可知：**任何可预测选号算法（多因子贝叶斯、宏观形态过滤、走势图、冷热号等）均不能改变单注各奖级的中奖概率**。
真正具有数学或决策优化空间的维度限定为：**（1）彩池平分下的反大众拥挤条件期望奖金；（2）多注组合重叠度与有效样本量控制；（3）2024 年第 12 号公告万元合并计税悬崖规避；（4）2026 双状态规则感知；（5）固定娱乐预算与防认知偏误纪律。**

### 0.2 双源知识库对照与融合矩阵

| 主题 | Antigravity 版 | Gemini Deep Research 版 | 最终融合决策与取舍理由 |
|:--|:--|:--|:--|
| 1. 基准概率与同期相关 | Hypergeom(33,6,6) + Bernoulli(1/16)；按期均值聚类 SE | 补充精确两两红球相关系数 $\rho_R(k)=\frac{11k-12}{54}$、精确 $\rho_W$、Kish $\text{DEFF}/\text{ESS}$ 与 2026 双状态精确概率 | **融合采用**：按每期规则状态（常规 6.7095% / 福运 11.6612%）对齐基准；实时计算每期推荐的精确 $\text{DEFF}_R,\text{ESS}_R,\text{DEFF}_W,\text{ESS}_W$ 并执行期级聚合。 |
| 2. 偏差率与置信区间 | 相对偏差率、Wilson、聚类 SE | 补齐 Clopper-Pearson（低频 $x\le 5$）、Cluster Bootstrap BCa（$B=2000$）、PrPl-EB 置信序列、区分固定奖 ROI vs 账面现金流 | **融合采用**：单注常见比例用 Wilson，极低频奖级用 Clopper-Pearson；多注聚类流与固定奖 ROI 在 $T\ge 30$ 时用整期 Cluster Bootstrap BCa（$T<30$ 用解析 $\text{SE}_0$）；实时走势用 PrPl-EB 置信序列。 |
| 3. 概率校准 | 降序排名秩均值检验 ($\mu=17,\sigma^2=12.75$) + 集合交叉熵 | 补齐精确子集对数损失 $\text{SLL}_R$（$O(NK)$ 条件伯努利 DP，$\ln\binom{33}{6}=13.917677$）、33 维 Brier ($\text{BS}_{R,\text{unif}}=54/11$)、DP-PIT、Czado 非随机化 PIT、10 桶等频 Adaptive ECE、温度缩放 $\tau$ | **融合采用**：主评分用 $\text{SLL}_R$ + 33 维 Brier + 蓝球 LL/Brier（转为 Skill Score）；并行输出 DP-PIT、Czado 离散 PIT、Rank Mean Z 检验与 Adaptive ECE；退化时触发 $\tau$ 收缩。 |
| 4. 结构偏差 | 10 项指标均值差 $z$ 检验 + BH-FDR ($q=0.10$) | 增加方差压缩比 $F_{\text{comp}}=\widehat{\text{Var}}(S_{\text{Rec}})/\sigma_0^2$ 与时间置乱追踪相关 $r_{\text{track}}$、无放回 $Q_{\text{Joe}}$ 校正 | **融合采用**：保留 `MacroLUT.shared` 精确查找表；同时检验均值偏移 $t$、方差压缩比 $F_{\text{comp}}$（$<0.5$ 且无显著追踪则告警过度居中）与 $r_{\text{track}}$ 置换检验，并用 BH-FDR ($q=0.10$) 校正。 |
| 5. 策略对照与多重比较 | 4 流派 vs 对照 + 实买 vs 未选中 + 符号翻转置换检验 + e-BH | 明确 `SHA-256(issue \|\| salt)` 确定性对照种子、期前快照 SHA-256 固化、Phipson-Smyth $+1/(B+1)$ 平滑、Holm 静态校正 | **融合采用**：期前固化快照哈希；实时调权门控用 e-BH ($\alpha=0.05$)；静态复盘用符号翻转置换检验 ($B=5000$, $+1$ 平滑) + Holm；持续监控用户挑号差 $E_{\text{pick}}^{\downarrow}\ge 10$。 |
| 6. 反复偷看序贯检验 | aGRAPA 下注鞅 + Ville 不等式 | 补齐 ONS 下注鞅（未知方差评分差）、PrPl-EB Theorem 2 置信序列、$\ln E_{\max}=\ln(10^7)$ 对数空间防溢出 | **融合采用**：红球配对差用 aGRAPA，评分差与用户挑号差用 ONS，全在对数财富空间计算；前端展示 PrPl-EB 95% 置信序列。 |
| 7. 自动调权与安全机制 | e-BH 门控 + $N_0=200$ 收缩 + $[0.10,0.40]$ + 反向 $E^\downarrow\ge 10$ | 冷启动 $T_{\min}=60$ + 强零先验 $N_0=150$ + 阻尼 Hedge $\eta_0=0.35$ + $[0.15,0.40]$ + 单期变动 $\le 0.05$ + 双模熔断（$E^\downarrow\ge 10$ 或 Page CUSUM $\ge 15.27$ 或 60 期 $\text{BSS}<-2\%$）+ 30 期冷却 | **融合采用**：采纳更严谨的四道防线方案（见第 7 节），合并单期变动上限 $\le 0.05$，并将 FactorEngine 30 期自动 Walk-Forward 整合进闭环。 |
| 8. 统计功效与样本量 | 独立单注估算（+5% 约 1,987 注） | 叠加典型聚类 $\text{DEFF}_R\approx 6.45$ 与序贯倍率 $2.05\times$ 换算真实期数与年数 | **融合采用**：使用实时平均 $\overline{\text{DEFF}}_R$ 与 $c_{\text{seq}}=2.05$ 动态计算「当前进度 / 检出 +10% 与 +5% 所需期数及年数」。 |
| 9. 反拥挤经济学 | 反拥挤只可模型估计，个人尺度不可实证 | 补充 2026 福运期二等奖 80% 浮动池放大机制及全国销量-二等奖泊松 GLM 框架 | **融合采用**：区分已实现固定奖 ROI（可检验）、账面现金净流（不可检验）与模型估计反拥挤 EV（明确标注不可在个人尺度实证）；后续若 `DrawRecord` 接入全国销量与奖级注数可扩展泊松 GLM。 |
| 10. 行为偏误防护 | 禁止 $\pm 1$ 擦边统计、禁止近失懊悔、全量账本 | 补齐 $P_{\text{any}\ge L}$ 遗漏常态概率、$E_t$ 四档中性语义映射、不中奖中性灰静默展示 | **融合采用**：全部反偏误硬规范落地于 `DeviationAnalysisView` 与 `RecommendView`。 |
| 11. 资金管理与税崖 | Kelly $f^*=0$ + 固定月预算 + 倍投税警 | 补齐 2024 年 12 号公告合并计税悬崖（$m=4$ 与 $m\ge 51$）与连亏追损告警 | **融合采用**：复用 `MultiplierTaxAdvisor` 并在一键标记/录单时增加超预算拦截与连续 5 期未中加倍追损提醒。 |

---

## 1. 基准概率与同期组内相关性

- **红球命中数**：$R \sim \text{Hypergeom}(33, 6, 6)$，$\mu_{R,0} = \frac{12}{11} \approx 1.090909$，$\sigma_{R,0}^2 = \frac{729}{968} \approx 0.753099$。
- **蓝球命中**：$B \sim \text{Bernoulli}(1/16)$。
- **2026 双状态基线**（2026-02-01 第 2026014 期起，奖池 $\ge 15$ 亿开启福运奖 3+0 固定 ¥5，奖池 $<3$ 亿关闭）：
  - 常规期：任一奖 $p_{W,0}(0) = \frac{1{,}188{,}988}{17{,}721{,}088} \approx 6.709453\%$，固定奖单注期望 ¥0.486310（返还率 24.32%）。
  - 福运期：任一奖 $p_{W,0}(1) = \frac{2{,}066{,}488}{17{,}721{,}088} \approx 11.661180\%$，固定奖单注期望 ¥0.733897（返还率 36.69%）。
- **同期两注精确相关性**：
  - 红球共享 $k$ 颗时：$\rho_R(k) = \frac{11k - 12}{54}$。
  - 任一奖中奖指示精确相关 $\rho_W(k, \text{sameBlue}, s_t)$：由四项超几何分布精确求和预计算得到。
  - Kish 设计效应与有效样本量：$\text{DEFF}_t = 1 + (M-1)\bar{\rho}_t$，$\text{ESS}_t = M / \text{DEFF}_t$。

---

## 2. 五维偏差分析体系规范

| 维度 | 核心指标 | 原假设基准 | 置信区间 / 检验方法 |
|:--|:--|:--|:--|
| 1. 命中偏差 | 红球相对偏差 $\Delta_R = \frac{\bar R - \mu_{R,0}}{\mu_{R,0}}$；蓝球命中率；状态对齐任一奖 $\text{SMR}_W = \frac{O_W}{\sum_t M_t p_{W,0}(s_t)}$；命中直方图拟合 | $\mu_{R,0}=12/11$，$p_B=1/16$，双状态 $p_{W,0}(s_t)$ | 单注比例用 Wilson / Clopper-Pearson（$x\le 5$）；多注聚类与固定奖 ROI 在 $T\ge 30$ 用整期 Cluster Bootstrap BCa（$B=2000$），$T<30$ 用解析 $\text{SE}_0$；直方图（$k\ge 3$ 合并）Pearson $\chi^2$ |
| 2. 概率校准 | 红球精确子集对数损失 $\text{SLL}_R$（$O(NK)$ DP）、33 维 Brier、蓝球 LL/Brier、条件伯努利 DP-PIT、Czado 离散 PIT、Rank Mean Z、10 桶等频 Adaptive ECE | $\text{SLL}_{R,\text{unif}}=\ln\binom{33}{6}\approx 13.917677$ nats，$\text{BS}_{R,\text{unif}}=54/11$，$\text{LL}_{B,\text{unif}}=\ln 16$，$\text{BS}_{B,\text{unif}}=15/16$，Rank Mean $17$ ($\sigma^2=12.75$) | Skill Score $>0$ 表示优于均匀；PIT 10 桶 $\chi^2$ 均匀性检验；校准退化由滚动 60 期 $\text{BSS}<-2\%$ 与下行 ONS 鞅 $E^{\text{BS}\downarrow}\ge 10$ 联合监控 |
| 3. 宏观结构 | 10 项指标（和值、跨度、奇偶、大小、三区离散度、AC、连号对数、同尾冗余、重号、彩票质数） | `MacroLUT.shared` 全空间精确均值 $\mu_0$ 与方差 $\sigma_0^2$ | 均值差 $t$ 检验 + 方差压缩比 $F_{\text{comp}}=\widehat{\text{Var}}(S_{\text{Rec}})/\sigma_0^2$ + 时间置乱追踪相关 $r_{\text{track}}$ 置换检验 ($B=1000$) + BH-FDR ($q=0.10$)；$F_{\text{comp}}<0.5$ 且追踪不显著则提示过度居中 |
| 4. 策略对照 | 4 流派 / 全部推荐 vs 种子随机对照；用户实买 vs 未选中 19 注 | 同期配对差 $d_t = \bar Y_{t,A} - \bar Y_{t,B}$ 均值为 0 | 静态：期内配对符号翻转置换检验（Phipson-Smyth $+1$ 平滑）+ Holm；动态：aGRAPA / ONS 下注鞅 + PrPl-EB 95% 置信序列 + e-BH（$\alpha=0.05$） |
| 5. 经济与纪律 | 固定奖回报率偏差 $\Delta_{\text{ROI,fix}}$、税后净现金流 $\text{NetCash}_T$、模型估计反拥挤 EV 提升、月预算占比、个税悬崖、追损告警 | 固定奖基线 ¥0.486310 / ¥0.733897；个人现金长期负期望 | 固定奖 ROI 用 BCa 区间；明确标注反拥挤 EV 为模型估计；按 2024 年第 12 号公告检查 $m=4$ 或 $m\ge 51$ 万元悬崖；连续 $\ge 5$ 期未中且当期投入 $\ge 2\times$ 近 10 期均值且 $>¥2$ 触发追损提醒 |

---

## 3. 序贯检验与四道防线自动闭环参数规格

### 3.1 下注鞅（Log-Wealth Space）
- **aGRAPA**（用于有界配对红球命中差 $u_{t,k} = \frac{(\bar R_{t,k} - \bar R_{t,\text{ctrl}})/6 + 1}{2} \in [0, 1]$，$m_0 = 0.5$，$\sigma_0^2 = 0.004$，$n_p = 5$）：
  $$\hat\mu_{t-1} = \frac{n_p m_0 + \sum_{i<t} X_i}{t-1+n_p},\quad \hat v_{t-1} = \frac{n_p \sigma_0^2 + \sum_{i<t} (X_i - m_0)^2}{t-1+n_p},\quad \lambda_t = \text{clip}\!\left(\frac{\text{dir}(\hat\mu_{t-1}-m_0)}{\hat v_{t-1}},\, 0,\, c/m_0\right)$$
- **ONS**（用于适当评分差、用户挑号差，免方差调参）：$g_t = \frac{\text{dir}(X_t - m_0)}{\max(m_0, 1-m_0)}$，$\lambda_{t+1} = \text{clip}\!\left(\lambda_t + \frac{2}{2-\ln 3}\frac{z_t}{A_t},\,0,\,0.5\right)$。
- 安全上限：$\ln E_t \le \ln(10^7)$，单步因子 $\ge 1 - c = 0.5$ 永不归零；任意时刻有效 $p_t^{\text{AV}} = \min(1, e^{-\max_{s\le t}\ln E_s})$。

### 3.2 四道防线闭环参数表（代码硬编码基准）

| 参数 | 取值 | 作用 |
|:--|:--|:--|
| `burnInDraws` ($T_{\min}$) | `60` 期 | 冷启动期锁死均匀 `[0.25, 0.25, 0.25, 0.25]` |
| `alphaGate` ($\text{e-BH}$) | `0.05`（4 流派首档 $E_{[1]}\ge 80$） | 任意偷看与相关性下控制 FDR $\le 5\%$ |
| `priorN0` ($N_0$) | `150.0` 期 | 强零先验贝叶斯收缩 $\tilde\Delta = \frac{t}{t+N_0}\bar d$ |
| `eta0` ($\eta_0$) | `0.35` | 阻尼 Hedge 指数映射系数 |
| `[minWeight, maxWeight]` | `[0.15, 0.40]`，单期变动 $\le 0.05$ | 保留 4 流派探索底线，抑制权重抖动 |
| `cbEThreshold` ($E^{\downarrow}$) | `10.0`（$\alpha_{\text{cb}}=0.10$） | 下行鞅非对称敏感熔断 |
| `cbCusum` ($(k_{\text{ref}}, h)$) | `(0.25, 15.27)` | Page-CUSUM 控制 3 年 4 臂误报 $\le 5\%$ |
| `cooldownLength` ($T_{\text{cool}}$) | `30` 期 | 熔断后回滚均匀并进入冷却期，$\tau \leftarrow \min(10, 1.5\tau)$ |
| 因子层自动 Walk-Forward | 每 `30` 个已结算期 | 自动运行 4 门限审计并在全绿时自动升级 / 触发熔断时自动回滚 |
| 「本期首推」规则 | 均匀锁死态 $\Rightarrow$ 最大化 2026 税后 EV；激活加权态 $\Rightarrow$ `styleWeight * postTaxEV` | 确保在无统计证据时纯粹优化税后反拥挤期望收益 |

---

## 4. 反偏误 UI 与语义规范

1. **禁止展示**：$\pm 1$ 邻号擦肩、未选中单注懊悔弹窗、「冷号必出/连红王冠」等制造控制错觉或近失唤醒的元素。
2. **必须并列展示**：随机机选对照组（与推荐 20 注同权重并列）；「当前证据量 / 检出 +10% 与 +5% 所需期数及年数」功效进度条。
3. **e 值四档中性语义映射**：
   - $E < 5$：`无统计证据（视同纯随机）`
   - $5 \le E < 20$：`轻微随机波动（未达显著门槛）`
   - $20 \le E < 80$：`单项提示，尚未通过多重比较门控`
   - e-BH 拒绝：`样本外统计显著（仍受熔断持续监控）`
