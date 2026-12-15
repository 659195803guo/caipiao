import SwiftUI

public struct ContentView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var scheme
    @State private var selectedTab: MainTab = .recommend

    public init() {}

    public var body: some View {
        ZStack(alignment: .bottom) {
            AppTheme.canvas(scheme)
                .ignoresSafeArea()

            // 五大核心页切换
            Group {
                switch selectedTab {
                case .recommend:
                    RecommendView(onOpenInspector: { selectedTab = .inspector })
                case .lab:
                    AnalyticsLabView()
                case .inspector:
                    InspectorView()
                case .ticketBook:
                    TicketBookView()
                case .evolution:
                    EvolutionSyncView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // 顶部优雅浮动提示气泡
            if let toast = appState.toastMessage {
                VStack {
                    Text(toast)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(AppTheme.obsidian.opacity(0.92)))
                        .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
                        .padding(.top, 12)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(20)
            }

            // 悬浮深色磨砂胶囊导航 Dock + 右侧快捷同步圆按钮
            FloatingCapsuleTabBar(
                selection: $selectedTab,
                isSyncing: appState.isSyncing
            ) {
                Task { await appState.syncFromDomesticSources() }
            }
            .zIndex(10)
        }
        .animation(.easeInOut(duration: 0.22), value: appState.toastMessage)
    }
}
