import SwiftUI

public enum MainTab: Int, CaseIterable, Identifiable {
    case recommend = 0
    case lab = 1
    case inspector = 2
    case ticketBook = 3
    case evolution = 4

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .recommend: return "推荐"
        case .lab: return "实验室"
        case .inspector: return "体检"
        case .ticketBook: return "选号本"
        case .evolution: return "进化"
        }
    }

    public var iconName: String {
        switch self {
        case .recommend: return "sparkles"
        case .lab: return "chart.bar.xaxis"
        case .inspector: return "viewfinder"
        case .ticketBook: return "ticket"
        case .evolution: return "waveform.path.ecg"
        }
    }
}

/// 参考图 4 & 图 6：底部悬浮深色磨砂胶囊导航 Dock + 右侧独立圆形快捷操作按钮
public struct FloatingCapsuleTabBar: View {
    @Binding public var selection: MainTab
    public var isSyncing: Bool
    public var onQuickAction: () -> Void

    public init(
        selection: Binding<MainTab>,
        isSyncing: Bool,
        onQuickAction: @escaping () -> Void
    ) {
        self._selection = selection
        self.isSyncing = isSyncing
        self.onQuickAction = onQuickAction
    }

    public var body: some View {
        HStack(spacing: 12) {
            // 左侧：深色悬浮磨砂胶囊 Dock
            HStack(spacing: 4) {
                ForEach(MainTab.allCases) { tab in
                    let active = selection == tab
                    Button {
                        Haptics.selection()
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                            selection = tab
                        }
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: tab.iconName)
                                .font(.system(size: 16, weight: active ? .bold : .medium))
                            Text(tab.title)
                                .font(.system(size: 9.5, weight: active ? .semibold : .medium))
                        }
                        .foregroundStyle(active ? AppTheme.obsidian : Color.white.opacity(0.68))
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background {
                            if active {
                                Capsule(style: .continuous)
                                    .fill(Color.white)
                                    .shadow(color: Color.black.opacity(0.18), radius: 6, y: 2)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(6)
            .background(
                Capsule(style: .continuous)
                    .fill(Color(hex: 0x14171A).opacity(0.94))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8)
                    )
                    .shadow(color: Color.black.opacity(0.28), radius: 18, y: 8)
            )

            // 右侧：独立高饱和圆形快捷同步按钮（对应参考图 6 右侧绿色圆形按钮）
            Button {
                Haptics.medium()
                onQuickAction()
            } label: {
                ZStack {
                    Circle()
                        .fill(AppTheme.emerald)
                        .shadow(color: AppTheme.emerald.opacity(0.42), radius: 12, y: 6)
                    if isSyncing {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 56, height: 56)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("同步最新开奖")
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }
}
