彩票选号策略偏差分析系统 · 理论知识库本知识库面向中国福利彩票「双色球」本地 iOS 选号策略偏差分析系统，在 2026 年 2 月 1 日（第 2026014 期）起施行的新版《中国福利彩票双色球游戏规则》与 2024 年四部门个人所得税合并计税口径下，建立一套数学严谨、可直接转译为代码实现的统计检验、概率校准、反大众拥挤估值与安全闭环控制体系。核心数学前提必须首先明确：在公证监督下物理摇奖满足独立均匀随机的原假设（$H_0$）下，任何基于历史开奖数据、多因子贝叶斯融合、宏观结构评分或民间走势规律的选号方法，都无法提高单注彩票的中奖概率；数学上真正可优化的维度，严格限定在彩池分奖机制下的反大众拥挤条件期望奖金优化、多注组合重叠度与方差控制、2024 年合并计税万元悬崖规避、规则状态感知以及个人娱乐预算与防认知偏误纪律五个方面。围绕「如实验证推荐是否优于随机、在真正可改进的维度做到最好、若存在样本外严格可验证预测信号则利用否则自动退回均匀概率」三大目标，本系统确立「四维不可篡改快照（20 注推荐 / 用户实买 1 注 / 未选中 19 注 / 确定性种子机选对照 20 注）+ 按期聚类稳健推断 + 任意时刻有效下注鞅（Betting E-Process）门控 + 强零先验贝叶斯收缩 + 非对称下行双模熔断」架构。全文所有概率、组合结构分布、设计效应与功效换算均经全组合精确枚举（1,107,568 组红球组合）与蒙特卡洛仿真校核，可直接落地为 Swift / Python 工程代码。1. 执行摘要单注中奖概率不可被选号改变（不可逾越定理）：在开奖独立且全组合等概率（1/17,721,088）前提下，由全期望定理与直积对称群不变性可严格证明，任意可预测选号策略（无论静态、动态或自适应）的单注各奖级中奖率恒等于均匀随机；所有「杀号、冷热号回补、遗漏值必出、和值/AC 值缩水过滤」均不能提高单注中奖概率。2026 新规引发双状态概率与奖金结构跃迁：自第 2026014 期起，奖池达到 ≥15 亿元自动触发特别规定并增设固定 5 元的「福运奖」（3+0），持续至某期计奖后奖池 <3 亿元才终止；该状态切换使单注总中奖率由 6.7095% 升至 11.6612%，固定奖单注期望返还率由 24.32% 升至 36.69%，二等奖占当期浮动奖比例由 25% 跃升至 80%，并新增一等奖单期总额 1 亿元、二等奖单期总额 7,000 万元封顶。一切偏差计算必须按每期规则状态（常规期 vs 福运期）严格对齐基准。同期 20 注推荐存在严重组内相关，朴素独立检验必然虚警：同一期 20 注共享当期开奖且策略内红蓝球高度重叠，典型 Top-20 推荐（平均共享 2.5 个红球、集中于 4 个蓝球）的红球命中设计效应 $\text{DEFF}_R \approx 6.45$（20 注仅等价于 3.10 注独立样本），单蓝锁定时常规期中奖率 $\text{DEFF}_W$ 高达 18.75（仅等价于 1.07 注）。所有区间估计与假设检验必须以「期（Draw）」为独立聚类单元执行聚合或整期聚类自助法。评估主指标应锚定红球命中数与严格适当评分规则，而非中奖率或现金 ROI：在 80% 功效、单侧 $\alpha=0.05$ 下，20 注聚类推荐叠加持续偷看序贯代价（代表性倍率 2.05×）检出红球平均命中 +10% 需约 1.73 年（260 期），而检出常规期任一奖中奖率 +5% 需 90.92 年（单注购买需 477.2 年）。现金回报率被头奖极值厚尾主导，个人尺度终身无法收敛，仅「固定奖回报率」具可检验性。不放回 6/33 的概率校准须采用条件伯努利动态规划 PIT 与等频 ECE：传统连续 PIT 与等宽分箱 ECE 在双色球高维离散不放回抽样中失效；推荐以精确子集对数损失（均匀基线 13.9177 nats / 20.0790 bits）、Brier 技巧得分（BSS，红球均匀基线 4.9091）、条件伯努利 $O(NK)$ 动态规划链式 PIT（或 Czado 非随机化离散 PIT）及带一致性重抽样误差带的可靠性图作为校准标准。反复偷看下最适配的核心推断引擎是「下注鞅 e-过程 + PrPl-EB 置信序列 + e-BH」：每期开奖后查看结果会使传统固定样本 $p$ 值第一类错误率失控膨胀；而基于 Ville 不等式的非参数 aGRAPA / ONS 下注鞅与可预测代入经验 Bernstein 置信序列（PrPl-EB）对任意停止时间、无限偷看频次和任意策略间相关性均严格有效，且无需预设最大期数 $T_{\max}$。在零效应强先验下，无门控的 Hedge 与 Thompson Sampling 会系统性追逐噪声：仿真显示，纯随机 $H_0$ 下 300 期标准 Hedge 权重最大漂移的 95 分位数达 15.78 个百分点；必须建立「e-BH 硬门控（未过阈值绝对锁死 0.25 均匀）+ 强先验贝叶斯收缩（$N_0 = 150$ 期）+ 权重硬界 [0.15, 0.40] + 下行 e-过程与 Page-CUSUM 双模熔断回滚」四道防线。反大众拥挤是公平摇奖下唯一能提升单注条件期望奖金的选号维度，但无法在个人尺度实证测量：2026 新规泊松模型测算显示，在福运期（奖池 16–25 亿元、基准销量 3.8 亿元），将组合拥挤度从大众均等（$\kappa=1.0$）降至冷僻组合（$\kappa=0.3\text{–}0.2$），可使一等奖条件期望奖金提升 30%–42%、二等奖暴增 233%–400%，单注税后总回报率由 57.8% 升至 80.1%–94.9%。但由于单注中一/二等奖的中位等待时间高达 81,889 年 / 5,459 年，反拥挤模型只能通过全国历期中奖注数的市场级泊松回归进行样本外验证。2024 合并计税新规产生尖锐的「万元倍投税负悬崖」：四部门 2024 年第 12 号公告明确电脑彩票以「同一人同一期同一游戏全部奖金合并」判定 1 万元免税线，超线即全额按 20% 征税。倍投 51 倍命中四等奖（10,200 元）税后到手 8,160 元，比倍投 50 倍（10,000 元免税）反而少拿 1,840 元；系统应对高倍投触发自动税崖预警。负期望博弈下 Kelly 最优仓位严格为 0%，购彩必须锁定为事前承诺的固定娱乐消费：即便在极端反拥挤假设下出现理论正期望（$\kappa=0.10$，税后 EV = 2.724 元），全凯利比例亦仅 $4.5 \times 10^{-7}$（10 万元本金仅应下注 0.04 元，翻倍周期近 7 万年）。倍投追号无法改变负期望且在无止损有限资金下必然破产，UI 必须依靠期前加密快照、累计净现金流看板与防近失设计阻断认知偏误。2. 基准概率表在独立均匀随机摇奖原假设 $H_0$ 下，双色球从 01–33 中不放回抽取 6 个红球（$\binom{33}{6} = 1,107,568$ 种等可能子集）并独立从 01–16 中抽取 1 个蓝球，总样本空间大小 $|\Omega| = 17,721,088$。依据《中国福利彩票双色球游戏规则》第十四条至第二十九条（2026 年 2 月 1 日第 2026014 期起施行），每注 2 元按销售额的 51% 计提彩票奖金（49% 为当期奖金，2% 为调节基金）、13% 为发行费、36% 为公益金，每注仅兑付所中最高奖级（不能兼中兼得）。2.1 单注红球命中数精确分布表设单注彩票命中红球个数为 $R$，则在 $H_0$ 下 $R \sim \text{Hypergeometric}(N=33, K=6, n=6)$，概率质量函数为 $\mathbb{P}(R=r) = \binom{6}{r}\binom{27}{6-r}/\binom{33}{6}$，精确均值 $\mathbb{E}[R] = \frac{12}{11} \approx 1.090909$，精确方差 $\text{Var}(R) = \frac{729}{968} \approx 0.753099$（标准差 $\sigma_R \approx 0.867813$）。蓝球命中指示变量 $B \sim \text{Bernoulli}(1/16)$，且 $R \perp B$，均值 $\mathbb{E}[B] = 0.0625$，方差 $\text{Var}(B) = 15/256 \approx 0.058594$。红球命中数 r组合计数 (r6​)(6−r27​)精确概率 P(R=r)百分比（%）理论中出间隔（1 / p）累计概率 P(R≤r)配合蓝球未中 (b=0) 对应奖级（常规 / 福运）配合蓝球命中 (b=1) 对应奖级0296,0100.267261242726.7261%3.74 期0.267261未中奖 / 未中奖六等奖（5 元）1484,3800.437336578943.7337%2.29 期0.704598未中奖 / 未中奖六等奖（5 元）2263,2500.237682923323.7683%4.21 期0.942281未中奖 / 未中奖六等奖（5 元）358,5000.05281842745.2818%18.93 期0.995099未中奖 / 福运奖（5 元）五等奖（10 元）45,2650.00475365850.4754%210.36 期0.999853五等奖（10 元）四等奖（200 元）51620.00014626640.0146%6,836.84 期0.999999四等奖（200 元）三等奖（3,000 元）610.00000090290.0001%1,107,568.00 期1.000000二等奖（浮动）一等奖（浮动）2.2 双色球各奖级精确概率与 2026 新规双状态对比表2026 新规采用滞回式「双门槛」状态机：某期开奖计奖后奖池 ≥15 亿元时自动激活「特别规定」（增设福运奖并重配一、二等奖浮动比例）；一旦激活，即便后续奖池回落至 3–15 亿元区间仍持续执行，直至某期计奖后奖池 <3 亿元才暂停（例如 2026 年第 2026075 期开奖后奖池降至 2.83 亿余元，特别规定自第 2026076 期起暂停执行）。奖级互斥中奖条件（最高奖级口径）精确组合数单注理论概率 pj​理论中出几率（1 / pj​）单注奖金规则（2026 新规）常规期单注期望贡献（元）福运期单注期望贡献（元）一等奖6 红 + 1 蓝1$5.6430 \times 10^{-8}$17,721,088.0浮动（奖池 <1 亿单注封顶 500 万；≥1 亿或特别规定期分两部分各封顶 500 万，合计上限 1,000 万），单期总额封顶 1 亿元浮动（依奖池与分奖）浮动（依奖池与分奖）二等奖6 红 + 0 蓝15$8.4645 \times 10^{-7}$1,181,405.9浮动（常规 25% / 特别 80% 浮动奖），单注封顶 500 万，单期总额封顶 7,000 万元浮动（依销量与分奖）浮动（依销量与分奖）三等奖5 红 + 1 蓝162$9.1417 \times 10^{-6}$109,389.4固定 3,000 元（单注免税）0.0274250.027425四等奖5 红 + 0 蓝 或 4 红 + 1 蓝7,6950.00043422842,302.9固定 200 元（单注免税）0.0868460.086846五等奖4 红 + 0 蓝 或 3 红 + 1 蓝137,4750.0077577065128.9固定 10 元（单注免税）0.0775770.077577六等奖0/1/2 红 + 1 蓝1,043,6400.058892546616.98固定 5 元（单注免税）0.2944630.294463福运奖3 红 + 0 蓝（仅特别规定期间）877,5000.049517275720.20固定 5 元（单注免税）不适用（0）0.247586任一奖合计命中上述任意奖级常规 1,188,988 / 福运 2,066,488常规 0.06709453 / 福运 0.11661180常规 14.90 / 福运 8.58固定奖合计占单注 2 元比例：24.32% vs 36.69%固定奖合计 0.486310固定奖合计 0.733897未中奖其余组合常规 16,532,100 / 福运 15,654,600常规 0.93290547 / 福运 0.88338820常规 1.07 / 福运 1.130 元00数据来源：基于 2026 版《中国福利彩票双色球游戏规则》第十七条至第二十九条的精确组合枚举计算。上述精确分布直接决定系统评估引擎的两条底层设计准则：第一，常规期全部中奖事件中六等奖（命中蓝球）占比高达 87.78%（5.889%/6.709%），导致任何未控制蓝球重叠度的「总中奖率」统计量几乎退化为少数蓝球的伯努利试验；第二，红球命中数在 0–3 上具有高信息密度与非退化方差（$\sigma_R = 0.8678$），每一期开奖贡献的统计区分力远高于二元中奖指示变量。3. 核心理论专题详解3.1 基准概率模型与同期组内相关性理论一、独立均匀随机下无法提高单注中奖率的数学证明设 $\Omega = \{(R, B) : R \subset \{1,\dots,33\},\ |R|=6,\ B \in \{1,\dots,16\}\}$ 为双色球样本空间，$|\Omega| = 17,721,088$。设 $\mathcal{F}_{t-1}$ 为截至第 $t-1$ 期开奖结束后的全部可观测历史信息域（包括历期开奖号、销售额、奖池、外部特征等）。在公平独立随机摇奖的原假设 $H_0$ 下，第 $t$ 期开奖结果 $Y_t = (R_t^\star, B_t^\star)$ 满足条件独立与全空间均匀性：$$\mathbb{P}(Y_t = y \mid \mathcal{F}_{t-1}) = \frac{1}{|\Omega|}, \qquad \forall y \in \Omega$$设任意可预测选号策略在开奖前依据 $\mathcal{F}_{t-1}$ 输出单注投注分布 $\pi_t \in \Delta(\Omega)$（确定性选号为单点退化分布 $\delta_{x_t}$），据此选定单注 $X_t \sim \pi_t$。对任意仅依赖于命中个数 $(r, b) = (|R \cap R^\star|, \mathbb{I}(B = B^\star))$ 的事件或收益函数 $g(X_t, Y_t)$（包括命中某奖级、命中红球数、命中蓝球等），由于直积对称群 $S_{33} \times S_{16}$ 在 $\Omega$ 上传递作用且保持 $(r, b)$ 与均匀测度不变，对任意固定注码 $x \in \Omega$，条件期望 $\mathbb{E}[g(x, Y_t) \mid \mathcal{F}_{t-1}] \equiv c_g$ 为与 $x$ 无关的常数。由条件期望迭代律（全期望定理）：$$\mathbb{E}[g(X_t, Y_t) \mid \mathcal{F}_{t-1}] = \sum_{x \in \Omega} \pi_t(x)\,\mathbb{E}[g(x, Y_t) \mid \mathcal{F}_{t-1}] = c_g \sum_{x \in \Omega} \pi_t(x) = c_g$$
该证明对任意复杂度的预测算法（多因子贝叶斯融合、深度学习、宏观结构评分、走势图杀号）均无条件成立。二、数学上真正可优化的五个维度上述定理仅锁定了单注「命中事件」的边际概率，并未锁定以下五个具有严格数学或决策科学优化空间的维度：(1) 彩池分奖机制下的条件期望奖金——双色球一、二等奖按全国中奖注数均分（Parimutuel），回避大众高频拥挤组合可在中奖条件下显著减少平分人数；(2) 多注组合的重叠度与方差管理——当评估或购买多注（$M > 1$）时，去重、分散蓝球与控制红球交集可以改变多注间的相关性，在固定预算下优化「至少中一次奖」的概率与回撤波动；(3) 税负悬崖规避——避开 2024 年四部门公告确立的同人同期同游戏 1 万元合并计税断崖；(4) 规则状态感知——特别规定福运期使固定奖返奖底线由 24.32% 升至 36.69%，并将二等奖分配权重提至当期浮动奖的 80%，显著改变单位支出的期望损益结构；(5) 预算纪律与行为防偏误——通过事前承诺与去偏数据反馈控制娱乐总成本。三、同期 20 注推荐的组内相关与有效样本量坍塌系统每期生成的 20 注推荐（4 流派 × Top-5）均接受同一期开奖结果 $Y_t$ 的检验，且模型往往将概率质量集中在部分高分红蓝球上，造成同期注码之间共享大量号码。若将 $T$ 期共 $20T$ 注当作独立样本代入标准二项或正态方差公式，将严重低估标准误，使真实第一类错误率成倍膨胀。公式同期任意两注红球命中数的精确协方差与相关系数：设第 $t$ 期两注推荐红球集合为 $R_i, R_j$，共有 $|R_i \cap R_j| = k \in \{0,\dots,6\}$ 个相同红球。令 $I_a = \mathbb{I}(a \in R_t^\star)$，则 $\text{Var}(I_a) = \frac{6}{33}\frac{27}{33} = \frac{18}{121}$，异球负协方差 $\text{Cov}(I_a, I_b) = \frac{6}{33}\frac{5}{32} - \left(\frac{6}{33}\right)^2 = -\frac{9}{1936}$。展开 36 对指示变量协方差和 $\text{Cov}(R_{t,i}, R_{t,j}) = k\,\text{Var}(I_a) + (36-k)\,\text{Cov}(I_a, I_b)$，除以 $\text{Var}(R) = \frac{729}{968}$ 得到精确闭合公式：
$$\rho_R(k) = \frac{11k - 12}{54}, \qquad k \in \{0,1,2,3,4,5,6\}$$
具体数值为：$k=0$ 时 -0.2222；$k=1$ 时 -0.0185；$k=2$ 时 +0.1852；$k=3$ 时 +0.3889；$k=4$ 时 +0.5926；$k=5$ 时 +0.7963；$k=6$ 时 +1.0000。同期蓝球命中相关系数：同蓝球 $\rho_B = +1$；异蓝球 $\rho_B = -\frac{1}{15} \approx -0.0667$。同期「任一奖中奖指示」$W_{t,i} \in \{0,1\}$ 的精确成对相关系数：通过精确枚举两注共享红球、各自独有红球与剩余红球的四项超几何分布可得：常规期同蓝球时 $\rho_W \in [+0.9266, +1.0000]$，异蓝球时 $\rho_W \in [-0.0621, +0.0064]$；福运期同蓝球时 $\rho_W \in [+0.4780, +1.0000]$，异蓝球时 $\rho_W \in [-0.0589, +0.4283]$。Kish 设计效应（DEFF）与有效样本量（ESS）：对第 $t$ 期 $M$ 注推荐组合，令成对平均相关系数 $\bar{\rho}_t = \frac{2}{M(M-1)}\sum_{1 \le i < j \le M} \rho_{ij}$，则期均值方差放大倍数与有效独立注数为：
$$\text{DEFF}_t = 1 + (M - 1)\bar{\rho}_t, \qquad n_{\text{eff},t} = \frac{M}{\text{DEFF}_t}$$
由于 $\rho_R(k)$ 是 $k$ 的线性函数，红球命中设计效应由期平均两两红球重叠数 $\bar{k}_t$ 直接精确确定：$\text{DEFF}_{R,t} = 1 + (M-1)\frac{11\bar{k}_t - 12}{54}$。按期聚类稳健标准误（Cluster-Robust SE）：将第 $t$ 期 $M$ 注压缩为期均值 $\bar{Y}_t = \frac{1}{M}\sum_{i=1}^M Y_{t,i}$。在 $H_0$ 下各期开奖独立，$\{\bar{Y}_t\}_{t=1}^T$ 为独立序列，总均值 $\bar{\bar{Y}} = \frac{1}{T}\sum_{t=1}^T \bar{Y}_t$ 的聚类稳健方差估计（自由度为期数 $T-1$）与精确解析原假设标准误分别为：
$$\widehat{\text{Var}}_{\text{CR}}(\bar{\bar{Y}}) = \frac{1}{T(T-1)} \sum_{t=1}^T (\bar{Y}_t - \bar{\bar{Y}})^2, \qquad \text{SE}_{0}(\bar{\bar{Y}}) = \frac{1}{T}\sqrt{\sum_{t=1}^T \frac{\sigma_0^2\,\text{DEFF}_t}{M}}$$推荐方法在所有策略对比、序贯检验与自动调权中，统一采用期级压缩（Draw-Level Aggregation），将每期 20 注（或每流派 5 注）汇总为单个期级观测 $\bar{Y}_t$，从根源消除同期开奖与号码重叠带来的相关性误判。同时，每期快照生成后实时计算精确 $\text{DEFF}_t$ 与 $\text{ESS}_t$，作为组合多样性监控与有效样本量折算依据。参数 / 阈值当 20 注推荐整体红球有效样本量 $\text{ESS}_{R,t} < 2.5$（即 $\text{DEFF}_{R,t} > 8.0$，约对应 $\bar{k}_t > 3.0$）或常规期中奖率 $\text{ESS}_{W,t} < 4.0$ 时，界面提示组合高度集中与方差偏大。基于渐近正态/t 分布近似的聚类稳健标准误仅在 $T \ge 30$ 期后启用；$T < 30$ 期强制使用解析零假设标准误 $\text{SE}_0$ 或精确置换/下注鞅。伪代码Pythondef compute_draw_deff_and_ess(tickets, is_fuyun_mode, exact_rho_w_table):
    """
    tickets: list of (set_of_6_reds, blue_int), length M (e.g., 20 or 5)
    exact_rho_w_table: dict[(k_red, same_blue, is_fuyun)] -> exact pairwise rho_W
    """
    M = len(tickets)
    if M <= 1:
        return {"deff_red": 1.0, "ess_red": float(M), "deff_win": 1.0, "ess_win": float(M)}
    
    n_pairs = M * (M - 1) // 2
    sum_k, sum_rho_r, sum_rho_w = 0.0, 0.0, 0.0
    
    for i in range(M):
        r_i, b_i = tickets[i]
        for j in range(i + 1, M):
            r_j, b_j = tickets[j]
            k = len(r_i & r_j)
            same_b = (b_i == b_j)
            sum_k += k
            sum_rho_r += (11 * k - 12) / 54.0
            sum_rho_w += exact_rho_w_table[(k, same_b, is_fuyun_mode)]
            
    rho_bar_r = sum_rho_r / n_pairs
    rho_bar_w = sum_rho_w / n_pairs
    deff_r = max(1e-6, 1.0 + (M - 1) * rho_bar_r)
    deff_w = max(1e-6, 1.0 + (M - 1) * rho_bar_w)
    
    return {
        "avg_shared_red": sum_k / n_pairs,
        "deff_red": deff_r, "ess_red": M / deff_r,
        "deff_win": deff_w, "ess_win": M / deff_w,
        "null_var_red_mean": (729.0 / 968.0) * deff_r / M
    }

def cluster_robust_se(draw_means):
    """Draw-level cluster-robust SE across T independent draws."""
    T = len(draw_means)
    mean_y = sum(draw_means) / T
    var_between = sum((y - mean_y) ** 2 for y in draw_means) / (T - 1)
    return mean_y, (var_between / T) ** 0.5
文献Kish (1965)；Cameron & Miller (2015)；财政部财综〔2025〕50 号批复与 2026 版《中国福利彩票双色球游戏规则》。3.2 「偏差率」的严谨定义与置信区间方法理论若偏差率未经状态对齐与方差归一化，福运奖启停、单次大奖极值和小样本零中奖都会制造虚假趋势。本系统将偏差率严格拆分为命中偏差、奖级频率偏差、经济回报偏差三类，并按样本独立性边界匹配区间估计方法。对于独立单注二项比例，Brown, Cai & DasGupta (2001) 与 Agresti & Coull (1998) 表明：经典 Wald 区间 $\hat{p} \pm z_{\alpha/2}\sqrt{\hat{p}(1-\hat{p})/n}$ 在 $p$ 靠近 0（双色球各奖级普遍在 0.04%–11.7%）时覆盖率剧烈震荡且严重欠覆盖，零中奖时更退化为 [0, 0] 零宽区间；Clopper-Pearson 精确区间保证真实覆盖率恒 $\ge 1-\alpha$，但在中等概率下略保守；Wilson 得分区间通过反演得分检验将中心向 0.5 轻微收缩，平均覆盖率最贴近名义值且宽度更优；Agresti-Coull（95% 时近似「加 2 成功、加 2 失败」）与 Wilson 中心相同但区间永不窄于 Wilson。然而，上述四种二项区间均以样本独立为前提——对同期 20 注聚类推荐或偏态经济回报率，必须改用整期重抽样聚类自助法（Cluster Bootstrap, BCa）。公式设共追踪 $T$ 期，第 $t$ 期规则状态为 $s_t \in \{0:\text{常规期},\ 1:\text{福运期}\}$，投入注数为 $M_t$。命中偏差率与标准化 $Z$ 偏差：红球相对命中偏差率 $\Delta_R = \frac{\bar{R} - \mu_{R,0}}{\mu_{R,0}}$（$\mu_{R,0} = \frac{12}{11}$），标准化偏差 $Z_R = \frac{\bar{R} - \mu_{R,0}}{\text{SE}_{0}(\bar{R})}$（$\text{SE}_0$ 计入各期 $\text{DEFF}_{R,t}$）；蓝球相对命中偏差率 $\Delta_B = \frac{\hat{p}_B - 1/16}{1/16}$。状态对齐的奖级频率偏差（标准化中奖比 SMR）：记第 $t$ 期奖级 $j$（或任一奖 $W$）的理论概率为 $p_{j,0}(s_t)$，期望中出注数 $E_j = \sum_{t=1}^T M_t\, p_{j,0}(s_t)$，实际中出注数 $O_j = \sum_{t=1}^T \sum_{i=1}^{M_t} \mathbb{I}(\text{注 }i\text{ 中 }j\text{ 奖})$：$$\text{SMR}_j = \frac{O_j}{E_j}, \qquad \Delta_j = \text{SMR}_j - 1 = \frac{O_j - E_j}{E_j}$$3. **分层经济回报偏差**：为避免单次一/二等奖极值彻底淹没统计信号，须区分**固定奖回报率偏差（可检验层）**与**全奖级税后现金回报率（账面记账层，不作调权依据）**。前者仅统计三至六等奖与福运奖派奖 $V_{t,i}^{\text{fix}}$，单注期望固定奖金 $e_{\text{fix}}(s_t) \in \{0.486310,\ 0.733897\}$ 元[cite: 7]：$$\text{ROI}_{\text{fix}} = \frac{\sum_{t,i} V_{t,i}^{\text{fix}}}{\sum_t 2 M_t}, \qquad \Delta_{\text{ROI,fix}} = \frac{\sum_{t,i} V_{t,i}^{\text{fix}} - \sum_t M_t e_{\text{fix}}(s_t)}{\sum_t M_t e_{\text{fix}}(s_t)}$$
后者按 2024 年第 12 号公告合并计税口径核算当期全部税前奖金总和 $V_t^{\text{gross}}$ 对应的税后净奖金 $V_t^{\text{net}} = V_t^{\text{gross}} \cdot \big(1 - 0.20 \cdot \mathbb{I}(V_t^{\text{gross}} > 10000)\big)$，全周期税后返奖率 $\text{RR}_{\text{net}} = \frac{\sum_t V_t^{\text{net}}}{\sum_t 2 M_t}$，净回报率 $\text{ROI}_{\text{net}} = \text{RR}_{\text{net}} - 1$，对比税前规则提取上限 51%（计入头二奖 20% 偶然所得税后，在 3.8 亿元销量与均等拥挤下的常规期税后基准约 40.5%–44.4%、福运期基准约 57.8%）。四类置信区间公式：设独立二项试验 $n$ 次中成功 $x$ 次，$\hat{p}=x/n$，$z = \Phi^{-1}(1-\alpha/2)$：Wilson 区间：$\text{CI}_{\text{Wilson}} = \frac{\hat{p} + \frac{z^2}{2n} \pm z\sqrt{\frac{\hat{p}(1-\hat{p})}{n} + \frac{z^2}{4n^2}}}{1 + \frac{z^2}{n}}$。Agresti-Coull 区间：令 $\tilde{n} = n + z^2$，$\tilde{p} = (x + z^2/2)/\tilde{n}$，$\text{CI}_{\text{AC}} = \tilde{p} \pm z\sqrt{\tilde{p}(1-\tilde{p})/\tilde{n}}$。Clopper-Pearson 精确区间：$L = B^{-1}(\alpha/2;\, x,\, n-x+1)$（$x=0$ 时为 0），$U = B^{-1}(1-\alpha/2;\, x+1,\, n-x)$（$x=n$ 时为 1）。整期聚类自助法（BCa）：有放回抽取 $T$ 个完整期次索引重复 $B = 2,000$ 次计算 $\hat{\theta}^{(b)}$，利用中位数偏倚 $z_0 = \Phi^{-1}(\frac{1}{B}\sum_b \mathbb{I}(\hat{\theta}^{(b)} < \hat{\theta}))$ 与留一期刀切（Jackknife）加速度 $\hat{a} = \frac{\sum_{t=1}^T (\bar{\theta}_{(\cdot)} - \hat{\theta}_{(-t)})^3}{6[\sum_{t=1}^T (\bar{\theta}_{(\cdot)} - \hat{\theta}_{(-t)})^2]^{3/2}}$，取修正分位点 $\alpha_1, \alpha_2 = \Phi\!\left(z_0 + \frac{z_0 + z_{\text{lo/hi}}}{1 - \hat{a}(z_0 + z_{\text{lo/hi}})}\right)$。方法核心假设与特性1 年单注常规任一奖 (n=150,x=10) 95% CI1 年单注四等奖 (n=150,x=0) 95% CI本系统推荐适用场景Wald 区间大样本正态近似，边界严重欠覆盖[0.0268, 0.1066][0.0000, 0.0000]（失效）全面禁用Wilson 得分区间反演得分检验，覆盖率稳健、不对称合理[0.0366, 0.1184][0.0000, 0.0250]默认首选：单注实买流的任一奖、六等奖、福运奖、蓝球命中率Agresti-Coull简化的中心偏移 Wald，略宽于 Wilson[0.0352, 0.1197][0.0000, 0.0300]备选快速估算（不优于 Wilson）Clopper-Pearson精确反转二项尾概率，保证覆盖率 $\ge 1-\alpha$[0.0324, 0.1192][0.0000, 0.0243]稀有奖级首选：单注三/四/五等奖等低频事件（$x \le 5$）整期聚类自助法 (BCa)无需独立同分布假设，精确保留同开奖相关性适用任意聚类指标$x=0$ 时退化，需配合精确界多注必选：20 注推荐整体、各流派 Top-5、固定奖 ROI 偏差数据来源：基于双色球理论概率与标准二项区间公式的精确数值对比。推荐方法单注独立流（用户实买 1 注）常见比例用 Wilson，极低频奖级（$x \le 5$）用 Clopper-Pearson；多注聚类流（20 注推荐 / 流派 Top-5 / 固定奖 ROI）统一使用整期聚类自助法（Cluster Bootstrap BCa, $B=2,000$），并在 $O_j = 0$ 时回退至有效样本量调整的 Clopper-Pearson 上界（$n_{\text{eff}} = \sum_t M_t / \text{DEFF}_t$）。以上固定样本区间仅用于周期性静态复盘报告，严禁作为每期偷看时的显著性决策依据（序贯监控须采用 3.6 节置信序列）。参数 / 阈值静态报告区间置信水平统一设为 95%，自助法重抽样次数 $B = 2,000$（iOS 本地毫秒级完成）。固定奖 ROI 异常复盘标记仅在 $T \ge 100$ 期且 95% 聚类自助区间完全不含理论基线时触发，并要求二次核查序贯 e-值。伪代码Pythonimport math, random

def wilson_ci(x, n, z=1.959963984540054):
    if n == 0: return (0.0, 1.0)
    p = x / n
    denom = 1.0 + z * z / n
    center = (p + z * z / (2.0 * n)) / denom
    half = (z / denom) * math.sqrt(p * (1.0 - p) / n + z * z / (4.0 * n * n))
    return (max(0.0, center - half), min(1.0, center + half))

def clopper_pearson_ci(x, n, alpha=0.05, beta_ppf=None):
    lo = 0.0 if x == 0 else beta_ppf(alpha / 2.0, x, n - x + 1)
    hi = 1.0 if x == n else beta_ppf(1.0 - alpha / 2.0, x + 1, n - x)
    return (lo, hi)

def cluster_bootstrap_bca_ci(draw_records, stat_fn, norm_cdf, norm_ppf,
                             B=2000, alpha=0.05, seed=2026):
    """Draw-level cluster bootstrap with BCa bias-correction and jackknife acceleration."""
    rng = random.Random(seed)
    T = len(draw_records)
    theta_hat = stat_fn(draw_records)
    boot_vals = sorted(stat_fn([draw_records[rng.randrange(T)] for _ in range(T)]) for _ in range(B))
    if T < 20 or boot_vals[0] == boot_vals[-1]:
        return theta_hat, (boot_vals[int((alpha / 2.0) * B)], boot_vals[min(B - 1, int((1 - alpha / 2.0) * B))])

    # Bias-correction z0
    prop_less = sum(1 for v in boot_vals if v < theta_hat) / B
    prop_less = min(1.0 - 1.0 / (2 * B), max(1.0 / (2 * B), prop_less))
    z0 = norm_ppf(prop_less)

    # Acceleration a via leave-one-draw-out jackknife
    jack = [stat_fn(draw_records[:i] + draw_records[i + 1:]) for i in range(T)]
    j_mean = sum(jack) / T
    diffs = [j_mean - jv for jv in jack]
    denom = 6.0 * (sum(d * d for d in diffs) ** 1.5)
    a = (sum(d ** 3 for d in diffs) / denom) if denom > 1e-12 else 0.0

    def adj_q(z_alpha):
        p = norm_cdf(z0 + (z0 + z_alpha) / max(1e-6, 1.0 - a * (z0 + z_alpha)))
        return boot_vals[min(B - 1, max(0, int(round(p * (B - 1)))))]

    return theta_hat, (adj_q(norm_ppf(alpha / 2.0)), adj_q(norm_ppf(1.0 - alpha / 2.0)))
文献Wilson (1927)；Agresti & Coull (1998)；Brown, Cai & DasGupta (2001)；Field & Welsh (2007)；四部门 2024 年第 12 号公告。3.3 概率校准评估（含不放回 6/33 的 PIT 构造）理论现有系统每期输出 33 维红球概率与 16 维蓝球概率。按照 Gneiting, Balabdaoui & Raftery (2007) 的概率预测理论，优质概率预测应当「在校准（Calibration）的前提下最大化锐度（Sharpness）」。在纯随机彩票数据上，真实条件分布恒为均匀分布，任何人为制造「锐度」的过拟合都会破坏校准，并受到严格适当评分规则（Strictly Proper Scoring Rules）的必然惩罚。以 Brier Score 为例，在红球真实概率恒为 $q_0 = 6/33$ 时，若噪声模型向每颗红球叠加标准差 0.03 的零均值估计噪声 $\varepsilon_i$，由 Murphy (1973) 分解可得其期望 Brier 得分严格恶化 $+0.0297$，Brier 技巧得分 $\text{BSS} = -0.605\%$（严格为负）。双色球场景下常规校准诊断存在两大陷阱：第一，等宽分箱 ECE 失明——Guo et al. (2017) 的标准 ECE 将 [0, 1] 等宽切分，但双色球模型预测概率密集分布在 0.1818（红）与 0.0625（蓝）窄带内，等宽分箱会使绝大部分样本落入单一桶，必须改用等频分位数分箱（Adaptive ECE）并叠加 Bröcker & Smith (2007) 的一致性重抽样误差带（Consistency Bars）来区分真实失校准与有限样本计数噪声。第二，「不放回抽 6 个红球」的 PIT 构造难题——经典概率积分变换（PIT）要求连续单变量分布 $F_t$ 使得 $U_t = F_t(Y_t) \sim \text{Uniform}(0,1)$，而双色球红球是 6 元无序离散子集，33 颗球受总和恒为 6 的硬约束（负相关），不能视作 33 个独立伯努利变量。综合 Rosenblatt (1952) 条件链式分解、Diebold, Hahn & Tay (1999) 多变量 PIT 与 Czado, Gneiting & Held (2009) 离散非随机化 PIT，本系统提供三种严格成立的构造方法：条件伯努利动态规划链式 PIT（Conditional Bernoulli DP-PIT，核心推荐）：将模型输出的 33 维红球边际概率 $p_1,\dots,p_{33}$（$\sum p_i = 6$）映射为最大熵不放回子集分布 $P(Y) \propto \prod_{i \in Y} a_i$（其中正权重 $a_i$ 可经迭代比例拟合精确匹配边际 $p_i$，或采用一阶赔率近似 $a_i = p_i/(1-p_i)$）。借助 $O(NK)$ 动态规划计算初等对称多项式，即可得到任意球序下第 $k$ 颗球被抽中的精确条件概率 $q_k = \mathbb{P}(I_{\pi(k)}=1 \mid I_{\pi(1)},\dots,I_{\pi(k-1)}, \sum I = 6)$ 以及精确无放回子集对数损失；为消除顺序依赖（Dovern / Diebold et al. 1999 指出的排序敏感性），每期独立随机置乱检验序 $\pi$，再对每步条件伯努利施加连续化随机 PIT，完美校准下严格服从 i.i.d. $\text{Uniform}(0,1)$。序列无放回排序随机化 PIT（Plackett-Luce SCR-PIT）：当模型对应序列不放回抽样时，第 $j=1,\dots,6$ 步在剩余球集 $S_j$ 中按模型概率升序排布构造离散 CDF，对实际抽中球施加 $U_{t,j} = F_j(y_j^-) + V_{t,j}p_j(y_j)$（$V_{t,j}\sim U(0,1)$），同样严格服从 i.i.d. $U(0,1)$。标量计数统计量的非随机化离散 PIT（Czado-Gneiting-Held PIT）与秩直方图：针对单注红球命中数 $R_t \in \{0,\dots,6\}$ 等离散计数目标，直接使用分段线性确定性 PIT 累计分布绘制直方图（或配合 Hamill 2001 秩直方图），彻底避免辅助随机数噪声。公式严格适当评分规则与精确均匀基线（精确数值校核见）：蓝球多分类对数损失与 Brier 得分（开奖蓝球 $b_t^\star \in \{1,\dots,16\}$）：$$\text{LL}_{B,t} = -\ln p_{t,b_t^\star},\quad \text{LL}_{B,\text{unif}} = \ln 16 \approx 2.772589\text{ nats}\ (4.0000\text{ bits})$$$$\text{BS}_{B,t} = \sum_{j=1}^{16}\left(p_{t,j} - \mathbb{I}(j=b_t^\star)\right)^2,\quad \text{BS}_{B,\text{unif}} = \frac{15}{16} = 0.9375$$红球精确子集对数损失（条件伯努利最大熵模型）：记初等对称多项式 $Z(a) = e_6(a_1,\dots,a_{33}) = \sum_{|Y|=6}\prod_{i\in Y} a_i$：$$\text{SLL}_{R,t} = \ln Z(a_t) - \sum_{i\in R_t^\star}\ln a_{t,i},\quad \text{SLL}_{R,\text{unif}} = \ln\binom{33}{6} \approx 13.917677\text{ nats}\ (20.078964\text{ bits})$$红球 33 维边际二元对数损失与 Brier 得分（$y_{t,i} = \mathbb{I}(i \in R_t^\star)$，$q_0 = 6/33$）：$$\text{BLL}_{R,t} = -\sum_{i=1}^{33}\big[y_{t,i}\ln p_{t,i} + (1-y_{t,i})\ln(1-p_{t,i})\big],\quad \text{BLL}_{R,\text{unif}} = 15.646597\text{ nats}$$$$\text{BS}_{R,t} = \sum_{i=1}^{33}(p_{t,i} - y_{t,i})^2,\quad \text{BS}_{R,\text{unif}} = \frac{54}{11} \approx 4.909091\quad (\text{单球均值 }\frac{18}{121}\approx 0.148760)$$相对均匀基线技巧得分（Skill Scores）：$$\text{BSS} = 1 - \frac{\overline{\text{BS}}}{\text{BS}_{\text{unif}}},\qquad \text{LLSS} = 1 - \frac{\overline{\text{LL}}}{\text{LL}_{\text{unif}}},\qquad \text{IG}_{\text{bits}} = \frac{\text{LL}_{\text{unif}} - \overline{\text{LL}}}{\ln 2}$$
技巧得分大于 0 表示优于均匀随机，小于 0 表示劣于均匀随机（存在过拟合或误校准）。等频分箱预期校准误差（Adaptive ECE）：将全部预测概率-观测对 $(p_n, y_n)$ 按预测概率升序等样本量划分为 $M$ 桶 $B_1,\dots,B_M$：
$$\text{ECE}_{\text{adapt}} = \sum_{m=1}^{M} \frac{|B_m|}{N}\left|\bar{y}(B_m) - \bar{p}(B_m)\right|$$条件伯努利动态规划递推（$O(NK)$）：对经均值归一化防溢出的正权重向量 $a_1,\dots,a_{33}$，令 $E[k][m] = e_m(a_{k+1},\dots,a_{33})$，边界 $E[33][0]=1$，逆向递推：$$E[k][m] = E[k+1][m] + a_{k+1},E[k+1][m-1]$$考察第 $k$ 颗球且剩余待中球数为 $r_{\text{rem}}$ 时，精确条件概率与随机化 PIT 为：$$q_k = \frac{a_k\, E[k][r_{\text{rem}}-1]}{E[k-1][r_{\text{rem}}]}, \qquad U_k = (1 - y_k)\,V_k\,(1 - q_k) + y_k\,\big((1 - q_k) + V_k\,q_k\big)$$Czado-Gneiting-Held 非随机化离散 PIT：对离散计数观测 $s_t$ 及预测 CDF $P_{t,k}$（$P_{t,-1}=0$），定义分段累计函数与平均 PIT：
$$F^{(t)}(u) = \begin{cases} 0, & u \le P_{t, s_t - 1} \\ \dfrac{u - P_{t, s_t - 1}}{P_{t, s_t} - P_{t, s_t - 1}}, & P_{t, s_t - 1} < u < P_{t, s_t} \\ 1, & u \ge P_{t, s_t} \end{cases}, \qquad \bar{F}(u) = \frac{1}{T}\sum_{t=1}^{T} F^{(t)}(u)$$
将 [0, 1] 等分为 $J$ 桶，第 $j$ 桶高度 $h_j = \bar{F}(j/J) - \bar{F}((j-1)/J)$；平坦均匀表示校准良好，U 型表示过度自信（欠分散），倒 U 型表示过度保守（过分散），单侧倾斜表示系统性偏移。推荐方法红球以「精确子集对数损失 $\text{SLL}_R$ + 33 维 Brier 得分 $\text{BS}_R$」为主评分，蓝球以「多分类对数损失 $\text{LL}_B$ + 16 维 Brier 得分 $\text{BS}_B$」为主评分，均转为 Skill Score 并接入 3.6 节序贯检验；校准诊断层并行运行「随机序条件伯努利 DP-PIT」「Czado 单注命中非随机化 PIT」与「等频 10 桶可靠性图 + Bröcker-Smith 90% 一致性误差带」。若检测到持续过自信（$\text{BS} > \text{BS}_{\text{unif}}$），启用单一参数温度缩放（Temperature Scaling）$p_i(\tau) \propto \exp(z_i/\tau)$，随 $\tau$ 增大自动向均匀分布平滑收缩。参数 / 阈值等频 ECE 分箱数 $M = 10$（单桶样本量 ≥150 个球次预测，约 $T \ge 45$ 期启用红球可靠性图、$T \ge 95$ 期启用蓝球可靠性图）；PIT 直方图桶数 $J = 10$，KS 或 $\chi^2$ 均匀性诊断告警阈值 $p < 0.01$（仅提示不调权）；滚动 60 期 $\text{BSS} < -2\%$ 或 $\text{LLSS} < -2\%$ 且下行 e-值 $\ge 10$ 时，触发温度缩放收缩熔断。伪代码Pythonimport math, random

def conditional_bernoulli_dp_sll_and_pit(weights_33, drawn_set, rng):
    """
    weights_33: length-33 positive odds weights a_i (e.g., p_i / (1 - p_i) or IPF-matched)
    drawn_set: set of 6 drawn ball indices in 0..32
    Returns: exact Subset Log-Loss (nats), list of 33 conditional randomized PITs
    """
    N, K = 33, 6
    # Normalize weights by geometric mean to prevent floating-point overflow/underflow
    log_gm = sum(math.log(max(w, 1e-12)) for w in weights_33) / N
    norm_w = [max(w, 1e-12) * math.exp(-log_gm) for w in weights_33]

    perm = list(range(N))
    rng.shuffle(perm)
    a = [norm_w[idx] for idx in perm]
    y = [1 if idx in drawn_set else 0 for idx in perm]
    
    # DP table E[k][m] = e_m(a[k:N])
    E = [[0.0] * (K + 1) for _ in range(N + 1)]
    E[N][0] = 1.0
    for k in range(N - 1, -1, -1):
        E[k][0] = 1.0
        for m in range(1, min(K, N - k) + 1):
            E[k][m] = E[k + 1][m] + a[k] * E[k + 1][m - 1]
            
    sll = math.log(E[0][K]) - sum(math.log(a[k]) for k in range(N) if y[k] == 1)
    
    rem = K
    pits = []
    for k in range(N):
        if rem == 0: q_k = 0.0
        elif rem == N - k: q_k = 1.0
        else: q_k = (a[k] * E[k + 1][rem - 1]) / E[k][rem]
        v = rng.random()
        pits.append((1.0 - q_k) * v if y[k] == 0 else (1.0 - q_k) + q_k * v)
        if y[k] == 1: rem -= 1
    return sll, pits

def czado_nonrandomized_pit_hist(obs_counts, pred_cdfs, J=10):
    T = len(obs_counts)
    def avg_F(u):
        total = 0.0
        for s, cdf in zip(obs_counts, pred_cdfs):
            p_prev = 0.0 if s == 0 else cdf[s - 1]
            p_curr = cdf[s]
            if u <= p_prev: val = 0.0
            elif u >= p_curr: val = 1.0
            else: val = (u - p_prev) / max(1e-12, p_curr - p_prev)
            total += val
        return total / T
    return [avg_F((j + 1) / J) - avg_F(j / J) for j in range(J)]

def adaptive_ece(probs, outcomes, M=10):
    pairs = sorted(zip(probs, outcomes), key=lambda x: x[0])
    N = len(pairs)
    ece = 0.0
    for m in range(M):
        bucket = pairs[(m * N) // M : ((m + 1) * N) // M]
        if not bucket: continue
        conf = sum(p for p, _ in bucket) / len(bucket)
        acc = sum(y for _, y in bucket) / len(bucket)
        ece += (len(bucket) / N) * abs(acc - conf)
    return ece
文献Dawid (1984)；Murphy (1973)；Diebold, Gunther & Tay (1998)；Rosenblatt (1952) 与 Diebold, Hahn & Tay (1999)；Hamill (2001)；Gneiting & Raftery (2007)；Gneiting, Balabdaoui & Raftery (2007)；Bröcker & Smith (2007)；Czado, Gneiting & Held (2009)；Guo, Pleiss, Sun & Weinberger (2017)。3.4 结构偏差分析与民间选号方法证伪理论在统计学上，宏观结构指标（和值、跨度、奇偶、大小、三区、AC 值、连号、同尾、重号、质合）的偏差分析必须明确拆解为两个互补命题：其一是形态压缩检验——若宏观结构评分过度筛除尾端组合（如强制限定和值 ∈ [75, 130]、AC ≥ 7），推荐组合的经验分布 $F_{\text{Rec}}$ 相对全组合均匀宇宙 $F_0$ 会产生严重的方差压缩（Over-Centering）。记单期推荐与开奖结构差值 $D_t = S(\text{Rec}_t) - S(\text{Draw}_t)$，在原假设 $H_0$（开奖独立均匀且推荐仅基于历史信息）下：$$\mathbb{E}_{H_0}[D_t] = \mu_{\text{Rec}} - \mu_0, \qquad \text{Var}_{H_0}(D_t) = \sigma_{\text{Rec}}^2 + \sigma_0^2$$即便 $\mu_{\text{Rec}} = \mu_0$（差值均值恰好为 0），只要 $\sigma_{\text{Rec}}^2 < \sigma_0^2$，$D_t$ 的方差也会显著低于「两注随机组合之差」的基准方差 $2\sigma_0^2$。因此，必须同步监测分布形态一致性（$F_{\text{Rec}}$ vs $F_0$）与动态协方差追踪能力（$\text{Cov}(S(\text{Rec}_t), S(\text{Draw}_t)) > 0$）。其二是对民间选号方法的统计学证伪（硬性结论）。首先，针对「走势图、冷热号回补、遗漏值必出」：独立物理摇奖机不存在机械记忆，单颗红球遗漏期数严格服从几何分布 $\text{Geom}(p=6/33)$，其无记忆性保证 $\mathbb{P}(L > k + m \mid L > k) = \mathbb{P}(L > m)$——遗漏 30 期与刚开出 0 期的球在下期开出的概率完全相等。所谓「冷号必补」是典型的赌徒谬误与小数定律错觉。2004–2005 年意大利乐透威尼斯轮的「53 号狂热」是教科书级反面实证：53 号连续 182 期（近 21 个月）未出，引发全国彩民追捧，据媒体估算累计押注约 40 亿欧元，导致大量参与者深陷债务。多国乐透随机性文献对历史开奖执行卡方均匀性、游程与冷热号检验，均未发现可供利用的预测规律。其次，针对「杀号与和值/AC 值缩水过滤」：民间宣称「杀掉 AC < 6 或极端和值，条件准确率高达 90%–95%」，实为基率错觉（Base-Rate Illusion）——全组合精确枚举表明（见下表），任意机选一注本就有 89.64% 的概率满足 AC ≥ 6、95% 的概率落入和值 60–144、65.98% 的概率含连号、76.26% 的概率含同尾号、73.27% 的概率含上期重号。剔除 10% 的尾端组合同时就等比例放弃了 10% 的中奖空间，剩余单注中奖概率毫无变化，反而将投注集中至大众审美的「伪随机中心区」，加重头二奖分奖拥挤。公式以下 10 项双色球红球结构指标的原假设精确分布参数，均由全部 C(33, 6) = 1,107,568 组红球组合完整枚举求得（3 奇 3 偶概率 $\binom{17}{3}\binom{16}{3}/\binom{33}{6} = 34.38\%$、三区均分 2:2:2 概率 $\binom{11}{2}^3/\binom{33}{6} = 15.02\%$ 及超几何重号精确偏度 0.4967 经组合恒等式直接解析核算）：结构指标精确数学定义取值范围原假设均值 μ0​原假设标准差 σ0​原假设方差 σ02​偏度95% 理论分位区间 [P2.5, P97.5]关键特征概率和值 (Sum)$\sum_{i=1}^6 x_i$[21, 183]102.000021.4243459.00000.0000[60, 144]精确对称；$\mu_0 = 6 \times 17 = 102$跨度 (Span)$x_{(6)} - x_{(1)}$[5, 32]24.28574.839323.4184-0.6003[14, 32]理论均值 170/7 ≈ 24.2857奇数个数 (Odd)$\vert{}\{x_i : x_i \bmod 2 = 1\}\vert{}$[0, 6]3.09091.12451.2645-0.0183[1, 5]超几何(33,17,6)，3 奇 3 偶概率 34.38%大数个数 (Big)$\vert{}\{x_i : x_i \ge 17\}\vert{}$[0, 6]3.09091.12451.2645-0.0183[1, 5]01–16 小(16个), 17–33 大(17个)，与奇数同分布三区分布与离散度$z_1(01\text{–}11), z_2(12\text{–}22), z_3(23\text{–}33)$；$D_z=\sum(z_j-2)^2$单区 [0, 6]；$D_z$ [0, 24]单区 2.0000；$D_z$ 3.3750单区 1.0607；$D_z$ 3.1193单区 1.1250；$D_z$ 9.7303单区 0.2129；$D_z$ 1.6420单区 [0, 4]；$D_z$ [0, 14]多元超几何(11,11,11;6)；2:2:2 概率 15.02%AC 值$\vert{}\{x_j-x_i:j>i\}\vert{}-5$[0, 10]7.39301.52552.3271-0.4937[4, 10]众数 AC=8 (30.66%)；$P(\text{AC}\ge 6)=89.64\%$连号对数$\sum_{i=1}^5 \mathbb{I}(x_{(i+1)}-x_{(i)}=1)$[0, 5]0.90910.80670.65080.5852[0, 3]$P(\ge 1\text{ 组连号}) = 65.98\%$（0 连占 34.02%）同尾冗余度$6 - \vert{}\{x_i \bmod 10\}\vert{}$[0, 4]1.03940.74750.55870.2706[0, 2]$P(\text{含同尾号}) = 76.26\%$（6 尾全异仅 23.74%）重号个数$\vert{}R_t \cap R_{t-1}\vert{}$[0, 6]1.09090.86780.75310.4967[0, 3]精确 $\text{Hypergeometric}(33,6,6)$；$P(\ge 1\text{重号}) = 73.27\%$质数个数数学质数(11个) / 彩票惯例含1(12个)[0, 6]2.0000 / 2.18181.0607 / 1.08241.1250 / 1.17150.2129 / 0.1707[0, 4] / [0, 4]编码时须显式配置 include_one_as_prime系统性结构偏差三联检验公式如下：第一，均值偏移 $t$ 检验 $t_{\text{loc}} = \frac{\bar{D}}{\hat{\sigma}_D/\sqrt{T}}$；第二，推荐方差压缩比 $F_{\text{comp}} = \frac{\widehat{\text{Var}}(S_{\text{Rec}})}{\sigma_0^2}$ 与 Joe (1993) / Stern & Cover (1989) 无放回校正卡方均匀性检验（不放回抽样使各球频次负相关，必须乘以校正因子 $\frac{N-1}{N-K} = \frac{32}{27} \approx 1.1852$）：
$$Q_{\text{Joe}} = \frac{32}{27}\sum_{i=1}^{33}\frac{\left(O_i - \frac{6T}{33}\right)^2}{\frac{6T}{33}} \xrightarrow{d} \chi^2_{32}$$第三，动态追踪置换检验——计算 $r_{\text{track}} = \text{Corr}(\bar{S}_{\text{Rec},t}, S_{\text{Draw},t})$，将开奖时间序列置乱 $B = 2,000$ 次获得精确单侧置换 $p$ 值，检验策略是否真的预测到当期结构波动而非静态压中。推荐方法对 10 项结构指标建立「二维结构诊断卡」：横轴监控推荐分布相对全组合宇宙 $F_0$ 的方差压缩比（防止宏观结构评分将号码过度挤向大众拥挤中心），纵轴监控推荐与开奖的动态追踪相关性，并在 10 项同时检验时施加 BH-FDR（$q=0.10$）多重校正。参数 / 阈值若任一指标推荐方差低于理论方差的 50%（$F_{\text{comp}} < 0.5$）且其动态追踪相关性不显著（校正后 $p > 0.10$），告警「宏观结构评分过度居中，可能增大头二奖拥挤度」。单球均匀性自检采用 $Q_{\text{Joe}} > \chi^2_{32, 0.99} = 53.49$ 作为显著偏离阈值。伪代码PythonMATH_PRIMES = {2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31}

def extract_structure_features(reds_sorted, prev_draw_reds=None, include_one_prime=False):
    s_sum = sum(reds_sorted)
    span = reds_sorted[5] - reds_sorted[0]
    odd = sum(1 for x in reds_sorted if x % 2 == 1)
    big = sum(1 for x in reds_sorted if x >= 17)
    z1 = sum(1 for x in reds_sorted if x <= 11)
    z2 = sum(1 for x in reds_sorted if 12 <= x <= 22)
    z3 = 6 - z1 - z2
    z_disp = (z1 - 2)**2 + (z2 - 2)**2 + (z3 - 2)**2
    diffs = {reds_sorted[j] - reds_sorted[i] for i in range(6) for j in range(i + 1, 6)}
    ac = len(diffs) - 5
    consec_pairs = sum(1 for i in range(5) if reds_sorted[i+1] - reds_sorted[i] == 1)
    same_tail_excess = 6 - len({x % 10 for x in reds_sorted})
    primes = (MATH_PRIMES | {1}) if include_one_prime else MATH_PRIMES
    prime_cnt = sum(1 for x in reds_sorted if x in primes)
    repeat_cnt = len(set(reds_sorted) & set(prev_draw_reds)) if prev_draw_reds else None
    return {
        "sum": s_sum, "span": span, "odd": odd, "big": big, "z_disp": z_disp,
        "ac": ac, "consec_pairs": consec_pairs, "same_tail_excess": same_tail_excess,
        "prime": prime_cnt, "repeat": repeat_cnt
    }

def joe_without_replacement_chi2(ball_counts_33, T_draws):
    expected = 6.0 * T_draws / 33.0
    pearson = sum((c - expected) ** 2 / expected for c in ball_counts_33)
    return (32.0 / 27.0) * pearson  # Compare against chi2(df=32)
文献Joe (1993)；Stern & Cover (1989)；Boland & Pawitan (1999)；Tversky & Kahneman (1971)；全组合精确分布枚举计算。3.5 策略对照与多重比较理论每期快照形成四大天然对照臂：4 个选号流派（每流派 Top-5，共 20 注）、确定性种子机选对照组（20 注）、用户实买 1 注以及其余 19 注未选中推荐。机选对照须采用密码学确定性种子（如 `SHA-256(期号 || 本地固定盐)`），与推荐池和实买注在停售前（20:00 前）一次性写入不可篡改日志并计算哈希存证，杜绝事后挑种子与记忆篡改。核心对比在统计上分为三层：第一，按期配对差值——各流派 vs 机选对照（$d_{t,k} = \bar{Y}_{t,k} - \bar{Y}_{t,\text{ctrl}}$）与用户挑选 vs 未选中 19 注（$d_{t,\text{pick}} = Y_{t,\text{bought}} - \frac{1}{19}\sum_{i \neq \text{bought}} Y_{t,i}$），直接以独立开奖期为分析单元，彻底隔离同期共因噪声；第二，混合效应分层模型（LMM, Bates et al. 2015）——在单注粒度同时评估策略固定效应与期次随机截距 $Y_{t,k,i} = \mu_0 + \beta_k + u_t + \varepsilon_{t,k,i}$（$u_t \sim \mathcal{N}(0, \sigma_u^2)$），鉴于同期同蓝/共享红球带来非等协方差结构，固定效应显著性应配合聚类稳健标准误或期内置换检验复核；第三，序列预测损失对比——将现有系统的固定样本 Diebold-Mariano (1995) 检验在在线监控场景中升级为 Choe & Ramdas (2024) 任意时刻有效序列预测比较框架，对有界适当评分差 $d_t = L(p_t, y_t) - L(q_t, y_t)$ 构造下注鞅。多重比较校正的选择取决于依赖结构与是否持续偷看。Holm 逐步下降法（Holm 1979）在任意相关性下强控制族错误率（FWER $\le \alpha$），功效严格优于经典 Bonferroni，适合静态复盘下的 4 流派核心比较。Benjamini-Hochberg（BH-FDR, 1995）在独立或正回归依赖（PRDS）下控制错误发现率，适合 10 项结构偏差等探索性诊断（若存在负相关，须加 BY 调和修正）。而 e-BH 过程（Wang & Ramdas 2022, JRSS-B）直接作用于 e-值或任意停止时刻的 e-过程，在任意相关性结构与任意数据驱动停止规则下均严格保证 $\text{FDR} \le \alpha$，是本系统自动闭环调权门控的理想多重比较引擎。公式期内配对符号翻转置换检验（Stratified Sign-Flip Permutation）：给定 $T$ 期配对差值 $\{d_t\}_{t=1}^T$ 与观测均值 $T_{\text{obs}} = \bar{d}$，每次置换独立抽取 Rademacher 符号 $s_t^{(b)} \in \{-1, +1\}$ 计算 $T^{(b)} = \frac{1}{T}\sum_{t=1}^T s_t^{(b)} d_t$。依据 Phipson & Smyth (2010)，精确置换 $p$ 值必须加一平滑以避免非法零值：
$$p_{\text{perm}} = \frac{1 + \sum_{b=1}^{B} \mathbb{I}\!\left(T^{(b)} \ge T_{\text{obs}}\right)}{B + 1}\quad (\text{单侧}); \qquad p_{\text{perm,2s}} = \frac{1 + \sum_{b=1}^{B} \mathbb{I}\!\left(|T^{(b)}| \ge |T_{\text{obs}}|\right)}{B + 1}\quad (\text{双侧})$$Holm 校正：将 $K$ 个 $p$ 值升序排列 $p_{(1)} \le \dots \le p_{(K)}$，依次检验 $p_{(k)} \le \frac{\alpha}{K - k + 1}$，遇到首个不满足处即停止。e-BH 过程（Wang & Ramdas 2022, Eq. 1）：将 $K$ 个有效 e-值降序排列 $e_{[1]} \ge e_{[2]} \ge \dots \ge e_{[K]}$，拒绝前 $k_e^\star$ 个最大 e-值对应的原假设：
$$k_e^\star = \max\left\{k \in \{1,\dots,K\} : \frac{k\,e_{[k]}}{K} \ge \frac{1}{\alpha}\right\} = \max\left\{k : e_{[k]} \ge \frac{K}{k\alpha}\right\}$$当 $K=4, \alpha=0.05$ 时，降序门槛为 [80, 40, 26.67, 20]。Vovk-Wang 任意依赖全局 e-值合并：在不含常数偏置项 $\lambda$ 时，对任意依赖的 $K$ 个 e-值唯一可容许的对称线性合并函数为算术平均 $E_{\text{global},t} = \frac{1}{K}\sum_{k=1}^{K} E_{k,t}$，当 $E_{\text{global},t} \ge 1/\alpha = 20$ 时拒绝全局原假设。推荐方法应用场景假设族规模 KKK推荐检验与多重校正理由自动闭环调权门控（每期更新）4 流派 vs 对照下注鞅 e-过程 + e-BH（$\alpha=0.05$）同步解决任意相关性 + 持续偷看问题全局推荐池 vs 机选对照（每期更新）1（聚合）或 4 合并整期配对下注鞅 或 Vovk-Wang 平均 e-值先判整体是否优于随机，避免单流派过稀疏静态季度复盘：流派两两/对照比较4–6期内配对置换检验 + Holm强控制 FWER，非参数无分布假设静态季度复盘：10 项结构偏差筛查10精确分布/追踪置换检验 + BH-FDR（$q=0.10$）探索性诊断，平衡漏报与误报用户挑选 vs 未选中 19 注1配对下注鞅 + 双侧 PrPl-EB 置信序列持续监控人工二次挑号是否引入负收益偏误参数 / 阈值自动调权 e-BH 水平固定为 $\alpha = 0.05$（4 流派首档门槛 $e_{[1]} \ge 80$，双档门槛 $e_{[2]} \ge 40$）；静态置换检验次数 $B = 5,000$（最小分辨率 $p_{\min} \approx 0.0002$，充分覆盖 Holm 四重校正首档阈值 0.0125）。伪代码Pythonimport random

def sign_flip_permutation_test(paired_diffs, B=5000, two_sided=False, seed=42):
    rng = random.Random(seed)
    T = len(paired_diffs)
    obs = sum(paired_diffs) / T
    extreme = 0
    for _ in range(B):
        perm_mean = sum(d if rng.getrandbits(1) else -d for d in paired_diffs) / T
        if two_sided:
            if abs(perm_mean) >= abs(obs) - 1e-12: extreme += 1
        else:
            if perm_mean >= obs - 1e-12: extreme += 1
    return obs, (1 + extreme) / (B + 1)

def holm_correction(p_values, alpha=0.05):
    K = len(p_values)
    indexed = sorted(enumerate(p_values), key=lambda x: x[1])
    rejected = [False] * K
    for rank, (orig_idx, p) in enumerate(indexed):
        if p <= alpha / (K - rank):
            rejected[orig_idx] = True
        else:
            break
    return rejected

def e_bh_procedure(e_values, alpha=0.05):
    """Wang & Ramdas (2022) e-BH: valid under arbitrary dependence & optional stopping."""
    K = len(e_values)
    indexed = sorted(enumerate(e_values), key=lambda x: x[1], reverse=True)
    k_star = 0
    for rank_1based, (_, e_val) in enumerate(indexed, start=1):
        if e_val >= K / (rank_1based * alpha):
            k_star = rank_1based
    rejected = [False] * K
    for i in range(k_star):
        rejected[indexed[i][0]] = True
    return rejected, k_star
文献Holm (1979)；Benjamini & Hochberg (1995)；Diebold & Mariano (1995)；Good (2005)；Phipson & Smyth (2010)；Bates et al. (2015)；Vovk & Wang (2021)；Wang & Ramdas (2022)；Choe & Ramdas (2024)。3.6 反复偷看下的序贯检验（重点）理论本项目最核心的统计挑战是持续偷看（Continuous Peeking）：每期开奖后用户和闭环引擎都会立刻查看结果并判断是否调权。在固定样本检验框架（如 $p \le 0.05$）下，若每期偷看一次，原假设 $H_0$ 下的随机游走受重对数律支配，几乎必然在有限时间内越过固定显著界（Anscombe 1954 称之为「抽样至既定结论」），导致累计第一类错误率趋近 100%。下表针对本系统「无预设最大期数 $T_{\max}$、每期必看、离散有界观测、强零先验」特征，系统对比五类序贯检验框架：方法核心机制是否需预设 Tmax⁡T_{\max}Tmax​分布假设任意时刻偷看有效80% 功效样本量膨胀倍数（α=0.05\alpha=0.05α=0.05 仿真实测）本系统适配度Wald SPRT (1945)简单 $H_0$ vs 简单 $H_1$ 似然比双边界否参数族精确分布需严格遵循停时最优（但依赖已知 $\theta_1$）低：无法预设真实效应 $\theta_1$，且不适合开放式监控Alpha-Spending (Lan-DeMets 1983)按信息进度 $u=t/T_{\max}$ 分配 $\alpha^*(u)$是（核心短板）渐近布朗运动仅限 $t \le T_{\max}$ 内约 1.05–1.25×低：长期个人 App 无预设终点，$T_{\max}$ 用尽即失效mSPRT (Johari et al. 2022)正态混合先验 $\mathcal{N}(0,\tau^2)$ 边缘似然比否渐近正态 / 已知方差是1.72–1.81×中高：闭式极简，适合作为大样本正态均值差的辅助校验下注鞅 e-过程 (Testing by Betting)构造非负测试超鞅 $E_t$，由 Ville 不等式控错否非参数，仅有界性是（任意停时）2.13× (ONS) / 2.16× (aGRAPA)最高（核心推荐）：有限样本精确、无分布假设、原生接入 e-BH经验 Bernstein 置信序列 (PrPl-EB / Hedged CS)反转测试超鞅族，生成时间一致置信带否非参数，仅有界性是（全时段覆盖）与下注鞅对偶最高（UI 可视化推荐）：直接绘制永不过期的误差带核心理论基石——Ville 不等式（1939）与安全任意时刻有效推断（SAVI）：若非负过程 $\{E_t\}_{t \ge 0}$ 满足 $E_0 = 1$ 且在原假设 $H_0$ 下为超鞅（$\mathbb{E}_{H_0}[E_t \mid \mathcal{F}_{t-1}] \le E_{t-1}$），则对任意 $\alpha \in (0, 1)$ 与任意数据驱动停止时间 $\tau$（含每期偷看），均有：
$$\mathbb{P}_{H_0}\!\left(\exists\, t \ge 1 : E_t \ge \frac{1}{\alpha}\right) \le \alpha, \qquad \mathbb{P}_{H_0}\!\left(E_\tau \ge \frac{1}{\alpha}\right) \le \alpha$$
其博弈解释（Shafer 2021）极为清晰：怀疑者以 1 元本金每期开奖前依据历史信息 $\mathcal{F}_{t-1}$ 押注；若原假设为真，将 1 元翻倍至 20 元（$\alpha=0.05$）的终身概率永不超过 5%。由此导出严格的任意时刻有效 $p$ 值 $p_t^{\text{AV}} = \min\big(1,\, 1/\max_{1 \le s \le t} E_s\big)$。公式将任意有界期级统计量（如红球命中缩放 $X_t = \bar{R}_t / 6 \in [0, 1]$，或有界配对差缩放 $X_t = (d_t + c)/(2c) \in [0, 1]$，原假设均值 $m_0$）输入以下四套公式：单侧下注鞅与双向对冲资本过程（Waudby-Smith & Ramdas 2024）：上行检验（$H_0: \mu \le m_0$ vs $H_1: \mu > m_0$）与下行恶化监测（$H_0: \mu \ge m_0$ vs $H_1: \mu < m_0$）分别为：
$$E_t^{+}(m_0) = \prod_{i=1}^{t}\left(1 + \lambda_i^{+}(X_i - m_0)\right), \qquad \lambda_i^{+} \in \left[0,\ \frac{c}{m_0}\right]\ \text{且 }\mathcal{F}_{i-1}\text{-可预测}$$$$E_t^{-}(m_0) = \prod_{i=1}^{t}\left(1 - \lambda_i^{-}(X_i - m_0)\right), \qquad \lambda_i^{-} \in \left[0,\ \frac{c}{1 - m_0}\right]\ \text{且 }\mathcal{F}_{i-1}\text{-可预测}$$
截断常数 $c \in [0.5, 0.75]$ 保证单步财富因子恒 $\ge 1 - c > 0$（永不归零）；双向对冲过程为 $K_t^{\pm}(m_0) = \max\big(\theta E_t^+(m_0),\, (1-\theta) E_t^-(m_0)\big)$（默认 $\theta=0.5$）。两种自适应下注比例 $\lambda_t$ 选择规则：aGRAPA（近似增长率自适应插值，Waudby-Smith & Ramdas 2024）：利用前 $t-1$ 期历史与弱先验伪观测 $n_p = 5$、解析零假设方差 $\sigma_0^2$：$$\hat{\mu}_{t-1} = \frac{n_p m_0 + \sum_{i=1}^{t-1} X_i}{t - 1 + n_p}, \quad \hat{v}_{t-1} = \frac{n_p \sigma_0^2 + \sum_{i=1}^{t-1} (X_i - m_0)^2}{t - 1 + n_p}, \quad \lambda_t^{\text{aGRAPA}} = \text{clip}\!\left(\frac{\hat{\mu}_{t-1} - m_0}{\hat{v}_{t-1}},\ 0,\ \frac{c}{m_0}\right)$$ONS（在线牛顿步下注，Cutkosky & Orabona 2018; Orabona & Jun 2024; Waudby-Smith & Ramdas 2024）：令归一化增量 $g_t = \frac{X_t - m_0}{\max(m_0,\, 1 - m_0)} \in [-1, 1]$，初始化 $\lambda_1 = 0,\ A_0 = 1$：$$E_t = E_{t-1}(1 + \lambda_t g_t), \qquad z_t = \frac{g_t}{1 + \lambda_t g_t}, \qquad A_t = A_{t-1} + z_t^2, \qquad \lambda_{t+1} = \text{clip}\!\left(\lambda_t + \frac{2}{2 - \ln 3}\frac{z_t}{A_t},\ 0,\ \frac{1}{2}\right)$$
在 2,000 次蒙特卡洛轨迹 × 2,000 期持续偷看检验（名义 $\alpha=0.05$）中，aGRAPA 实测终身第一类错误率仅 0.0267，ONS 仅 0.0215（均严格受控于 0.05 以下）；在 +10% 红球命中真效应下达到 80% 功效时，ONS 需 2.13× 固定样本量（中位停止时间仅 1.38×），aGRAPA 需 2.16×（中位停止时间仅 1.16×）。可预测代入经验 Bernstein 置信序列（PrPl-EB CS, Waudby-Smith & Ramdas 2024 Theorem 2）：对任意 $Y_i \in [0, 1]$，令 $\hat{\mu}_t = \frac{\tfrac{1}{2} + \sum_{i=1}^t Y_i}{t + 1}$，$\hat{\sigma}_t^2 = \frac{\tfrac{1}{4} + \sum_{i=1}^t (Y_i - \hat{\mu}_i)^2}{t + 1}$，$\lambda_t = \min\!\left(c,\ \sqrt{\frac{2\ln(2/\alpha)}{\hat{\sigma}_{t-1}^2\, t \ln(1 + t)}}\right)$，$\nu_i = 4(Y_i - \hat{\mu}_{i-1})^2$，$\psi_E(\lambda) = \frac{-\ln(1-\lambda) - \lambda}{4}$，则运行交集满足全时段均匀覆盖 $\mathbb{P}(\forall t \ge 1 : \mu \in \mathcal{C}_t) \ge 1-\alpha$：
$$C_t^{\text{PrPl-EB}} = \frac{\sum_{i=1}^t \lambda_i Y_i}{\sum_{i=1}^t \lambda_i} \pm \frac{\ln(2/\alpha) + \sum_{i=1}^t \nu_i \psi_E(\lambda_i)}{\sum_{i=1}^t \lambda_i}, \qquad \mathcal{C}_t = \bigcap_{\tau=1}^t C_\tau^{\text{PrPl-EB}}$$
轻量替代为 Howard et al. (2021) $\sigma$-次高斯拼接置信序列：$\bar{X}_t \pm 1.7\,\sigma\sqrt{\frac{\ln\ln(2t) + 0.72\ln(10.4/\alpha)}{t}}$。正态混合 mSPRT（辅助交叉验证，Johari et al. 2022）：对近似正态的期均值差 $d_t$（方差 $\sigma_d^2$，混合先验标准差 $\tau$ 设为目标最小可检出效应 $\delta_{\text{MDE}}$）：
$$\Lambda_t^{\text{2s}} = \sqrt{\frac{\sigma_d^2}{\sigma_d^2 + t\tau^2}}\exp\!\left(\frac{t^2\tau^2 \bar{d}_t^2}{2\sigma_d^2(\sigma_d^2 + t\tau^2)}\right), \qquad \Lambda_t^{+} = 2\,\Lambda_t^{\text{2s}}\,\Phi\!\left(\frac{t\tau\,\bar{d}_t}{\sigma_d\sqrt{\sigma_d^2 + t\tau^2}}\right)$$推荐方法检验引擎统一在对数财富空间 $\ln E_t$ 运行 aGRAPA / ONS 下注鞅 e-过程：红球命中差与固定奖 ROI 差（具有解析先验方差）优先用 aGRAPA，配对适当评分差（方差未知）优先用免调参的 ONS；前端可视化统一采用 PrPl-EB 置信序列，随期次滚动收缩并保证任意时刻打开 App 均具备严格 95% 覆盖率。参数 / 阈值决策与监控层级参数 / 指标推荐阈值统计含义与工程动作基础数值安全截断常数 $c$ / 财富上限$c = 0.5$ / $\ln E_{\max} = \ln(10^7)$保证单步永不归零并防止极端数值溢出单指标统计提示单侧上行鞅 $E_t^{\uparrow}$$\ge 20$（$p_t^{\text{AV}} \le 0.05$）仅前端标记提示，不触发自动调权4 流派调权门控e-BH ($\alpha = 0.05$)首档 $E_{[1],t}^{\uparrow} \ge 80$解锁有界收缩调权（任意相关性与偷看有效）强信号确认单侧上行鞅 $E_t^{\uparrow}$$\ge 100$（$p_t^{\text{AV}} \le 0.01$）标记为样本外强统计证据，建议开展专项机制复核下行熔断告警下行鞅 $E_t^{\downarrow}$$\ge 10$（$\alpha_{\text{cb}} = 0.10$）非对称敏感保护，触发立即回滚均匀与冷却期伪代码Pythonimport math

class BettingEProcess:
    """Anytime-valid one-sided betting e-process for bounded X_t in [0, 1] with H0: E[X] <= m0."""
    def __init__(self, m0, prior_var, method="agrapa", c=0.5, prior_n=5.0, direction=+1):
        self.m0 = m0
        self.prior_var = prior_var
        self.method = method
        self.c = c
        self.prior_n = prior_n
        self.direction = direction  # +1: test mu > m0; -1: test mu < m0
        self.t = 0
        self.log_E = 0.0
        self.max_log_E = 0.0
        self.sum_x = 0.0
        self.sum_sq = 0.0
        self.lam_ons = 0.0
        self.A_ons = 1.0
        self.scale = max(m0, 1.0 - m0)
        self.eta_ons = 2.0 / (2.0 - math.log(3.0))

    def update(self, x_t):
        diff = self.direction * (x_t - self.m0)
        if self.method == "agrapa":
            denom_n = self.t + self.prior_n
            mu_hat = (self.sum_x + self.prior_n * self.m0) / denom_n
            v_hat = (self.sum_sq + self.prior_n * self.prior_var) / denom_n
            max_lam = self.c / (self.m0 if self.direction > 0 else (1.0 - self.m0))
            raw_lam = (self.direction * (mu_hat - self.m0)) / max(v_hat, 1e-8)
            lam = min(max(0.0, raw_lam), max_lam)
            step = 1.0 + lam * diff
        else:  # ONS on normalized g_t in [-1, 1]
            g = diff / self.scale
            step = 1.0 + self.lam_ons * g
            z = g / max(step, 1e-12)
            self.A_ons += z * z
            self.lam_ons = min(max(0.0, self.lam_ons + self.eta_ons * z / self.A_ons), 0.5)

        self.log_E = min(math.log(1e7), self.log_E + math.log(max(step, 1e-12)))
        self.max_log_E = max(self.max_log_E, self.log_E)
        self.t += 1
        self.sum_x += x_t
        self.sum_sq += (x_t - self.m0) ** 2
        return math.exp(self.log_E), min(1.0, math.exp(-self.max_log_E))

class PrPlEBConfidenceSequence:
    """Waudby-Smith & Ramdas (2024) Theorem 2 Predictable Plug-in Empirical Bernstein CS."""
    def __init__(self, alpha=0.05, c=0.5):
        self.alpha, self.c = alpha, c
        self.t = 0
        self.sum_y, self.sum_sq_mu = 0.0, 0.0
        self.mu_hat, self.sigma2_hat = 0.5, 0.25
        self.sum_lam, self.sum_lam_y, self.sum_nu_psi = 0.0, 0.0, 0.0
        self.lo, self.hi = 0.0, 1.0

    def update(self, y_t):
        t_next = self.t + 1
        lam = min(self.c, math.sqrt(2.0 * math.log(2.0 / self.alpha) /
                                    (self.sigma2_hat * t_next * math.log(1.0 + t_next))))
        nu = 4.0 * ((y_t - self.mu_hat) ** 2)
        psi_E = (-math.log(1.0 - lam) - lam) / 4.0
        self.sum_lam += lam
        self.sum_lam_y += lam * y_t
        self.sum_nu_psi += nu * psi_E
        center = self.sum_lam_y / self.sum_lam
        radius = (math.log(2.0 / self.alpha) + self.sum_nu_psi) / self.sum_lam
        self.lo = max(self.lo, max(0.0, center - radius))
        self.hi = min(self.hi, min(1.0, center + radius))
        self.t = t_next
        self.sum_y += y_t
        self.mu_hat = (0.5 + self.sum_y) / (self.t + 1.0)
        self.sum_sq_mu += (y_t - self.mu_hat) ** 2
        self.sigma2_hat = (0.25 + self.sum_sq_mu) / (self.t + 1.0)
        return (self.lo, self.hi)
文献Wald (1945)；Lan & DeMets (1983)；Shafer (2021)；Howard, Ramdas, McAuliffe & Sekhon (2021)；Vovk & Wang (2021)；Johari, Koomen, Pekelis & Walsh (2022)；Ramdas, Grünwald, Vovk & Shafer (2023)；Orabona & Jun (2024)；Waudby-Smith & Ramdas (2024)；Grünwald, de Heide & Koolen (2024)；Choe & Ramdas (2024)。3.7 自动调权与安全机制理论在「真实效应极可能严格为 0」（$\mathbb{P}(H_0) \approx 1$）的强先验环境下，常规在线权重学习算法必然过度追逐随机噪声。标准 Hedge（Freund & Schapire 1997）按最坏情形遗憾界设置学习率 $\eta = \sqrt{8\ln K / T}$，在 300 期纯随机 $H_0$ 蒙特卡洛仿真下，4 流派权重相对均匀值 0.25 的最大偏离均值达 0.1035、95 分位达 0.1578（意味着纯噪声即可把某流派权重误推至 40% 以上）；弱先验 Thompson Sampling（如 $\text{Beta}(1,1)$）更会因偶发小奖导致过早利用（Premature Exploitation）。因此，本系统将保守多臂老虎机安全基线约束（Conservative Bandits, Wu et al. 2016; Kazerouni et al. 2017）与强先验经验贝叶斯收缩（Efron & Morris 1975; Morris 1983）相结合，建立「宁可维持均匀、绝不追逐噪声、退化即刻回滚」的四道防线架构。公式设 4 个流派 $k \in \{1,2,3,4\}$，第 $t$ 期相对机选对照组的红球命中缩放配对差为 $d_{t,k} = (\bar{R}_{t,k} - \bar{R}_{t,\text{ctrl}})/6$，其配对标准差为 $\sigma_{d,k}$。第一道防线（e-BH 任意时刻统计硬门控）：仅当累计有效期数 $t \ge T_{\min} = 60$ 且 4 流派上行下注鞅 $\{E_{k,t}^{\uparrow}\}$ 通过 e-BH（$\alpha=0.05$）检验时允许脱离均匀权重；否则强制锁定 $w_{t,k} \equiv 0.25$，此时「本期首推」不按历史命中排序，而严格按反大众拥挤税后期望奖金排序。第二道防线（强零先验贝叶斯收缩）：对二元中奖率锚定强先验 $\text{Beta}(n_0 p_0,\ n_0(1-p_0))$（$n_0 = 400$ 有效注）；对期级配对均值差 $d_{t,k}$ 施加均值为 0、先验等效期数 $N_0 = 150$ 期（整整 1 年开奖）的正态-正态层次收缩：
$$\tilde{\Delta}_{t,k} = \frac{\sum_{s=1}^{t} d_{s,k}}{t + N_0} = \frac{t}{t + N_0}\,\bar{d}_{t,k}$$第三道防线（保守阻尼 Hedge 与单纯形硬界投影）：门控解锁后，将收缩后的标准化优势映射为目标权重，并投影至有界单纯形 $\mathcal{W} = \{w : \sum w_k = 1,\ w_{\min} \le w_k \le w_{\max}\}$：$$w_{t,k}^{\text{raw}} \propto \exp\!\left(\eta_0 \sqrt{t}\,\frac{\tilde{\Delta}_{t,k}}{\sigma_{d,k}}\right), \qquad w_{t} = \Pi_{\mathcal{W}}\!\left(w_t^{\text{raw}}\right)$$
取阻尼系数 $\eta_0 = 0.35$、硬界 [0.15, 0.40]。在 300 期纯随机 $H_0$ 仿真中，该安全门控体系的误激活率为 0.0000（理论严格 $\le 0.05$），权重零漂移。第四道防线（双模下行熔断器与自动回滚）：并行监测负向标准化配对优势 $z_{t,k} = -d_{t,k}/\sigma_{d,k}$ 的下行下注鞅 $E_{k,t}^{\downarrow}$ 与 Page 单侧 CUSUM 控制图（Page 1954）：
$$C_{t,k} = \max\!\left(0,\ C_{t-1,k} + z_{t,k} - k_{\text{ref}}\right), \qquad C_{0,k} = 0$$
经 2,000 次蒙特卡洛标定（控制 4 流派 × 3 年 450 期联合误报率 $\le 5\%$）：取 $k_{\text{ref}} = 0.25$ 时标定阈值为 $h = 15.27$（对 $-0.5\sigma$ 退化在 100 期内的检出功效达 92.3%）；若追求更快拦截剧烈故障，可选 $k_{\text{ref}} = 0.35,\ h = 11.70$（检出功效 84.4%）。一旦任一熔断条件触发，立即回滚权重至 [0.25, 0.25, 0.25, 0.25]，重置全部上行鞅与 CUSUM，进入 30 期冷却期。推荐方法采用「默认均匀 + e-BH 解锁 + 强先验收缩阻尼 Hedge + [0.15, 0.40] 硬界 + 下行 e-过程/CUSUM 双模熔断」闭环架构，禁止在无 e-BH 硬门控下裸跑 Thompson Sampling 或标准 Hedge。参数 / 阈值模块参数名推荐值设定依据冷启动期$T_{\min}$60 期（约 4.8 个月）规避小样本早期方差估计不稳解锁门控e-BH $\alpha$0.05（4 流派首档 $E \ge 80$）严格控制任意偷看与相关下的误激活 FDR先验收缩强度$N_0$（期数）150 期（约 1 年）强零先验，须持续数季稳定优势方允许温和倾斜阻尼系数$\eta_0$0.35配合收缩抑制权重高频抖动权重硬边界$[w_{\min}, w_{\max}]$[0.15, 0.40]保留 4 流派探索底线，防止单点过拟合下行鞅熔断$E^{\downarrow}$ 阈值10（$\alpha_{\text{cb}}=0.10$）非对称安全原则：对退化比对提升更敏感CUSUM 熔断$(k_{\text{ref}},\ h)$(0.25, 15.27)标定 3 年 4 臂误报率 ≤5%，$-0.5\sigma$ 检出率 92.3%熔断冷却期$T_{\text{cool}}$30 期（约 2.4 个月）防止阈值边缘反复振荡伪代码Pythonimport math

def project_bounded_simplex(w_raw, w_min=0.15, w_max=0.40, tol=1e-9):
    """Iterative water-filling projection onto {sum(w)=1, w_min <= w_k <= w_max}."""
    w = [x / sum(w_raw) for x in w_raw]
    for _ in range(50):
        clamped = [min(w_max, max(w_min, x)) for x in w]
        err = 1.0 - sum(clamped)
        if abs(err) < tol:
            return clamped
        free_idx = [i for i, x in enumerate(clamped)
                    if (err > 0 and x < w_max - tol) or (err < 0 and x > w_min + tol)]
        if not free_idx:
            break
        delta = err / len(free_idx)
        for i in free_idx:
            clamped[i] += delta
        w = clamped
    return [x / sum(w) for x in w]

def safe_weight_update(t, sum_d, sigma_d_list, e_up_list, e_down_list, cusum_list,
                       cooldown_left, T_min=60, N0=150.0, eta0=0.35, alpha=0.05):
    K = len(e_up_list)
    uniform = [1.0 / K] * K
    if any(e >= 10.0 for e in e_down_list) or any(c >= 15.27 for c in cusum_list):
        return uniform, "CIRCUIT_BREAKER_ROLLBACK", 30
    if cooldown_left > 0:
        return uniform, "COOLDOWN_UNIFORM", cooldown_left - 1
    if t < T_min:
        return uniform, "BURNIN_UNIFORM", 0
    _, k_star = e_bh_procedure(e_up_list, alpha=alpha)
    if k_star == 0:
        return uniform, "NULL_LOCKED_UNIFORM", 0
    scores = [eta0 * math.sqrt(t) * (sum_d[k] / (t + N0)) / max(sigma_d_list[k], 0.05) for k in range(K)]
    m_s = max(scores)
    w_raw = [math.exp(s - m_s) for s in scores]
    return project_bounded_simplex(w_raw, w_min=0.15, w_max=0.40), "ACTIVE_WEIGHTED", 0
文献Page (1954)；Efron & Morris (1975)；Morris (1983)；Freund & Schapire (1997)；Cesa-Bianchi & Lugosi (2006)；Gelman et al. (2013)；Wu, Shariff, Lattimore & Szepesvári (2016)；Kazerouni et al. (2017)；Russo et al. (2018)；Lattimore & Szepesvári (2020)；Wang & Ramdas (2022)。3.8 统计功效与所需样本量理论双色球每周开奖 3 期（约 150 期/年），日历速度构成了功效检出的刚性天花板。在实际系统运行中，所需样本量还要叠加三重现实放大器：第一，组合重叠聚类放大（$\times \text{DEFF}$）——典型 Top-20 推荐（$\bar{k}=2.5$、4 个主蓝球）的红球设计效应达 6.45，常规期任一奖达 3.81，福运期任一奖达 3.49；第二，多重比较放大——4 流派同时检验经 Holm 校正（首档单侧 $\alpha/4 = 0.0125$）使固定样本量膨胀约 1.54×；第三，持续偷看序贯监控放大（$\times c_{\text{seq}}$）——正如 Grünwald, de Heide & Koolen (2024) 所指出，安全任意时刻有效检验相对固定样本检验通常付出约 2× 的样本量代价；蒙特卡洛仿真验证（+10% 红球命中真效应、80% 功效、单侧 $\alpha=0.05$）显示，参数单侧 mSPRT 需 1.72×–1.81× 固定样本量，非参数 ONS / aGRAPA 下注鞅需 2.13×–2.16× 固定样本量（不过在真效应存在时，中位停止时间仅需固定样本量的 0.90×–1.38×）。为在后文换算表与图表中给出统一基准，采用处于 mSPRT 与非参数下注鞅之间的代表性序贯倍率 2.05× 进行全情景换算。公式设单侧显著性水平 $\alpha$、目标功效 $1-\beta = 0.80$（$z_{0.80} = 0.8416$），相对提升幅度 $\delta_{\text{rel}} \in \{0.05, 0.10\}$：$$N_{\text{red,fixed}} = \left\lceil \left(\frac{(z_{1-\alpha} + z_{1-\beta})\,\sigma_0}{\mu_0\,\delta_{\text{rel}}}\right)^2 \right\rceil, \qquad N_{\text{win,fixed}} = \left\lceil \frac{\left(z_{1-\alpha}\sqrt{p_0(1-p_0)} + z_{1-\beta}\sqrt{p_1(1-p_1)}\right)^2}{(p_1 - p_0)^2} \right\rceil$$计入每期 $M$ 注、设计效应 $\text{DEFF}$、序贯膨胀因子 $c_{\text{seq}}$ 与 150 期/年开奖频率，所需期数与年数为：$$T_{\text{draws}} = \left\lceil \frac{N_{\text{fixed}} \cdot \text{DEFF} \cdot c_{\text{seq}}}{M} \right\rceil, \qquad \text{Years} = \frac{T_{\text{draws}}}{150}$$推荐方法必须将20 注聚类红球平均命中数与33 维红球精确子集对数损失 / Brier 得分设为唯二主检出指标，坚决放弃以个人实买 1 注的「任一奖中奖率」评判策略优劣。在离线冷启动阶段，可利用 2003 年至今约 3,540 期历史开奖（相当于 23.6 年）开展严格防泄露 Walk-Forward 验证；在线实盘阶段则通过下注鞅 e-过程防范历史数据窥探导致的样本外衰退。参数 / 阈值完整 6 组情景 × 7 种统计口径的精确换算数值见第 6 节《样本量 / 功效换算表》。伪代码Pythonimport math

def required_draws_and_years(metric, rel_lift, M=20, deff=6.45, seq_mult=2.05,
                             alpha=0.05, power=0.80, two_sided=False,
                             fuyun_mode=False, z_ppf=None):
    z_a = z_ppf(1.0 - alpha / 2.0) if two_sided else z_ppf(1.0 - alpha)
    z_b = z_ppf(power)
    if metric == "red_hits":
        mu0, sd0 = 12.0 / 11.0, math.sqrt(729.0 / 968.0)
        n_fixed = math.ceil(((z_a + z_b) * sd0 / (mu0 * rel_lift)) ** 2)
    else:
        p0 = (2066488 / 17721088) if fuyun_mode else (1188988 / 17721088)
        p1 = p0 * (1.0 + rel_lift)
        n_fixed = math.ceil(((z_a * math.sqrt(p0 * (1 - p0)) + z_b * math.sqrt(p1 * (1 - p1))) / (p1 - p0)) ** 2)
    draws = math.ceil(n_fixed * deff * seq_mult / M)
    return {"fixed_indep_bets": n_fixed, "required_draws": draws, "years": draws / 150.0}
文献Kish (1965)；Grünwald, de Heide & Koolen (2024)；Waudby-Smith & Ramdas (2024)；精确功效解析与蒙特卡洛仿真校核。3.9 反大众拥挤（Parimutuel）经济学理论在彩池均分（Parimutuel）乐透中，彩民选号呈现出强烈、跨国稳定且高度非均匀的行为偏好——Cook & Clotfelter (1993) 将其命名为有意择号（Conscious Selection）。全球实证研究在五大偏好维度上形成了高度一致的证据链：生日与日期偏误（小数聚集）：全球彩民广泛使用亲友生日、纪念日选号，导致 01–31（尤其是月日重叠区 01–12）显著过度拥挤，大于 31 的号码则系统性冷门。该规律在英国国家乐透（Simon 1998/1999; Farrell et al. 2000; Baker & McHale 2009, 2011）、加拿大 6/49（Ziemba et al. 1986; Stern & Cover 1989）、法国 6/49（Roger & Broihanne 2007，32、39、40、41 持续冷门）、美国各州 6/49 与数字彩（Chernoff 1981 马萨诸塞数字彩发现尾数 0 与 9 冷门；Thaler & Ziemba 1988；Clotfelter & Cook 1993） 以及以色列 6/37（Polin, Ben Isaac & Aharon 2021 分析超 8 亿注人工选号，全部 118 期均值为 17.5–17.75，恒低于理论均值 19） 中反复得到验证。美国 Powerball 文献主要聚焦于巨额滚存奖池对累退性与购彩需求的弹性影响（Oster 2004）及全美超 23,000 期乐透的正期望窗口频率（Matheson & Grote 2005 发现仅约 1% 的期次存在理论公平赌注，且多出现在关注度较低的小州次级彩种），而 Powerball 官方全量组合级选号分布尚未在公开同行评议文献中系统发布（未核实）。在双色球 33 选 6 中，仅有 32、33 超出生日上限，但 01–12 月日重叠区的拥挤度仍预期显著高于 13–31。文化幸运数字与谐音忌讳：西方市场中数字 7 稳居榜首（荷兰乐透 Wang et al. 2016 中 7 占 4.19%、8 占 4.05%；以色列乐透 7 在每期占比均 ≥3.42%，远超均值 2.7%，而 36 最高仅 2.06%；法国乐透热门为 7, 12, 13）。在华语与东亚市场，Chou, Kong, Teo, Wang & Zheng (2009) 量化了数字 8（「发」）的显著拥挤、4`（「死」）的系统性回避以及本福特小数偏误；李刚、韩辰、昂歌尔 (2018) 亦对中国体彩排列三构建了有意择号指数。必须如实标注：中国福彩中心未公布双色球全国单注级投注分布原始数据，各具体号码组合的全国精确拥挤倍数 $\kappa$ 在公开学术文献中属于「未核实」，本系统需通过公开全国销量与实际一/二等奖注数做间接泊松回归代理估计。几何图形与等差序列：Henze (1997) 与 Henze & Riedwyl (1998) 记录了彩民在投注卡上勾画行、列、对角线与等差数列的强烈倾向——1993 年 10 月 16 日德国 6/49 开出 {7, 13, 19, 25, 31, 37} 时引发 4,004 注平分；2008 年 3 月 19 日加拿大 6/49 开出 23-40-41-42-44-45（特别号 43）时由 239 注平分（理论期望应 ≤3 注）。「伪随机」审美与对普通连号的回避：Krawczyk & Rachubik (2019) 实验显示 70% 的参与者偏好「视觉分散随机」的号码组合，而人工选号普遍过度回避含普通连号组合（实际上 65.98% 的随机红球含连号），因此不含极端顺子但含普通两连号或边缘和值的组合往往处于拥挤洼地。历史开奖号与长遗漏号的动态拥挤：彩民短期内普遍回避刚开出号码（Clotfelter & Cook 1993 马里兰 Pick-3 约 84 期恢复；Kong et al. 2020 中国日开 3 位数彩约 60 期恢复；Suetens et al. 2016 丹麦乐透回避上周开奖号而追捧高频热号）；而在意大利等市场，媒体持续报道超级遗漏号（如 53 号）与高奖池会显著放大局部投注拥挤（De Paola & Scoppa 2014 实证意大利 SuperEnalotto 媒体曝光效应）。反拥挤期望奖金提升幅度的国际对照与 2026 双色球精确测算：在国际文献中，Stern & Cover (1989) 对加拿大 6/49 测算显示每 1 加元投注的平均期望返还为 $0.45、最热门票仅 $0.25，最冷门票可达 $1.28；Ziemba et al. (1986) 发现加拿大 6/49 冷门组合的高奖级单注奖金通常达热门组合的 7 倍（头奖占比 36% vs 17%）；Baker & McHale (2009) 在英国国家乐透中同样证实冷门号可大幅提高期望返还并存在局部正期望区间，而 Papachristou & Karamanis (1998) 在希腊 6/49 中则发现高抽水与机选占比使冷门组合未能跨越正期望门槛。针对中国双色球 2026 新规（以符合实证区间的单期基准销量 3.8 亿元、即 1.9 亿注测算；历史双色球 753 期实证均值约 3.47 亿元、范围 2.79–4.37 亿元），精确泊松平分模型揭示了新规下的结构性二等奖杠杆：一等奖因 1 亿元总额封顶与分部 500 万元封顶而上行受限，但福运期二等奖分配比例由 25% 猛增至当期浮动奖的 80%（约 3,741 万元），使得冷门红球组合在二等奖上的条件期望奖金暴增 3.3–5.0 倍！公式设全国当期有效总注数 $N_{\text{bets}} = S/2$，候选组合的相对大众拥挤倍数为 $\kappa$（$\kappa=1$ 为均匀基准，$\kappa<1$ 为冷门，$\kappa>1$ 为拥挤），红球组合拥挤倍数为 $\kappa_{\text{red}}$。在己方命中一等奖（6+1）或二等奖（6+0）的条件下，全国其他中奖注数分别近似服从 $K_1 \sim \text{Poisson}(N_{\text{bets}}\,\kappa\,p_1)$ 与 $K_2 \sim \text{Poisson}(N_{\text{bets}}\,\kappa_{\text{red}}\,p_2)$（$p_1 = 1/17,721,088,\ p_2 = 15/17,721,088$）。记当期奖池为 $P$、浮动奖资金为 $F$（常规期 $F \approx 0.246845 S$，福运期 $F \approx 0.123052 S$），按 2026 规则第十七至二十条精确施加单注封顶、1 亿/7,000 万总额封顶、6,000 元保底（总额封顶优先）以及 20% 全额偶然所得税映射 $V^{\text{post}}(v) = 0.8v\cdot\mathbb{I}(v>10000) + v\cdot\mathbb{I}(v\le 10000)$，单注税后总期望值为：
$$\text{EV}_{\text{post}}(\kappa, P, s) = p_1 \sum_{k=0}^{\infty}\frac{e^{-\lambda_1}\lambda_1^k}{k!}V_1^{\text{post}}(1+k) + p_2 \sum_{k=0}^{\infty}\frac{e^{-\lambda_2}\lambda_2^k}{k!}V_2^{\text{post}}(1+k) + e_{\text{fix}}(s)$$个人尺度上的可测量性评估：在现实个人生命周期内，反大众拥挤效应在统计上不可于个人账户尺度测量。按单注/期（150 期/年）计算，个人首次命中一等奖的中位等待时间为 81,889 年（坚持 50 年至少中 1 次的概率仅 0.0423%），命中二等奖的中位等待时间为 5,459 年（50 年概率 0.633%）；即便每期购买全部 20 注，中一/二等奖的中位等待时间仍高达 4,094 年与 273 年。因此，验证反拥挤模型的唯一科学途径是市场级泊松/负二项回归（Farrell et al. 2000; Roger & Broihanne 2007; Baker & McHale 2009）：利用双色球公开的 3,540+ 期历史全国销售额 $S_t$ 与实际一/二等奖中出注数 $W_{j,t}$，以 $\ln(S_t / 2 \cdot p_j)$ 为暴露偏移项，对开奖组合的显性行为特征向量 $\mathbf{x}_t$（含 01–12 占比、01–31 占比、含 8/6/4 数量、连号对数、和值居中度、等差/网格特征、上期重号数、长遗漏号个数）拟合广义线性模型：
$$\ln \mathbb{E}[W_{j,t} \mid \mathbf{x}_t, S_t] = \ln\!\left(\frac{S_t}{2}\,p_j\right) + \beta_0 + \boldsymbol{\beta}^\top \mathbf{x}_t$$通过时间顺序 Walk-Forward 检验全国二等奖实际注数的样本外泊松偏差（Deviance）缩减率，即可严谨估计组合的实时拥挤倍数 $\hat{\kappa}(\mathbf{x}) = \exp(\hat{\beta}_0 + \hat{\boldsymbol{\beta}}^\top \mathbf{x})$。推荐方法以全市场 3,540+ 期历史二等奖（单期中出注数高、信噪比远高于一等奖）为主样本、一等奖为辅样本拟合正则化负二项/泊松拥挤模型，并执行严格滚动样本外验证。当系统处于「均匀权重锁死态」（常态）时，将 20 注推荐及「本期首推」的排序目标设为最大化 2026 规则税后条件期望值 $\text{EV}_{\text{post}}(\hat{\kappa}, P_t, s_t)$，配合组合去重与蓝球分散约束。参数 / 阈值市场级拥挤模型启用门槛为：最近 500 期 Walk-Forward 样本外预测全国二等奖实际中出注数时，Poisson Deviance 相对均匀基线（$\kappa \equiv 1$）缩减 ≥3% 且配对下注鞅 $E_t^{\text{crowd}} \ge 20$；否则回退至纯机选去重。组合层面过滤掉 $\hat{\kappa} > 1.5$ 的高危大众撞号组合。伪代码Pythonimport math

def poisson_pmf_vec(lam, k_max):
    probs = [0.0] * (k_max + 1)
    if lam < 700:
        probs[0] = math.exp(-lam)
        for k in range(1, k_max + 1):
            probs[k] = probs[k - 1] * lam / k
    else:
        for k in range(k_max + 1):
            probs[k] = math.exp(-lam + k * math.log(lam) - math.lgamma(k + 1))
    return probs

def ssq_2026_post_tax_ev(kappa_full, kappa_red, pool_yuan, sales_yuan, is_special):
    """Exact 2026-rule single-ticket post-tax EV given crowding multipliers."""
    N_bets = sales_yuan / 2.0
    p1, p2 = 1.0 / 17721088.0, 15.0 / 17721088.0
    fix_ev = 0.733897 if is_special else 0.486310
    F = (0.123052 if is_special else 0.246845) * sales_yuan

    lam1 = N_bets * kappa_full * p1
    k1_max = max(150, int(lam1 + 10 * math.sqrt(max(lam1, 1.0)) + 50))
    ev1_post = 0.0
    for k, prob in enumerate(poisson_pmf_vec(lam1, k1_max)):
        n = k + 1
        if is_special:
            raw = min(5e6, math.floor(pool_yuan / n)) + min(5e6, math.floor(0.20 * F / n))
        elif pool_yuan >= 1e8:
            raw = min(5e6, math.floor((0.55 * F + pool_yuan) / n)) + min(5e6, math.floor(0.20 * F / n))
        else:
            raw = min(5e6, math.floor((0.75 * F + pool_yuan) / n))
        gross = math.floor(1e8 / n) if raw * n > 1e8 else raw
        ev1_post += prob * (gross * 0.8 if gross > 10000 else gross)

    lam2 = N_bets * kappa_red * p2
    pool2 = (0.80 if is_special else 0.25) * F
    k2_max = max(300, int(lam2 + 10 * math.sqrt(max(lam2, 1.0)) + 80))
    ev2_post = 0.0
    for k, prob in enumerate(poisson_pmf_vec(lam2, k2_max)):
        n = k + 1
        raw = min(5e6, math.floor(pool2 / n))
        gross = math.floor(7e7 / n) if raw * n > 7e7 else raw
        if gross < 6000 and 6000 * n <= 7e7:
            gross = 6000.0
        ev2_post += prob * (gross * 0.8 if gross > 10000 else gross)

    return ev1_post * p1 + ev2_post * p2 + fix_ev
文献Ziemba et al. (1986)；Stern & Cover (1989)；Cook & Clotfelter (1993)；Clotfelter & Cook (1993)；Terrell (1994)；Haigh (1997)；Henze (1997)；Papachristou & Karamanis (1998)；Simon (1998/1999)；Farrell et al. (2000)；Oster (2004)；Roger & Broihanne (2007)；Baker & McHale (2009, 2011)；Chou et al. (2009)；Grote & Matheson (2012)；De Paola & Scoppa (2014)；Suetens et al. (2016)；Wang et al. (2016)；李刚、韩辰、昂歌尔 (2018)；Kong et al. (2020)；Polin et al. (2021)。3.10 行为偏误与防护（UI / 报告反偏误设计）理论若 iOS 前端交互迎合直觉启发式，即使后端统计完全严谨，仍会系统性诱发五大博彩认知偏误。第一，赌徒谬误源自小数定律信念（Tversky & Kahneman 1971），误以为随机过程会短期自我纠正，从而追捧长遗漏冷号或回避上期开奖号（Clotfelter & Cook 1993; Terrell 1994; Suetens et al. 2016; Kong et al. 2020）。第二，热手谬误将纯随机连胜误读为流派或号码的持续趋势；需特别区分学术界最新共识：Miller & Sanjurjo (2018, Econometrica) 纠正了经典篮球热手检验中的有限序列选择偏误，证实人类技能波动主导的体育投篮存在真实热手效应，但同时明确物理摇奖机等独立同分布纯随机过程不存在热手机制。第三，控制错觉（Langer 1975）表明仅仅赋予玩家自主选号权就会显著抬高其主观胜率预期；本项目用户每期从 20 注评分推荐中手动挑 1 注，天然极易放大控制错觉（Rogers 1998; Krawczyk & Rachubik 2019）。第四，近失效应（Reid 1986; Clark et al. 2009, Neuron）神经影像学研究表明，客观等于 0 元未中奖的「差一点就中」（如蓝球邻号差 1、常规期 3+0、未选中的 19 注中出四等奖）会异常激活大脑奖赏相关回路并提升继续下注冲动；Stange, Graydon & Dixon (2016, 2017) 进一步记录了近失引发的心率与皮电唤醒及强烈挫败驱动冲动。第五，选择性记忆与确认偏误（Gilovich 1983; Nickerson 1998; Toneatto 1999; Delfabbro 2004）导致用户牢记偶发中奖而遗忘长期净支出。公式前端去偏看板依赖三个客观化统计量：全局大遗漏常态概率：单颗红球遗漏 $\ge L$ 期的概率为 $(9/11)^L$，但在 33 颗红球中至少出现 1 颗遗漏 $\ge L$ 期的近似概率为：$$P_{\text{any}\ge L} \approx 1 - \left[1 - \left(\frac{9}{11}\right)^L\right]^{33}$$当 $L=20$ 期时，单球概率为 1.81%，但 33 颗球中至少 1 颗遗漏 ≥20 期的常态概率高达 45.2%，直观展示该值可有效破除「冷号异常」错觉。算术邻号禁止规则：号码匹配严格限定为集合相等指示函数 $m(x, y) = \mathbb{I}(x = y)$，禁止计算和展示 $|x - y| = 1$ 的算术邻近度。个性化透明损益反馈（Auer & Griffiths 2015, 2016 实证表明，向在线参与者提供个性化行为反馈后，约半数参与者的投入显著下降）：
$$\text{NetCash}_T = \sum_{t=1}^{T}\left(V_t^{\text{net}} - 2 M_t^{\text{bought}}\right), \qquad \text{TheoLoss}_T = \sum_{t=1}^{T} 2 M_t^{\text{bought}} \cdot (1 - \text{RR}_{\text{ref},t})$$推荐方法（iOS UI / 报告反偏误硬规范）认知偏误禁止出现的 UI 暗模式强制执行的反偏误交互设计赌徒谬误禁止显示「遗漏预警」「冷号必出指数」「回补倒计时」红标遗漏值仅作反拥挤特征输入；若展示，强制并列标注「下期开出概率恒为 18.18%」与「33 球中出现该遗漏的常态概率」热手谬误禁止设置「近 5 期连红榜」「最火流派王冠」或高频跳动胜率排名未通过 e-BH 门控（$E_{[1]} < 80$）前，所有流派均统一灰度并列并加盖水印「当前差异与纯随机无统计学区分」控制错觉禁止以「大师精选 98 分」包装推荐；禁止折叠机选对照组首页等视觉权重并列呈现「推荐 20 注 vs 机选对照 20 注」与「我的挑选 vs 未选中 19 注」的 PrPl-EB 置信序列误差带近失效应严禁高亮「蓝球差 1 号」「邻号擦肩」；严禁推送「若买了第 12 注将中 200 元」懊悔弹窗未中奖注码全部统一中性灰静默展示；「未选中 19 注」仅在统计复盘页以聚合均值差展示，不推送单注懊悔提醒选择性记忆禁止开奖后补录、修改或删除当期快照记录期前 20:00 固化 SHA-256 快照；首页首屏固定展示累计净现金流与月度预算进度条；触发超预算时采用交互式自我评估弹窗（优于静态免责声明，Monaghan & Blaszczynski 2010; Wohl et al. 2010）参数 / 阈值显著性前端语义映射规则：$E_t < 5$ 显示「无统计证据（视同纯随机）」；$5 \le E_t < 20$ 显示「轻微随机波动（未达显著门槛）」；$20 \le E_t < 80$（多流派）显示「单项提示，尚未通过多重比较门控」；仅 e-BH 放行后显示「样本外统计显著（仍受熔断持续监控）」。单月累计支出达预算 80% 或连续 3 期加倍投注时，强制弹出交互式冷静自评弹窗。伪代码Pythonimport hashlib, json

def lock_predraw_snapshot(issue_id, rec_20, user_pick, ctrl_20, weights, probs_red, probs_blue):
    payload = {
        "issue_id": issue_id, "rec_20": rec_20, "user_pick": user_pick,
        "ctrl_20": ctrl_20, "weights": weights,
        "probs_red": [round(p, 6) for p in probs_red],
        "probs_blue": [round(p, 6) for p in probs_blue]
    }
    raw = json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return payload, hashlib.sha256(raw).hexdigest()

def render_debiased_ticket_view(ticket, draw, is_fuyun):
    r_hits = len(set(ticket["reds"]) & set(draw["reds"]))
    b_hit = int(ticket["blue"] == draw["blue"])
    tier, payout = evaluate_exact_tier(r_hits, b_hit, is_fuyun)
    return {
        "exact_red_hits": r_hits, "exact_blue_hit": b_hit,
        "tier": tier, "payout_yuan": payout,
        "ui_tone": "neutral_gray" if payout == 0 else "calm_accent",
        "show_adjacent_diff": False, "show_regret_banner": False
    }
文献Tversky & Kahneman (1971)；Langer (1975)；Gilovich (1983)；Reid (1986)；Rogers (1998)；Nickerson (1998)；Toneatto (1999)；Delfabbro (2004)；Clark et al. (2009)；Monaghan & Blaszczynski (2010) 与 Wohl et al. (2010)；Ladouceur et al. (2012)；Auer & Griffiths (2015, 2016)；Stange et al. (2017)；Miller & Sanjurjo (2018)。3.11 资金管理理论一、负期望博弈下的 Kelly 准则结论Kelly (1956) 通过最大化长期资本对数增长率 $g(f) = \mathbb{E}[\ln(1 + f R)]$ 求解最优下注比例 $f^\star \in [0, 1)$（Thorp 2006; MacLean, Thorp & Ziemba 2011）。因 $g(f)$ 在 [0, 1) 严格凹且 $g'(0) = \mathbb{E}[R]$，只要单注税后净期望收益率 $\mathbb{E}[R] = (\text{EV}_{\text{post}} - 2)/2 \le 0$，最优 Kelly 仓位严格等于 0。在双色球 51% 返奖上限与 20% 偶然所得税下，几乎所有现实情景均为负期望，纯资本增长视角下的最优解是零投注。更具决定性的是，即便在极端反拥挤假设下出现理论正期望（2026 福运期 20 亿元奖池、$\kappa = 0.10$、税后 EV = 2.724 元、+36.2% 优势），对该离散厚尾收益分布精确最大化 $g(f)$ 得到的全凯利比例仅 $f^\star = 4.5 \times 10^{-7}$（总资金的 0.000045%）——10 万元本金每期最优下注额仅 0.04 元（不足 1 注 2 元），且按最优凯利复利翻倍需要 69,874 年。这印证了 MacLean, Ziemba & Blazanko (1992) 的经典发现：在极度正偏态乐透中，方差惩罚彻底压倒均值优势，彩票不具备投资复利属性。二、破产概率、倍投追号与制度性税负悬崖在无外部持续补血且无硬止损的负漂移随机游走（经典赌徒破产模型，Feller 1968; Ethier 2010）下，有限初始资金最终耗尽的概率严格等于 1。民间「倍投追号回本法」不仅受超鞅可选停时定理制约无法改变负期望、反以指数级资金敞口放大破产风险，在双色球 2024–2026 规则下还会触发两重制度反杀：一是2024 年第 12 号公告确立的同人同期合并计税 1 万元悬崖（四等奖 50 倍免税到手 10,000 元，51 倍税前 10,200 元全额 20% 扣税后仅到手 8,160 元，净少拿 1,840 元；三等奖 3 倍到手 9,000 元，4 倍税后仅到手 9,600 元，第 4 倍边际税后收益缩水 80% 至 600 元）；二是单期 1 亿/7,000 万元总额封顶导致高倍投中出头二奖时自我摊薄奖金。三、预算纪律的理论依据：娱乐消费框架与事前承诺现代公共与行为经济学（Conlisk 1993; Kearney 2005; Lockwood et al. 2024）将理性购彩界定为购买低成本愉悦体验与公益参与的固定娱乐消费。下表给出 10 万次蒙特卡洛多项分布仿真下，坚持平注 1 注/期（年投入 300 元）的多年度盈利概率与净收益分位数：情景（1 注/期，每期 2 元）追踪周期累计成本期末净盈利概率净收益 P10（较差运气）净收益中位数 P50净收益 P90（较好运气）常规期（中奖池 5 亿）1 年（150 期）300 元0.38%-265 元-245 元-210 元常规期（中奖池 5 亿）5 年（750 期）1,500 元0.72%-1,265 元-1,200 元-990 元常规期（中奖池 5 亿）10 年（1,500 期）3,000 元1.46%-2,490 元-2,345 元-2,045 元福运期（高奖池 16 亿）1 年（150 期）300 元2.26%-235 元-205 元-165 元福运期（高奖池 16 亿）5 年（750 期）1,500 元0.74%-1,085 元-1,010 元-800 元福运期（高奖池 16 亿）10 年（1,500 期）3,000 元1.44%-2,130 元-1,970 元-1,675 元数据来源：基于 2026 双色球精确奖级概率的 100,000 次多项分布蒙特卡洛仿真。无论常规期或福运期，10 年累计保持正收益的概率均低于 1.5%，中位净支出为累计投入的 66%–78%。公式多奖级离散 Kelly 对数增长率与娱乐预算事前硬约束（Pre-Commitment, Ladouceur et al. 2012）分别为：
$$g(f) = \sum_{j} p_j \ln\!\left(1 + f\,\frac{V_j^{\text{post}} - 2}{2}\right), \qquad \sum_{t \in \text{month}} 2\,m_t \le B_{\text{month}}, \qquad m_t \le m_{\max} \le 3$$（限制单期倍投倍数 $m_t \le 3$ 即可彻底规避三等奖 1 万元合并计税断崖，且将小奖回款单独入账，不自动滚动放大下期预算上限。）推荐方法系统内置「娱乐预算事前承诺闸门（Budget Pre-Commitment Guard）」：要求用户在非开奖冷静期预设月度绝对消费上限（建议不超过月可支配结余的 0.5%–1.0%，如 30 元/月）；上调上限强制施行 7 天冷静延迟生效，下调即时生效；完全禁止连亏倍投建议，并在触及税崖或追损模式时主动弹窗拦截。参数 / 阈值默认推荐每期平注 1 注（2 元）；税崖预警触发点为倍投 $m = 4$（三等奖 12,000 元跨线）或 $m \ge 51$（四等奖 ≥10,200 元跨线）或同期多注合计可能跨越 10,000 元免税线；追损拦截触发点为连续 5 期未中后当期投注额较近 10 期均值激增 ≥100%。伪代码Pythondef budget_and_tax_cliff_guard(proposed_mult, month_spent, month_cap, recent_stakes,
                               n_consecutive_losses):
    cost = 2 * proposed_mult
    warnings = []
    if month_spent + cost > month_cap:
        return {"allow": False, "reason": "超出月度事前承诺娱乐预算上限"}
    if proposed_mult == 4 or proposed_mult >= 51:
        warnings.append(
            f"税负悬崖提醒：按2024年第12号公告同人同期合并计税，{proposed_mult}倍命中"
            f"{'三等奖(12000元)' if proposed_mult==4 else '四等奖(>=10200元)'}将触发全额20%个税。"
        )
    avg_recent = sum(recent_stakes[-10:]) / max(1, len(recent_stakes[-10:]))
    if n_consecutive_losses >= 5 and cost >= 2.0 * avg_recent and cost > 2:
        warnings.append("追损行为预警：连续未中后倍投无法改变负期望，建议回归平注1倍。")
    return {"allow": True, "cost_yuan": cost, "kelly_optimal_stake": 0.0, "warnings": warnings}
文献Kelly (1956)；Feller (1968)；MacLean, Ziemba & Blazanko (1992)；Thorp (2006/2011)；Ethier (2010)；MacLean, Thorp & Ziemba (2011)；Ladouceur, Blaszczynski & Lalande (2012)；Lockwood, Allcott, Taubinsky & Sial (2024)；四部门 2024 年第 12 号公告。4. 「推荐指标体系」总表下表将全部 11 个核心专题浓缩为可直接转译为数据模型与监控看板的统一指标规范：指标名定义原假设 (H0H_0H0​) 下的分布 / 精确基线检验方法告警 / 调权 / 熔断阈值红球期均命中配对差（主调权指标）$d_{t,k}^R = \frac{\bar{R}_{t,k} - \bar{R}_{t,\text{ctrl}}}{6} \in [-1, 1]$，缩放 $u_{t,k} = \frac{d_{t,k}^R + 1}{2} \in [0,1]$均值 0（$u$ 均值 0.5），单注 $\mu_{R,0}=\frac{12}{11}, \sigma_{R,0}^2=\frac{729}{968}$，期方差受 $\text{DEFF}_{R,t}$ 缩放aGRAPA 下注鞅 $E_{k,t}^{\uparrow}, E_{k,t}^{\downarrow}$ + e-BH + PrPl-EB 置信序列调权解锁：$t \ge 60$ 且 e-BH ($\alpha=0.05$，单臂 $E^{\uparrow}\ge 80$)；熔断：$E^{\downarrow}\ge 10$ 或 CUSUM $\ge 15.27$红球精确子集对数损失技巧得分 (SLL-SS)$1 - \frac{\overline{\text{SLL}}_R}{\ln\binom{33}{6}}$，由 DP 初等对称多项式精确计算$\text{SLL}_{R,\text{unif}} = 13.917677$ nats (20.0790 bits)，$\text{LLSS}_0 = 0$ONS 下注鞅比较（Choe-Ramdas 2024）+ 滚动 60 期监控上行提示：$E_t \ge 20$；校准退化熔断：滚动 60 期 $\text{LLSS} < -2\%$ 且 $E^{\downarrow} \ge 10$红/蓝球 Brier 技巧得分 (BSS)$1 - \frac{\overline{\text{BS}}}{\text{BS}_{\text{unif}}}$红球 $\text{BS}_{\text{unif}} = \frac{54}{11} \approx 4.9091$；蓝球 $\text{BS}_{\text{unif}} = \frac{15}{16} = 0.9375$；$\text{BSS}_0 = 0$ONS 下注鞅 + 整期 Cluster Bootstrap 95% CI过拟合退化熔断：滚动 60 期 $\text{BSS} < -2\%$ 且 $E^{\downarrow} \ge 10$（自动提高温度缩放 $\tau$）条件伯努利 DP-PIT 与 Czado 离散 PIT随机球序下 33 步条件随机化 PIT；单注命中数分段线性非随机化 PIT严格 $\text{Uniform}(0, 1)$（直方图 10 桶理论高度均值为 0.10）KS 检验 / 10 桶 $\chi^2$ 均匀性检验（静态诊断）仅诊断告警：$T \ge 50$ 且 $p < 0.01$ 提示模型欠分散（U 型）或过分散（倒 U 型）等频预期校准误差 ($\text{ECE}_{\text{adapt}}$)10 桶等样本量分箱 $\sum_{m=1}^{10} \frac{B_m}{N}\bar{y}(B_m) - \bar{p}(B_m)状态对齐任一奖 SMR$\text{SMR}_W = \frac{O_W}{\sum_t M_t p_{W,0}(s_t)}$（分常规 6.71% 与福运 11.66% 加权）均值 1.0；单注二项分布，多注方差乘 $\text{DEFF}_{W,t}$单注：Wilson / Clopper-Pearson；20 注：Cluster Bootstrap + aGRAPA e-过程仅参考监控（功效极低，不作主调权指标）；$E_t \ge 20$ 标记统计提示固定奖回报率偏差 ($\Delta_{\text{ROI,fix}}$)$\frac{\sum V^{\text{fix}} - \sum M_t e_{\text{fix}}(s_t)}{\sum M_t e_{\text{fix}}(s_t)}$常规基线 24.32%（0.4863 元/注），福运基线 36.69%（0.7339 元/注）整期 Cluster Bootstrap (BCa) + 有界下注鞅（截顶 3,000 元）$T \ge 100$ 且 $E^{\downarrow} \ge 10$ 提示固定奖兑现异常，排查选号 Bug同期组合有效样本量 ($\text{ESS}_{R,t}, \text{ESS}_{W,t}$)$M / \big(1 + (M-1)\bar{\rho}_t\big)$，精确代入 $\rho_R(k)=\frac{11k-12}{54}$ 与 $\rho_W$20 注独立机选 $\text{ESS} \approx 20$；典型 Top-20 约 3.10（红）/ 5.25（中奖）期前快照实时精确解析计算多样性告警：$\text{ESS}_{R,t} < 2.5$ 或 $\text{ESS}_{W,t} < 4.0$（过度单蓝/重号锁定）用户挑号效应 ($d_{t,\text{pick}}$)$Y_{t,\text{bought}} - \frac{1}{19}\sum_{i\neq\text{bought}} Y_{t,i}$（红球命中与固定奖）均值 0，各期独立期内配对符号翻转置换检验 + 双侧下注鞅若下行 $E_{\text{pick}}^{\downarrow} \ge 10$，UI 提示「人工二次挑号存在反向偏误，建议改用反拥挤首推」10 项结构方差压缩比与动态追踪相关$F_{\text{comp}} = \frac{\widehat{\text{Var}}(S_{\text{Rec}})}{\sigma_0^2}$；$r_{\text{track}} = \text{Corr}(\bar{S}_{\text{Rec},t}, S_{\text{Draw},t})$均匀基准 $F_{\text{comp}} = 1,\ r_{\text{track}} = 0$；精确均值/方差见 3.4 节全表推荐分布拟合优度 + 时间置乱置换检验 + BH-FDR ($q=0.10$)$F_{\text{comp}} < 0.5$ 且 $r_{\text{track}}$ 不显著：告警「宏观结构过滤过度居中，易致拥挤」市场级反拥挤拟合增益 ($\Delta\text{Dev}_{\text{crowd}}$)样本外泊松 GLM 预测全国二等奖实际中出注数的偏差缩减率均等拥挤模型 $\kappa \equiv 1$ 下偏差缩减为 0500 期 Walk-Forward 样本外配对下注鞅$E^{\text{crowd}} \ge 20$ 且样本外偏差缩减 ≥3% 方启用 $\hat{\kappa}$ 排序；否则回退纯机选去重税后累计净现金流与预算红线$\sum_t (V_t^{\text{net}} - 2 m_t)$；月度支出占比 $\frac{\text{Spent}_{\text{mo}}}{B_{\text{mo}}}$长期期望严格为负（10 年单注中位净损 -1,970 至 -2,345 元）确定性实时账本核算 + 2024 年第 12 号公告合并税校验支出 ≥80% 预算弹自评窗；≥100% 硬锁定；倍投 $m=4$ 或 $m\ge 51$ 弹税崖警告5. 「自动闭环规格」每期开奖前后，本地 iOS 闭环引擎严格按照以下 8 阶段状态机自动运行，确保零人工篡改、防偷看虚警、防噪声漂移并在检测到退化时即时自愈回滚。5.1 每期开奖前后 8 步闭环运行规格阶段 1 — 期前快照锁定（停售前 20:00 前完成）：拉取上期开奖公告确定本期规则状态 $s_t \in \{\text{常规},\ \text{福运}\}$（按滞回双门槛：上期计奖后奖池 ≥15 亿元激活、<3 亿元终止）及当前奖池 $P_t$ 与是否处于派奖活动期；由 4 流派按当前有效权重 $w_{t-1}$ 生成 20 注推荐及 33 维红球、16 维蓝球概率向量；以 `SHA-256(issue_id || fixed_salt)` 确定性生成 20 注机选对照组；用户挑选 1 注（或采用反拥挤首推）并通过预算/税崖闸门后，将四组注码、概率向量、权重与实时 $\text{DEFF}_t$ 打包写入本地只读快照表并存证 SHA-256 哈希。2. 阶段 2 — 开奖数据核验与基础结算（开奖当晚 21:30 后自动拉取）：同步官方开奖红蓝球、全国销售额 $S_t$、各奖级中奖注数与单注奖金、计奖后奖池余额；校验红球 6 码唯一升序在 01–33、蓝球在 01–16、期号连续无缺失以及期前快照哈希完整，异常则中止闭环并告警。3. 阶段 3 — 四臂多维偏差与校准增量计算：分别结算四臂的红球命中均值、蓝球命中率、状态对齐中奖指示、固定奖金额与合并计税后净奖金；计算红球条件伯努利精确子集对数损失 $\text{SLL}_R$、33 维 Brier、蓝球 LL/Brier、DP-PIT 与 10 项结构特征；生成配对差值向量：4 流派 vs 机选对照 $d_{t,k}$、用户实买 vs 未选中 19 注 $d_{t,\text{pick}}$。4. 阶段 4 — 任意时刻有效序贯统计量更新：将每流派缩放后的配对红球差 $u_{t,k} \in [0, 1]$ 推入上行 aGRAPA 鞅 $E_{k,t}^{\uparrow}$ 与下行 aGRAPA 鞅 $E_{k,t}^{\downarrow}$；将红/蓝适当评分差推入 ONS 鞅 $E_t^{\text{SLL}}, E_t^{\text{BS}}$；同步更新各流派 PrPl-EB 置信序列 $\mathcal{C}_t$ 与基于历史可预测标准差估算的下行 Page-CUSUM 统计量 $C_{t,k}$。5. 阶段 5 — 下行安全熔断检查（最高优先级）：若任意流派满足 $E_{k,t}^{\downarrow} \ge 10$ 或 $C_{t,k} \ge 15.27$，或滚动 60 期 $\text{BSS} < -2\%$ 且 $E^{\text{BS}\downarrow} \ge 10$，立刻触发熔断回滚：将权重强制重置为 [0.25, 0.25, 0.25, 0.25]，上调概率温度缩放系数 $\tau$ 向均匀收缩，重置上行 $E^{\uparrow} \leftarrow 1$ 与 CUSUM 归零，写入熔断审计日志并开启 30 期冷却期，跳过阶段 6。6. 阶段 6 — e-BH 门控与强先验收缩调权：若未处于冷却期且有效累计期数 $t_{\text{eff}} \ge 60$，对 $\{E_{1,t}^{\uparrow},\dots,E_{4,t}^{\uparrow}\}$ 执行 e-BH（$\alpha=0.05$）。仅当拒绝数 $k^\star \ge 1$ 且模型整体适当评分未出现下行告警时，解锁激活态，以强零先验收缩（$N_0 = 150$）+ 阻尼 Hedge（$\eta_0 = 0.35$）计算新权重并投影至 [0.15, 0.40] 单纯形；否则无条件锁死均匀权重 [0.25, 0.25, 0.25, 0.25]。7. 阶段 7 — 市场级反拥挤模型增量更新与下期首推规则：用当期公开全国销售额 $S_t$ 与实际一/二等奖注数增量更新市场级泊松反拥挤模型（仅在样本外 Deviance 检验通过时启用）。当系统处于「均匀锁死态」时，下期「首推 1 注」从 20 注中按 2026 规则税后反拥挤期望值 $\text{EV}_{\text{post}}$ 最高选出；仅在「激活加权态」时按「流派权重 × 反拥挤 EV」综合排序选出。8. 阶段 8 — 反偏误 UI 渲染与周期复盘存档：更新首页「累计净现金流、PrPl-EB 置信序列对比带、当前门控状态徽章、月度预算进度条」；每满 50 期自动运行一次静态深度复盘（全量 BCa 聚类自助法区间、10 项结构分布对比、等频可靠性图与一致性误差带）。5.2 完整端到端自动闭环伪代码Pythonimport math

class ClosedLoopAuditEngine:
    def __init__(self, K=4, T_min=60, N0=150.0, eta0=0.35, alpha_gate=0.05,
                 cb_e_thresh=10.0, cb_cusum_k=0.25, cb_cusum_h=15.27, cooldown_len=30):
        self.K = K
        self.T_min, self.N0, self.eta0 = T_min, N0, eta0
        self.alpha_gate = alpha_gate
        self.cb_e_thresh, self.cb_cusum_k, self.cb_cusum_h = cb_e_thresh, cb_cusum_k, cb_cusum_h
        self.cooldown_len = cooldown_len

        self.weights = [1.0 / K] * K
        self.state = "BURNIN_UNIFORM"
        self.cooldown_left = 0
        self.t_eff = 0
        self.temp_scale = 1.0

        prior_var_u = 0.004  # Approx draw-level paired variance of (d_R/6 + 1)/2
        self.e_up = [BettingEProcess(0.5, prior_var_u, "agrapa", direction=+1) for _ in range(K)]
        self.e_dn = [BettingEProcess(0.5, prior_var_u, "agrapa", direction=-1) for _ in range(K)]
        self.cs_diff = [PrPlEBConfidenceSequence(alpha=0.05) for _ in range(K)]
        self.cusum_dn = [0.0] * K
        self.sum_d = [0.0] * K
        self.sum_d_sq = [0.0] * K
        self.prior_sigma_d = 0.12

        self.e_brier_dn = BettingEProcess(0.5, 0.01, "ons", direction=-1)
        self.recent_bss = []
        self.e_user_up = BettingEProcess(0.5, 0.01, "ons", direction=+1)
        self.e_user_dn = BettingEProcess(0.5, 0.01, "ons", direction=-1)

    def _reset_after_circuit_breaker(self):
        self.weights = [1.0 / self.K] * self.K
        self.state = "CIRCUIT_BREAKER_ROLLBACK"
        self.cooldown_left = self.cooldown_len
        self.t_eff = 0
        self.temp_scale = min(10.0, self.temp_scale * 1.5)
        prior_var_u = 0.004
        self.e_up = [BettingEProcess(0.5, prior_var_u, "agrapa", direction=+1) for _ in range(self.K)]
        self.e_dn = [BettingEProcess(0.5, prior_var_u, "agrapa", direction=-1) for _ in range(self.K)]
        self.cusum_dn = [0.0] * self.K
        self.sum_d = [0.0] * self.K
        self.sum_d_sq = [0.0] * self.K
        self.e_brier_dn = BettingEProcess(0.5, 0.01, "ons", direction=-1)

    def on_draw_settled(self, snapshot, draw_result, rng):
        # Step 1: Data & cryptographic snapshot integrity verification
        assert len(draw_result["reds"]) == 6 and 1 <= draw_result["blue"] <= 16
        assert verify_sha256(snapshot["payload"], snapshot["digest"])

        # Step 2: Evaluate all 4 arms under exact draw regime
        ctrl_mean_r = mean_red_hits(snapshot["payload"]["ctrl_20"], draw_result["reds"])
        school_means_r = [
            mean_red_hits(snapshot["payload"]["schools"][k], draw_result["reds"])
            for k in range(self.K)
        ]
        pick_r = ticket_red_hits(snapshot["payload"]["user_pick"], draw_result["reds"])
        unsel_r = mean_red_hits(snapshot["payload"]["unselected_19"], draw_result["reds"])
        u_pick = ((pick_r - unsel_r) / 6.0 + 1.0) / 2.0
        self.e_user_up.update(u_pick)
        self.e_user_dn.update(u_pick)

        # Step 3: Proper scoring rules degradation guard
        bs_red = compute_red_brier(snapshot["payload"]["probs_red"], draw_result["reds"])
        bss_t = 1.0 - bs_red / (54.0 / 11.0)
        self.recent_bss.append(bss_t)
        if len(self.recent_bss) > 60:
            self.recent_bss.pop(0)
        u_bs = min(1.0, max(0.0, ((54.0 / 11.0 - bs_red) / 2.0 + 1.0) / 2.0))
        e_bs_dn_val, _ = self.e_brier_dn.update(u_bs)

        # Step 4: Per-school sequential updates using strictly predictable SD_{t-1}
        e_up_vals, e_dn_vals = [], []
        sigma_d_list = [self.prior_sigma_d] * self.K
        for k in range(self.K):
            if self.t_eff >= 20:
                var_prev = max(1e-5, (self.sum_d_sq[k] - self.sum_d[k]**2 / self.t_eff) / (self.t_eff - 1))
                # Shrink sample variance slightly toward prior_sigma_d^2 for early stability
                sigma_d_list[k] = math.sqrt((self.t_eff * var_prev + 10.0 * self.prior_sigma_d**2) / (self.t_eff + 10.0))

            d_k = (school_means_r[k] - ctrl_mean_r) / 6.0
            u_k = (d_k + 1.0) / 2.0
            eu, _ = self.e_up[k].update(u_k)
            ed, _ = self.e_dn[k].update(u_k)
            self.cs_diff[k].update(u_k)
            e_up_vals.append(eu)
            e_dn_vals.append(ed)

            z_neg = -d_k / max(sigma_d_list[k], 0.05)
            self.cusum_dn[k] = max(0.0, self.cusum_dn[k] + z_neg - self.cb_cusum_k)
            self.sum_d[k] += d_k
            self.sum_d_sq[k] += d_k * d_k

        self.t_eff += 1

        # Step 5: Asymmetric Downside Circuit Breaker (highest priority)
        rolling_bss_bad = (len(self.recent_bss) == 60 and sum(self.recent_bss) / 60.0 < -0.02
                           and e_bs_dn_val >= self.cb_e_thresh)
        if (any(ed >= self.cb_e_thresh for ed in e_dn_vals) or
                any(c >= self.cb_cusum_h for c in self.cusum_dn) or rolling_bss_bad):
            self._reset_after_circuit_breaker()
            return self._build_audit_report(e_up_vals, e_dn_vals, bss_t)

        # Step 6: Cooldown / Burn-in / e-BH Gated Safe Weighting
        if self.cooldown_left > 0:
            self.cooldown_left -= 1
            self.weights = [1.0 / self.K] * self.K
            self.state = "COOLDOWN_UNIFORM"
        elif self.t_eff < self.T_min:
            self.weights = [1.0 / self.K] * self.K
            self.state = "BURNIN_UNIFORM"
        else:
            _, k_star = e_bh_procedure(e_up_vals, alpha=self.alpha_gate)
            if k_star > 0 and e_bs_dn_val < 5.0:
                scores = [
                    self.eta0 * math.sqrt(self.t_eff) * (self.sum_d[k] / (self.t_eff + self.N0))
                    / max(sigma_d_list[k], 0.05)
                    for k in range(self.K)
                ]
                m_s = max(scores)
                w_raw = [math.exp(s - m_s) for s in scores]
                self.weights = project_bounded_simplex(w_raw, w_min=0.15, w_max=0.40)
                self.state = "ACTIVE_WEIGHTED"
            else:
                self.weights = [1.0 / self.K] * self.K
                self.state = "NULL_LOCKED_UNIFORM"

        return self._build_audit_report(e_up_vals, e_dn_vals, bss_t)
6. 样本量 / 功效换算表下表给出在 80% 检验功效（$\beta = 0.20$）、单侧显著性水平 $\alpha = 0.05$、每年 150 期（每周 3 期） 基准下的精确注数、期数与年数换算，并列示双侧检验、4 流派 Holm 多重校正（$\alpha/4 = 0.0125$）、同期 20 注典型聚类（$\bar{k}=2.5$、4 主蓝球）及持续偷看序贯监控（采用代表性 2.05× 安全序贯倍率，位于参数 mSPRT 1.72×–1.81× 与非参数 ONS/aGRAPA 2.13×–2.16× 之间）的综合影响。检验情景与目标提升幅度1 注/期 · 固定期数（单侧 α=0.05）1 注/期 · 固定期数（双侧 α=0.05）1 注/期 · 4 流派 Holm（单侧 α=0.0125）1 注/期 · 序贯偷看（代表倍率 2.05×）20 注/期 · 理想独立（DEFF=1，固定）20 注/期 · 典型聚类（固定）20 注/期 · 典型聚类 + 序贯偷看（真实运行）红球平均命中 +5%(1.091 → 1.145)1,565 期（10.43 年）1,987 期（13.25 年）2,406 期（16.04 年）3,209 期（21.4 年）79 期（0.53 年）505 期（DEFF=6.45）（3.37 年）1,035 期（6.90 年）红球平均命中 +10%(1.091 → 1.200)392 期（2.61 年）497 期（3.31 年）602 期（4.01 年）804 期（5.4 年）20 期（0.13 年）127 期（DEFF=6.45）（0.85 年）260 期（1.73 年）任一奖中奖率 +5%（常规期 6.71% → 7.04%）34,920 期（232.80 年）44,255 期（295.03 年）53,527 期（356.85 年）71,586 期（477.2 年）1,746 期（11.64 年）6,653 期（DEFF=3.81）（44.35 年）13,638 期（90.92 年）任一奖中奖率 +10%（常规期 6.71% → 7.38%）8,861 期（59.07 年）11,211 期（74.74 年）13,544 期（90.29 年）18,166 期（121.1 年）444 期（2.96 年）1,689 期（DEFF=3.81）（11.26 年）3,461 期（23.07 年）任一奖中奖率 +5%（福运期 11.66% → 12.24%）19,006 期（126.71 年）24,090 期（160.60 年）29,139 期（194.26 年）38,963 期（259.8 年）951 期（6.34 年）3,317 期（DEFF=3.49）（22.11 年）6,799 期（45.33 年）任一奖中奖率 +10%（福运期 11.66% → 12.83%）4,818 期（32.12 年）6,097 期（40.65 年）7,367 期（49.11 年）9,877 期（65.8 年）241 期（1.61 年）841 期（DEFF=3.49）（5.61 年）1,724 期（11.49 年）在工程部署层面，若将 20 注推荐中的蓝球主动分散至 10 个不同号码（常规期 $\text{DEFF}_W \approx 0.82$、福运期 $\text{DEFF}_W \approx 1.38$），可把常规期中奖率检验所需时间压缩约 78%（但检出 +5% 仍需约 20 年）。若采用参数单侧 mSPRT 替代非参数下注鞅，样本量膨胀可从 2.13×–2.16× 降至约 1.72×，但须承受非正态有限样本的近似风险。此外，对 4 流派同步实施 e-BH 多重门控需额外付出约 1.5× 门槛成本，意味着在无重大物理摇奖偏差的现实条件下，闭环引擎应长期稳定停留在「均匀权重锁死态」。7. 风险与局限国内组合级选号分布数据缺口（未核实项）：中国福利彩票发行管理中心未向公众开放双色球全市场组合级投注分布。本系统依据全国历期销售额与实际一/二等奖注数拟合的泊松/负二项回归属于间接代理估计：由于二等奖不含蓝球且一等奖单期注数稀少，双色球各蓝球号码的全国精确拥挤弹性在公开学术文献中属于「未核实」，短期只能结合一等奖稀疏数据与华语数字偏好先验（如回避 8、7 及上期重蓝）做保守正则化估计。此外，随着机选比例上升及反拥挤观念普及，热门与冷门组合的期望奖金差会随时间向均值温和收敛（Ziemba 在加拿大 6/49 后期亦观测到类似学习效应）。阶段性派奖与临时规则扰动：除常态 15 亿/3 亿双门槛福运期外，中福彩中心仍可能不定期开展全国派奖活动（例如 2026 年 11 月第 2026128 期启动的 12 亿元派奖，含二等奖特别奖 3.6 亿元及六等奖翻番奖 8.4 亿元，且限定「单票金额 ≥20 元」方可享受）。此类促销门槛会显著扭曲单票与多倍票的理论回报率，快照数据结构必须预留 promo_rule_id 与 extra_prize_table 字段，否则派奖期间的 ROI 偏差会被错误计入模型表现。历史 Walk-Forward 回测中的隐性数据窥探：即便现有系统具备 Walk-Forward 回测，若流派因子、超参数或宏观结构过滤区间在研发阶段已经参考过 2003–2026 年历史数据，历史回测仍会残留选择偏误。唯有自期前加密快照启用之后的纯未来实盘序列（Prequential Out-of-Sample, Dawid 1984）构成严格无偏样本。序贯下注鞅的保守性与小样本宽带体验：非参数 aGRAPA / ONS 下注鞅与 PrPl-EB 置信序列为换取无分布假设与无限偷看安全，付出约 2× 样本量代价；在运行前 30–60 期时置信序列显著宽于固定样本区间，界面必须明确传达「宽区间代表彩票本身的客观高方差，而非算法错误」。本地软件防沉迷的边界局限：虽然个性化透明反馈与事前预算承诺在实证中能有效降低多数参与者的盲目投入，但对于高风险失控人群，本地自设软限制仍可能被手动重置或卸载（Ladouceur et al. 2012）。本系统必须始终定位于「统计学实证验证与理性娱乐记账工具」，严禁任何形式的盈利预期暗示。8. 参考文献列表（含链接）官方规则与税收政策文件财政部：《财政部关于中国福利彩票发行管理中心变更中国福利彩票双色球游戏规则的审批意见》（财综〔2025〕50号，2025年12月30日批复，自第2026014期起施行）。链接：https://xinwen.bjd.com.cn/content/s6969f49de4b0cd719e9c39ab.html ；https://finance.sina.com.cn/roll/2026-01-16/doc-inhhnzaw0669237.shtml?froms=ggmp中国福利彩票发行管理中心：《中国福利彩票双色球游戏规则》（2026年新版，含第十四条至第三十条设奖、特别规定、福运奖、总额封顶与保底条款）及 2026 年派奖公告。链接：https://www.zhcw.com/c/2019-08-15/557266.shtml ；http://mzj.gz.gov.cn/gzfcw/csxw/content/post_10707293.html ；https://news.bjd.com.cn/2026/04/29/11717926.shtml ；https://www.swlc.net.cn/article/7dfedb26-a822-4479-8e91-e7b72d8afcbe.html财政部、税务总局、民政部、体育总局：《关于彩票兑奖与适用税法有关口径的公告》（2024年第12号）。链接：http://www.news.cn/20240816/88d4f76b65394991a38256cc903da8b2/c.html ；http://beijing.chinatax.gov.cn/bjswj/c104581/202409/cabb9ef8883c4d379723165835b36cb9.shtml统计推断、聚类相关、置信区间与多重比较Kish, L. (1965). Survey Sampling. New York: John Wiley & Sons. （设计效应与有效样本量综述：https://pmc.ncbi.nlm.nih.gov/articles/PMC10426793/ ；https://cran.r-universe.dev/articles/PracTools/Design-effects.html ）Cameron, A. C., & Miller, D. L. (2015). A Practitioner's Guide to Cluster-Robust Inference. Journal of Human Resources, 50(2), 317–372. https://www.scirp.org/reference/referencespapers?referenceid=2300030Wilson, E. B. (1927). Probable inference, the law of succession, and statistical inference. Journal of the American Statistical Association, 22(158), 209–212. （评述见：https://www.uvm.edu/~rsingle/stat380/F04/possible/Agresti+Coull-Amstat-1998_ApproxVsExactCIfoP.pdf ）Agresti, A., & Coull, B. A. (1998). Approximate is better than "exact" for interval estimation of binomial proportions. The American Statistician, 52(2), 119–126. https://www.uvm.edu/~rsingle/stat380/F04/possible/Agresti+Coull-Amstat-1998_ApproxVsExactCIfoP.pdfBrown, L. D., Cai, T. T., & DasGupta, A. (2001). Interval Estimation for a Binomial Proportion. Statistical Science, 16(2), 101–133. https://projecteuclid.org/journals/statistical-science/volume-16/issue-2/Interval-Estimation-for-a-Binomial-Proportion/10.1214/ss/1009213286.fullField, C. A., & Welsh, A. H. (2007). Bootstrapping clustered data. Journal of the Royal Statistical Society: Series B, 69(3), 369–390. https://ideas.repec.org/a/bla/jorssb/v69y2007i3p369-390.htmlJoe, H. (1993). Tests of uniformity for sets of lotto numbers. Statistics & Probability Letters, 16(3), 181–188. https://ideas.repec.org/a/eee/stapro/v16y1993i3p181-188.htmlBoland, P. J., & Pawitan, Y. (1999). Trying To Be Random in Selecting Numbers for Lotto. Journal of Statistics Education, 7(3). https://www.tandfonline.com/doi/abs/10.1080/10691898.1999.12131278Diebold, F. X., & Mariano, R. S. (1995). Comparing Predictive Accuracy. Journal of Business & Economic Statistics, 13(3), 253–263. https://econpapers.repec.org/RePEc:bes:jnlbes:v:13:y:1995:i:3:p:253-63Bates, D., Mächler, M., Bolker, B., & Walker, S. (2015). Fitting Linear Mixed-Effects Models Using lme4. Journal of Statistical Software, 67(1), 1–48. https://www.jstatsoft.org/article/view/v067i01Good, P. I. (2005). Permutation, Parametric, and Bootstrap Tests of Hypotheses (3rd ed.). Springer. https://www.scirp.org/reference/referencespapers?referenceid=2932775Phipson, B., & Smyth, G. K. (2010). Permutation P-values Should Never Be Zero: Calculating Exact P-values When Permutations Are Randomly Drawn. Statistical Applications in Genetics and Molecular Biology, 9(1), Article 39. https://pmc.ncbi.nlm.nih.gov/articles/PMC5035472/Holm, S. (1979). A Simple Sequentially Rejective Multiple Test Procedure. Scandinavian Journal of Statistics, 6(2), 65–70. https://www.cogn-iq.org/references/cqr-7hfhgp7vac/Benjamini, Y., & Hochberg, Y. (1995). Controlling the False Discovery Rate: A Practical and Powerful Approach to Multiple Testing. Journal of the Royal Statistical Society: Series B, 57(1), 289–300. https://academic.oup.com/jrsssb/article/57/1/289/7035855Wang, R., & Ramdas, A. (2022). False discovery rate control with e-values. Journal of the Royal Statistical Society: Series B, 84(3), 822–852. https://academic.oup.com/jrsssb/article/84/3/822/7056146概率预测、校准与离散/多变量 PITDawid, A. P. (1984). Present Position and Potential Developments: Some Personal Views: Statistical Theory: The Prequential Approach. Journal of the Royal Statistical Society: Series A, 147(2), 278–292. https://pmc.ncbi.nlm.nih.gov/articles/PMC2898163/Murphy, A. H. (1973). A New Vector Partition of the Probability Score. Journal of Applied Meteorology, 12(4), 595–600. https://journals.ametsoc.org/view/journals/apme/12/4/1520-0450_1973_012_0595_anvpot_2_0_co_2.xmlDiebold, F. X., Gunther, T. A., & Tay, A. S. (1998). Evaluating Density Forecasts with Applications to Financial Risk Management. International Economic Review, 39(4), 863–883. https://ink.library.smu.edu.sg/soe_research/69/Diebold, F. X., Hahn, J., & Tay, A. S. (1999). Multivariate Density Forecast Evaluation and Calibration in Financial Risk Management (基于 Rosenblatt 1952 变换的多变量 PIT 综述). https://arxiv.org/pdf/1801.10251Hamill, T. M. (2001). Interpretation of Rank Histograms for Verifying Ensemble Forecasts. Monthly Weather Review, 129(3), 550–560. https://scores.readthedocs.io/en/stable/tutorials/Rank_Histogram.htmlGneiting, T., & Raftery, A. E. (2007). Strictly Proper Scoring Rules, Prediction, and Estimation. Journal of the American Statistical Association, 102(477), 359–378. https://sites.stat.washington.edu/raftery/Research/PDF/Gneiting2007jasa.pdfGneiting, T., Balabdaoui, F., & Raftery, A. E. (2007). Probabilistic forecasts, calibration and sharpness. Journal of the Royal Statistical Society: Series B, 69(2), 243–268. https://sites.stat.washington.edu/raftery/Research/PDF/Gneiting2007jrssb.pdfBröcker, J., & Smith, L. A. (2007). Increasing the Reliability of Reliability Diagrams. Weather and Forecasting, 22(3), 651–661. https://journals.ametsoc.org/view/journals/wefo/22/3/waf993_1.xmlCzado, C., Gneiting, T., & Held, L. (2009). Predictive Model Assessment for Count Data. Biometrics, 65(4), 1254–1261. https://academic.oup.com/biometrics/article/65/4/1254/7333505Guo, C., Pleiss, G., Sun, Y., & Weinberger, K. Q. (2017). On Calibration of Modern Neural Networks. Proceedings of ICML 2017, PMLR 70, 1321–1330. https://proceedings.mlr.press/v70/guo17a.html序贯检验、安全任意时刻有效推断与在线学习Wald, A. (1945). Sequential Tests of Statistical Hypotheses. The Annals of Mathematical Statistics, 16(2), 117–186. https://projecteuclid.org/journals/annals-of-mathematical-statistics/volume-16/issue-2/Sequential-Tests-of-Statistical-Hypotheses/10.1214/aoms/1177731118.fullPage, E. S. (1954). Continuous Inspection Schemes. Biometrika, 41(1–2), 100–115. https://www.scirp.org/reference/referencespapers?referenceid=1853242Lan, K. K. G., & DeMets, D. L. (1983). Discrete Sequential Boundaries for Clinical Trials. Biometrika, 70(3), 659–663. https://eclass.uoa.gr/modules/document/file.php/MATH301/PracticalSession3/Lan_DeMets_1983.pdfShafer, G. (2021). Testing by betting: A strategy for statistical and scientific communication. Journal of the Royal Statistical Society: Series A, 184(2), 407–431. https://pmc.ncbi.nlm.nih.gov/articles/PMC9587381/Howard, S. R., Ramdas, A., McAuliffe, J., & Sekhon, J. (2021). Time-uniform, nonparametric, nonasymptotic confidence sequences. The Annals of Statistics, 49(2), 1055–1080. https://arxiv.org/abs/1810.08240Vovk, V., & Wang, R. (2021). E-values: Calibration, combination, and applications. The Annals of Statistics, 49(3), 1736–1754. https://arxiv.org/abs/1912.06116Johari, R., Koomen, P., Pekelis, L., & Walsh, D. (2022). Always Valid Inference: Continuous Monitoring of A/B Tests. Operations Research, 70(3), 1806–1821. https://pubsonline.informs.org/doi/10.1287/opre.2021.2135Ramdas, A., Grünwald, P., Vovk, V., & Shafer, G. (2023). Game-Theoretic Statistics and Safe Anytime-Valid Inference. Statistical Science, 38(4), 576–601. https://arxiv.org/abs/2210.01948Orabona, F., & Jun, K.-S. (2024). Tight Concentrations and Confidence Sequences from the Regret of Universal Portfolio. IEEE Transactions on Information Theory, 70(1), 436–455. https://www.researchgate.net/publication/375573504_Tight_Concentrations_and_Confidence_Sequences_from_the_Regret_of_Universal_PortfolioWaudby-Smith, I., & Ramdas, A. (2024). Estimating means of bounded random variables by betting. Journal of the Royal Statistical Society: Series B, 86(1), 1–27. https://academic.oup.com/jrsssb/article-abstract/86/1/1/7043257 ；arXiv 预印本：https://arxiv.org/abs/2010.09686Grünwald, P., de Heide, R., & Koolen, W. (2024). Safe Testing. Journal of the Royal Statistical Society: Series B, 86(5), 1091–1128. https://ir.cwi.nl/pub/34779Choe, Y. J., & Ramdas, A. (2024). Comparing Sequential Forecasters. Operations Research, 72(4), 1368–1387. https://ideas.repec.org/a/inm/oropre/v72y2024i4p1368-1387.htmlEfron, B., & Morris, C. (1975). Data Analysis Using Stein's Estimator and Its Generalizations. Journal of the American Statistical Association, 70(350), 311–319. https://jhanley.biostat.mcgill.ca/bios602/MultilevelData/EfronMorrisJASA1975.pdfMorris, C. N. (1983). Parametric Empirical Bayes Inference: Theory and Applications. Journal of the American Statistical Association, 78(381), 47–55. （见经验贝叶斯老虎机评述：https://arxiv.org/html/1904.12918v1 ）Freund, Y., & Schapire, R. E. (1997). A Decision-Theoretic Generalization of On-Line Learning and an Application to Boosting. Journal of Computer and System Sciences, 55(1), 119–139. https://www.face-rec.org/algorithms/Boosting-Ensemble/decision-theoretic_generalization.pdfCesa-Bianchi, N., & Lugosi, G. (2006). Prediction, Learning, and Games. Cambridge University Press. https://www.cambridge.org/core/books/prediction-learning-and-games/A05C9F6ABC752FAB8954C885D0065C8FGelman, A., Carlin, J. B., Stern, H. S., Dunson, D. B., Vehtari, A., & Rubin, D. B. (2013). Bayesian Data Analysis (3rd ed.). Chapman & Hall/CRC. （见引注：https://arxiv.org/html/2601.20043v2 ）Wu, Y., Shariff, R., Lattimore, T., & Szepesvári, C. (2016). Conservative Bandits. Proceedings of ICML 2016, PMLR 48, 1254–1262. https://arxiv.org/abs/1602.04282Kazerouni, A., Ghavamzadeh, M., Abbasi-Yadkori, Y., & Van Roy, B. (2017). Conservative Contextual Linear Bandits. Advances in Neural Information Processing Systems (NeurIPS), 30, 3913–3922. https://papers.nips.cc/paper/6980-conservative-contextual-linear-banditsRusso, D. J., Van Roy, B., Kazerouni, A., Osband, I., & Wen, Z. (2018). A Tutorial on Thompson Sampling. Foundations and Trends in Machine Learning, 11(1), 1–96. https://arxiv.org/abs/1707.02038Lattimore, T., & Szepesvári, C. (2020). Bandit Algorithms. Cambridge University Press. https://www.cambridge.org/core/books/bandit-algorithms/8E39FD004E6CE036680F90DD0C6F09FC彩票反大众拥挤经济学、行为偏误与资金管理Ziemba, W. T., Brumelle, S. L., Gautier, A., & Schwartz, S. L. (1986). Dr. Z's 6/49 Lotto Guidebook. Dr. Z Investments. （核心发现转引见：https://isl.stanford.edu/~cover/papers/paper91.pdf ；https://arxiv.org/html/1801.02959v1 ）Stern, H., & Cover, T. M. (1989). Maximum Entropy and the Lottery. Journal of the American Statistical Association, 84(408), 980–985. https://isl.stanford.edu/~cover/papers/paper91.pdfClotfelter, C. T., & Cook, P. J. (1990). On the Economics of State Lotteries. Journal of Economic Perspectives, 4(4), 105–119. https://www.researchgate.net/publication/4730780_On_the_Economics_of_State_LotteriesCook, P. J., & Clotfelter, C. T. (1993). The Peculiar Scale Economies of Lotto. American Economic Review, 83(3), 634–643. https://www.researchgate.net/publication/4733458_The_Peculiar_Scale_Economies_of_LottoClotfelter, C. T., & Cook, P. J. (1993). The "Gambler's Fallacy" in Lottery Play. Management Science, 39(12), 1521–1525. https://www.researchgate.net/publication/5191744_The_Gambler's_Fallacy_in_Lottery_PlayTerrell, D. (1994). A Test of the Gambler's Fallacy: Evidence from Pari-Mutuel Games. Journal of Risk and Uncertainty, 8(3), 309–317. （见引述：https://www.cambridge.org/core/journals/judgment-and-decision-making/article/longitudinal-analysis-of-the-hot-hand-and-gamblers-fallacy-biases/FB70687B0F8B2C92B83DB439BA7DB500 ）Haigh, J. (1997). The Statistics of the National Lottery. Journal of the Royal Statistical Society: Series A, 160(2), 187–206. https://academic.oup.com/jrsssa/article-abstract/160/2/187/7102439Henze, N. (1997). A statistical and probabilistic analysis of popular lottery tickets. Statistica Neerlandica, 51(2), 155–163. https://ideas.repec.org/a/bla/stanee/v51y1997i2p155-163.htmlPapachristou, G., & Karamanis, D. (1998). Investigating efficiency in betting markets: Evidence from the Greek 6/49 Lotto. Journal of Banking & Finance, 22(12), 1597–1615. https://ideas.repec.org/e/c/pcl34.htmlSimon, J. (1998/1999). An Analysis of the Distribution of Combinations Chosen by UK National Lottery Players. Journal of Risk and Uncertainty, 17(3), 243–276. https://ideas.repec.org/p/hcx/wpaper/1110.htmlFarrell, L., Hartley, R., Lanot, G., & Walker, I. (2000). The Demand for Lotto: The Role of Conscious Selection. Journal of Business & Economic Statistics, 18(2), 228–241. https://www.tandfonline.com/doi/pdf/10.1080/07350015.2000.10524865Oster, E. (2004). Are All Lotteries Regressive? Evidence from the Powerball. National Tax Journal, 57(2), 179–187. https://ideas.repec.org/p/hcx/wpaper/1109.htmlRoger, P., & Broihanne, M.-H. (2007). Efficiency of Betting Markets and Rationality of Players: Evidence from the French 6/49 Lotto. Journal of Applied Statistics, 34(6), 645–662. https://ideas.repec.org/a/taf/japsta/v34y2007i6p645-662.htmlBaker, R. D., & McHale, I. G. (2009). Modelling the Probability Distribution of Prize Winnings in the UK National Lottery: Consequences of Conscious Selection. Journal of the Royal Statistical Society: Series A, 172(4), 813–834. https://academic.oup.com/jrsssa/article-abstract/172/4/813/7084574Chou, M. C., Kong, Q., Teo, C. P., Wang, Z., & Zheng, H. (2009). Benford's Law and Number Selection in Fixed-Odds Numbers Game. Journal of Gambling Studies, 25(4), 503–521. https://pmc.ncbi.nlm.nih.gov/articles/PMC5504535/Grote, K. R., & Matheson, V. A. (2012). The Economics of Lotteries: A Survey of the Literature. https://stoppredatorygambling.org/wp-content/uploads/2014/06/2012-The-Economics-of-Lotteries-A-Survey-of-the-Literature-2-20-2012.pdfDe Paola, M., & Scoppa, V. (2014). Media exposure and individual choices: Evidence from lottery players. Economic Modelling, 38, 385–391. https://ideas.repec.org/p/iza/izadps/dp5675.htmlSuetens, S., Galbo-Jørgensen, C. B., & Tyran, J.-R. (2016). Predicting Lotto Numbers: A Natural Experiment on the Gambler's Fallacy and the Hot-Hand Fallacy. Journal of the European Economic Association, 14(3), 584–607. https://ucrisportal.univie.ac.at/en/publications/predicting-lotto-numbers-a-natural-experiment-on-the-gamblers-fal/Wang, T. V., Potter van Loon, R. J. D., van den Assem, M. J., & van Dolder, D. (2016). Number preferences in lotteries. Judgment and Decision Making, 11(3), 243–259. https://ideas.repec.org/p/feb/natura/00693.html李刚、韩辰、昂歌尔 (2018). 中国体育彩票排列三的有意择号指数构建与国际比较. 《上海体育学院学报》, 42(6), 42–50, 97. https://shtyxyxb.xml-journal.net/cn/article/doi/10.16099/j.sus.2018.06.007Kong, Q., Granic, G. D., Lambert, N. S., & Teo, C. P. (2020). Judgment Error in Lottery Play: When the Hot Hand Meets the Gambler's Fallacy. Management Science, 66(2), 844–862. https://pubsonline.informs.org/doi/10.1287/mnsc.2018.3233Polin, B. A., Ben Isaac, E., & Aharon, I. (2021). Patterns in manually selected numbers in the Israeli lottery. Judgment and Decision Making, 16(4), 1039–1059. https://www.cambridge.org/core/journals/judgment-and-decision-making/article/patterns-in-manually-selected-numbers-in-the-israeli-lottery/F7167C1DD46E4876DAFCDDD6CE8F238CChew, S. H., & Liu, H. (2021). Adversity-hope hypothesis: Air pollution raises lottery demand in China (含双色球 753 期销量实证统计). Journal of Risk and Uncertainty. https://www.researchgate.net/publication/350216092_Adversity-Hope_Hypothesis_Air_Pollution_Raises_Lottery_Demand_in_ChinaTversky, A., & Kahneman, D. (1971). Belief in the law of small numbers. Psychological Bulletin, 76(2), 105–110. http://stats.org.uk/statistical-inference/TverskyKahneman1971.pdfLanger, E. J. (1975). The Illusion of Control. Journal of Personality and Social Psychology, 32(2), 311–328. https://www.scirp.org/reference/referencespapers?referenceid=1790800Gilovich, T. (1983). Biased evaluation and persistence in gambling. Journal of Personality and Social Psychology, 44(6), 1110–1126. https://www.ailun.it/so/so/docenti/gilovich.shtmlReid, R. L. (1986). The psychology of the near miss. Journal of Gambling Behavior, 2, 32–39. https://www.ncbi.nlm.nih.gov/books/NBK230627/Rogers, P. (1998). The Cognitive Psychology of Lottery Gambling: A Theoretical Review. Journal of Gambling Studies, 14(2), 111–134. https://pubmed.ncbi.nlm.nih.gov/12766438/Nickerson, R. S. (1998). Confirmation Bias: A Ubiquitous Phenomenon in Many Guises. Review of General Psychology, 2(2), 175–220. https://www.researchgate.net/publication/280685490_Confirmation_Bias_A_Ubiquitous_Phenomenon_in_Many_GuisesToneatto, T. (1999). Cognitive psychopathology of problem gambling. Substance Use & Misuse, 34(11), 1593–1604. https://pmc.ncbi.nlm.nih.gov/articles/PMC11955261/Delfabbro, P. H. (2004). The stubborn logic of regular gamblers: Obstacles and dilemmas in cognitive gambling research. Journal of Gambling Studies, 20(1), 1–21. https://gamblingharmsupport.sa.gov.au/__data/assets/pdf_file/0018/164115/Identifying-problem-gamblers-in-gambling-venues-final-report-2007.pdfClark, L., Lawrence, A. J., Astley-Jones, F., & Gray, N. (2009). Gambling Near-Misses Enhance Motivation to Gamble and Recruit Win-Related Brain Circuitry. Neuron, 61(3), 481–490. https://pubmed.ncbi.nlm.nih.gov/19217383/Monaghan, S. M., & Blaszczynski, A. (2010) & Wohl, M. J. A., Christie, K. L., Matheson, K., & Anisman, H. (2010). Responsible gambling pop-up messages & animation-based education. （综述与引用见：https://pmc.ncbi.nlm.nih.gov/articles/PMC4585278/ ；https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2016.01875/full ）Ladouceur, R., Blaszczynski, A., & Lalande, D. R. (2012). Pre-commitment in gambling: A review of the empirical evidence. International Gambling Studies, 12(2), 215–230. https://www.researchgate.net/publication/254297181_Pre-commitment_in_gambling_a_review_of_the_empirical_evidenceAuer, M. M., & Griffiths, M. D. (2015/2016). Personalized behavioral feedback for online gamblers. Journal of Gambling Studies / Frontiers in Psychology, 7, 1875. https://pmc.ncbi.nlm.nih.gov/articles/PMC4585278/ ；https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2016.01875/fullStange, M., Graydon, C., & Dixon, M. J. (2017). Increased Urge to Gamble Following Near-Miss Outcomes May Drive Purchasing Behaviour in Scratch Card Gambling. Journal of Gambling Studies, 33(3), 865–881. https://pmc.ncbi.nlm.nih.gov/articles/PMC5579302/Miller, J. B., & Sanjurjo, A. (2018). Surprised by the Hot Hand Fallacy? A Truth in the Law of Small Numbers. Econometrica, 86(6), 2019–2047. https://arxiv.org/abs/1902.01265Kelly, J. L., Jr. (1956). A New Interpretation of Information Rate. Bell System Technical Journal, 35(4), 917–926. https://archive.org/details/bstj35-4-917Feller, W. (1968). An Introduction to Probability Theory and Its Applications (Vol. 1, 3rd ed.) & Ethier, S. N. (2010). The Doctrine of Chances: Probabilistic Aspects of Gambling. Springer. （见引注：https://projecteuclid.org/journals/statistical-science/volume-37/issue-3/Gamblers-Ruin-and-the-ICM/10.1214/21-STS826.pdf ）Thorp, E. O. (2006/2011) & MacLean, L. C., Thorp, E. O., & Ziemba, W. T. (2011). The Kelly Capital Growth Investment Criterion: Theory and Practice. World Scientific. https://ideas.repec.org/h/wsi/wschap/9789814293501_0054.htmlLockwood, B. B., Allcott, H., Taubinsky, D., & Sial, A. (2024). Lotteries: Behavioral Welfare Economics and Optimal Design. Review of Economic Studies, 92(4), 2578–2611. https://academic.oup.com/restud/article/92/4/2578/7738012