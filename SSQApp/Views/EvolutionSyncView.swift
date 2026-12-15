import SwiftUI
import Charts
import SSQCore
#if canImport(UIKit)
import UIKit
#endif

/// Tab 5：月度自我进化复盘 + Walk-Forward 因果回测沙盒 + 国内直连/镜像与系统设置
public struct EvolutionSyncView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var scheme

    @State private var importText: String = ""
    @State private var showImportSheet = false
    @State private var showUserGuide = false

    public init() {}

    public var body: some View {
        @Bindable var bindableState = appState
        ScrollView {
            VStack(spacing: 16) {
                headerRow
                policyVersionCard
                walkForwardSection
                syncSourceSection(config: $bindableState.config)
                preferencesSection(config: $bindableState.config)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 100)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showImportSheet) {
            importModal
        }
        .sheet(isPresented: $showUserGuide) {
            UserGuideView()
        }
    }

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("SELF EVOLUTION")
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                Text("月度自进化与同步中心")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
            }
            Spacer()
            Button {
                Haptics.light()
                showUserGuide = true
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "questionmark.circle")
                        .font(.caption.weight(.bold))
                    Text("说明")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(AppTheme.textPrimary(scheme))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(AppTheme.card(scheme)))
                .overlay(Capsule().strokeBorder(AppTheme.border(scheme), lineWidth: 1))
            }
        }
    }

    private var policyVersionCard: some View {
        let active = appState.activePolicy
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("在线决策策略 · \(active.versionTag)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                    Text(active.note)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.68))
                }
                Spacer()
                Text("EV保底 ≥\(String(format: "%.2f", active.antiCrowdingFloor))")
                    .font(.caption2.weight(.bold))
                    .monoNumeric()
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(AppTheme.emerald.opacity(0.24)))
                    .foregroundStyle(AppTheme.emerald)
            }

            // 6 维红球专家权重分布条
            VStack(alignment: .leading, spacing: 6) {
                Text("红球在线权重分配（含均匀锚点防护）")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.65))
                ForEach(0..<min(6, active.redWeights.count), id: \.self) { idx in
                    HStack {
                        Text(FactorEngine.redExpertNames[idx])
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.85))
                            .frame(width: 96, alignment: .leading)
                        GeometryReader { geo in
                            Capsule()
                                .fill(idx == 0 ? AppTheme.emerald : Color.white.opacity(0.8))
                                .frame(width: max(4, geo.size.width * active.redWeights[idx]))
                        }
                        .frame(height: 6)
                        Text(String(format: "%.1f%%", active.redWeights[idx] * 100))
                            .font(.caption2.weight(.bold))
                            .monoNumeric()
                            .foregroundStyle(.white)
                            .frame(width: 44, alignment: .trailing)
                    }
                }
            }

            if appState.policies.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(appState.policies.reversed()) { ver in
                            let isCurrent = ver.id == active.id
                            Button {
                                if !isCurrent { appState.rollbackPolicy(to: ver) }
                            } label: {
                                Text(isCurrent ? "\(ver.versionTag) (当前)" : "回滚 \(ver.versionTag)")
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(isCurrent ? .white : Color.white.opacity(0.14)))
                                    .foregroundStyle(isCurrent ? AppTheme.obsidian : .white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .bentoCard(hero: true)
    }

    private var walkForwardSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("防未来函数 Walk-Forward 复盘")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Text("按每 13 期月度复盘总结预测偏差并审计 4 项升级门限")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
                Spacer()
                Button {
                    appState.runWalkForwardEvolution(window: 500)
                } label: {
                    if appState.isBacktesting {
                        ProgressView()
                    } else {
                        Text("运行 500 期回测")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(AppTheme.primaryCTA(scheme)))
                            .foregroundStyle(AppTheme.primaryCTAForeground(scheme))
                    }
                }
                .disabled(appState.isBacktesting)
            }

            if let report = appState.backtestReport {
                // 4 项门限绿灯检查
                let g = report.gateEvaluation
                VStack(alignment: .leading, spacing: 6) {
                    Text("策略升级 4 门限审计（候选 \(report.recommendedCandidatePolicy.versionTag) · 耗时 \(String(format: "%.0fms", report.executionMilliseconds))）")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))

                    gateRow("1. 严格适当评分 LLSS > +1.0 bps & BSS > 0", passed: g.llssGainPassed)
                    gateRow("2. Newey-West DM 检验 t ≥ +1.96 (p ≤ 0.025)", passed: g.dmSignificancePassed)
                    gateRow("3. 蓝球期望校准误差 ECE_B ≤ 0.015", passed: g.blueCalibrationPassed)
                    gateRow("4. 红球和值预测均值偏差 |Bias| ≤ 2.0", passed: g.macroBiasPassed)

                    Text(g.summary)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                        .padding(.top, 2)

                    if g.shouldRecommendUpgrade {
                        Button {
                            appState.applyCandidatePolicy(report.recommendedCandidatePolicy)
                        } label: {
                            Text("确认升级至 \(report.recommendedCandidatePolicy.versionTag)")
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(AppTheme.emerald))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(AppTheme.cardElevated(scheme)))

                // 策略对比表
                ForEach(report.strategies) { s in
                    HStack {
                        Text(s.strategyName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary(scheme))
                        Spacer()
                        Text(String(format: "红LLSS %+.1fbps · 蓝ECE %.3f · DM %+.2f", s.metrics.llssRedBps, s.metrics.blueECE, s.metrics.dmRedT))
                            .font(.caption2)
                            .monoNumeric()
                            .foregroundStyle(AppTheme.textSecondary(scheme))
                    }
                    .padding(.vertical, 3)
                }

                // 权重演进多曲线图 (Swift Charts)
                if !report.monthlyReviews.isEmpty {
                    Text("月度均匀锚点权重演进轨迹")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))

                    Chart {
                        ForEach(Array(report.monthlyReviews.enumerated()), id: \.offset) { idx, item in
                            LineMark(
                                x: .value("月批次", idx + 1),
                                y: .value("均匀锚点占比", (item.redWeightsAfter.first ?? 0.3) * 100.0),
                                series: .value("序列", "红球均匀锚%")
                            )
                            .foregroundStyle(AppTheme.redBallMid)
                            .interpolationMethod(.catmullRom)

                            LineMark(
                                x: .value("月批次", idx + 1),
                                y: .value("均匀锚点占比", (item.blueWeightsAfter.first ?? 0.36) * 100.0),
                                series: .value("序列", "蓝球均匀锚%")
                            )
                            .foregroundStyle(AppTheme.blueBallMid)
                            .interpolationMethod(.catmullRom)
                        }
                    }
                    .frame(height: 150)
                }
            }
        }
        .bentoCard()
    }

    private func gateRow(_ title: String, passed: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: passed ? "checkmark.circle.fill" : "minus.circle")
                .font(.caption)
                .foregroundStyle(passed ? AppTheme.emerald : AppTheme.textSecondary(scheme))
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.textPrimary(scheme))
        }
    }

    private func syncSourceSection(config: Binding<LocalStore.AppConfig>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("国内免代理数据源与备份")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary(scheme))

            Picker("优先数据源", selection: config.preferredSource) {
                ForEach(FetchSourceKind.allCases, id: \.self) { kind in
                    Text(kind.rawValue).tag(kind)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: config.preferredSource.wrappedValue) { _, _ in
                appState.saveConfigChanges()
            }

            TextField("可选国内免费静态镜像 JSON (https://...)", text: config.mirrorURL)
                .textFieldStyle(.roundedBorder)
                .font(.caption)
                .autocorrectionDisabled()
                .onSubmit { appState.saveConfigChanges() }

            HStack(spacing: 10) {
                Button {
                    appState.saveConfigChanges()
                    Task { await appState.syncFromDomesticSources() }
                } label: {
                    Text(appState.isSyncing ? "同步中..." : "立即国内直连同步")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(AppTheme.primaryCTA(scheme)))
                        .foregroundStyle(AppTheme.primaryCTAForeground(scheme))
                }

                Button {
                    showImportSheet = true
                } label: {
                    Text("粘贴导入/导出")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                }
            }
        }
        .bentoCard()
    }

    private func preferencesSection(config: Binding<LocalStore.AppConfig>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("外观、算法与开奖提醒")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary(scheme))

            Picker("界面风格", selection: config.themeMode) {
                ForEach(ThemeModePreference.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: config.themeMode.wrappedValue) { _, _ in
                appState.saveConfigChanges()
            }

            Picker("学习算法", selection: config.algorithm) {
                ForEach(OptimizationAlgorithm.allCases) { alg in
                    Text(alg.title).tag(alg)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: config.algorithm.wrappedValue) { _, _ in
                appState.saveConfigChanges()
            }

            Toggle("开奖日 21:30 离线提醒（周二/四/日）", isOn: config.notificationsEnabled)
                .font(.caption)
                .onChange(of: config.notificationsEnabled.wrappedValue) { _, enabled in
                    appState.saveConfigChanges()
                    Task {
                        let ok = await NotificationManager.setDrawReminders(enabled: enabled)
                        if enabled && !ok {
                            appState.showToast("请在系统设置中允许通知权限")
                        }
                    }
                }
        }
        .bentoCard()
    }

    private var importModal: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Text("兼容旧版 HTML 导出的 JSON、500.com 文本或 CSV。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextEditor(text: $importText)
                    .font(.caption.monospaced())
                    .padding(8)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.3)))

                HStack(spacing: 12) {
                    Button("复制全量 JSON 备份") {
                        #if canImport(UIKit)
                        UIPasteboard.general.string = appState.exportDrawsJSON()
                        #endif
                        appState.showToast("已复制 \(appState.draws.count) 期 JSON 到剪贴板")
                        showImportSheet = false
                    }
                    .buttonStyle(.bordered)

                    Button("解析并合并") {
                        appState.importRawText(importText)
                        importText = ""
                        showImportSheet = false
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .navigationTitle("导入 / 导出备份")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { showImportSheet = false }
                }
            }
        }
    }
}
