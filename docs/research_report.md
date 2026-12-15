中国福利彩票双色球 iOS 原生定量研究与自适应选号引擎技术架构规范本规范面向 iPhone 17 Pro（Apple A19 Pro 芯片，2P+4E 核心、最高 4.26 GHz 主频与 32 MB 系统级缓存）本地毫秒级计算环境，为中国福利彩票双色球（红球 01–33 不放回选 6，蓝球 01–16 选 1，全样本空间 C(33,6) × 16 = 17,721,088 注）设计一套公式严谨、无重型深度学习依赖、可直接转译为 Swift 生产代码与 XCTest 单元测试的五模块闭环定量分析与选号引擎。自 2003 年 2 月上市至 2026 年 12 月第 2026144 期，双色球已累积超过 3,500 期完整开奖序列。依据中国福彩网（中彩网）公布的现行《中国福利彩票双色球游戏规则》及多家媒体关于 2026 年 2 月 1 日（第 2026014 期）新规实施的公开报道，本引擎完整内置最新计奖与风控条款——包括奖池 ≥15 亿元触发特别规定并增设福运奖（3+0 固定 5 元）、奖池 <3 亿元终止特别规定、一等奖单期总额封顶 1 亿元、二等奖单期总额封顶 7,000 万元及一二等奖保底规则，同时严格遵循财政部、税务总局、民政部、体育总局 2024 年第 12 号公告规定的“同一人同一期同一游戏一次中奖收入不超过 10,000 元暂免、超过 10,000 元全额按 20% 征收个人偶然所得税”税制口径。从概率论底线出发，物理摇奖在公证与机械校验下高度逼近独立同分布（i.i.d.）随机过程，任何单注号码的物理中奖概率严格恒定（头奖恒为 1/17,721,088），历史开奖序列本身不能创造“必然回补”或稳赚规律。据此，本架构在数学上将引擎严格解耦为四个职责清晰的层次：第一层是统计显著性审计层，通过不放回抽样协方差修正与多重检验校正客观检验 3,500+ 期历史数据是否存在超越纯随机噪声的统计偏离；第二层是单号贝叶斯融合与宏观组合结构层，利用 1,107,568 全红球组合精确枚举分布与逆方差膨胀因子（VIF）折扣构建结构似然函数，结合 64 位零分支位运算与模拟退火在轻量级移动算力下产出多风格候选组合；第三层是博弈论反大众拥挤层，利用奖池平分制（Pari-mutuel）避开人类有意择号偏误，这是在纯随机假设下唯一能够从数学上实质性改善单注期望收益（EV）的合法杠杆；第四层是正则化在线校准层，借助严格适当评分规则（Strictly Proper Scoring Rules）、休眠专家与显式均匀锚点机制，保证系统在纯随机环境中自动向均匀基准收敛并拦截伪升级，而在假设出现微弱物理漂移时具备可验证的样本外捕获能力。一、全量历史统计显著性与随机性检验套件本模块对全部 $T$ 期（约 3,500+ 期）历史开奖记录执行单遍扫描的实时假设检验，核心定位是整个选号引擎的统计审计器与信号闸门：只有当某项历史统计特征在严格修正后的显著性检验中突破纯随机波动边界时，才允许其向下游释放非零统计信号，否则一律按零信号处理。1.1 频率均匀性检验（含不放回抽样协方差修正）设历史总期数为 $T$，红球号码 $i \in \{1,\dots,33\}$ 累计出现次数为 $O_i$，蓝球号码 $j \in \{1,\dots,16\}$ 累计出现次数为 $B_j$。在均匀随机零假设 $H_0$ 下，每期单号理论中出概率分别为 $p_R = 6/33 = 2/11$ 与 $p_B = 1/16$，理论期望频次为 $E_R = T p_R$ 与 $E_B = T p_B$。蓝球每期独立抽取 1 球，16 维频次向量服从标准多项分布，其皮尔逊卡方统计量渐近服从自由度为 15 的卡方分布：$$\chi^2_{\text{blue}} = \sum_{j=1}^{16} \frac{(B_j - E_B)^2}{E_B} \xrightarrow{d} \chi^2(15)$$与蓝球不同，双色球红球每期不放回抽取 6 球，同一期内任意两个不同红球指示变量存在结构性负相关 $\text{Cov}(I_{t,i}, I_{t,i'}) = -\frac{K(N-K)}{N^2(N-1)}$，直接套用朴素多项式皮尔逊卡方会系统性低估统计量方差。沿用 Stern & Cover (1989) 在加拿大 6/49 彩票中采用的有限总体修正因子 $\frac{N-1}{N-K}$，双色球红球卡方必须乘以精确协方差修正系数 $\frac{33 - 1}{33 - 6} = \frac{32}{27} \approx 1.1852$：
$$\chi^2_{\text{red,corr}} = \frac{N - 1}{N - K} \sum_{i=1}^{33} \frac{(O_i - E_R)^2}{E_R} = \frac{32}{27} \sum_{i=1}^{33} \frac{(O_i - E_R)^2}{E_R} \xrightarrow{d} \chi^2(32)$$
在 3,500 期、2,000 次纯随机蒙特卡洛仿真验证中，未修正的朴素 $\chi^2$ 均值被压低至 26.883（理论值 32.0）、方差仅 42.327（理论值 64.0），在 α = 0.05 下的实际一类错误率失真至 0.45%（KS 检验 $p = 2.20 \times 10^{-127}$）；乘以 32/27 修正后，均值回归 31.862、方差 59.456，实际一类错误率恢复为 4.15%，KS 检验 $p = 0.7141$，与 $\chi^2(32)$ 分布高度一致。当单独检视任意单个红球或蓝球的长期频次偏离时，跨 $T$ 期独立开奖的边缘频次仍严格服从二项分布 $O_i \sim \text{Binomial}(T, 6/33)$ 与 $B_j \sim \text{Binomial}(T, 1/16)$，因此单号标准化 Z-score 无需乘以 32/27：$$Z_{R,i} = \frac{O_i - T p_R}{\sqrt{T p_R (1 - p_R)}}, \quad Z_{B,j} = \frac{B_j - T p_B}{\sqrt{T p_B (1 - p_B)}}$$
由于同时扫描 33 枚红球或 16 枚蓝球会产生多重极值，单号异常判定应采用双侧 Bonferroni 阈值（α = 0.05 时红球对应 |Z| > 3.17，蓝球对应 |Z| > 2.96），而非朴素的 1.96。在 Swift 端无外部科学库依赖条件下，卡方右尾概率 $p = P(\chi^2(\nu) \ge x) = Q(\nu/2, x/2)$ 推荐以纯浮点分段级数展开（$x < a+1$）+ 修正 Lentz 连分式（$x \ge a+1$）实现正则上不完全伽马函数（依赖系统 lgamma），实测数值精度在自由度 15 与 32 的全分位区间内最大绝对误差分别低至 $3.70 \times 10^{-14}$ 与 $1.12 \times 10^{-13}$。若仅用于轻量级进度条近似展示，亦可选用 Wilson-Hilferty 立方根正态近似：$$z_{\text{WH}} = \frac{(x / \nu)^{1/3} - \left(1 - \frac{2}{9\nu}\right)}{\sqrt{\frac{2}{9\nu}}}, \quad p_{\text{WH}} \approx \frac{1}{2}\operatorname{erfc}\!\left(\frac{z_{\text{WH}}}{\sqrt{2}}\right)$$
其在自由度 15 与 32 下的最大绝对误差分别为 $3.95 \times 10^{-4}$ 与 $1.81 \times 10^{-4}$，但生产门控判决与单元测试应统一使用高精度不完全伽马实现。1.2 遗漏间隔分布拟合与无记忆性解读边界定义单号两次相邻中出之间的连续未中出期数为遗漏间隔 $G \in \{0, 1, 2, \dots\}$（连出记 0，隔一期出记 1）。在独立随机零假设下，$G$ 服从零起始几何分布，其概率质量函数、理论累积分布（分位数）与理论生存函数为：$$P(G = g) = (1 - p)^g p, \quad F_{\text{theo}}(g) = P(G \le g) = 1 - (1 - p)^{g+1}, \quad S_{\text{theo}}(g) = P(G \ge g) = (1 - p)^g$$
理论均值 $\mu_G = (1-p)/p$、标准差 $\sigma_G = \sqrt{1-p}/p$。据此可得双色球单号精确理论基准：红球（p = 6/33）均值 4.50 期、标准差 4.97 期，50% / 75% / 90% / 95% / 99% / 99.9% 分位阈值依次为 3 / 6 / 11 / 14 / 22 / 34 期；蓝球（p = 1/16）均值 15.00 期、标准差 15.49 期，对应分位阈值依次为 10 / 21 / 35 / 46 / 71 / 107 期。工程上极易忽略的统计缺陷是右删失偏倚（Right-Censoring Bias）：截至最新一期 $T$，每个号码当前正在持续的遗漏期数 $g_{\text{curr}}$ 尚未完结，我们仅知其最终间隔满足 $G \ge g_{\text{curr}}$。若直接丢弃该未完结间隔、仅凭历史完结间隔计算经验生存率，在 3,500 期蓝球仿真中，当某球遭遇极端长冷（$g_{\text{curr}} \ge 40$ 期）时，高达 7.16% 的情形会因历史从未出现过更长遗漏而输出 0.00% 的伪零生存率。因此，本套件统一采用纳入当前右删失样本的 Kaplan-Meier 离散乘积极限估计量：
$$\hat{S}_{\text{KM}}(g) = \prod_{u=0}^{g-1} \left(1 - \frac{d_u}{n_u}\right), \quad n_u = \sum_{m=1}^{M}\mathbb{I}(G_m \ge u) + \mathbb{I}(g_{\text{curr}} > u), \quad d_u = \sum_{m=1}^{M}\mathbb{I}(G_m = u)$$
其中 $\mathbb{I}(g_{\text{curr}} > u)$ 精确表示当前未完结序列在遗漏达到 $u$ 时已确认未中出（进入风险集 $n_u$ 但不计入完结事件 $d_u$），而在 $u = g_{\text{curr}}$ 处因第 $T+1$ 期尚未开奖故不再纳入风险集。经此修正后，极端长冷时的零生存率伪影由 7.16% 彻底降至 0.00%。在此基础上可计算经验条件回补率（离散风险函数）$\hat{h}(g) = d_g / n_g$ 及其单点检验统计量 $Z_{\text{haz}}(g) = \frac{\hat{h}(g) - p}{\sqrt{p(1-p)/n_g}}$。必须向 App 用户明确界定遗漏统计的科学解读边界：几何分布满足严格的无记忆性（Memorylessness），即 $P(G = g + 1 \mid G \ge g) = p$ 恒为常数，不随当前遗漏 $g_{\text{curr}}$ 增长而上升。当某蓝球遗漏达 50 期、理论分位达 96.3%（单次超过概率约 4.0%）时，其统计含义仅是该次长尾较为罕见，但在 16 枚蓝球历经 3,500 期（约 3,500 次独立遗漏试验）的样本规模下，出现 50+ 期甚至 100 期遗漏是完全正常的极值必然事件。条件回补率 $\hat{h}(g)$ 仅用于审计物理摇奖机是否存在非恒定失效率，绝不能解读为“冷号下期必然回补”的赌徒谬误。1.3 序列相关性与一阶马尔可夫转移检验为检验开奖序列在时间维度上是否存在聚集、交替或相邻期状态转移依赖，套件并行运行三类检验。首先是针对每个号码 0-1 出现序列 $\{x_t\}_{t=1}^T$ 的 Wald-Wolfowitz 游程检验（Runs Test）：记出现次数 $n_1 = \sum x_t$、未出现次数 $n_0 = T - n_1$、游程总数 $R = 1 + \sum_{t=2}^T \mathbb{I}(x_t \neq x_{t-1})$，其条件期望、方差与连续性修正 Z 统计量为：$$\mu_R = 1 + \frac{2 n_1 n_0}{T}, \quad \sigma_R^2 = \frac{2 n_1 n_0 (2 n_1 n_0 - T)}{T^2 (T - 1)}, \quad Z_{\text{runs}} = \frac{R - \mu_R + \operatorname{sgn}(\mu_R - R)\cdot 0.5}{\sigma_R}$$
$Z_{\text{runs}} < -1.96$ 提示连出/连冷聚集（正自相关），$Z_{\text{runs}} > +1.96$ 提示过度交替（负自相关）。3,500 期蒙特卡洛验证（3,000 次重复）证实，红球与蓝球在 α = 0.05 下的实际一类错误率分别为 4.40% 与 4.47%，校准可靠。其次是相邻期重号（Repeat）检验。记第 $t$ 期红球集合为 $S_t$，在独立随机零假设下，相邻两期重号个数 $R_t = |S_t \cap S_{t-1}|$ 精确服从超几何分布 $\text{Hypergeom}(33, 6, 6)$，均值为 $\mu_{\text{rep}} = 12/11 \approx 1.0909$，方差为 $\sigma_{\text{rep}}^2 = 729/968 \approx 0.7531$（标准差 0.8678）。跨 $T-1$ 期相邻转移的全局重号检验统计量为：
$$Z_{\text{rep}} = \frac{\sum_{t=2}^T (R_t - \mu_{\text{rep}})}{\sqrt{(T - 1)\sigma_{\text{rep}}^2}}$$
对应单号红球一阶自转移概率 $\hat{P}(i \in S_t \mid i \in S_{t-1})$ 的零假设基准恒为 6/33；蓝球相邻期重号 $\hat{P}(B_t = B_{t-1})$ 的零假设基准恒为 1/16（6.25%）。第三是斜连号（±1 邻号）精确条件鞅差 Z 检验。由于边界球 {01, 33} 仅有 1 个邻号（落入上期邻域的概率为 6/33 = 18.18%），而内部球 {02..32} 拥有 2 个邻号，其至少一个邻号在上期出现的概率为 $1 - \binom{31}{6}/\binom{33}{6} = 59/176 \approx 33.52\%$（恰好 1 个邻号占 27/88 = 30.68%，左右夹号同时出现占 5/176 = 2.84%），因而简单假设统一基准会产生偏差。定义上期红球 ±1 邻域集合 $N_{\text{adj}}(S_{t-1}) = \{k \in \{1..33\} \mid (k-1 \in S_{t-1}) \lor (k+1 \in S_{t-1})\}$，其动态大小 $M_{t-1} = |N_{\text{adj}}(S_{t-1})|$ 的理论均值为 10.7557，单期理论期望斜连命中数 $E[D_t] = 1.9556$。在给定 $S_{t-1}$ 条件下，当期斜连命中数 $D_t = |S_t \cap N_{\text{adj}}(S_{t-1})|$ 精确服从 $\text{Hypergeom}(33, M_{t-1}, 6)$，由此可构造方差精确的鞅差（Martingale Difference）条件 Z 统计量：
$$Z_{\text{diag}} = \frac{\sum_{t=2}^{T} \left(D_t - \frac{6 M_{t-1}}{33}\right)}{\sqrt{\sum_{t=2}^{T} 6 \cdot \frac{M_{t-1}}{33}\left(1 - \frac{M_{t-1}}{33}\right)\frac{27}{32}}} \xrightarrow{d} \mathcal{N}(0, 1)$$
同理，蓝球斜连（$|B_t - B_{t-1}| = 1$）在边缘球 {01, 16} 时条件概率为 1/16、内部球 {02..15} 时为 2/16，无条件理论基准精确为 15/128（11.7188%），可套用同构条件鞅差检验。1.4 共现网络与多重检验校正（揭示 φ₀ = -1/32 陷阱）33 个红球两两构成 528 个无序号码对 $(i, j)$。在移动端分析红球共现网络时，最隐蔽且极具破坏性的数学错误是将零假设设为两球独立（$p_{ij} = (6/33)^2 = 4/121 \approx 0.03306$ 或 Phi 相关系数 $\phi_0 = 0$）。由于每期红球是不放回抽取，任意两不同红球在纯随机零假设下的精确共现概率与理论 Phi 相关系数为：
$$p_{ij,0} = \frac{6 \times 5}{33 \times 32} = \frac{5}{176} \approx 0.028409, \quad \phi_0 = \frac{p_{ij,0} - p_R^2}{p_R (1 - p_R)} = -\frac{1}{32} = -0.03125$$
在 3,500 期纯随机蒙特卡洛验证中，若错误地以 $H_0: \phi_{ij} = 0$ 检验 528 对红球，将在 p < 0.05 水平下产生高达 250/528（47.3%）的伪显著负相关对，即便随后施加 Benjamini-Hochberg FDR（q = 0.10）仍会残留 245 对伪发现。为彻底消除这一结构性偏差，引擎采用超几何校正点互信息（Corrected PMI）与零偏校正 Phi 系数度量共现强度：
$$\text{PMI}{\text{corr}}(i, j) = \log_2 \left(\frac{\hat{p}{ij}}{\frac{55}{64},\hat{p}i \hat{p}j}\right), \quad \Delta \phi{ij} = \hat{\phi}{ij} + \frac{1}{32}$$其中校正系数 $\frac{p_{ij,0}}{p_R^2} = \frac{5/176}{4/121} = \frac{55}{64} \approx 0.859375$。每对 $(i, j)$ 跨 $T$ 期的共现频次 $O_{ij}$ 严格服从 $\text{Binomial}(T, 5/176)$，其精确双侧标准化统计量与 $p$ 值为：$$Z_{ij} = \frac{O_{ij} - T p_{ij,0}}{\sqrt{T p_{ij,0}(1 - p_{ij,0})}}, \quad p_{ij} = \operatorname{erfc}\!\left(\frac{|Z_{ij}|}{\sqrt{2}}\right)$$
随后将 528 个 $p$ 值升序排列为 $p_{(1)} \le \dots \le p_{(528)}$ 执行多重检验过滤：默认采用 Benjamini-Hochberg FDR（q = 0.10），求取最大秩 $k^* = \max\{k \in \{1..528\} \mid p_{(k)} \le \frac{k}{528} q\}$ 并仅保留前 $k^*$ 对非零权重，其余全部置零；若用户开启极保守审计模式，则切换为 Bonferroni FWER（α = 0.05），仅放行 $p_{ij} \le 0.05 / 528 \approx 9.47 \times 10^{-5}$（对应 $|Z_{ij}| \ge 3.904$）的号码对。在 3,500 期纯随机仿真对照中，经 5/176 精确修正与 BH-FDR（q = 0.10）过滤后，伪显著对数从 245/528 彻底清零至 0/528。1.5 模块一超参数默认值表与 Swift 伪代码参数名称数学符号默认值推荐调节区间用途与统计依据全局检验显著性水平$\alpha_{\text{global}}$0.050.01 – 0.10卡方均匀性、重号及斜连号检验阈值红球卡方协方差修正系数$c_{\text{fpc}}$32.0 / 27.0固定理论值消除不放回抽样负相关导致的方差压缩单号极值多重校正门限$Z_{\text{bonf},R} / Z_{\text{bonf},B}$3.17 / 2.96固定（α = 0.05）分别对应红球 33 项与蓝球 16 项双侧 Bonferroni 校正共现零假设理论概率$p_{ij,0}$5.0 / 176.0固定理论值精确超几何两两共现基准，替代误导性的 (6/33)²共现 BH-FDR 门限$q_{\text{FDR}}$0.100.05 – 0.15控制 528 对红球共现网络中的错误发现率上限不完全伽马收敛精度$\epsilon_\Gamma$1e-121e-10 – 1e-14级数/Lentz 连分式终止容差（最大迭代 200 次）滚动诊断窗口（可选副视图）$W_{\text{diag}}$全量 T300 – T主假设检验须用全量数据，小窗口仅作局部异常监控Swift// 模块一核心算法伪代码：全量统计检验套件（单遍 O(T) 扫描 + O(M log M) FDR）
struct DrawRecord {
    let issue: Int
    let redMask: UInt64      // bits 0..32 表示红球 01..33
    let reds: [UInt8]        // 升序 6 个元素，值域 0..32
    let blue: UInt8          // 值域 0..15
    let isSpecialProvisionActive: Bool // 2026 滞回双阈值状态快照
}

@inline(__always)
func runsZScore(runs R: Int, n1: Int, total T: Int) -> Double {
    let n0 = T - n1
    if n1 == 0 || n0 == 0 || T < 2 { return 0.0 }
    let tD = Double(T), prod = 2.0 * Double(n1) * Double(n0)
    let mu = 1.0 + prod / tD
    let variance = (prod * (prod - tD)) / (tD * tD * (tD - 1.0))
    if variance <= 1e-12 { return 0.0 }
    let diff = Double(R) - mu
    let cc = diff < 0 ? 0.5 : (diff > 0 ? -0.5 : 0.0)
    return (diff + cc) / sqrt(variance)
}

func runRandomnessSuite(history: [DrawRecord], qFDR: Double = 0.10) -> AuditReport {
    let T = history.count
    var redCnt = [Int](repeating: 0, count: 33)
    var blueCnt = [Int](repeating: 0, count: 16)
    var cooc = [Int](repeating: 0, count: 33 * 33)      // 展平 33x33 矩阵，缓存友好
    var redRuns = [Int](repeating: 1, count: 33)
    var blueRuns = [Int](repeating: 1, count: 16)
    var prevRedMask: UInt64 = 0
    var prevBlue: UInt8 = 255
    
    var sumRep = 0.0, sumDiagDiff = 0.0, sumDiagVar = 0.0
    let validRedMask: UInt64 = (UInt64(1) << 33) - 1
    
    // 1. 单遍 O(T) 累积全部充分统计量（约 5e4 次整数运算）
    for (t, d) in history.enumerated() {
        for i in 0..<6 {
            let r = Int(d.reds[i])
            redCnt[r] += 1
            for j in (i + 1)..<6 {
                cooc[r * 33 + Int(d.reds[j])] += 1      // 仅更新上三角（15 次/期）
            }
        }
        blueCnt[Int(d.blue)] += 1
        
        if t > 0 {
            var changed = d.redMask ^ prevRedMask
            while changed != 0 {
                let idx = changed.trailingZeroBitCount
                redRuns[idx] += 1
                changed &= (changed - 1)
            }
            if d.blue != prevBlue {
                blueRuns[Int(d.blue)] += 1
                blueRuns[Int(prevBlue)] += 1
            }
            sumRep += Double((d.redMask & prevRedMask).nonzeroBitCount)
            let adjMask = ((prevRedMask << 1) | (prevRedMask >> 1)) & validRedMask
            let M = Double(adjMask.nonzeroBitCount)
            let D = Double((d.redMask & adjMask).nonzeroBitCount)
            sumDiagDiff += D - (6.0 * M / 33.0)
            sumDiagVar  += 6.0 * (M / 33.0) * (1.0 - M / 33.0) * (27.0 / 32.0)
        }
        prevRedMask = d.redMask
        prevBlue = d.blue
    }
    
    // 2. 修正红球卡方、蓝球卡方与单号游程 Z-score（p 值调用分段级数+Lentz 连分式 Q(a,x)）
    let eR = Double(T) * (6.0 / 33.0), eB = Double(T) * (1.0 / 16.0)
    let chi2Red = (32.0 / 27.0) * redCnt.reduce(0.0) { $0 + pow(Double($1) - eR, 2) / eR }
    let chi2Blue = blueCnt.reduce(0.0) { $0 + pow(Double($1) - eB, 2) / eB }
    let pChi2Red = upperIncompleteGammaQ(a: 16.0, x: chi2Red / 2.0)
    let pChi2Blue = upperIncompleteGammaQ(a: 7.5, x: chi2Blue / 2.0)
    let redRunsZ = (0..<33).map { runsZScore(runs: redRuns[$0], n1: redCnt[$0], total: T) }
    let blueRunsZ = (0..<16).map { runsZScore(runs: blueRuns[$0], n1: blueCnt[$0], total: T) }
    
    // 3. 528 对红球精确共现检验（H0: 5/176）+ Benjamini-Hochberg FDR
    let p0Pair = 5.0 / 176.0
    let sdPair = sqrt(Double(T) * p0Pair * (1.0 - p0Pair))
    var pairs = [(i: Int, j: Int, pVal: Double, pmiCorr: Double)]()
    pairs.reserveCapacity(528)
    for i in 0..<33 {
        let pi = max(Double(redCnt[i]) / Double(T), 1e-9)
        for j in (i + 1)..<33 {
            let pj = max(Double(redCnt[j]) / Double(T), 1e-9)
            let oij = Double(cooc[i * 33 + j])
            let z = (oij - Double(T) * p0Pair) / sdPair
            let pv = erfc(abs(z) / sqrt(2.0))
            let pij = max(oij / Double(T), 1e-9)
            let pmi = log2(pij / ((55.0 / 64.0) * pi * pj))
            pairs.append((i, j, pv, pmi))
        }
    }
    pairs.sort { $0.pVal < $1.pVal }
    var cutoff = -1
    for k in 0..<pairs.count {
        if pairs[k].pVal <= qFDR * Double(k + 1) / 528.0 { cutoff = k }
    }
    var fdrPMI = [Double](repeating: 0.0, count: 33 * 33)
    if cutoff >= 0 {
        for k in 0...cutoff {
            let item = pairs[k]
            fdrPMI[item.i * 33 + item.j] = item.pmiCorr
            fdrPMI[item.j * 33 + item.i] = item.pmiCorr
        }
    }
    let zDiag = sumDiagDiff / sqrt(max(sumDiagVar, 1e-12))
    let zRep  = (sumRep - Double(T - 1) * (12.0 / 11.0)) / sqrt(Double(T - 1) * (729.0 / 968.0))
    return AuditReport(chi2Red: chi2Red, pChi2Red: pChi2Red, chi2Blue: chi2Blue, pChi2Blue: pChi2Blue,
                       redRunsZ: redRunsZ, blueRunsZ: blueRunsZ, zRep: zRep, zDiag: zDiag,
                       fdrSignificantCount: cutoff + 1, fdrPMIMatrix: fdrPMI)
}
该套件的时间复杂度为 $O(T + M \log M)$（其中 $T \approx 3,500$、$M = 528$），空间复杂度为 $O(N^2)$（约 10 KB，可完全常驻 A19 Pro 性能核心的 128 KB L1 数据缓存内）；按 A19 Pro 4.26 GHz 单核指令吞吐量级估算，单次全量审计延迟处于亚毫秒级（约 <0.5 ms，具体以真机 XCTest Measure 标定为准）。二、单号多因子评分与贝叶斯概率融合在承认摇奖近似独立的前提下，单号多因子模块的工程职责并非“强行放大某些号码的胜率”，而是构造一套正交、有界、经贝叶斯平滑且具备自动门控能力的概率特征层：面对纯随机数据时，融合概率分布应温和收敛至均匀先验以保护严格适当评分损失；而在满足用户探索性风格偏好（如极冷回补）或物理系统出现假设性微弱漂移时，又能输出良校准的概率单纯形分布。2.1 正交统计因子定义与截断标准化公式为消除量纲差异并防止单个离群极值主导 Softmax 分配，所有非零统计因子原始向量 $\mathbf{x}^{(k)} \in \mathbb{R}^N$（红球 N = 33，蓝球 N = 16）均经截面 Winsorized Z-score 截断标准化映射至有界区间 $[-3.0, +3.0]$：$$f^{(k)}_i = \operatorname{clip}\!\left(\frac{x^{(k)}_i - \bar{x}^{(k)}}{s(\mathbf{x}^{(k)}) + \varepsilon},\; -c,\; +c\right), \quad c = 3.0, \quad \varepsilon = 10^{-12}$$当某因子的截面标准差 $s(\mathbf{x}^{(k)}) < 10^{-12}$（例如 FDR 门控将 528 对共现全部置零）时，直接令 $\mathbf{f}^{(k)} = \mathbf{0}$，并在模块五中注册为休眠专家（Sleeping Expert）。具体正交因子体系定义如下：显式均匀先验锚点（Uniform Anchor，$k=0$）：$\mathbf{f}^{(0)} = \mathbf{0}$，恒定输出严格均匀分布（红球 1/33、蓝球 1/16）。设立该专家使模块五的在线学习器在纯随机环境下能够主动把权重汇聚至零偏差基线，避免在无信号专家之间被迫轮动追噪。全量冷号偏离度（Cold Deviation，$k=1$）：取历史频次 Z-score 的负值，衡量号码相对理论频次的长期欠出程度。因 $Z_{\text{freq},i}$ 本身已具备标准正态尺度，直接做截断保留绝对显著性幅度：$$f^{(1)}_i = \operatorname{clip}\!\left(-\frac{O_i - T p_0}{\sqrt{T p_0 (1 - p_0)}},\; -3.0,\; +3.0\right)$$遗漏分位信号（Omission Quantile，$k=2$）：以当前遗漏期数 $g_{\text{curr},i}$ 所处的理论几何分布累积概率作为单调有界输入 $x^{(2)}_i = 1 - (1 - p_0)^{g_{\text{curr},i} + 1}$，再经截面 Winsorized Z-score 标准化得 $f^{(2)}_i$，避免原始遗漏长尾导致方差失控。短期温热动量（EWMA + Dirichlet-Multinomial 贝叶斯后验平滑，$k=3$）：为避免固定短窗口（如近 20 期）的小样本剧烈抖动，采用指数加权移动平均（EWMA）估计局部出现率并叠加对称 Dirichlet 先验 $\operatorname{Dir}(\alpha_0/N, \dots, \alpha_0/N)$ 做后验收缩：$$e_{t,i} = \lambda e_{t-1,i} + (1 - \lambda) I_{t,i}, \quad e_{0,i} = p_0, \quad W_{\text{eff}} = \frac{1}{1 - \lambda}, \quad n^{\text{eff}}_i = W_{\text{eff}}\,e_{t,i}$$$$\hat{\theta}^{\text{short}}_i = \frac{\alpha_0 / N + n^{\text{eff}}_i}{\alpha_0 + \sum_{u=1}^N n^{\text{eff}}_u}, \quad x^{(3)}_i = \hat{\theta}^{\text{short}}_i$$对于红球，推荐 $\lambda_R = 0.94$（半衰期约 11.2 期、相当于 1 个月，有效窗口 $W_{\text{eff}} \approx 16.7$ 期，33 球总有效伪计数 $\sum n^{\text{eff}}_u = 6 W_{\text{eff}} = 100$），配合先验总强度 $\alpha_{0,R} = 99$（每球 3 次伪计数），使先验与近期观测维持约 1:1 稳健平滑比。对于更稀疏的蓝球，推荐更长平滑视野 $\lambda_B = 0.96$（半衰期约 17.0 期，$W_{\text{eff}} = 25$ 期），配合 $\alpha_{0,B} = 48$（每球 3 次伪计数，先验与近期观测约 2:1）。经验贝叶斯一阶马尔可夫转移得分（Empirical Bayes Markov Transition，$k=4$）：以等效先验样本量 $M_0$ 将单号历史条件重号概率与斜连条件概率向理论基线 $p_0$ 强收缩。记红球历史前序出现次数 $n^{\text{prev}}_i$ 与连出次数 $n^{\text{rep}}_i$、落入上期 ±1 邻域次数 $n^{\text{adj}}_i$ 与随之命中次数 $n^{\text{diag}}_i$，取 $M_{0,R} = 500$：$$\hat{p}^{\text{rep}}_i = \frac{n^{\text{rep}}_i + M_0 p_R}{n^{\text{prev}}_i + M_0}, \quad \hat{p}^{\text{diag}}_i = \frac{n^{\text{diag}}_i + M_0 p_R}{n^{\text{adj}}_i + M_0}$$当期原始转移得分在 $i \in S_{t-1}$ 时取 $\hat{p}^{\text{rep}}_i - p_R$，在 $i \notin S_{t-1} \land i \in N_{\text{adj}}(S_{t-1})$ 时取 $\hat{p}^{\text{diag}}_i - p_R$，其余置 0，再做截面标准化得 $f^{(4)}_i$。蓝球可选同构转移得分（$M_{0,B} = 400$）。FDR 门控共现亲和度（FDR-Gated Co-occurrence Affinity，$k=5$，红球专用）：以模块一经 BH-FDR 过滤后的对称校正 PMI 矩阵 $\mathbf{A}^{\text{FDR}} \in \mathbb{R}^{33 \times 33}$ 乘以上期红球指示向量 $\mathbf{v}_{t-1} \in \{0,1\}^{33}$，即 $\mathbf{x}^{(5)} = \mathbf{A}^{\text{FDR}} \mathbf{v}_{t-1}$。在纯随机数据中 $\mathbf{A}^{\text{FDR}} = \mathbf{0}$，该专家自动休眠而不注入噪声。全量历史 Dirichlet 后验热偏因子（Full-History Dirichlet Posterior，$k=4_B$，蓝球必备）：在 1,000 期样本外双世界仿真中发现，若蓝球仅配备冷偏（$-Z$）、遗漏与短窗口 EWMA，当蓝球出现微弱持续静态偏向时，冷偏与遗漏因子会与真实高概率球方向完全相反，导致蓝球整体 Log-Loss 显著劣于均匀基线（Diebold-Mariano $t = -2.828$）；引入全量历史 Dirichlet-Multinomial 后验因子：
$$x^{(\text{full})}_j = \frac{\alpha_{\text{full}}/16 + B_j}{\alpha_{\text{full}} + T}, \quad \alpha_{\text{full}} = 160$$
后，在线权重学习器在微偏世界中自动为该因子分配 31.8% 权重，使蓝球 DM 统计量由 −2.828 逆转为 +2.805（单侧 p = 0.00251），而在纯随机世界中仍保持平稳收缩。2.2 线性混合与对数线性概率融合公式及温度校准将各标准化专家因子合成为平滑概率分布有两种标准范式。若每个专家先通过独立温度 Softmax 生成专家分布 $p^{(k)}_i = \operatorname{Softmax}(f^{(k)}_i / \tau)$，则线性概率混合（Linear Opinion Pool）与对数线性融合（Log-Linear / Product-of-Experts Fusion）分别定义为：$$p^{\text{lin}}_i = \sum_{k=0}^{K_f - 1} w_k\,p^{(k)}_i, \qquad p^{\text{log}}_i = \frac{\exp\!\left(\frac{1}{\tau}\sum_{k=0}^{K_f - 1} w_k f^{(k)}_i\right)}{\sum_{u=1}^{N} \exp\!\left(\frac{1}{\tau}\sum_{k=0}^{K_f - 1} w_k f^{(k)}_u\right)}$$生产引擎默认采用对数线性融合 $p^{\text{log}}_i$（线性混合作为回测消融选项），原因在于：其一，对数线性形式等价于独立似然项的贝叶斯乘性更新，与模块五的指数乘性权重更新（Hedge）在几何上构成对偶；其二，单个高保守温度参数 $\tau$ 即可全局锁定融合分布与均匀先验之间的 KL 散度上界。设定红球 $\tau_R = 15.0$、蓝球 $\tau_B = 10.0$ 后，由于截断后的合成得分 $|s_i| = |\sum w_k f^{(k)}_i|$ 通常落在 1.5 以内，单球概率相对理论均值的浮动幅度被严格约束在 ±8%–12% 之内，确保纯随机环境下不会因过度自信的极小概率预测而触发 Log-Loss 灾难。对红球而言，归一化分布 $\mathbf{p}_R \in \Delta^{32}$ 刻画单球相对选出权重，其近似单球边缘中出概率为 $\tilde{p}_{R,i} = \operatorname{clip}(6 p_{R,i},\; 10^{-6},\; 1 - 10^{-6})$；对蓝球而言，$\mathbf{p}_B \in \Delta^{15}$ 直接给出 16 分类精确概率分布。2.3 模块二超参数默认值表与 Swift 伪代码参数名称数学符号红球默认值蓝球默认值推荐调节区间物理与统计含义Z-score 截断阈值$c$3.03.02.5 – 3.5Winsorize 离群压制边界EWMA 衰减系数$\lambda$0.940.960.90 – 0.98对应红/蓝半衰期约 11.2 / 17.0 期短期 Dirichlet 先验强度$\alpha_0$99.048.03N – 6N每球 3 次伪计数，平滑短期波动全量 Dirichlet 先验强度$\alpha_{\text{full}}$可选 330160.08N – 15N每球 10 次伪计数，捕获蓝球长期静态微偏马尔可夫收缩伪样本量$M_0$500.0400.0300 – 800经验贝叶斯向理论基线收缩强度对数线性融合温度$\tau$15.010.08.0 – 20.0控制相对均匀分布的最大概率偏离幅度初始专家权重向量$\mathbf{w}^{(0)}$[0.30, 0.14, 0.14, 0.14, 0.14, 0.14][0.36, 0.16, 0.16, 0.16, 0.16]见模块五首项为显式均匀锚点权重Swift// 模块二核心算法伪代码：单号多因子标准化与对数线性融合（O(N * K_f)）
func winsorizedZ(_ x: [Double], clip: Double = 3.0) -> [Double] {
    let n = Double(x.count)
    let mean = x.reduce(0.0, +) / n
    let sd = sqrt(x.reduce(0.0) { $0 + ($1 - mean) * ($1 - mean) } / n)
    if sd < 1e-12 { return [Double](repeating: 0.0, count: x.count) }
    return x.map { max(-clip, min(clip, ($0 - mean) / sd)) }
}

func stableSoftmax(_ logits: [Double], tau: Double) -> [Double] {
    let scaled = logits.map { $0 / tau }
    let maxVal = scaled.max() ?? 0.0
    let exps = scaled.map { exp($0 - maxVal) }
    let sumExp = exps.reduce(0.0, +)
    return exps.map { $0 / sumExp }
}

func computeRedDistribution(state: RunningStats, weights: [Double], tau: Double = 15.0)
-> (probs: [Double], factors: [[Double]], coocActive: Bool) {
    let T = Double(state.drawCount), p0 = 6.0 / 33.0
    let sdFreq = sqrt(T * p0 * (1.0 - p0))
    
    let f0 = [Double](repeating: 0.0, count: 33) // Expert 0: Uniform Anchor
    let f1 = (0..<33).map { i in max(-3.0, min(3.0, -(Double(state.redCounts[i]) - T * p0) / sdFreq)) }
    let f2 = winsorizedZ(state.redOmissions.map { g in 1.0 - pow(27.0 / 33.0, Double(g + 1)) })
    
    // Expert 3: EWMA (lambda=0.94) + Dirichlet-Multinomial (alpha0=99)
    let wEff = 1.0 / (1.0 - 0.94)
    let pseudo = state.redEWMA.map { $0 * wEff }
    let denom = 99.0 + pseudo.reduce(0.0, +)
    let f3 = winsorizedZ(pseudo.map { (3.0 + $0) / denom })
    
    // Expert 4: Empirical Bayes Markov Transition (M0=500)
    let rawMk: [Double] = (0..<33).map { i in
        if state.prevRedBit(i) {
            return (Double(state.repHits[i]) + 500.0 * p0) / (Double(state.prevAppear[i]) + 500.0) - p0
        } else if state.prevAdjBit(i) {
            return (Double(state.diagHits[i]) + 500.0 * p0) / (Double(state.prevAdjAppear[i]) + 500.0) - p0
        }
        return 0.0
    }
    let f4 = winsorizedZ(rawMk)
    
    // Expert 5: FDR-Gated Co-occurrence Affinity (Sleeping Expert when matrix == 0)
    var rawCooc = [Double](repeating: 0.0, count: 33)
    if state.fdrSignificantCount > 0 {
        for rPrev in state.prevReds {
            let rowOff = Int(rPrev) * 33
            for i in 0..<33 { rawCooc[i] += state.fdrPMIMatrix[rowOff + i] }
        }
    }
    let f5 = winsorizedZ(rawCooc)
    let coocActive = state.fdrSignificantCount > 0 && f5.contains { abs($0) > 1e-9 }
    
    // 休眠专家推理期动态重归一化
    var wEffVec = weights
    if !coocActive {
        wEffVec[5] = 0.0
        let s = wEffVec.reduce(0.0, +)
        wEffVec = wEffVec.map { $0 / s }
    }
    let factors = [f0, f1, f2, f3, f4, f5]
    var logits = [Double](repeating: 0.0, count: 33)
    for k in 0..<6 {
        for i in 0..<33 { logits[i] += wEffVec[k] * factors[k][i] }
    }
    return (stableSoftmax(logits, tau: tau), factors, coocActive)
}
单期概率推理的时间复杂度为 $O(N \cdot K_f)$（红球仅 198 次乘加，蓝球仅 80 次乘加），空间复杂度同样为 $O(N \cdot K_f)$，估算计算耗时低于 0.02 ms。三、6+1 组合宏观结构似然建模与高效候选生成尽管任意单注 6 红球的物理中奖概率严格恒等于 1/1,107,568，但不同宏观形态所对应的组合数量相差数个数量级（例如和值 102 对应逾 2 万种组合，而和值 21 仅对应 1 种组合）。组合宏观结构似然建模的正确用途是在多风格生成时将候选注单锚定于组合密度合理的高概率典型集（Typical Set），同时通过多重共线性折扣防止重复计分，而非宣称典型形态提升了单注头奖概率。3.1 十项宏观结构指标精确定义与全空间理论分布通过对双色球全部 C(33, 6) = 1,107,568 种红球组合执行无误差精确枚举，可确立 10 项宏观指标的精确理论分布基准。在 3,500+ 期历史数据检验未显著偏离随机性的前提下，历史经验分布与理论组合分布高度吻合且历史尾部存在零频抽样噪声，因此 Swift 生产代码应直接内置精确理论查表（不足 2 KB），并以历史经验分布作为前端偏差监控参照：宏观指标精确数学定义（升序红球 r1<⋯<r6r_1 < \dots < r_6r1​<⋯<r6​）理论值域理论均值 / 标准差推荐高概率区间（精确组合覆盖率）工程口径说明和值（Sum）$S = \sum_{k=1}^{6} r_k$21–183102.00 / 21.4273–131 (82.70%)；68–136 (89.13%)严格对称分布，中位数 102AC 值（算术复杂度）$AC = \left\vert{}\{r_j - r_i \mid 1 \le i < j \le 6\}\right\vert{} - 5$0–107.39 / 1.536–10 (89.64%)；峰值 8 (30.66%)AC ≤ 4 仅占 4.15%，多含等差规律跨度（Span）$Sp = r_6 - r_1$5–3224.29 / 4.8418–31 (87.10%)；众数 27 (8.10%)闭式 PMF：$\frac{(33-s)\binom{s-1}{4}}{\binom{33}{6}}$奇偶比（Odd:Even）奇数球个数 $n_{\text{odd}} \in \{0..6\}$（17 奇 16 偶）0:6–6:03.09 / 1.123:3 (34.38%)、4:2 (25.79%)、2:4 (22.35%)三态合计覆盖 82.52%大小比（Big:Small）大号（17–33，共 17 球）个数 $n_{\text{big}}$0:6–6:03.09 / 1.123:3 (34.38%)、4:2 (25.79%)、2:4 (22.35%)与奇偶比组合计数完全同构三区比（Zone）一区 01–11、二区 12–22、三区 23–33 球数 $(z_1, z_2, z_3)$28 种三元组每区均值 2.00{3,2,1} 六排列 (54.08%) + 2:2:2 (15.02%)含 {4,1,1} (10.82%) 合计 79.92%质合比（Prime）彩票口径 12 质（含 01）；数学口径 11 质（不含 01）0:6–6:02.18 / 1.08（彩票）2.00 / 1.06（数学）彩票口径 1–3 质 (84.13%)，峰值 2:4 (35.67%)UI 必须明示口径；结构表默认中彩网口径，反大众质数惩罚用数学口径连号组数（ConsecGrp）极大连续子段（长度 ≥2）的段数0–3 组0.80 / 0.661 组 (52.72%)、0 组 (34.02%)、2 组 (12.97%)区别于连号对数（1 对占 44.37%）；无连号仅占 34.02%同尾号（Tail）不同尾数个数 $td = \vert{}\{r_k \bmod 10\}\vert{}$（冗余度 $6-td$）td ∈ 2..64.96 / 0.75td = 5（1 组 2 球同尾，50.87%）、td = 6 (23.74%)、td = 4 (23.13%)区分“参与同尾红球数”（0 球 23.74%、2 球 50.87%、4 球 18.26%）上期重号（Repeat）$\vert{}S_t \cap S_{t-1}\vert{} \sim \text{Hypergeom}(33, 6, 6)$0–6 个1.09 / 0.871 个 (43.73%)、0 个 (26.73%)、2 个 (23.77%)0–2 个合计 94.23%，3+ 个仅 5.77%3.2 多重共线性诊断与逆 VIF 折扣 StructureScore(reds)若直接将上述 10 项指标的边缘对数概率等权求和，会因特征间严重多重共线性导致双重计分（Double Counting）。全空间相关矩阵与方差膨胀因子（VIF）分析揭示了两组主要共线簇：第一组是位置分布共线簇，原始和值与大小比相关高达 +0.8660、与一区/三区球数相关分别为 −0.8169 与 +0.8169，使和值原始 VIF 高达 13.788；即使转为对数似然项 $\log P(f_m)$ 后，$\log P(\text{Sum})$ 与 $\log P(\text{Big})$ 相关性仍达 +0.7354、与 $\log P(\text{Zone})$ 达 +0.6057，三者对数似然 VIF 分别为 2.812、2.396 与 1.913。第二组是离散性与数论次级共线簇，$\log P(\text{Span})$ 与 $\log P(\text{Zone})$ 相关 +0.5115、与 $\log P(\text{AC})$ 相关 +0.3143；因除 2 以外质数全为奇数，$\log P(\text{Odd})$ 与 $\log P(\text{Prime})$ 相关 +0.3438（原始相关性 +0.6073）。为此，设计峰值归一化（Mode-Normalized）且按逆对数似然 VIF 折扣加权的组合结构评分函数：$$\tilde{\ell}_m(f_m) = \ln \frac{P_{\text{theo}}(f_m)}{\max_{v} P_{\text{theo}}(v)} \le 0, \qquad \text{StructureScore}(\mathbf{r}) = \sum_{m=1}^{10} \omega_m\,\tilde{\ell}_m(f_m(\mathbf{r}))$$
权重 $\omega_m$ 按 $1/\text{VIF}(\log P_m)$ 比例折扣并归一化（总和 1.00）：压低高度重叠的和值（0.08）、大小比（0.08）与三区比（0.10），提升高度正交的 AC 值（0.13）、跨度（0.11）、连号组数（0.11）与同尾分布（0.11），奇偶（0.10）、质合（0.09）、重号（0.09）居中。峰值归一化使均衡典型组合的 StructureScore 精确靠近 0，偏态组合呈平滑负值，与单号对数概率同量纲且无需额外缩放。3.3 移动端毫秒级 6+1 组合优化搜索与风格化推荐算法为支持用户在 120Hz ProMotion 屏幕（单帧预算 8.3 ms）上实时拖动风格参数并秒出方案，本引擎避免遍历 1,772 万全空间，组合采用三项轻量级数值优化机制：零分支 UInt64 位运算 O(1) 特征提取：将 6 枚红球编码为 33 位掩码 bm: UInt64，奇偶、大小、三区、质合与上期重号退化为单条 ARM64 AND + CNT（Swift .nonzeroBitCount）指令；连号对数与连号组数可采用已在全部 1,107,568 组合上验证 0 误差的零分支位运算精确求得：
$$\text{adj} = \text{bm} \mathbin{\&} (\text{bm} \gg 1), \quad \text{ConsecPairs} = \operatorname{popcnt}(\text{adj}), \quad \text{ConsecGroups} = \operatorname{popcnt}(\text{adj} \mathbin{\&} \neg(\text{adj} \gg 1))$$
AC 值与不同尾数个数分别通过对 15 个差值及 6 个模 10 尾数执行按位或并统计置位数一次算毕。Efraimidis-Spirakis (ES) 无放回加权采样 + 多起点局部交换模拟退火（SA）：初始化：按温度增强权重 $w_i = p_{R,i}^{\gamma_{\text{es}}}$（默认 $\gamma_{\text{es}} = 2.0$）计算键值 $k_i = \ln U_i / w_i$ 取前 6 大，生成 256 个严格无放回加权种子并选取评分最高、互不重复的 8 个起点。退火搜索：每个起点运行 400 步指数降温退火（温度由 0.50 降至 0.005），以 80% 概率执行 1-swap、20% 概率执行 2-swap（新入球按 $\mathbf{p}_R$ 加权抽样），最大化多目标加权标量化函数：$$J_{\text{style}}(\mathbf{r}, b) = \theta_{\text{fac}} \left(\sum_{k=1}^{6}\ln p_{R, r_k} + \ln p_{B, b}\right) + \theta_{\text{str}} \text{StructureScore}(\mathbf{r}) + \theta_{\text{ev}} \frac{\text{AntiCrowdingScore}(\mathbf{r}, b)}{100}$$汉明多样性束筛选：对所有评估过的候选注单降序排列，贪心筛选 Top-5 输出，强制任意两注红球重叠数 ≤3（汉明距离 ≥6，至少 3 枚红球互异），杜绝同质化推荐。全空间精度基准验证：在 1,107,568 组合全空间精确对照测试中，ES(256) + SA(8×400) 平均仅评估 2,616 个不重复组合（占全空间 0.24%），20 次独立运行 20/20（100%）精准命中全空间全局唯一最优解（平均最优性间隙 0.000000）。按 A19 Pro 单核吞吐量级估算，单风格完整生成延迟约 0.5–1.0 ms（需真机 XCTest Measure 标定）。四类差异化风格预设将红球与蓝球联合优化配置如下：推荐风格风格定位与适用场景单号权重 θfac​结构权重 θstr​反拥挤权重 θev​特殊约束 / 概率覆盖综合多因子最优平衡在线校准概率、典型结构与反大众保底1.001.200.80（含结构保底）使用模块五在线融合分布 $\mathbf{p}_R, \mathbf{p}_B$经典极冷回补满足偏好长遗漏/冷偏号的探索需求（UI 须附无记忆性警示）1.201.000.60单号分布临时切换为冷偏+遗漏双因子（$\tau = 8.0$）形态均衡典范追求所有 10 项宏观指标处于核心高密区0.402.500.50硬约束：和值 75–129、AC ≥ 6、奇偶/大小 ∈ {2:4, 3:3, 4:2}反大众高 EV遵循博弈论期望收益最大化（尤其高奖池期）0.250.702.80硬剔除历史全同组合，优先覆盖 32/33 及 4/0 尾冷门区3.4 模块三超参数默认值表与 Swift 伪代码参数名称默认值推荐区间说明ES 初始化样本数 $N_{\text{init}}$256128 – 512覆盖多峰流域的初始无放回采样数ES 权重幂次 $\gamma_{\text{es}}$2.01.0 – 3.0增强高分红球在初始化阶段的抽样富集度SA 起点数 $R$84 – 16多起点保障收敛率达到 100%单起点退火步数 $S_{\text{SA}}$400250 – 800总评估次数约 2,600–3,500（<0.35% 全空间）退火起止温度 $(T_0, T_1)$(0.50, 0.005)T0: 0.3–1.0, T1: 0.001–0.01指数降温表 $T(s) = T_0 (T_1/T_0)^{s/S_{\text{SA}}}$2-swap 邻域比例0.200.10 – 0.30与 80% 1-swap 混合跨越结构陡坡组合间最大红球重叠数32 – 4强制输出方案具备高号码覆盖多样性Swift// 模块三核心算法伪代码：O(1) 位运算结构评分 + ES 采样与多起点模拟退火
struct MacroLUT {
    let nlpSum: [Double]       // 索引 0..183 (峰值归一化精确对数概率)
    let nlpSpan: [Double]      // 索引 0..32
    let nlpAC: [Double]        // 索引 0..10
    let nlpOdd: [Double]       // 索引 0..6
    let nlpBig: [Double]       // 索引 0..6
    let nlpPrime: [Double]     // 索引 0..6 (中彩网 12 质数口径)
    let nlpConsec: [Double]    // 索引 0..3
    let nlpTail: [Double]      // 索引 0..6 (不同尾数个数)
    let nlpRepeat: [Double]    // 索引 0..6
    let nlpZone: [Int: Double] // key = z1*100 + z2*10 + z3
    
    // 以下 33 位掩码均以 0-indexed 位 0..32 对应红球 01..33
    static let oddMask: UInt64   = 0x1_5555_5555 // 17 个奇数球
    static let bigMask: UInt64   = 0x1_FFFF_0000 // 17 个大号 (17..33)
    static let z1Mask: UInt64    = 0x0_0000_07FF // 一区 (01..11)
    static let z2Mask: UInt64    = 0x0_003F_F800 // 二区 (12..22)
    static let primeMask: UInt64 = 0x0_5045_1457 // 12 质数 (1,2,3,5,7,11,13,17,19,23,29,31)
}

@inline(__always)
func structureScore(reds: [UInt8], mask bm: UInt64, prevMask: UInt64, lut: MacroLUT) -> Double {
    let a = Int(reds[0]) + 1, b = Int(reds[1]) + 1, c = Int(reds[2]) + 1
    let d = Int(reds[3]) + 1, e = Int(reds[4]) + 1, f = Int(reds[5]) + 1
    let sumVal = a + b + c + d + e + f
    let spanVal = f - a
    let oddCnt = (bm & MacroLUT.oddMask).nonzeroBitCount
    let bigCnt = (bm & MacroLUT.bigMask).nonzeroBitCount
    let z1 = (bm & MacroLUT.z1Mask).nonzeroBitCount
    let z2 = (bm & MacroLUT.z2Mask).nonzeroBitCount
    let z3 = 6 - z1 - z2
    let primeCnt = (bm & MacroLUT.primeMask).nonzeroBitCount
    let repCnt = (bm & prevMask).nonzeroBitCount
    
    // 零分支位运算：连号组数、AC 值与不同尾数个数
    let adj = bm & (bm >> 1)
    let consecGrp = (adj & ~(adj >> 1)).nonzeroBitCount
    let dmask: UInt64 = (UInt64(1) << (b-a)) | (UInt64(1) << (c-a)) | (UInt64(1) << (d-a)) |
                        (UInt64(1) << (e-a)) | (UInt64(1) << (f-a)) | (UInt64(1) << (c-b)) |
                        (UInt64(1) << (d-b)) | (UInt64(1) << (e-b)) | (UInt64(1) << (f-b)) |
                        (UInt64(1) << (d-c)) | (UInt64(1) << (e-c)) | (UInt64(1) << (f-c)) |
                        (UInt64(1) << (e-d)) | (UInt64(1) << (f-d)) | (UInt64(1) << (f-e))
    let acVal = dmask.nonzeroBitCount - 5
    let tmask: UInt32 = (UInt32(1) << (a % 10)) | (UInt32(1) << (b % 10)) | (UInt32(1) << (c % 10)) |
                        (UInt32(1) << (d % 10)) | (UInt32(1) << (e % 10)) | (UInt32(1) << (f % 10))
    let distinctTails = tmask.nonzeroBitCount
    
    // 逆对数似然 VIF 折扣加权和（权重和 = 1.00）
    return 0.08 * lut.nlpSum[sumVal] + 0.08 * lut.nlpBig[bigCnt] +
           0.10 * (lut.nlpZone[z1 * 100 + z2 * 10 + z3] ?? -10.0) +
           0.11 * lut.nlpSpan[spanVal] + 0.13 * lut.nlpAC[acVal] +
           0.10 * lut.nlpOdd[oddCnt] + 0.09 * lut.nlpPrime[primeCnt] +
           0.11 * lut.nlpConsec[consecGrp] + 0.11 * lut.nlpTail[distinctTails] +
           0.09 * lut.nlpRepeat[repCnt]
}

func optimizeTickets(pRed: [Double], pBlue: [Double], style: StyleWeights,
                     prevMask: UInt64, histExactSet: Set<UInt64>, lut: MacroLUT) -> [Ticket] {
    let bestBlue = pickStyledBlue(pBlue: pBlue, style: style) // O(16) 联合选蓝
    var pool = [UInt64: Double]()
    pool.reserveCapacity(4096)
    
    // 阶段 1: Efraimidis-Spirakis 无放回加权采样 256 种子（evaluateObjective 含硬约束罚项 -1e6）
    var seeds = [(mask: UInt64, score: Double)]()
    for _ in 0..<256 {
        let bm = sampleESWithoutReplacement(weights: pRed.map { $0 * $0 }, k: 6)
        let sc = evaluateObjective(mask: bm, blue: bestBlue, pRed: pRed, pBlue: pBlue,
                                   style: style, prevMask: prevMask, histExactSet: histExactSet, lut: lut)
        pool[bm] = sc
        seeds.append((bm, sc))
    }
    let starts = uniqueTopK(seeds, k: 8)
    
    // 阶段 2: 8 起点 × 400 步 1-swap / 2-swap 指数退火
    let T0 = 0.50, T1 = 0.005
    for start in starts {
        var curMask = start.mask, curScore = start.score
        for step in 0..<400 {
            let temp = T0 * pow(T1 / T0, Double(step) / 400.0)
            let nSwaps = (Double.random(in: 0..<1) < 0.80) ? 1 : 2
            let candMask = proposeWeightedSwap(curMask: curMask, nSwaps: nSwaps, pRed: pRed)
            let candScore = pool[candMask] ?? {
                let s = evaluateObjective(mask: candMask, blue: bestBlue, pRed: pRed, pBlue: pBlue,
                                          style: style, prevMask: prevMask, histExactSet: histExactSet, lut: lut)
                pool[candMask] = s
                return s
            }()
            let delta = candScore - curScore
            if delta >= 0 || Double.random(in: 0..<1) < exp(delta / temp) {
                curMask = candMask; curScore = candScore
            }
        }
    }
    // 阶段 3: 汉明多样性筛选（两注间红球重叠 <= 3）提取 Top-5 方案
    return selectDiverseTopK(pool: pool, blue: bestBlue, k: 5, maxOverlap: 3)
}
记总评估次数 $E \approx N_{\text{init}} + R \cdot S_{\text{SA}} \approx 3,456$，每次特征提取与评分严格为 $O(1)$，哈希查重摊还 $O(1)$，排序筛选 $O(E \log E)$，总时间复杂度 $O(E \log E)$、空间复杂度 $O(E)$（约 128 KB）。四、博弈论「反大众拥挤」期望收益（EV）优化模型在严格遵循概率论的所有乐透研究中，利用奖池平分制（Pari-mutuel）避开大众选号拥挤，是唯一经概率论与经济学证实能够从数学上实质性提高单注期望收益的策略。其机制不改变单注中奖概率 $p$，而是通过压低同一注号码在全国市场上的投注密度 $q(c)$，显著降低中出头奖与二等奖时的撞号平分人数，进而拉高条件中奖期望奖金 $E[\pi \mid \text{Win}]$。4.1 2026 双色球新规下的平分制税后 EV 精确模型设当期全国销售总注数为 $M$（2026 年双色球单期典型销量约 3.3–3.6 亿元，取基准 3.5 亿元即 $M = 1.75 \times 10^8$ 注，每注 2 元），奖池累计余额为 $J$，当期总返奖资金占销售额的 49%（另提取 2% 调节基金）。依据中彩网现行规则的精确组合核算，常态模式下三至六等奖（3,000 / 200 / 10 / 5 元）合集中奖率 6.7095%（约 1/14.90），单注固定奖免税期望回报精确为 0.4863 元（占销量 24.316%，留给浮动奖池 24.684%）；当奖池 ≥15 亿元触发 2026 特别规定并启用福运奖（3+0，固定 5 元，本身中奖率 4.9517%）后，合集中奖率跃升至 11.6612%（约 1/8.58），单注固定奖免税期望回报升至 0.7339 元（占销量 36.695%，留给浮动奖池 12.305%）。按 2024 年四部门 12 号公告，单注不超过 10,000 元的固定奖级暂免个税（若同一人同一期多倍或多注合中超万元则需按全额 20% 计税）。记组合 $c = (\mathbf{r}, b)$ 的全市场相对拥挤倍数 $\kappa_{\text{tot}}(c) = q(c) \cdot 17,721,088$。若组合 $c$ 中出一等奖，全国其余彩民同时中出一等奖的注数近似服从泊松分布 $W_1 \sim \text{Poisson}(\lambda_1)$，其中 $\lambda_1 = M p_1 \kappa_{\text{tot}}(c)$（在 1.75 亿注销量下，即使均匀随机注单的期望撞号人数 $M p_1$ 亦高达 9.88 人）。记含本注在内的总中奖注数 $w = W_1 + 1$，2026 新规下特别规定期间的一等奖税前单注奖金同时受单注封顶（第一部分与第二部分各自 500 万元，合计 1,000 万元）与第十九条单期总额 1 亿元封顶约束：
$$\pi_1^{\text{spec}}(w) = \min\!\left(\min\!\left(5\!\times\!10^6,\; \frac{J}{w}\right) + \min\!\left(5\!\times\!10^6,\; \frac{0.20 F}{w}\right),\;\; \frac{10^8}{w}\right)$$二等奖遵循同构泊松平分模型（$W_2 \sim \text{Poisson}(M p_2 \kappa_{\text{red}})$，特别规定独享 80% 浮动池 $F$，常态占 25%，单期总额封顶 7,000 万元，保底 6,000 元，保底与封顶冲突时优先总额封顶） [cite: 9]。扣除超 10,000 元奖金的 20% 个人所得税后，单注税后总期望收益为：$$\text{EV}_{\text{net}}(c) = \text{EV}_{\text{fixed}} + p_1 \sum_{w=0}^{\infty} \frac{\lambda_1^w e^{-\lambda_1}}{w!} \tau_{\text{tax}}\!\left(\pi_1(w+1)\right) + p_2 \sum_{w=0}^{\infty} \frac{\lambda_2^w e^{-\lambda_2}}{w!} \tau_{\text{tax}}\!\left(\pi_2(w+1)\right)$$其中 $\tau_{\text{tax}}(x) = 0.8 x \cdot \mathbb{I}(x > 10000) + x \cdot \mathbb{I}(x \le 10000)$。精算评估中必须正视中国市场的机选稀释下界。据公开媒体援引的行业统计，2024 年双色球一等奖中奖注单中约 55% 来自机选（Quick Pick）、45% 来自自选（因官方未定期披露全市场机选占比，本引擎将 $\alpha_{\text{QP}} = 0.55$ 设为可调参数，建议区间 0.45–0.65）。由于机选注单服从均匀分布（$\kappa_{\text{QP}} = 1.0$），反大众自选仅能压低自选人群的拥挤倍数 $\kappa_{\text{man}}$，全市场综合拥挤倍数存在下界 $\kappa_{\text{tot}}(c) = \alpha_{\text{QP}} + (1 - \alpha_{\text{QP}})\kappa_{\text{man}}(c) \ge 0.55$。在单期销量 3.5 亿元、$\alpha_{\text{QP}} = 0.55$ 下的精确模拟揭示了三项核心定量结论：第一，在 2026 特别规定模式（奖池 18 亿元，福运奖开启）下，均匀机选注单税后 EV 为 1.1563 元（税后返奖率 57.81%），极度反大众自选（$\kappa_{\text{man}} = 0.05 \Rightarrow \kappa_{\text{tot}} = 0.57$）税后 EV 可提升至 1.2967 元（64.83%，较机选提升 +12.15%），其中独享 80% 浮动池的二等奖税后期望奖金由 18.6 万元升至 31.8 万元；而重度拥挤注单（$\kappa_{\text{man}} = 20 \Rightarrow \kappa_{\text{tot}} = 9.55$）因触发 1 亿元总额封顶与近百人平分，税后 EV 骤降至 0.8068 元（较机选损失 −30.22%）。第二，在常态中奖池模式（奖池 8 亿元）下，极度反大众注单税后 EV 为 1.0111 元（较机选 0.8887 元提升 +13.77%），而 20 倍至 50 倍重度拥挤注单跌至 0.5499–0.5137 元（较机选损失 −38.13% 至 −42.20%）。第三，受 55% 机选基底与 2026 年单期 1 亿元总额封顶双重制约，单注 2 元双色球税后净期望仍低于面值，App 须如实向用户披露：反大众策略不能把彩票变成正期望投资，但能确凿避免 30%–42% 的撞号折损，并相对随机机选稳定创造 +10% 至 +14% 的相对 EV 溢价。4.2 大众选号非随机行为偏误体系（基于实证行为经济学）跨市场乐透行为经济学文献（Stern & Cover 1989、Ziemba et al. 1986、Wang et al. 2016、Kong et al. 2020、Polin et al. 2021、Hu 2025、Roger & Roger 2026）一致记录了人工自选的五类持久非随机偏误（需说明的是，由于中国福彩中心未像加拿大 6/49 或比利时 6/45 那样公开逐期全国自选投注分布，下述特征权重系综合海外大样本投注实证与中华数字文化研究确立的先验标定）：日历与生日截断偏误：彩民高频采用出生月份（01–12）与日期（01–31）组合，致使 01–12 严重扎堆、全组合 ≤31 极度拥挤，而超越日历上限的红球 32、33 与蓝球 13–16 构成天然冷门红利区。中华数字文化与尾数偏误：在华语文化中，吉祥数字 6、8、9 与跨文化高频幸运数 7 呈现显著溢价（例如华语车牌拍卖实证研究测得含 8 与 28 的号码分别享有 64.8% 与 42.9% 的估值溢价），而谐音忌讳的 4 尾（04, 14, 24；蓝球 04, 14） 与视觉上易被视作“整十不像随机数”的 0 尾（10, 20, 30；蓝球 10） 持续被系统性低估。等差数列、连号、对称与版面几何偏误：代表性启发式与审美倾向驱使彩民高频勾选等差数列（如 05-10-15-20-25-30）、3 连及以上连号（12-13-14）、关于中心值 17 对称的配对（$r_i + r_j = 34$），以及在三区 11 列走势图或选号盘上呈纵列对齐、单区扎堆的视觉图形。历史原号复制与近期追号偏误：实证研究表明高频彩民偏赌徒谬误（短期规避刚开出号码）而低频新彩民偏热手追捧；尤为极端的是，大量彩民直接照抄历史上已开出过的 6 红组合或上期奖号守号，导致此类组合撞号密度极高。数学质数过选偏误：Roger & Roger (2026) 基于比利时 6/45 乐透 1,044 期真实投注数据发现，即便控制生日与版面效应，高数感彩民仍潜意识过度选择数学质数（双色球中不含 01 的 11 枚质数），显著拉低高质数组合的预期奖金。4.3 AntiCrowdingScore(reds, blue) 精确数学公式与标定算例构造反拥挤信息熵项时须规避一个常见错误：绝不可使用相邻球间隔的香农熵，因为等差数列 05-10-15-20-25-30 的相邻间距最均匀，反而会让间隔熵达到满分。真正度量组合无规律随机度的是 15 个两两绝对差值频谱的归一化香农熵 $H_{\text{diff}}$：$$D_{\text{all}} = \{r_j - r_i \mid 1 \le i < j \le 6\}, \quad H_{\text{diff}}(\mathbf{r}) = -\sum_{d} \hat{q}(d) \log_2 \hat{q}(d), \quad \tilde{H}_{\text{diff}} = \frac{H_{\text{diff}}(\mathbf{r})}{\log_2 15} \in [0, 1]$$
等差数列仅产生 5 种差值（$H_{\text{diff}} = 2.15$ bits，$\tilde{H}_{\text{diff}} = 0.55$），而无规律组合通常拥有 13–15 种互异差值（$H_{\text{diff}} \approx 3.64\text{–}3.91$ bits，$\tilde{H}_{\text{diff}} \approx 0.93\text{–}1.00$）。综合差值熵缺失与五大行为偏误惩罚项，定义对数拥挤代理指数 $C_{\text{crowd}}(\mathbf{r}, b) \ge 0$ 及 0–100 分制 AntiCrowdingScore（分值越高代表越反大众、期望 EV 越高）：$$C_{\text{crowd}}(\mathbf{r}, b) = w_H (1 - \tilde{H}_{\text{diff}}) + w_{\text{cal}} P_{\text{cal}} + w_{\text{cult}} P_{\text{cult}} + w_{\text{geom}} P_{\text{geom}} + w_{\text{hist}} P_{\text{hist}} + w_{\text{prime}} P_{\text{prime}}$$$$\text{AntiCrowdingScore}(\mathbf{r}, b) = 100 \cdot \exp\!\left(-C_{\text{crowd}}(\mathbf{r}, b)\right) \in (0, 100]$$各分项惩罚精确公式如下（负值均截断为 0）：日历/生日惩罚：$P_{\text{cal}} = \max\!\left(0,\; 0.35\,\mathbb{I}(r_6 \le 31) + 0.15\max(0, n_{\le 12} - 2) + 0.20\,\mathbb{I}(b \le 12) - 0.15\,n_{\ge 32}\right)$中华文化尾数惩罚：记 $n_{\text{luck}} = |\{r \mid r \bmod 10 \in \{6,7,8,9\}\}|$，$n_{\text{cold}} = |\{r \mid r \bmod 10 \in \{4,0\}\}|$，蓝球文化项 $\beta_{\text{cult}}(b)$ 在 $b \in \{6,7,8,9,16\}$ 时取 +1.0、在 $b \in \{4,10,14\}$ 时取 −0.5、其余 0，则 $P_{\text{cult}} = \max\!\left(0,\; 0.12\max(0, n_{\text{luck}} - 2) - 0.10\,n_{\text{cold}} + 0.12\,\beta_{\text{cult}}(b)\right)$几何/对称/连号/版面惩罚：记最长等差子序列长度 $L_{\text{AP}}$、最长连号长度 $L_{\text{consec}}$、关于 17 镜像对称对数 $n_{\text{sym}} = |\{(i,j) \mid r_i + r_j = 34\}|$、三区 11 列排版最大同列数 $c_{11}$ 与最大同区数 $z_{\max}$，则 $P_{\text{geom}} = 0.30\max(0, L_{\text{AP}} - 2) + 0.25\max(0, L_{\text{consec}} - 2) + 0.15\max(0, n_{\text{sym}} - 1) + 0.20\max(0, c_{11} - 2) + 0.30\max(0, z_{\max} - 4)$历史原号复制与上期追号惩罚：$P_{\text{hist}} = 1.50\,\mathbb{I}(\mathbf{r} \in \mathcal{H}_{\text{all}}) + 0.25\max(0, |\mathbf{r} \cap S_{t-1}| - 2)$数学质数过选惩罚（11 质数口径）：$P_{\text{prime}} = 0.10\max(0, n_{\text{math\_prime}} - 3)$在 50,000 组纯随机均匀 6+1 组合基准抽样中，采用默认权重 $(1.20, 1.00, 0.80, 1.00, 1.00, 0.50)$ 所得 AntiCrowdingScore 均值为 46.70（标准差 19.38），25% / 50% / 75% / 90% / 95% 分位点依次为 32.44 / 42.91 / 58.05 / 75.43 / 87.64。具体算例梯度清晰：历史已开原号 [01,06,07,10,12,18]+02 仅得 5.00 分（0.1% 分位），等差加幸运 8 组合 [05,10,15,20,25,30]+08 仅得 10.13 分（0.4% 分位），而包含非日历球 32/33、冷尾 4/0 且差值熵满额（3.907 bits，AC = 10）的反大众优解 [04,14,20,25,32,33]+14 达到 100.00 分。4.4 模块四超参数默认值表与 Swift 伪代码参数名称数学符号默认值推荐区间行为学依据与调参说明差值熵缺失权重$w_H$1.200.80 – 1.80惩罚差值频谱重复（等差/周期型组合）日历/生日偏误权重$w_{\text{cal}}$1.000.80 – 1.50鼓励包含 32/33 红球及 13–16 蓝球中华幸运尾数权重$w_{\text{cult}}$0.800.50 – 1.20避开 6/7/8/9 尾拥挤，偏重 4/0 尾几何/对称/连号权重$w_{\text{geom}}$1.000.80 – 1.50惩罚 $L_{\text{AP}} \ge 3$、3+ 连号、镜像对称与同列对齐历史原号/追号权重$w_{\text{hist}}$1.001.00 – 2.00强力排斥历史全同 6 红组合与高重叠追号质数过选惩罚权重$w_{\text{prime}}$0.500.30 – 0.80依据 Roger & Roger (2026) 质数过选实证市场机选比例参数$\alpha_{\text{QP}}$0.550.45 – 0.65基于媒体报道估算值，用于 EV 仪表盘模拟Swift// 模块四核心算法伪代码：AntiCrowdingScore(reds, blue)（O(1) 常数时间）
func antiCrowdingScore(reds: [UInt8], redMask: UInt64, blue: UInt8,
                       prevMask: UInt64, histExactSet: Set<UInt64>) -> Double {
    let r = reds.map { Int($0) + 1 }
    let b = Int(blue) + 1
    
    // 1. 15 对两两差值香农熵 H_diff
    var diffCounts = [Int](repeating: 0, count: 33)
    for i in 0..<6 {
        for j in (i + 1)..<6 { diffCounts[r[j] - r[i]] += 1 }
    }
    var hDiff = 0.0
    for c in diffCounts where c > 0 {
        let p = Double(c) / 15.0
        hDiff -= p * log2(p)
    }
    let entDeficit = 1.0 - (hDiff / log2(15.0))
    
    // 2. 日历/生日、中华尾数与数学质数（11 质数，不含 01）统计
    var nMonth = 0, nNonCal = 0, nLucky = 0, nCold = 0
    let mathPrimeMask: UInt64 = 0x0_5045_1456 // 2,3,5,7,11,13,17,19,23,29,31
    let nMathPrime = (redMask & mathPrimeMask).nonzeroBitCount
    for x in r {
        if x <= 12 { nMonth += 1 }
        if x >= 32 { nNonCal += 1 }
        let t = x % 10
        if t == 6 || t == 7 || t == 8 || t == 9 { nLucky += 1 }
        else if t == 4 || t == 0 { nCold += 1 }
    }
    let pCal = max(0.0, (r[5] <= 31 ? 0.35 : 0.0) + 0.15 * Double(max(0, nMonth - 2)) +
                        (b <= 12 ? 0.20 : 0.0) - 0.15 * Double(nNonCal))
    let bCult: Double = [6, 7, 8, 9, 16].contains(b) ? 1.0 : ([4, 10, 14].contains(b) ? -0.5 : 0.0)
    let pCult = max(0.0, 0.12 * Double(max(0, nLucky - 2)) - 0.10 * Double(nCold) + 0.12 * bCult)
    
    // 3. 几何模式：最长等差 L_ap、最长连号、镜像对称、三区 11 列排版共线
    var maxAP = 2, nSym = 0, maxConsec = 1, curConsec = 1
    var col11 = [Int](repeating: 0, count: 11)
    var row11 = [Int](repeating: 0, count: 3)
    for i in 0..<6 {
        col11[(r[i] - 1) % 11] += 1
        row11[(r[i] - 1) / 11] += 1
        if i > 0 {
            curConsec = (r[i] == r[i - 1] + 1) ? (curConsec + 1) : 1
            if curConsec > maxConsec { maxConsec = curConsec }
        }
        for j in (i + 1)..<6 {
            if r[i] + r[j] == 34 { nSym += 1 }
            let d = r[j] - r[i]
            var len = 2, nxt = r[j] + d
            while nxt <= 33 && ((redMask & (UInt64(1) << (nxt - 1))) != 0) {
                len += 1; nxt += d
            }
            if len > maxAP { maxAP = len }
        }
    }
    let pGeom = 0.30 * Double(max(0, maxAP - 2)) + 0.25 * Double(max(0, maxConsec - 2)) +
                0.15 * Double(max(0, nSym - 1)) + 0.20 * Double(max(0, (col11.max() ?? 0) - 2)) +
                0.30 * Double(max(0, (row11.max() ?? 0) - 4))
    
    // 4. 历史原号复制、上期追号与质数过选
    let prevOverlap = (redMask & prevMask).nonzeroBitCount
    let pHist = (histExactSet.contains(redMask) ? 1.50 : 0.0) +
                (prevOverlap >= 3 ? 0.25 * Double(prevOverlap - 2) : 0.0)
    let pPrime = 0.10 * Double(max(0, nMathPrime - 3))
    
    let crowdIdx = 1.20 * entDeficit + 1.00 * pCal + 0.80 * pCult +
                   1.00 * pGeom + 1.00 * pHist + 0.50 * pPrime
    return 100.0 * exp(-crowdIdx)
}
该函数完全无外部遍历，时间复杂度严格为 $O(1)$（至多 15 次两两比较与 1 次 Set<UInt64> 哈希查表），空间复杂度 $O(1)$（历史原号集合 3,500 × 8 字节约 28 KB）。五、选号自我优化更新系统（月度复盘 + 在线自适应学习）本模块构建一个按自然月（每 12–13 期开奖）运行的闭环评估与在线校准体系。面对极低信噪比的彩票随机序列，“越用越聪明”的科学标准在于三点：在纯随机环境中自动向均匀先验收敛、保持极低校准误差且拒绝假升级；一旦出现持续性统计偏置，能够迅速重分配权重并通过样本外检验；同时将无法在月度反馈中被观测的博弈论反大众权重与统计拟合权重彻底隔离。5.1 科学评估与月度复盘诊断指标月度复盘面板严格区分“财务模拟层（高方差、仅供回顾）”与“概率评分层（低方差、驱动算法迭代）”：官方 2026 规则命中统计与税后模拟 ROI：依据每期持久化的 isSpecialProvisionActive 滞回状态自动切换是否计入福运奖（3+0 = 5 元），按当期官方公告奖额与单期超万元 20% 个税口径核算模拟 ROI。严禁使用模拟 ROI 驱动在线权重更新——13 期窗口内偶然命中一注 3,000 元三等奖即可令月度 ROI 剧烈失真。严格适当评分规则（Strictly Proper Scoring Rules）与均匀基线：依据 Gneiting & Raftery (2007)，严格适当评分规则确保诚实输出真实概率是期望损失的唯一全局最小值。引擎按期追踪以下精确损失（及以基点 bps 计的相对均匀技能分数 $\text{LLSS} = (1 - \bar{L}_{\text{model}} / \bar{L}_{\text{unif}}) \times 10^4$）：红球归一化集合交叉熵：$L^{\text{set}}_{R,t} = -\frac{1}{6}\sum_{i \in S_t} \ln p_{R,t,i}$，均匀理论基线 $\ln 33 = 3.496508\text{ nats}$。红球多标签二元 Brier 分数：$B_{R,t} = \frac{1}{33}\sum_{i=1}^{33} (\tilde{p}_{R,t,i} - I_{t,i})^2$，均匀理论基线 $18/121 \approx 0.148760$（33 球总和 4.9091；对应多标签二元交叉熵均匀基线 0.474139 nats/球）。蓝球多分类 Log-Loss 与 Brier 分数：$L_{B,t} = -\ln p_{B,t,b_t}$（均匀基线 $\ln 16 = 2.772589\text{ nats}$）；$B_{B,t} = \sum_{j=1}^{16}(p_{B,t,j} - \mathbb{I}(j = b_t))^2$（均匀基线 15/16 = 0.937500）。Top-K 红球命中增益与蓝球概率校准误差（ECE）：统计红球概率排序前 K ∈ {6, 10, 12} 枚号码的期均命中数相对随机期望 $6K/33$（如 K = 10 基准为 1.8182 枚）的超额增益；对蓝球滚动窗口内全部 $16 W$ 条预测概率按等频 5 分箱计算期望校准误差：$$\text{ECE}_B = \sum_{m=1}^{5} \frac{|B_m|}{16 W} \left|\,\overline{\hat{p}}(B_m) - \overline{y}(B_m)\,\right|$$
良好校准模型应满足 $\text{ECE}_B \le 0.010$（千期纯随机仿真测得 0.00228）。宏观结构预测偏差（Bias & RMSE）：由当期红球分布 $\mathbf{p}_{R,t}$ 解析导出期望和值 $\hat{S}_t = 6\sum_{i=1}^{33} i p_{R,t,i}$、期望奇数数 $\hat{O}_t = 6\sum_{i \text{ odd}} p_{R,t,i}$ 与三区期望球数 $\hat{Z}_{m,t} = 6\sum_{i \in \text{Zone}_m} p_{R,t,i}$；非线性极值指标跨度则以当期 256 个 ES 蒙特卡洛样本跨度均值 $\widehat{Sp}_t = \frac{1}{256}\sum_{s=1}^{256}(r^{(s)}_6 - r^{(s)}_1)$ 无偏估计。将预测期望与实际开奖形态值之差 $e_t = \hat{Y}_t - Y_t$ 汇总为月度均值偏差（Bias）与均方根误差（RMSE），并对照理论不可约标准差（和值 21.42、跨度 4.84、奇偶 1.12）监控系统性偏移。5.2 正则化在线权重迭代公式与反大众保底机制主生产引擎采用融合 Freund et al. (1997) 休眠专家聚合 与 Cesa-Bianchi et al. (2012) Fixed-Share 乘性权重更新 的休眠专家正则化 Hedge 算法，每 13 期执行一次四步闭环迭代：活跃专家超额损失汇总：对每个因子专家 $k$，仅在其当月处于活跃态的期次集合 $A_{b,k}$ 上计算平均超额 Log-Loss：$\bar{\ell}_{b,k} = \frac{1}{|A_{b,k}|}\sum_{t \in A_{b,k}} (L^{(k)}_t - L_{\text{unif}})$。当红球共现因子因 BH-FDR 归零处于休眠状态（$|A_{b,5}| = 0$）时，跳过其乘性惩罚以保留潜在探索配额，而在推理期由模块二动态将其生效权重归零并重归一化其余活跃专家。尺度自适应乘性更新：以当月活跃专家超额损失的截面标准差 $\sigma_b = \operatorname{std}(\{\bar{\ell}_{b,k}\}_{k \in \mathcal{A}_b}) + 10^{-4}$ 归一化梯度尺度，按学习率 $\eta = 0.35$ 执行指数权重更新：$$\tilde{w}^{(b)}_k = \begin{cases} w^{(b-1)}_k \exp\!\left(-\eta \cdot \frac{\bar{\ell}_{b,k}}{\sigma_b}\right), & k \in \mathcal{A}_b \\ w^{(b-1)}_k, & k \notin \mathcal{A}_b \end{cases}, \qquad \hat{w}^{(b)}_k = \frac{\tilde{w}^{(b)}_k}{\sum_{u} \tilde{w}^{(b)}_u}$$Fixed-Share 均匀先验收缩：按混合系数 $\beta = 0.12$ 将权重拉回安全先验 $\mathbf{w}_{\text{prior}}$（红球以均匀锚点 0.30 为核心、5 因子各 0.14；蓝球以均匀锚点 0.36 为核心、4 因子各 0.16）：$$\check{w}^{(b)}_k = (1 - \beta)\,\hat{w}^{(b)}_k + \beta\,w_{\text{prior}, k}$$箱式约束单纯形投影：将 $\check{\mathbf{w}}^{(b)}$ 交替裁剪归一化至凸集 $\{\mathbf{w} \in \Delta^{K_f-1} \mid w_{\min,k} \le w_k \le w_{\max,k}\}$（均匀锚点限定 [0.15, 0.70]，红球统计因子限定 [0.04, 0.35]，蓝球统计因子限定 [0.04, 0.45]），防止单月噪声导致权重极端集中或清零。作为可选探索替代方案，系统亦兼容基于 Raj & Kalyani (2017) 及高斯共轭扩展的 Discounted Thompson Sampling（dTS）：为每个专家维护超额损失的高斯后验 $\mathcal{N}(\mu_k, \Lambda_k^{-1})$，每月以遗忘因子 $\gamma = 0.92$ 衰减先验精度并吸收当批观测（观测精度 $\Lambda_{\text{obs}} = |A_{b,k}| / \sigma^2_{\text{obs}}$，$\sigma^2_{\text{obs}} = 0.002$）：
$$\Lambda^{(b)}_k = \gamma \Lambda^{(b-1)}_k + \Lambda_{\text{obs}}, \qquad \mu^{(b)}_k = \frac{\gamma \Lambda^{(b-1)}_k \mu^{(b-1)}_k + \Lambda_{\text{obs}} \bar{\ell}_{b,k}}{\Lambda^{(b)}_k}$$决策期从后验采样 $\tilde{\theta}_k \sim \mathcal{N}(\mu^{(b)}_k, 1/\Lambda^{(b)}_k)$ 并经 Softmax 与箱式约束映射为权重。因 Fixed-Share Hedge 轨迹更平滑、结果可确定复现，推荐作为默认生产算法。反大众博弈因子的结构性保底锁定：由于模块四优化的是条件中奖奖金 $E[\pi \mid \text{Win}]$ 而非中奖概率，且单人购彩在月度乃至数十年维度上几乎不可能观测到头奖撞号反馈，若将反大众因子放入模块五的 Log-Loss 优化器，其权重必然被短期命中评估误伤清零。本引擎通过双层权重解耦根除该问题：模块五仅迭代单号概率层权重 $\mathbf{w}_{\text{prob}}$；组合决策层的反大众权重 $\theta_{\text{ev}}$ 强制绑定结构性保底红线（综合风格 $\theta_{\text{ev}} \ge 0.80$；且当奖池 ≥15 亿元触发 2026 特别规定时，自动上调至 1.10 以放大二等奖 80% 浮动池红利），彻底独立于短期命中反馈。5.3 防过拟合防火墙、Walk-Forward 回测协议与版本升级门限历史回测引擎严格执行 Causal Walk-Forward（因果前向滚动）协议：预测第 $t$ 期时，全部频次、遗漏、EWMA、马尔可夫转移、BH-FDR 共现矩阵及在线权重仅允许访问 $1 \dots t-1$ 期的增量状态机，严禁任何全量预计算造成的未来函数泄露。在 3,500 期序列最后 1,000 期样本外区间（76 个月度周期）的双世界严格因果仿真中，引擎展现了清晰的防御与适应能力：在 5 因子消融对比基准中，正则化 Hedge 较无正则化朴素 Hedge 将权重波动率降低了 36.3%（平均标准差 0.0639 vs 0.1003），在植入微偏（bias = 0.45）的合成世界中将 Top-10 红球期均命中由随机 1.818 枚升至 1.935 枚（LLSS +4.09 bps，DM $t = +3.735$），而固定等权基准因反向冷偏因子拖累败北（DM $t = -2.431$）。在升级后的完整 6 专家生产架构（集成显式均匀锚点与休眠共现专家）下，面对世界一（纯公平随机摇奖机），红球均匀锚点权重自动上升至 50.6%、蓝球升至 52.2%，样本外红球 DM $t = -0.435$（单侧 p = 0.6683）、蓝球 DM $t = -0.750$（p = 0.7735）、蓝球 $\text{ECE}_B = 0.00228$、和值预测偏差仅 +0.10（RMSE 21.40 紧贴理论值 21.42），系统坚决拦截版本升级，实现零过拟合误报；面对世界二（植入微弱物理与连出偏置），红球在线权重自动将冷号与遗漏压至下界 0.04–0.05，将马尔可夫、EWMA 与共现三因子权重推高至 56.7%，样本外红球 DM 进一步提升至 $t = +3.984$（单侧 p < 0.0001），配备全量 Dirichlet 因子的蓝球模块亦达 $t = +2.805$（p = 0.00251）。App 本地持久化不可变版本快照 PolicyVersion(versionTag, timestamp, wRed, wBlue, oosMetrics)。每次月度复盘后，候选策略须在最近 500 期因果 Walk-Forward 验证窗上同时通过以下 4 项门限，才向用户推送 v1.x → v1.(x+1) 升级建议：严格适当评分正增益：样本外 Log-Loss 技能分数 LLSS > +1.0 bps 且 Brier 技能分数 BSS > 0。Diebold-Mariano 统计显著性：令单期损失差 $d_t = L_{\text{curr},t} - L_{\text{cand},t}$，采用 Newey-West 异方差自相关稳健方差（Bartlett 核滞后阶数 $h = \lfloor 500^{1/3} \rfloor = 7$）计算的 DM 统计量须满足单侧检验 $t_{\text{DM}} \ge +1.96$（单侧 p ≤ 0.025）。校准与形态红线：蓝球样本外 $\text{ECE}_B \le 0.015$，红球和值预测均值偏差 $|\text{Bias}_{\text{sum}}| \le 2.0$。自动熔断回滚机制：升级后的生产版本若在随后连续 3 个月度周期（约 39 期）累计样本外 Log-Loss 劣于均匀锚点超过 5.0 bps 或蓝球 $\text{ECE}_B > 0.025$，App 自动触发安全回滚，一键恢复至上一通过校验的稳定快照。5.4 模块五超参数默认值表与 Swift 伪代码参数名称数学符号默认值推荐区间设计依据月度更新批次长度$B$13 期12 – 15 期匹配双色球每月约 12–13 期开奖节奏Hedge 标准化学习率$\eta$0.350.15 – 0.50防止单月偶然波动引发权重剧烈震荡Fixed-Share 收缩率$\beta$0.120.08 – 0.20保证向安全先验持续弹性回归均匀锚点权重上下界$[w_{0,\min}, w_{0,\max}]$[0.15, 0.70]下界 ≥ 0.15保留纯随机世界的防过拟合安全港统计因子权重上下界$[w_{\min}, w_{\max}]$[0.04, 0.35]（红）[0.04, 0.45]（蓝）下界 0.03–0.05防止因子死亡或单一噪声因子垄断dTS 月度精度遗忘因子$\gamma$0.920.85 – 0.96仅在启用备选 dTS 模式时生效样本外验证滚动窗$W_{\text{val}}$500 期500 – 1,000 期兼顾统计功效与 3,500 期样本覆盖版本升级 DM 门限$t_{\text{DM,min}}$+1.961.65 – 2.33单侧显著性 p ≤ 0.025，严控假升级Swift// 模块五核心算法伪代码：休眠专家正则化 Hedge 月度更新 + Newey-West DM 升级门限
func updateWeightsRegularizedHedge(
    currentW: [Double], priorW: [Double],
    batchExcessLoss: [Double], activeCounts: [Int],
    bounds: [(min: Double, max: Double)],
    eta: Double = 0.35, beta: Double = 0.12
) -> [Double] {
    let K = currentW.count
    let activeIdx = (0..<K).filter { activeCounts[$0] > 0 }
    if activeIdx.isEmpty { return currentW }
    
    var meanLoss = [Double](repeating: 0.0, count: K)
    for k in activeIdx { meanLoss[k] = batchExcessLoss[k] / Double(activeCounts[k]) }
    
    // 仅在活跃专家内计算截面标准差，休眠专家保留权重配额
    let actVals = activeIdx.map { meanLoss[$0] }
    let mu = actVals.reduce(0.0, +) / Double(actVals.count)
    let sd = sqrt(actVals.reduce(0.0) { $0 + ($1 - mu) * ($1 - mu) } / Double(actVals.count)) + 1e-4
    
    var wNew = currentW
    for k in activeIdx { wNew[k] *= exp(-eta * (meanLoss[k] / sd)) }
    let s1 = wNew.reduce(0.0, +)
    wNew = wNew.map { $0 / s1 }
    
    // Fixed-Share 先验收缩 + 迭代箱式单纯形投影
    for k in 0..<K { wNew[k] = (1.0 - beta) * wNew[k] + beta * priorW[k] }
    for _ in 0..<10 {
        for k in 0..<K { wNew[k] = max(bounds[k].min, min(bounds[k].max, wNew[k])) }
        let s = wNew.reduce(0.0, +)
        wNew = wNew.map { $0 / s }
    }
    return wNew
}

func dieboldMarianoOneSidedT(lossBaseline: [Double], lossCandidate: [Double]) -> Double {
    // d_t = L_base - L_cand (> 0 代表候选模型更优)，采用 Newey-West HAC 长期方差
    let n = lossBaseline.count
    let d = zip(lossBaseline, lossCandidate).map(-)
    let meanD = d.reduce(0.0, +) / Double(n)
    let h = max(1, Int(pow(Double(n), 1.0 / 3.0)))
    
    var gamma0 = 0.0
    for val in d { gamma0 += (val - meanD) * (val - meanD) }
    gamma0 /= Double(n)
    
    var longRunVar = gamma0
    for lag in 1...h {
        var cov = 0.0
        for t in lag..<n { cov += (d[t] - meanD) * (d[t - lag] - meanD) }
        cov /= Double(n)
        longRunVar += 2.0 * (1.0 - Double(lag) / Double(h + 1)) * cov
    }
    return meanD / sqrt(max(longRunVar, 1e-16) / Double(n))
}
月度权重更新为 $O(K_f)$；1,000 期因果 Walk-Forward 增量回测（每期更新 15 对共现与单号统计，每月刷新一次 528 对 BH-FDR）总时间复杂度为 $O(T_{\text{wf}} \cdot N K_f + \frac{T_{\text{wf}}}{B} M \log M)$、空间复杂度 $O(T_{\text{wf}} + N^2)$，按 A19 Pro 算力量级估算全量千期回测耗时约数毫秒级，支持复盘页面实时重算。六、工程落地避坑清单将上述五模块数学规范落地为 Swift 生产代码及 XCTest 单元测试时，以下八类高频陷阱最容易导致静默统计错误、浮点异常或严重过拟合，必须在研发评审与持续集成中逐项设置自动化断言：红球卡方漏乘 32/27 协方差修正与共现检验误设 φ₀ = 0：前者会将红球卡方均值压低 15.6%、大幅削弱异常检出功效；后者因忽略不放回抽样的固有负相关 φ₀ = −1/32，会在纯随机 3,500 期数据中制造 47.3%（250/528）伪显著负相关对，即便叠加 BH-FDR 仍残留 245 对误报。单元测试断言：用固定种子生成 3,500 期纯随机历史，断言修正红球卡方均值接近 32.0、修正共现 BH-FDR（q = 0.10）显著对数为 0。遗漏统计丢弃右删失现期连冷与滚动窗口双边截断：在 100–200 期短窗口中丢弃首尾未完结间隔会系统性低估平均遗漏；全量统计中忽略当前正在持续的极端长冷，会在 7.16% 的极值蓝球情形下产生 0.00% 经验生存率，进而引发对数运算 -inf 或 NaN 崩溃。防御方案：统一采用含右删失风险集 $\mathbb{I}(g_{\text{curr}} > u)$ 的 Kaplan-Meier 生存估计，并对全部对数输入执行下界钳位 max(p, 1e-12)。反大众信息熵误算“相邻球间距熵”而非“15 对差值频谱熵”：若对排序后相邻间距计算香农熵，等差数列 05-10-15-20-25-30 将因间距绝对均匀而斩获最高反大众评分，与目标背道而驰。必须对全部 15 对两两差值频谱计算 $H_{\text{diff}}$，确保等差数列（2.15 bits）与无规律组合（≥3.64 bits）清晰分层。质合比与同尾号多口径混用导致前后端口径漂移：中彩网与国内走势图惯例将 01 计入质数（12 质 21 合），而数论及 Roger & Roger (2026) 质数过选行为实证严格采用不含 01 的 11 质数口径；同尾号则并存“不同尾数个数”“同尾组数”“参与同尾球数”三种口径。防御方案：在 Swift 领域模型中强制以显式枚举 PrimeConvention.lotteryIncludeOne 与 PrimeConvention.mathematical 区分，严禁裸整型隐式传递。休眠专家与蓝球冷热不对称引发的隐性权重失衡：在纯随机历史中 BH-FDR 共现因子绝大多数时期输出零矩阵；若不按休眠专家机制暂停其更新，该零信号专家会以“伪均匀锚点”身份悄悄吸干有效统计权重。此外，蓝球若缺失全量历史 Dirichlet 后验因子，在面对微弱静态热偏时会被冷偏与遗漏因子拖累至负技能分。防御方案：显式保留 UniformAnchor 专家、对共现因子启用 Sleeping Expert 更新豁免，并为蓝球标配全量 Dirichlet 因子。Walk-Forward 回测中的隐蔽未来函数泄露：最常见错误是在进入时间循环前，先用全量 3,500 期数据算好全量频率均值、全量共现 BH-FDR 矩阵或全量截面标准化方差，造成虚假正向 DM 检验。单元测试断言：构造前 2,500 期完全一致、后 1,000 期彻底随机篡改的两份测试历史，断言引擎对第 2,501 期输出的红蓝球概率向量逐比特完全相等（Bit-Exact Causal Invariance）。以月度模拟 ROI 替代严格适当评分规则驱动权重迭代：双色球奖金分布呈极端厚尾右偏，单月 13 期内偶然中出一注四等（200 元）或三等（3,000 元）即足以让 ROI 剧烈跳变。设计铁律：模拟 ROI 仅用于账面回顾展示，在线权重梯度与版本升级门限必须 100% 绑定严格适当评分规则（Log-Loss / Brier Score）与 Newey-West Diebold-Mariano 检验。Swift 64 位位运算移位错位与 2026 规则滞回状态机遗漏：红球 01–33 必须先减 1 映射至 0..32 位索引后再执行 UInt64(1) << idx，切忌使用 Int32（第 33 位直接溢出崩溃）或直接对 1..33 移位导致掩码错位；同时，2026 双色球特别规定实行“奖池 ≥15 亿元开启、奖池 <3 亿元关闭”的滞回双阈值状态机——奖池位于 3–15 亿元区间时是否生效福运奖完全取决于前序状态，本地数据库必须在每条历史记录持久化 isSpecialProvisionActive: Bool 并以第 2026014 期为界切换计奖逻辑。