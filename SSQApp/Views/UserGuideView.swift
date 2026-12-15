import SwiftUI

private enum GuideSection: String, CaseIterable, Identifiable {
    case quickStart = "3分钟上手"
    case tabs = "五大页面"
    case stylesAndRules = "流派与新规"
    case glossaryAndFAQ = "词典与FAQ"

    var id: String { rawValue }
}

/// App 内置全场景使用说明书（大白话实战为主 + 折叠式进阶数理词典 & 排错 FAQ）
public struct UserGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var activeJump: GuideSection = .quickStart

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                VStack(spacing: 0) {
                    quickJumpBar(proxy: proxy)

                    ScrollView {
                        VStack(spacing: 16) {
                            heroBoundaryCard
                                .id(GuideSection.quickStart)
                            threeMinuteWorkflowCard
                            tabsAndDockCard
                                .id(GuideSection.tabs)
                            stylesGuideCard
                                .id(GuideSection.stylesAndRules)
                            badgesAndLightsCard
                            rules2026Card
                            mathGlossaryCard
                                .id(GuideSection.glossaryAndFAQ)
                            faqCard
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                        .padding(.bottom, 32)
                    }
                    .scrollIndicators(.hidden)
                }
            }
            .background(AppTheme.canvas(scheme).ignoresSafeArea())
            .navigationTitle("使用说明")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        Haptics.light()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func quickJumpBar(proxy: ScrollViewProxy) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(GuideSection.allCases) { sec in
                    let selected = activeJump == sec
                    Button {
                        Haptics.selection()
                        activeJump = sec
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            proxy.scrollTo(sec, anchor: .top)
                        }
                    } label: {
                        Text(sec.rawValue)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(selected ? AppTheme.primaryCTAForeground(scheme) : AppTheme.textSecondary(scheme))
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background(
                                Capsule().fill(selected ? AppTheme.primaryCTA(scheme) : AppTheme.card(scheme))
                            )
                            .overlay(
                                Capsule().strokeBorder(AppTheme.border(scheme), lineWidth: selected ? 0 : 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(AppTheme.canvas(scheme))
    }

    // MARK: - 1. 30 秒看懂定位与科学边界

    private var heroBoundaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("30 秒看懂定位")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("概率 1 / 17,721,088")
                    .font(.caption2.weight(.bold))
                    .monoNumeric()
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(AppTheme.emerald.opacity(0.24)))
                    .foregroundStyle(AppTheme.emerald)
            }

            Text("物理摇奖每期独立，没有任何软件能保证中头奖。SSQQuant 的真正价值在于以下三件事：")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.78))

            VStack(alignment: .leading, spacing: 8) {
                heroBullet("1. 避堵提升税后 EV", "避开生日、吉利尾数和对称号码，少跟别人平分一二等奖。")
                heroBullet("2. 理性记账不超支", "按 2026 新规（含福运奖）自动验奖，守住月预算上限。")
                heroBullet("3. 严防自欺过拟合", "默认保留均匀概率锚点，没真信号绝不乱改权重。")
            }
        }
        .bentoCard(hero: true, padding: 18)
    }

    private func heroBullet(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.emerald)
            Text(detail)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.75))
        }
    }

    // MARK: - 2. 每期 3 分钟标准实战流程

    private var threeMinuteWorkflowCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("每期 3 分钟实战流程", tag: "日常必看")

            workflowStep(
                badge: "开奖前",
                badgeColor: AppTheme.emerald,
                title: "周二 / 四 / 日 20:00 前",
                body: "点右下角绿色圆按钮同步最新期 → 在「推荐」页选流派（推荐综合最优）或去「体检」验自选号 → 点「复制」抄号，点「入本」存档。"
            )
            workflowStep(
                badge: "开奖后",
                badgeColor: AppTheme.blueBallMid,
                title: "21:30 提醒后自动核对",
                body: "再点绿色同步按钮 → 进「选号本」看高亮命中球；实际买过就点左下角切为「已实买 (¥2)」，卡包净盈亏与本月预算自动入账。"
            )
            workflowStep(
                badge: "每月1次",
                badgeColor: AppTheme.amber,
                title: "每满约 13 期做一次复盘",
                body: "进「进化」点「运行 500 期回测」→ 仅当 4 盏门限绿灯全亮时点「确认升级」，有灰灯说明近期纯随机，维持现状即可。"
            )
        }
        .bentoCard()
    }

    private func workflowStep(badge: String, badgeColor: Color, title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Text(badge)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(badgeColor))
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
            }
            Text(body)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary(scheme))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(11)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.cardElevated(scheme)))
    }

    // MARK: - 3. 五大核心页面与底部 Dock 全解

    private var tabsAndDockCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("五大核心页面与底部 Dock", tag: "按钮全解")

            tabDescRow(icon: "arrow.triangle.2.circlepath", color: AppTheme.emerald, name: "右下角绿色圆按钮", desc: "一键国内直连抓最新开奖（500.com → 福彩官网 → 静态镜像三级容灾），同步后自动更新推荐与小组件。")
            tabDescRow(icon: "sparkles", color: AppTheme.textPrimary(scheme), name: "1. 推荐", desc: "黑卡看最新开奖与 2026 福运奖开关，2×2 卡片看随机性/策略/EV，切换 4 大流派、重新采样、复制或入本。")
            tabDescRow(icon: "chart.bar.xaxis", color: AppTheme.textPrimary(scheme), name: "2. 实验室", desc: "全量随机性审计、红蓝频次柱状图、KM 右删失遗漏生存曲线、528 对共现网络，以及 2026 平分制 EV 滑尺仿真器。")
            tabDescRow(icon: "viewfinder", color: AppTheme.textPrimary(scheme), name: "3. 体检", desc: "点选 6 红 + 1 蓝（或点「随机补齐」），立即测出反大众拥挤分、3500+ 期历史原号撞车检查与 10 项形态诊断。")
            tabDescRow(icon: "ticket", color: AppTheme.textPrimary(scheme), name: "4. 选号本", desc: "立体卡包看累计中奖/投入/净盈亏；右上角「+ 录单」支持 1~99 倍与个税悬崖预警，「研究」看实盘概率归因与偏误体检；票根直接调倍与验奖。")
            tabDescRow(icon: "waveform.path.ecg", color: AppTheme.textPrimary(scheme), name: "5. 进化", desc: "含「软件无线更新 (AltStore OTA)」、GitHub 私有库 / iCloud 双向云同步、500 期 Walk-Forward 回测、国内抓数源、主题与 21:30 提醒。")
        }
        .bentoCard()
    }

    private func tabDescRow(icon: String, color: Color, name: String, desc: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(color)
                .frame(width: 24, height: 24)
                .background(Circle().fill(AppTheme.cardElevated(scheme)))
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Text(desc)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - 4. 四大推荐流派怎么选

    private var stylesGuideCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("四大推荐流派怎么选", tag: "选号风格")

            styleRow("综合最优（日常首选）", badge: "最均衡", color: AppTheme.emerald, detail: "兼顾概率、结构与避堵；当 2026 福运奖开启时自动抬高反拥挤权重（0.80 → 1.10）。")
            styleRow("高 EV（反大众高 EV）", badge: "避撞号", color: AppTheme.blueBallMid, detail: "狠狠避开生日号、连号、吉利尾数和常见图案，奖池 ≥15 亿想博少人平分时首选。")
            styleRow("形态均衡", badge: "经典型", color: AppTheme.textPrimary(scheme), detail: "严格锚定全部 110 万+ 组合中密度最高的核心结构区（和值/奇偶/AC值/区间）。")
            styleRow("极冷回补", badge: "冷号向", color: AppTheme.amber, detail: "侧重长遗漏与低频号；请记住物理摇奖无记忆，长遗漏不会提升下期开出概率。")
        }
        .bentoCard()
    }

    private func styleRow(_ name: String, badge: String, color: Color, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Text(badge)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(color)
            }
            Text(detail)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary(scheme))
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.cardElevated(scheme)))
    }

    // MARK: - 5. 颜色徽章与红绿灯速查

    private var badgesAndLightsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("颜色徽章与红绿灯速查", tag: "一眼看懂")

            lightRow(color: AppTheme.emerald, title: "翡翠绿", detail: "反拥挤分 ≥70（低撞号高EV）/ 形态核心高密区 / 纯随机吻合 / 预算健康（✦ 理性健康）。")
            lightRow(color: AppTheme.amber, title: "琥珀黄", detail: "反拥挤分 40~69（常规区间）/ 形态处于边缘区间 / 局部频次或分布波动信号。")
            lightRow(color: AppTheme.redBallMid, title: "警示红", detail: "反拥挤分 <40（大众扎堆易平分）/ 历史 3500+ 期曾原号开出 / 本月已超预算上限。")
        }
        .bentoCard()
    }

    private func lightRow(color: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
                .padding(.top, 4)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }
        }
    }

    // MARK: - 6. 2026 双色球新规与个税速查

    private var rules2026Card: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("2026 双色球新规与个税", tag: "2026014 期起")

            Text("• 奖池滞回开关：奖池 ≥ 15 亿元时激活「2026 福运奖开启」，一直维持到跌破 < 3 亿元才回落为「常态奖池模式」。")
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary(scheme))
            Text("• 特别规定变化：新增「福运奖」（红球中 3 个且蓝球未中，3+0 = ¥5），二等奖按新规享 80% 浮动池，一/二等奖单期分别封顶 1 亿 / 7,000 万。")
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary(scheme))
            Text("• 个税口径（2024 四部门 12 号公告）：单注或单期一次中奖收入 > 10,000 元，按全额扣缴 20% 偶然所得税；≤ 10,000 元免税。")
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary(scheme))

            HStack(spacing: 6) {
                prizeTag("一等奖 6+1", "封顶1亿")
                prizeTag("二等奖 6+0", "封顶7千万")
                prizeTag("三等奖 5+1", "¥3,000")
            }
            HStack(spacing: 6) {
                prizeTag("四等 5+0/4+1", "¥200")
                prizeTag("五等 4+0/3+1", "¥10")
                prizeTag("六等/福运 3+0", "¥5")
            }
        }
        .bentoCard()
    }

    private func prizeTag(_ tier: String, _ amount: String) -> some View {
        VStack(spacing: 2) {
            Text(tier)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(AppTheme.textSecondary(scheme))
            Text(amount)
                .font(.caption2.weight(.bold))
                .monoNumeric()
                .foregroundStyle(AppTheme.textPrimary(scheme))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(AppTheme.cardElevated(scheme)))
    }

    // MARK: - 7. 折叠式进阶数理词典

    private var mathGlossaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("进阶数理词典（点击展开）", tag: "默认收起")

            ExpandableGuideRow(
                title: "1. 红球 χ²(32/27) 与蓝球 χ²(15)",
                summary: "检验几千期里有没有号码出现得不自然地多/少。",
                detail: "红球每期是不放回抽 6 个球，各球次数天然负相关，乘以精确有限总体修正系数 32/27（方差比 27/32）消除统计偏差；蓝球独立 16 选 1 服从 χ²(15)，由高精度不完全伽马函数计算 p 值。"
            )
            ExpandableGuideRow(
                title: "2. 右删失 Kaplan-Meier 遗漏曲线",
                summary: "判断某个号码当前连冷期数算不算真罕见。",
                detail: "只统计已开出的历史间隔会丢失「此刻仍在连冷」的未完结样本。引擎将现期未断连冷作为右删失数据纳入 KM 生存估计 S_KM(g)，与理论无记忆几何分布虚线做对比。"
            )
            ExpandableGuideRow(
                title: "3. 528 对 5/176 共现 + BH-FDR 休眠",
                summary: "严查双红球搭档关联，同时杜绝假信号噪声。",
                detail: "33 选 6 不放回抽样下两球同出的真实零假设概率为 5/176（天然负相关 φ₀ = -1/32）。全表 528 对经 BH-FDR (q=0.10) 过滤后若无显著对，共现专家自动休眠归零。"
            )
            ExpandableGuideRow(
                title: "4. AC 值与 10 项宏观结构精确表",
                summary: "评估 6 个红球散落得像不像一张典型彩票。",
                detail: "本地预计算了全部 C(33,6)=1,107,568 种红球组合的精确查找表，涵盖和值、跨度、AC 算术复杂性（差值去重数减 5）、连号、奇偶、质合（显式区分 11/12 质数口径）、012 路、尾数与三区比，并用逆 VIF 避免重复加权。"
            )
            ExpandableGuideRow(
                title: "5. 平分制泊松反拥挤 EV 仿真",
                summary: "结合奖池与市场机选比例 α_QP 估算税后净回报。",
                detail: "综合 15 对差值香农熵 H_diff 与 5 类大众选号偏误（日历、吉利尾数、几何对称、历史原号、质数习惯）得出 AntiCrowdingScore，再代入 2026 奖级与 1 亿/7 千万封顶求泊松分奖后税后 EV。"
            )
            ExpandableGuideRow(
                title: "6. 防未来函数 4 门限与 Hedge vs dTS",
                summary: "只用过去预测未来，严禁按中奖金额过拟合。",
                detail: "在线更新采用严格适当评分规则（Log-Loss/Brier）。升级需 4 项全绿：① LLSS > +1.0 bps 且 BSS > 0；② Newey-West HAC 校正 DM t ≥ +1.96；③ 蓝球 ECE_B ≤ 0.015；④ 红球和值 |Bias| ≤ 2.0。日常推荐「休眠正则化 Hedge」，爱探索可切「遗忘型 Thompson 采样」。"
            )
        }
        .bentoCard()
    }

    // MARK: - 8. 常见排错 FAQ（默认折叠）

    private var faqCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("桌面小组件与常见排错 FAQ", tag: "默认收起")

            ExpandableGuideRow(
                title: "Q1：桌面小组件搜不到，或显示空白/等待同步？",
                summary: "先开一次主 App，并用手机 AltStore 保留扩展安装。",
                detail: "① 初次使用必须先打开一次 SSQQuant 主 App，主程序才会把下期推荐写入共享容器 group.com.personal.ssqquant；② 若长按桌面找不到 SSQQuant 组件，说明上次安装没保留 App Extensions，请在 iPhone 的 AltStore → My Apps → 左上角「+」重新导入 .ipa，弹窗务必选「Keep App Extensions」。"
            )
            ExpandableGuideRow(
                title: "Q2：点绿色同步按钮提示失败怎么办？",
                summary: "可切换备源、配置国内静态镜像或手动粘贴导入。",
                detail: "国内抓数按 500.com → 福彩官网 → 自定义 https:// 静态镜像三级容灾。遇到官网临时维护，可进「进化」切优先源，或使用「粘贴导入/导出」直接粘入开奖文本/CSV/JSON 合并，全量 3,540+ 期内置数据也可完全离线使用。"
            )
            ExpandableGuideRow(
                title: "Q3：7 天签名怎么省心自动续签？",
                summary: "Mac 有线/Wi-Fi 同局域网 + 访达勾选无线同步即可。",
                detail: "在 Mac 访达选中 iPhone 勾选「连接到 Wi-Fi 时显示此 iPhone」，并让 Mac 菜单栏 AltServer 开机自启。只要 Mac 与 iPhone 在同一路由器下即可无线续签；也可用 iPhone「快捷指令」每 3 天自动执行 AltStore → Refresh All Apps。"
            )
            ExpandableGuideRow(
                title: "Q4：以后覆盖安装新版 .ipa，选号本记录会丢吗？",
                summary: "不会丢失，所有个人数据保留在手机本地。",
                detail: "无论在手机 AltStore 点「+」覆盖安装，还是在 Mac 按住 Option (⌥) 点 AltServer → Sideload .ipa... 更新，已收藏的选号本、实买账本、月预算及自进化策略都会完整保留。"
            )
        }
        .bentoCard()
    }

    private func sectionTitle(_ title: String, tag: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary(scheme))
            Spacer()
            Text(tag)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary(scheme))
        }
    }
}

private struct ExpandableGuideRow: View {
    let title: String
    let summary: String
    let detail: String

    @State private var isExpanded = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                Haptics.selection()
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary(scheme))
                            .multilineTextAlignment(.leading)
                        Text(summary)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary(scheme))
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        .padding(.top, 3)
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                Divider()
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textPrimary(scheme).opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
                    .transition(.opacity)
            }
        }
        .padding(11)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.cardElevated(scheme)))
    }
}
