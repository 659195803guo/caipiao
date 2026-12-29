import SwiftUI
import SSQCore

/// 五维购彩偏差分析、序贯 e-BH 门控与统计功效进度看板
public struct DeviationAnalysisView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    public init() {}

    public var body: some View {
        let report = appState.deviationReport
            ?? DeviationEngine.analyze(
                snapshots: appState.snapshots,
                tickets: appState.savedTickets,
                draws: appState.draws,
                tunerState: appState.tunerState,
                budgetConfig: appState.config.budgetConfig
            )

        return NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    powerAndGateBanner(report)
                    hitDeviationCard(report.hits)
                    calibrationCard(report.calibration)
                    structureCard(report.structure)
                    comparisonCard(report.comparisons)
                    economicsCard(report.economics)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 30)
            }
            .background(AppTheme.canvas(scheme).ignoresSafeArea())
            .navigationTitle("五维偏差与闭环审计")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    // MARK: - 顶部：自动闭环状态、功效进度与如实结论

    private func powerAndGateBanner(_ report: DeviationReport) -> some View {
        let tuner = appState.tunerState
        let p = report.power
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("自动闭环控制器 \(tuner.versionTag)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.65))
                    Text(tuner.regimeState.rawValue)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(tuner.regimeState == .activeWeighted ? AppTheme.emerald : .white)
                }
                Spacer()
                Text("已结算 \(report.settledIssues) 期快照")
                    .font(.caption2.weight(.bold))
                    .monoNumeric()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white.opacity(0.10)))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("统计功效进度（检出 +10% 红球命中提升）")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Text("\(p.settledIssues)/\(p.requiredDrawsFor10PctRedLift) 期 · 约 \(String(format: "%.1f", p.requiredYearsFor10PctRedLift)) 年")
                        .font(.caption2.weight(.semibold))
                        .monoNumeric()
                        .foregroundStyle(.white)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.12))
                        Capsule()
                            .fill(AppTheme.emerald)
                            .frame(width: max(4, geo.size.width * p.progressTo10PctLift))
                    }
                }
                .frame(height: 6)

                Text(String(format: "当前有效红球样本 %.1f 注（DEFF=%.2f）；检出 +5%% 约需 %d 期（%.1f 年）",
                            p.effectiveRedSamples, p.avgDEFFRed, p.requiredDrawsFor5PctRedLift, p.requiredYearsFor5PctRedLift))
                    .font(.system(size: 10))
                    .monoNumeric()
                    .foregroundStyle(.white.opacity(0.65))
            }

            if !report.honestSummary.isEmpty {
                Divider().overlay(Color.white.opacity(0.12))
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(report.honestSummary, id: \.self) { line in
                        Text("• \(line)")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.82))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .bentoCard(hero: true, padding: 16)
    }

    // MARK: - Card 1: 命中偏差（推荐 vs 实买 vs 机选对照并列）

    private func hitDeviationCard(_ hits: [HitDeviation]) -> some View {
        let priorityOrder: [DeviationCohort] = [
            .unifiedOptimal, .shadowBest, .purchased, .randomControl,
            .allRecommended, .unpicked,
            .compositeOptimal, .classicCold, .balancedShape, .antiCrowdingEV
        ]
        let ordered = priorityOrder.compactMap { c in hits.first { $0.cohort == c && $0.settledIssues > 0 } }

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("1. 命中偏差（含随机对照与双状态 SMR）")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Text("理论红 1.091")
                    .font(.caption2)
                    .monoNumeric()
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }

            if ordered.isEmpty {
                emptyHint("暂无已开奖期前快照。生成当期推荐并等待开奖同步后自动计算。")
            } else {
                ForEach(ordered) { h in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(h.cohort.title)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary(scheme))
                            if h.lowDiversityWarning {
                                Text("低多样性")
                                    .font(.system(size: 9, weight: .bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(AppTheme.amber.opacity(0.20)))
                                    .foregroundStyle(AppTheme.amber)
                            }
                            Spacer()
                            Text(String(format: "红 %.3f (%+.1f%%)", h.meanRedHits, h.redDeviationRate * 100.0))
                                .font(.caption.weight(.bold))
                                .monoNumeric()
                                .foregroundStyle(AppTheme.textPrimary(scheme))
                        }
                        HStack {
                            Text(String(format: "95%% CI [%.2f, %.2f] · 蓝 %.1f%% · 奖 SMR %.2fx",
                                        h.redCI95Lower, h.redCI95Upper, h.blueHitRate * 100.0, h.anyPrizeSMR))
                                .font(.system(size: 10))
                                .monoNumeric()
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                            Spacer()
                            Text("\(h.ticketCount)注/\(h.settledIssues)期")
                                .font(.system(size: 10))
                                .monoNumeric()
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                        }
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated(scheme)))
                }
            }
        }
        .bentoCard()
    }

    // MARK: - Card 2: 概率校准（条件伯努利 DP-SLL / DP-PIT / Czado PIT）

    private func calibrationCard(_ cal: CalibrationDeviation) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("2. 概率校准（不放回 6/33 DP-PIT）")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Text("均匀基准 0.10")
                    .font(.caption2)
                    .monoNumeric()
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }

            if cal.settledIssues == 0 {
                emptyHint("等待首个已结算快照完成概率校准评估。")
            } else {
                HStack(spacing: 8) {
                    metricPill("红 SLL 技能", String(format: "%+.4f bits", cal.redSLLSkillBits), String(format: "BSS %+.2f%%", cal.redBSS * 100.0))
                    metricPill("蓝球校准", String(format: "LL %.3f", cal.blueLogLoss), String(format: "BSS %+.2f%% · ECE %.3f", cal.blueBSS * 100.0, cal.blueAdaptiveECE))
                    metricPill("秩均值检验", String(format: "%.2f / 17", cal.redRankMean), String(format: "Z=%+.2f · p=%.2f", cal.redRankZ, cal.redRankPValue))
                }

                pitBarChart(title: String(format: "条件伯努利 DP-PIT 10 桶（均匀性 p=%.3f）", cal.redPITUniformityP), bins: cal.redPITHistogram)
                pitBarChart(title: "Czado 离散非随机化命中 PIT 10 桶", bins: cal.czadoHitPITHistogram)
            }
        }
        .bentoCard()
    }

    private func pitBarChart(title: String, bins: [Double]) -> some View {
        let maxVal = max(0.20, bins.max() ?? 0.20)
        return VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary(scheme))

            ZStack(alignment: .bottomLeading) {
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(Array(bins.enumerated()), id: \.offset) { _, v in
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(AppTheme.blueBallMid.opacity(0.75))
                            .frame(maxWidth: .infinity)
                            .frame(height: max(2, CGFloat(v / maxVal) * 44.0))
                    }
                }
                .frame(height: 44)

                // 均匀 0.10 参考线
                Rectangle()
                    .fill(AppTheme.emerald.opacity(0.65))
                    .frame(height: 1)
                    .offset(y: -CGFloat(0.10 / maxVal) * 44.0)
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(AppTheme.cardElevated(scheme)))
        }
    }

    // MARK: - Card 3: 10 项宏观结构偏差

    private func structureCard(_ items: [StructureDeviation]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("3. 10 项宏观结构偏差（方差压缩监控）")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Text("F<0.5 防过度居中")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }

            if appState.deviationReport?.settledIssues ?? 0 == 0 {
                emptyHint("已结算快照后自动对比推荐均态、开奖均态与全空间理论分布。")
            } else {
                ForEach(items) { st in
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 4) {
                                Text(st.label)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(AppTheme.textPrimary(scheme))
                                if st.isOverCenteredAlert {
                                    Text("过度居中")
                                        .font(.system(size: 9, weight: .bold))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(Capsule().fill(AppTheme.amber.opacity(0.20)))
                                        .foregroundStyle(AppTheme.amber)
                                }
                            }
                            Text(String(format: "推荐 %.2f · 开奖 %.2f · 理论 %.2f", st.meanRecommended, st.meanDrawn, st.theoreticalMean))
                                .font(.system(size: 10))
                                .monoNumeric()
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(String(format: "F=%.2f · r=%+.2f", st.varianceCompressionRatio, st.trackingCorrelation))
                                .font(.caption2.weight(.semibold))
                                .monoNumeric()
                                .foregroundStyle(st.isOverCenteredAlert ? AppTheme.amber : AppTheme.textPrimary(scheme))
                            Text(String(format: "BH q=%.2f", st.bhAdjustedPValue))
                                .font(.system(size: 10))
                                .monoNumeric()
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                        }
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(AppTheme.cardElevated(scheme)))
                }
            }
        }
        .bentoCard()
    }

    // MARK: - Card 4: 策略对照与序贯 e-值进度

    private func comparisonCard(_ comparisons: [CohortComparison]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("4. 策略对照与序贯 e-值门控")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Text("e-BH 首档 ≥80")
                    .font(.caption2.weight(.semibold))
                    .monoNumeric()
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }

            if comparisons.isEmpty || comparisons.allSatisfy({ $0.settledIssues == 0 }) {
                emptyHint("等待开奖结算后自动对比全局最优解 / 影子挑战者 / 实买 vs 32 注配对随机对照。")
            } else {
                ForEach(comparisons.filter { $0.settledIssues > 0 }) { c in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("\(c.cohortA.title) vs \(c.cohortB.title)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary(scheme))
                            Spacer()
                            Text(String(format: "E↑=%.2f · E↓=%.2f", c.eValueUp, c.eValueDown))
                                .font(.caption2.weight(.bold))
                                .monoNumeric()
                                .foregroundStyle(c.eBHRejected ? AppTheme.emerald : AppTheme.textPrimary(scheme))
                        }

                        GeometryReader { geo in
                            let progress = min(1.0, max(0.02, log10(max(1.0, c.eValueUp)) / log10(80.0)))
                            ZStack(alignment: .leading) {
                                Capsule().fill(AppTheme.border(scheme))
                                Capsule()
                                    .fill(c.eBHRejected ? AppTheme.emerald : (c.eValueDown >= 10.0 ? AppTheme.amber : AppTheme.blueBallMid))
                                    .frame(width: geo.size.width * progress)
                            }
                        }
                        .frame(height: 5)

                        HStack {
                            Text(String(format: "配对红差 %+.3f · PrPl-EB [%+.2f, %+.2f]", c.pairedMeanDiffRed, c.prplEBLower, c.prplEBUpper))
                                .font(.system(size: 10))
                                .monoNumeric()
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                            Spacer()
                            Text(c.evidenceLabel)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(c.eBHRejected ? AppTheme.emerald : AppTheme.textSecondary(scheme))
                                .lineLimit(1)
                        }
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated(scheme)))
                }
            }
        }
        .bentoCard()
    }

    // MARK: - Card 5: 经济回报偏差、反拥挤估算与预算纪律

    private func economicsCard(_ ec: EconomicDeviation) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("5. 经济回报与预算纪律")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Text("Kelly最优=0 · 固定娱乐预算")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }

            HStack(spacing: 8) {
                metricPill(
                    "税后净现金流",
                    String(format: "%@¥%.0f", ec.netCashFlow >= 0 ? "+" : "-", abs(ec.netCashFlow)),
                    String(format: "投入 ¥%.0f · 返奖 %.1f%%", ec.totalCost, ec.realizedNetReturnRate * 100.0)
                )
                metricPill(
                    "固定奖 ROI 偏差",
                    ec.expectedFixedPrizeWon > 0 ? String(format: "%+.1f%%", ec.fixedPrizeROIDeviation * 100.0) : "--",
                    String(format: "实得 ¥%.0f vs 理论 ¥%.1f", ec.realizedFixedPrizeWon, ec.expectedFixedPrizeWon)
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("反拥挤税后 EV 估计增量")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Spacer()
                    Text(String(format: "%+.2f 元", ec.modeledAntiCrowdingEVGainYuan))
                        .font(.caption.weight(.bold))
                        .monoNumeric()
                        .foregroundStyle(AppTheme.emerald)
                }
                Text("仅模型估计（假设一/二等奖平分分布），个人生命尺度不可实证；中奖概率本身与选号无关。")
                    .font(.system(size: 10))
                    .foregroundStyle(AppTheme.textSecondary(scheme))
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated(scheme)))

            HStack {
                Text(String(format: "本月支出 ¥%.0f / ¥%.0f（%.0f%%）", ec.currentMonthCost, ec.monthlyLimit, ec.budgetUtilization * 100.0))
                    .font(.caption2.weight(.semibold))
                    .monoNumeric()
                    .foregroundStyle(ec.budgetUtilization >= 0.8 ? AppTheme.amber : AppTheme.textSecondary(scheme))
                Spacer()
                Text("连败 \(ec.consecutiveLossStreak) 期 · 税崖 \(ec.multiplierTaxEvents) 次")
                    .font(.caption2)
                    .monoNumeric()
                    .foregroundStyle(ec.lossChasingAlert ? AppTheme.amber : AppTheme.textSecondary(scheme))
            }
        }
        .bentoCard()
    }

    private func metricPill(_ title: String, _ value: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary(scheme))
            Text(value)
                .font(.caption.weight(.bold))
                .monoNumeric()
                .foregroundStyle(AppTheme.textPrimary(scheme))
            Text(sub)
                .font(.system(size: 10))
                .monoNumeric()
                .foregroundStyle(AppTheme.textSecondary(scheme))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated(scheme)))
    }

    private func emptyHint(_ text: String) -> some View {
        Text(text)
            .font(.caption2)
            .foregroundStyle(AppTheme.textSecondary(scheme))
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated(scheme)))
    }
}
