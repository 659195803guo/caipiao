# 偏差分析系统 · 理论知识库（Antigravity 版）

> 适用对象：SSQQuant「购彩偏差分析 + 全自动门限闭环」子系统。
> 本文档与 Gemini Deep Research 版本对照融合后，形成 `deviation_kb_final.md` 作为代码实现依据。
> 所有数值均由精确组合计算得到（见文末复现脚本）。

---

## 0. 执行摘要

1. **单注中奖概率与选号无关。** 若开奖为独立均匀随机，任意 6+1 组合的中奖概率完全相同；任何选号策略都只能改变「中奖时与多少人平分」以及「成本 / 税务 / 预算」，不能改变「是否中奖」。
2. 因此偏差分析的**原假设 H₀** 恒为「推荐 ≡ 随机」。系统的首要职责是在 H₀ 下**不误报**，其次才是在 H₀ 被推翻时**检出**。
3. **单注红球命中**服从 Hypergeom(33, 6, 6)：均值 1.0909、标准差 0.8678。**任一奖（不含福运）**概率 6.709%；福运奖开启时为 11.661%。
4. 检出 5% 的平均命中提升约需 **1,990 注独立样本**；检出 5% 的中奖率提升需要约 **4.4 万注**。因此主检验指标选**红球命中数**（方差小、信息量大），中奖率只做描述统计。
5. 每期都会查看结果 ⇒ 必须使用**任意时刻有效（anytime-valid）**的序贯方法。本库选用**下注鞅 e-process**（Ville 不等式），而不是固定样本 p 值。
6. 多流派同时比较 ⇒ 使用 **e-BH** 控制错误发现率（FDR）。
7. 同一期的多注共享同一个开奖结果 ⇒ 以「期」为独立单位做**配对差**（流派均值 − 对照组均值），可以消除开奖噪声，并自动解决组内相关问题。
8. 自动调权使用**收缩 + 箱式约束 + 单期限幅 + 反向熔断**，默认权重均匀。
9. **反拥挤**是唯一能在数学上提高期望回报的选号维度（只影响一、二等奖的浮动奖金），但在个人尺度上**无法实证测量**，只能给出模型估计并明确标注。
10. 负期望博弈下 Kelly 最优投注额为 0 ⇒ 资金管理的理论依据是**固定预算 = 娱乐消费上限**。

---

## 1. 基准概率模型

### 1.1 单注红球命中分布 $K \sim \text{Hypergeom}(N{=}33, K{=}6, n{=}6)$

$$P(K=k)=\frac{\binom{6}{k}\binom{27}{6-k}}{\binom{33}{6}}$$

| k | 0 | 1 | 2 | 3 | 4 | 5 | 6 |
|:--|:--|:--|:--|:--|:--|:--|:--|
| P | 0.267261 | 0.437337 | 0.237683 | 0.052818 | 0.004754 | 0.000146 | 0.0000010 |

$E[K]=36/33=1.090909$，$\text{Var}[K]=6\cdot\frac{6}{33}\cdot\frac{27}{33}\cdot\frac{27}{32}=0.753099$。蓝球命中 $B\sim\text{Bernoulli}(1/16)$。

### 1.2 奖级精确概率（单注）

| 奖级 | 条件 | 概率 | 约 1 / x |
|:--|:--|:--|:--|
| 一等 | 6+1 | 5.643e-8 | 17,721,088 |
| 二等 | 6+0 | 8.464e-7 | 1,181,406 |
| 三等 | 5+1 | 9.142e-6 | 109,389 |
| 四等 | 5+0 / 4+1 | 4.342e-4 | 2,303 |
| 五等 | 4+0 / 3+1 | 7.758e-3 | 128.9 |
| 六等 | 2+1 / 1+1 / 0+1 | 5.889e-2 | 16.98 |
| 福运（仅特别规定期） | 3+0 | 4.952e-2 | 20.19 |
| **任一奖（常规）** | — | **6.709%** | 14.9 |
| **任一奖（福运开启）** | — | **11.661%** | 8.6 |

固定奖（三至六等）每 2 元的期望回款为 ¥0.486；福运奖开启时再增加 ¥0.248。浮动奖（一、二等）取决于奖池和中奖人数。

### 1.3 「选号无关」的论证

设开奖结果 $D$ 在 $\Omega$（$|\Omega|=17{,}721{,}088$）上均匀分布，且与投注选择 $S$ 独立（选号在开奖前锁定）。对任意奖级集合 $A(S)$，有 $P(D\in A(S))=|A(S)|/|\Omega|$。而 $|A(S)|$ 只取决于奖级规则的「命中数结构」，与 $S$ 的具体号码无关（$\Omega$ 在号码置换下对称）。因此 $P(\text{中奖}\mid S)$ 对所有 $S$ 都相同。$\blacksquare$

推论：任何偏差分析如果显示某策略「显著更好」，只可能有两种解释：(a) 开奖机制真的偏离均匀（现有随机性审计未发现）；(b) 统计误报。系统设计必须让 (b) 的概率可控。

---

## 2. 偏差率定义与置信区间

### 2.1 指标

对任一组别 $g$（某流派 / 全部推荐 / 实买 / 未选中推荐 / 随机对照），设第 $t$ 期该组有 $n_{g,t}$ 注：

- **期均命中**：$m_{g,t}=\frac{1}{n_{g,t}}\sum_i K_{g,t,i}$
- **累计均值**：$\bar m_g=\frac{1}{T}\sum_t m_{g,t}$（各期等权，避免注数多的期占比过大）
- **相对偏差率**：$\delta_g=(\bar m_g-\mu_0)/\mu_0$，其中 $\mu_0=36/33$
- **蓝球命中率 / 任一奖率 / 各奖级频率**：观测值 / 理论值 − 1

### 2.2 组内相关与稳健标准误

同一期的 $n_{g,t}$ 注共享同一个开奖结果，彼此不独立，但**不同期之间相互独立**。因此以「期」为聚类单位：

$$\widehat{SE}(\bar m_g)=\frac{s(m_{g,\cdot})}{\sqrt{T}}$$

这正是以期为聚类的稳健标准误（Cameron & Miller 2015）。95% 区间取 $\bar m_g \pm t_{0.975,T-1}\widehat{SE}$。

### 2.3 比例的区间

蓝球命中率、任一奖率等比例指标使用 **Wilson 区间**（Wilson 1927；Brown, Cai & DasGupta 2001 证明它在小样本、小 p 时覆盖率明显优于 Wald 区间）：

$$\frac{\hat p+\frac{z^2}{2n}\pm z\sqrt{\frac{\hat p(1-\hat p)}{n}+\frac{z^2}{4n^2}}}{1+\frac{z^2}{n}}$$

对同期多注的比例，$n$ 用「有效样本量」$n_\text{eff}=n/\text{DEFF}$，设计效应 $\text{DEFF}=1+(\bar n-1)\hat\rho$，$\hat\rho$ 为期内相关的估计值。实现上可以更简单：直接对期均比例用 2.2 的聚类 SE。

### 2.4 命中分布拟合优度

将命中直方图 $O_k$（k = 0…6，把 3 及以上合并为一格以保证期望频数 ≥ 5）与 $E_k=n\,P(K=k)$ 做 Pearson 卡方检验，自由度 = 格数 − 1。此检验只作**描述性**用途，不参与自动调权。

---

## 3. 概率校准评估

模型每期输出红球概率向量 $p\in\Delta^{33}$（$\sum p_j=1$）和蓝球概率向量 $q\in\Delta^{16}$。

### 3.1 秩检验（不放回场景下的正确 PIT）

把 33 个红球按 $p_j$ 降序排名（并列时随机打散），得到开奖 6 个红球的排名 $r_1..r_6$。

- 在 H₀「真实开奖均匀」下，无论模型给出什么概率，6 个排名都构成 $\{1..33\}$ 的**均匀随机 6 元子集**。
- 统计量取排名均值 $\bar r$：$E[\bar r]=17$，$\text{Var}[\bar r]=\frac{33^2-1}{12}\cdot\frac{1}{6}\cdot\frac{33-6}{33-1}=12.75$（含有限总体修正）。
- $T$ 期累计：$Z=\frac{\overline{\bar r}-17}{\sqrt{12.75/T}}$。若 $Z$ 显著为负（开奖号排名靠前），说明模型有区分能力。
- 同时把排名分成 10 个分箱做秩直方图展示（Hamill 2001）；呈 U 形或斜坡形表示失准。

蓝球同理：在 16 个中的排名 $r_B$，$E=8.5$，$\text{Var}=(16^2-1)/12=21.25$。

### 3.2 严格适当评分与技能分

- 红球集合交叉熵：$\text{CE}_t=-\frac{1}{6}\sum_{j\in D_t}\ln p_j$，均匀基线为 $\ln 33$
- **技能分（比特/期）**：$S_t^{R}=(\ln 33-\text{CE}_t)/\ln 2$；蓝球：$S_t^{B}=(\ln 16+\ln q_{b_t})/\ln 2$
- 累计 $\bar S>0$ 且序贯显著（第 6 节）才算「有信号」。对数评分是严格适当且局部的（Gneiting & Raftery 2007），能直接奖励给真实结果分配的概率。
- 已有的 Brier / ECE 指标继续保留，作为辅助参考。

---

## 4. 结构偏差

10 项宏观指标 $f_m$（和值、跨度、奇偶、大小、三区、AC、连号组数、同尾、重号、质合）：

- 每期计算 $\Delta_{m,t}=\overline{f_m(\text{推荐})}_t-f_m(D_t)$。
- 在 H₀ 下，推荐与开奖相互独立，$E[\Delta_{m,t}]=E[f_m(\text{推荐})]-\mu_m^\text{theo}$。其中 $\mu_m^\text{theo}$ 由全空间枚举精确得到（复用 `MacroStructure` 查找表）。
- 因此结构偏差的正确解读是：**推荐在结构上偏离了理论分布多少**（例如「形态均衡」流派会刻意集中在高密区），而**不是**「预测误差」。开奖本身的结构分布单独与理论分布做拟合检验，这部分已有的随机性审计已经覆盖。
- 报告用 $z=\bar\Delta_m/(\text{s}(\Delta_m)/\sqrt T)$，并对 10 项指标做 BH-FDR 校正（Benjamini & Hochberg 1995）。

---

## 5. 策略对照

### 5.1 配对设计

对每期 $t$ 与流派 $s$，定义**配对差**：

$$d_{s,t}=m_{s,t}-m_{\text{ctrl},t}$$

两者面对同一个开奖结果，开奖本身的「难易」被抵消，方差显著下降。不同期的 $d_{s,t}$ 相互独立，并且有界：$d\in[-6,6]$。

需要做的对照：

| 对照 | 用途 |
|:--|:--|
| 各流派 vs 随机对照 | **主检验，驱动自动调权** |
| 全部推荐 vs 随机对照 | 引擎整体是否有信号 |
| 实买 vs 同期未选中推荐 | 你的「挑选能力」（诊断用，不调权） |
| 流派两两比较 | 描述用 |

### 5.2 固定样本检验（描述用）

- 配对置换检验：随机翻转 $d_{s,t}$ 的符号 10,000 次，得到精确 p 值（不依赖正态假设）。
- 多重比较：BH-FDR。

### 5.3 序贯检验（驱动调权）见第 6 节。

---

## 6. 反复查看下的序贯检验（核心）

### 6.1 问题

每期都看一次固定样本 p 值，再在 p < 0.05 时行动，会让第一类错误随查看次数趋向 1（Armitage 等 1969 的「反复显著性检验」问题）。

### 6.2 方法对比

| 方法 | 能否任意时刻停止 | 需要预设样本量 | 对有界数据 | 结论 |
|:--|:--|:--|:--|:--|
| 固定样本 p 值 | 否 | 是 | — | 不适用 |
| α-spending（O'Brien-Fleming） | 只能在预设节点查看 | 是 | — | 不适用（我们每期都看） |
| SPRT（Wald 1945） | 是 | 否 | 需要指定 H₁ 的具体值 | 对 H₁ 设定敏感 |
| mSPRT（Johari 等 2017） | 是 | 否 | 需要正态近似 + 混合先验 | 可用 |
| **下注鞅 e-process**（Shafer 2021；Waudby-Smith & Ramdas 2024） | 是 | 否 | 有界数据下非渐近精确 | **选用** |

### 6.3 下注鞅 e-process

检验 $H_0: E[d_{s,t}]\le 0$。标准化 $Y_t=d_{s,t}/6\in[-1,1]$。财富过程：

$$\mathcal{K}_t=\prod_{i=1}^{t}\bigl(1+\lambda_i Y_i\bigr),\qquad \lambda_i\in[0,\tfrac12]\ \text{只依赖 }Y_{1..i-1}\ (\text{可预测})$$

在 $H_0$ 下 $\mathcal{K}_t$ 是非负上鞅，由 **Ville 不等式**：$P_{H_0}(\exists t:\mathcal{K}_t\ge 1/\alpha)\le\alpha$。也就是说，**无论何时查看、何时停止，误报率都不超过 α**。

**下注比例 $\lambda_i$（aGRAPA，Waudby-Smith & Ramdas 2024）：**

$$\lambda_i=\text{clip}\Bigl(\frac{\hat\mu_{i-1}}{\hat\sigma^2_{i-1}+\hat\mu^2_{i-1}},\,0,\,\tfrac12\Bigr),\quad \hat\mu,\hat\sigma^2\ \text{为带先验平滑的历史均值与方差}$$

平滑：$\hat\mu_{i}=\frac{\sum_{j\le i}Y_j}{i+c_0}$（$c_0=10$，先验均值 0），$\hat\sigma^2_i=\frac{\sigma_0^2 c_0+\sum(Y_j-\hat\mu_j)^2}{i+c_0}$，取 $\sigma_0^2=0.02$。

**反向过程**（检验「更差」）：用 $-Y_t$ 构造 $\mathcal{K}^-_t$，用于熔断。

**多指标合并**：红、蓝两条 e-process 取算术平均 $\frac12(\mathcal{K}^R+\mathcal{K}^B)$，结果仍然是合法的 e-value（e-value 的均值仍是 e-value；Vovk & Wang 2021）。

### 6.4 e-BH 多重比较（Wang & Ramdas 2022）

对 $K$ 个流派的 e 值降序排列 $e_{(1)}\ge\dots\ge e_{(K)}$，取最大的 $k^*$ 使 $e_{(k)}\ge \frac{K}{\alpha k}$，拒绝前 $k^*$ 个。e-BH 在**任意依赖结构**下都控制 FDR ≤ α（这里 4 个流派共用同一个对照组，彼此相关，因此这一性质很关键）。

$K=4,\ \alpha=0.05$ 时的门槛：$k=1$ 需要 80；$k=2$ 需要 40；$k=3$ 需要 26.7；$k=4$ 需要 20。

---

## 7. 自动调权与安全机制

### 7.1 先验立场

真实效应几乎可以肯定为 0（见 1.3）。因此调权必须满足：在 H₀ 下**几乎不动**，并且即使动了，代价也很有限。

### 7.2 规则

1. 默认 $w_s=0.25$。
2. **只有 e-BH 拒绝**的流派才进入「上调」状态。目标权重为
   $$w_s^\*=\text{clip}\Bigl(0.25+\kappa\cdot\frac{\tilde\theta_s}{\text{SE}_s},\ 0.10,\ 0.40\Bigr),\quad \tilde\theta_s=\frac{T}{T+T_0}\bar d_s$$
   $\tilde\theta_s$ 为向 0 收缩后的效应估计（James-Stein / 经验贝叶斯思想；Efron & Morris 1975），取 $T_0=200$、$\kappa=0.03$。
3. 未被拒绝的流派每期向 0.25 衰减：$w\leftarrow w+0.1(0.25-w)$。
4. 单期变动 ≤ 0.05，之后重新投影到单纯形。
5. **熔断**：上调中的流派若反向 e ≥ 10，或最近 20 期 $\bar d_s<0$，立即把该流派权重重置为 0.25，并记一条 `autoRollback`。
6. **首推**：取 $\arg\max_s w_s$ 的 Top-1；若所有权重都等于 0.25，首推保持「综合最优」。
7. **因子层**（红 6 / 蓝 5 个专家权重）：沿用现有 Walk-Forward 四门限，每 30 期自动运行一次，门限全过就自动升级。

### 7.3 H₀ 下的保证

由 Ville 不等式与 e-BH，整个运行期内**任何一次错误上调**的概率 ≤ 5%。即使发生错误上调，权重上限 0.40 + 熔断机制也能把影响限制在「首推换了一个流派」，而单注中奖概率本来就与流派无关，**不会因此造成任何概率损失**。

---

## 8. 统计功效与样本量

公式：$n=\bigl((z_{1-\alpha/2}+z_{1-\beta})\sigma/\Delta\bigr)^2$，取 α = 0.05（双侧）、功效 80%。

| 目标 | 所需独立注数 | 只看实买 1 注 / 期 | 影子账本（每流派 5 注 / 期，配对） |
|:--|:--|:--|:--|
| 平均红球命中 +10% | ≈ 497 | ≈ 3.2 年 | ≈ 0.7–1.5 年 |
| 平均红球命中 +5% | ≈ 1,987 | ≈ 13 年 | ≈ 2.6–6 年 |
| 任一奖率 +10% | ≈ 11,211 | ≈ 73 年 | 不现实 |
| 任一奖率 +5% | ≈ 44,255 | ≈ 289 年 | 不现实 |

（每年约 153 期。影子账本一列给的是区间，因为同期 5 注之间的相关性和配对带来的方差缩减需要实测；序贯方法比固定样本平均多需要约 20–40% 的样本，作为任意时刻有效的代价。）

**结论**：主指标用红球命中；中奖率只做描述统计。UI 必须一直显示「证据进度」。

---

## 9. 反拥挤（彩池分享）经济学

- 一、二等奖是**浮动奖**：每注奖金 ≈ 奖池分配额 / 中奖注数。如果选的组合不受大众欢迎，那么在中奖的条件下，期望分得的份额更高（Cook & Clotfelter 1993；Henze & Riedwyl 1998）。
- 实证：英国乐透的选号明显集中在 ≤31（生日）、7 等幸运数、彩票单上的直线 / 图形和连号上（Simon 1999；Farrell, Hartley, Lanot & Walker 2000）。冷门组合的预期分享人数可以低到热门组合的几分之一。
- **能否实证**：个人一生大概率碰不到一、二等奖，所以这部分收益**只能用模型估计**（现有 `AntiCrowdingEV` 模块），报告中必须标注「模型估计，不可实证」。
- 三至六等奖是固定奖，与拥挤程度无关。

---

## 10. 行为偏误防护

| 偏误 | 表现 | 系统防护 |
|:--|:--|:--|
| 赌徒谬误（Clotfelter & Cook 1993） | 「这个号很久没出，该出了」 | 「极冷回补」流派的说明里写明无记忆性；遗漏值不作为卖点 |
| 热手谬误（Gilovich, Vallone & Tversky 1985） | 「最近命中多，流派变准了」 | 只显示 e 值与置信区间，不显示「最近 N 期命中」排行 |
| 控制错觉（Langer 1975） | 「我挑的比机选好」 | 「实买 vs 未选中推荐」对照常驻 |
| 近失效应（Reid 1986） | 「差一个号就中了」 | **不做 ±1 擦边统计**（已与用户确认） |
| 选择性记忆 | 只记得中奖的期 | 全量账本，包含所有未中奖期 |

---

## 11. 资金管理

- Kelly 准则（Kelly 1956）：最优投注比例 $f^\*=\frac{bp-q}{b}$；当期望值为负时 $f^\*\le 0$ ⇒ 理性最优投注额为 0。
- 彩票的期望回报约为投入的 50%（法定返奖率），属于确定的负期望。因此**唯一有理论依据的资金策略是把购彩当作固定娱乐预算**，月度上限沿用现有 `MonthlyBudgetConfig`。
- 倍投：只会线性放大成本和方差，不改变期望回报率；现有的个税悬崖提示继续保留。

---

## 12. 参考文献

- Agresti, A. & Coull, B. (1998). Approximate is better than "exact" for interval estimation of binomial proportions. *The American Statistician*, 52(2).
- Armitage, P., McPherson, C. & Rowe, B. (1969). Repeated significance tests on accumulating data. *JRSS A*, 132(2).
- Benjamini, Y. & Hochberg, Y. (1995). Controlling the false discovery rate. *JRSS B*, 57(1).
- Brown, L., Cai, T. & DasGupta, A. (2001). Interval estimation for a binomial proportion. *Statistical Science*, 16(2).
- Cameron, A. C. & Miller, D. (2015). A practitioner's guide to cluster-robust inference. *J. Human Resources*, 50(2).
- Clotfelter, C. & Cook, P. (1993). The "gambler's fallacy" in lottery play. *Management Science*, 39(12).
- Cook, P. & Clotfelter, C. (1993). The peculiar scale economies of lotto. *American Economic Review*, 83(3).
- Efron, B. & Morris, C. (1975). Data analysis using Stein's estimator and its generalizations. *JASA*, 70(350).
- Farrell, L., Hartley, R., Lanot, G. & Walker, I. (2000). The demand for lotto: the role of conscious selection. *J. Business & Economic Statistics*, 18(2).
- Gilovich, T., Vallone, R. & Tversky, A. (1985). The hot hand in basketball. *Cognitive Psychology*, 17(3).
- Gneiting, T., Balabdaoui, F. & Raftery, A. (2007). Probabilistic forecasts, calibration and sharpness. *JRSS B*, 69(2).
- Gneiting, T. & Raftery, A. (2007). Strictly proper scoring rules, prediction, and estimation. *JASA*, 102(477).
- Hamill, T. (2001). Interpretation of rank histograms for verifying ensemble forecasts. *Monthly Weather Review*, 129(3).
- Henze, N. & Riedwyl, H. (1998). *How to Win More: Strategies for Increasing a Lottery Win*. A K Peters.
- Howard, S., Ramdas, A., McAuliffe, J. & Sekhon, J. (2021). Time-uniform, nonparametric, nonasymptotic confidence sequences. *Annals of Statistics*, 49(2).
- Johari, R., Koomen, P., Pekelis, L. & Walsh, D. (2017). Peeking at A/B tests. *KDD*.
- Kelly, J. L. (1956). A new interpretation of information rate. *Bell System Technical Journal*, 35(4).
- Langer, E. (1975). The illusion of control. *J. Personality and Social Psychology*, 32(2).
- Ramdas, A., Grünwald, P., Vovk, V. & Shafer, G. (2023). Game-theoretic statistics and safe anytime-valid inference. *Statistical Science*, 38(4).
- Reid, R. (1986). The psychology of the near miss. *J. Gambling Behavior*, 2(1).
- Shafer, G. (2021). Testing by betting. *JRSS A*, 184(2).
- Simon, J. (1999). An analysis of the distribution of combinations chosen by UK National Lottery players. *J. Risk and Uncertainty*, 17(3).
- Vovk, V. & Wang, R. (2021). E-values: calibration, combination and applications. *Annals of Statistics*, 49(3).
- Wald, A. (1945). Sequential tests of statistical hypotheses. *Annals of Math. Statistics*, 16(2).
- Wang, R. & Ramdas, A. (2022). False discovery rate control with e-values. *JRSS B*, 84(3).
- Waudby-Smith, I. & Ramdas, A. (2024). Estimating means of bounded random variables by betting. *JRSS B*, 86(1).
- Wilson, E. B. (1927). Probable inference, the law of succession, and statistical inference. *JASA*, 22(158).

---

## 附：复现脚本

```python
from math import comb, sqrt
T = comb(33, 6); pb = 1/16
h = [comb(6,k)*comb(27,6-k)/T for k in range(7)]
tiers = {"1": h[6]*pb, "2": h[6]*(1-pb), "3": h[5]*pb,
         "4": h[5]*(1-pb)+h[4]*pb, "5": h[4]*(1-pb)+h[3]*pb,
         "6": (h[0]+h[1]+h[2])*pb, "fortune": h[3]*(1-pb)}
```
