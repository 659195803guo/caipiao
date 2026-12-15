import SwiftUI
import SSQCore

/// 参考图 6：深色质感立体卡包账本 + 翡翠绿月度预算进度条
public struct WalletLedgerHeader: View {
    public let summary: LedgerSummary
    public let onEditBudget: () -> Void

    @Environment(\.colorScheme) private var scheme

    public init(summary: LedgerSummary, onEditBudget: @escaping () -> Void) {
        self.summary = summary
        self.onEditBudget = onEditBudget
    }

    public var body: some View {
        VStack(spacing: 14) {
            // 立体卡包主卡
            ZStack(alignment: .bottom) {
                // 后层卡槽 1（翡翠绿）
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x059669), Color(hex: 0x10B981)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 148)
                    .padding(.horizontal, 12)
                    .offset(y: -26)
                    .overlay(alignment: .topLeading) {
                        HStack {
                            Text("累计中奖税后")
                                .font(.caption2.weight(.semibold))
                            Spacer()
                            Text(String(format: "¥%.2f", summary.totalNetWon))
                                .font(.caption.weight(.bold))
                                .monoNumeric()
                        }
                        .foregroundStyle(.white.opacity(0.92))
                        .padding(.horizontal, 26)
                        .padding(.top, 10)
                        .offset(y: -26)
                    }

                // 后层卡槽 2（深海蓝灰）
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x2563EB), Color(hex: 0x1E40AF)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 132)
                    .padding(.horizontal, 6)
                    .offset(y: -10)
                    .overlay(alignment: .topLeading) {
                        HStack {
                            Text("累计投入 (\(summary.totalPurchasedBets) 注)")
                                .font(.caption2.weight(.semibold))
                            Spacer()
                            Text(String(format: "¥%.2f", summary.totalCost))
                                .font(.caption.weight(.bold))
                                .monoNumeric()
                        }
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 20)
                        .padding(.top, 10)
                        .offset(y: -10)
                    }

                // 前景主卡包袋（曜石黑皮革纹理感）
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("净盈亏账本")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.68))
                        Spacer()
                        Text("命中 \(summary.winCount) 次")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.white.opacity(0.12)))
                            .foregroundStyle(.white)
                    }

                    Text(String(format: "%@¥%.2f", summary.netProfit >= 0 ? "+" : "-", abs(summary.netProfit)))
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(summary.netProfit >= 0 ? AppTheme.emerald : .white)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x1A1D21), Color(hex: 0x111315)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8)
                        )
                )
                .shadow(color: Color.black.opacity(0.24), radius: 14, y: 6)
            }
            .padding(.top, 28)

            // 月度理性预算进度条卡片
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("本月理性购彩预算")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Spacer()
                    Button {
                        Haptics.light()
                        onEditBudget()
                    } label: {
                        Text("上限 ¥\(Int(summary.monthlyLimit)) · 调整")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.emerald)
                    }
                }

                GeometryReader { geo in
                    let pct = min(1.0, max(0.0, summary.budgetUtilization))
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(AppTheme.cardElevated(scheme))
                        Capsule()
                            .fill(summary.budgetUtilization > 1.0 ? AppTheme.redBallMid : AppTheme.emerald)
                            .frame(width: max(8, geo.size.width * pct))
                    }
                }
                .frame(height: 10)

                HStack {
                    Text("本月已投 ¥\(Int(summary.currentMonthCost)) / ¥\(Int(summary.monthlyLimit))")
                        .font(.caption2)
                        .monoNumeric()
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                    Spacer()
                    let healthy = summary.budgetUtilization <= 1.0
                    Text(healthy ? "✦ 理性健康" : "⚠️ 已超月预算")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(healthy ? AppTheme.emerald : AppTheme.redBallMid)
                }
            }
            .bentoCard(padding: 16)
        }
    }
}
