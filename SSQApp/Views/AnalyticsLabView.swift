import SwiftUI
import Charts
import SSQCore

/// Tab 2：数理实验室（胶囊柱状分布 + KM 右删失生存曲线 + 共现 FDR + 2026 EV 博弈滑尺）
public struct AnalyticsLabView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var scheme

    @State private var chartIsRed: Bool = true
    @State private var selectedNumber: UInt8 = 1
    @State private var simPoolBillion: Double = 15.5
    @State private var simQuickPickPct: Double = 55.0
    @State private var simScore: Double = 90.0

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerSection
                chiSquareAuditCard
                frequencyBarChartCard
                survivalCurveCard
                cooccurrenceFDRCard
                evGameTheoryCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 100)
        }
        .scrollIndicators(.hidden)
    }

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("ANALYTICS LAB")
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                Text("数理统计与博弈实验室")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
            }
            Spacer()
        }
    }

    private var chiSquareAuditCard: some View {
        let audit = appState.auditReport
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("模块一 · 全量随机性审计")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Text(audit?.isOverallRandomConsistent == true ? "未见异常偏差" : "存在局部信号")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(AppTheme.emeraldSoft))
                    .foregroundStyle(AppTheme.emerald)
            }

            if let audit {
                Text(audit.auditHeadline)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary(scheme))

                HStack(spacing: 10) {
                    metricPill("红球 χ²(32/27)", String(format: "%.2f (p=%.2f)", audit.chi2RedCorrected, audit.pChi2Red))
                    metricPill("蓝球 χ²(15)", String(format: "%.2f (p=%.2f)", audit.chi2Blue, audit.pChi2Blue))
                }
                HStack(spacing: 10) {
                    metricPill("相邻重号 Z", String(format: "%+.2f (p=%.2f)", audit.repeatZ, audit.repeatPValue))
                    metricPill("鞅差斜连 Z", String(format: "%+.2f (p=%.2f)", audit.obliqueZ, audit.obliquePValue))
                }
            }
        }
        .bentoCard()
    }

    private func metricPill(_ label: String, _ val: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary(scheme))
            Text(val)
                .font(.caption.weight(.bold))
                .monoNumeric()
                .foregroundStyle(AppTheme.textPrimary(scheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.cardElevated(scheme)))
    }

    private var frequencyBarChartCard: some View {
        let audit = appState.auditReport
        let list = chartIsRed ? (audit?.redStats ?? []) : (audit?.blueStats ?? [])
        let avgCount = list.isEmpty ? 0.0 : Double(list.map(\.count).reduce(0, +)) / Double(list.count)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("全量频次分布与均值线")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Picker("", selection: $chartIsRed) {
                    Text("红球 (33)").tag(true)
                    Text("蓝球 (16)").tag(false)
                }
                .pickerStyle(.segmented)
                .frame(width: 155)
                .onChange(of: chartIsRed) { _, isRed in
                    selectedNumber = isRed ? 1 : 1
                }
            }

            Chart {
                ForEach(list) { stat in
                    BarMark(
                        x: .value("号码", Int(stat.number)),
                        y: .value("次数", stat.count)
                    )
                    .foregroundStyle(
                        stat.isBonferroniAnomaly
                            ? AppTheme.amber
                            : (chartIsRed ? AppTheme.redBallMid : AppTheme.blueBallMid)
                    )
                    .cornerRadius(4)
                }
                if avgCount > 0 {
                    RuleMark(y: .value("均值", avgCount))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                        .annotation(position: .top, alignment: .trailing) {
                            Text(String(format: "均值 %.0f", avgCount))
                                .font(.caption2.weight(.bold))
                                .monoNumeric()
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(AppTheme.amber))
                                .foregroundStyle(.black)
                        }
                }
            }
            .frame(height: 190)
            .chartXAxis {
                AxisMarks(values: .stride(by: chartIsRed ? 4 : 2))
            }
        }
        .bentoCard()
    }

    private var survivalCurveCard: some View {
        let maxNum: UInt8 = chartIsRed ? 33 : 16
        let clampedNum = min(maxNum, max(1, selectedNumber))
        let points = RandomnessAudit.survivalCurvePoints(
            draws: appState.draws,
            number: clampedNum,
            isRed: chartIsRed
        )
        let stat = (chartIsRed ? appState.auditReport?.redStats : appState.auditReport?.blueStats)?
            .first { $0.number == clampedNum }

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("右删失 Kaplan-Meier 遗漏生存曲线")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Text("虚线为理论无记忆几何分布 · 含当前未完结连冷样本")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
                Spacer()
                Stepper("\(chartIsRed ? "红" : "蓝") \(String(format: "%02d", clampedNum))", value: $selectedNumber, in: 1...maxNum)
                    .labelsHidden()
            }

            if let stat {
                HStack(spacing: 8) {
                    Text("\(chartIsRed ? "红" : "蓝") \(String(format: "%02d", clampedNum))")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(chartIsRed ? AppTheme.redBallMid : AppTheme.blueBallMid))
                        .foregroundStyle(.white)
                    Text("当前遗漏 \(stat.currentOmission) 期 · 理论分位 \(String(format: "%.1f%%", stat.theoreticalQuantile * 100)) · KM 生存 \(String(format: "%.1f%%", stat.kmSurvival * 100))")
                        .font(.caption2)
                        .monoNumeric()
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
            }

            Chart {
                ForEach(points, id: \.gap) { pt in
                    LineMark(
                        x: .value("遗漏期数", pt.gap),
                        y: .value("生存率", pt.kaplanMeier),
                        series: .value("曲线", "KM 经验生存")
                    )
                    .foregroundStyle(AppTheme.emerald)
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("遗漏期数", pt.gap),
                        y: .value("生存率", pt.theoretical),
                        series: .value("曲线", "理论几何")
                    )
                    .foregroundStyle(AppTheme.textSecondary(scheme).opacity(0.65))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                }
            }
            .frame(height: 170)
        }
        .bentoCard()
    }

    private var cooccurrenceFDRCard: some View {
        let audit = appState.auditReport
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("528 对红球共现网络（5/176 修正 + BH-FDR）")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Text("显著 \(audit?.fdrSignificantCount ?? 0) 对")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle((audit?.fdrSignificantCount ?? 0) == 0 ? AppTheme.emerald : AppTheme.amber)
            }

            Text("已消除不放回抽样 φ₀ = -1/32 负相关陷阱。纯随机时全部归零由休眠专家豁免，绝不注入噪声。")
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary(scheme))

            if let pairs = audit?.topCooccurrencePairs.prefix(4) {
                ForEach(Array(pairs)) { pair in
                    HStack {
                        Text("\(String(format: "%02d", pair.redA)) & \(String(format: "%02d", pair.redB))")
                            .font(.caption.weight(.bold))
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textPrimary(scheme))
                        Spacer()
                        Text("共现 \(pair.count) 次 · Z=\(String(format: "%+.2f", pair.zScore)) · p=\(String(format: "%.3f", pair.pValue))")
                            .font(.caption2)
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textSecondary(scheme))
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .bentoCard()
    }

    private var evGameTheoryCard: some View {
        let isSpecial = simPoolBillion >= 15.0
        let sim = AntiCrowdingEV.simulateAfterTaxEV(
            antiCrowdingScore: simScore,
            salesYuan: 350_000_000.0,
            poolAmountYuan: simPoolBillion * 1e8,
            isSpecialProvisionActive: isSpecial,
            quickPickShare: simQuickPickPct / 100.0
        )

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("2026 平分制博弈 EV 仿真")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                Spacer()
                Text(isSpecial ? "特别规定(含福运奖)" : "常态模式")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(isSpecial ? AppTheme.emeraldSoft : AppTheme.cardElevated(scheme)))
                    .foregroundStyle(isSpecial ? AppTheme.emerald : AppTheme.textSecondary(scheme))
            }

            HStack(spacing: 12) {
                metricPill("税后单注 EV", String(format: "¥%.3f (%.1f%%)", sim.totalAfterTaxEV, sim.afterTaxReturnRatePct))
                metricPill("相对机选溢价", String(format: "%+.2f%%", sim.relativeEdgeVsRandomPct))
            }

            TactileScrubberSlider(
                title: "模拟奖池滚存",
                valueLabel: String(format: "%.1f 亿元", simPoolBillion),
                value: $simPoolBillion,
                range: 1.0...25.0,
                step: 0.5
            )
            TactileScrubberSlider(
                title: "注单反拥挤分 (AntiCrowdingScore)",
                valueLabel: String(format: "%.0f 分", simScore),
                value: $simScore,
                range: 5.0...100.0,
                step: 5.0
            )
            TactileScrubberSlider(
                title: "市场机选占比 α_QP",
                valueLabel: String(format: "%.0f%%", simQuickPickPct),
                value: $simQuickPickPct,
                range: 35.0...75.0,
                step: 5.0
            )
        }
        .bentoCard()
    }
}
