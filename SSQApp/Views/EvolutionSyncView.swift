import SwiftUI
import Charts
import UniformTypeIdentifiers
import SSQCore
#if canImport(UIKit)
import UIKit
#endif

/// Tab 5：月度自我进化复盘 + Walk-Forward 回测 + 无线更新 + 免费云端保险库 + 国内抓数设置
public struct EvolutionSyncView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.openURL) private var openURL

    @State private var importText: String = ""
    @State private var showImportSheet = false
    @State private var showUserGuide = false
    @State private var showCloudConfigSheet = false
    @State private var showVaultExporter = false
    @State private var showVaultImporter = false
    @State private var vaultExportDoc = VaultJSONDocument(snapshot: VaultSnapshot())

    @State private var draftOwner = ""
    @State private var draftRepo = ""
    @State private var draftFilePath = ""
    @State private var draftPAT = ""

    public init() {}

    public var body: some View {
        @Bindable var bindableState = appState
        ScrollView {
            VStack(spacing: 16) {
                headerRow
                policyVersionCard
                shadowSimulationLabCard
                otaUpdateCard(config: $bindableState.config)
                cloudVaultCard(config: $bindableState.config)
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
        .sheet(isPresented: $showCloudConfigSheet) {
            cloudConfigModal
        }
        .fileExporter(
            isPresented: $showVaultExporter,
            document: vaultExportDoc,
            contentType: .json,
            defaultFilename: "SSQQuantVault"
        ) { result in
            if case .success = result {
                Haptics.success()
                appState.showToast("已导出 SSQQuantVault.json（可存至 iCloud 云盘供 Mac 同步）")
            }
        }
        .fileImporter(
            isPresented: $showVaultImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url) {
                    appState.importVaultData(data)
                }
            case .failure(let err):
                appState.showToast("选择文件失败：\(err.localizedDescription)")
            }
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

            // 8 维红球专家权重分布条
            VStack(alignment: .leading, spacing: 6) {
                Text("红球 8 专家在线权重（均匀锚硬下限 ≥25% · 冠军：\(active.activeShadowArm.shortTitle)）")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.65))
                ForEach(0..<min(FactorEngine.redExpertNames.count, active.redWeights.count), id: \.self) { idx in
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

            // 6 维蓝球专家 + 三柱权重摘要
            HStack(spacing: 6) {
                Text(String(format: "三柱 概率%.0f%% / 典型%.0f%% / EV%.0f%%",
                            active.pillarWeights.wProb * 100,
                            active.pillarWeights.wStruct * 100,
                            active.pillarWeights.wEV * 100))
                    .font(.system(size: 10, weight: .semibold))
                    .monoNumeric()
                    .foregroundStyle(.white.opacity(0.82))
                Spacer()
                Text(String(format: "温度 %.2f", active.temperatureScale))
                    .font(.system(size: 10))
                    .monoNumeric()
                    .foregroundStyle(.white.opacity(0.65))
            }
            .padding(.top, 2)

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

    // MARK: - V2 后台模拟选号实验室（Shadow Simulation Arena）

    private var shadowSimulationLabCard: some View {
        let arena = appState.shadowArena
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("后台模拟选号实验室 (Shadow Arena)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Text("历史回放 \(arena.warmStartDrawCount) 期 · 影子赛马 \(arena.shadowReplayDraws) 期 · 实盘 \(arena.liveSettledDraws) 期")
                        .font(.caption2)
                        .monoNumeric()
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
                Spacer()
            }

            if appState.isRunningShadowArena {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: appState.shadowArenaProgress)
                        .tint(AppTheme.emerald)
                    Text(String(format: "正在后台严格因果回放全量历史与 8 路影子… %.0f%%", appState.shadowArenaProgress * 100))
                        .font(.caption2)
                        .monoNumeric()
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
            }

            HStack(spacing: 8) {
                Button {
                    appState.runDeepShadowSimulation(silent: false)
                } label: {
                    Text(appState.isRunningShadowArena ? "演练中..." : "全量深度模拟演练")
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(AppTheme.primaryCTA(scheme)))
                        .foregroundStyle(AppTheme.primaryCTAForeground(scheme))
                }
                .disabled(appState.isRunningShadowArena)

                Button {
                    appState.runMonteCarloCalibration()
                } label: {
                    Text(appState.isRunningMonteCarlo ? "压测中..." : "蒙特卡洛压测")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                }
                .disabled(appState.isRunningMonteCarlo)
            }

            if let mc = arena.monteCarloCalibration {
                HStack(spacing: 6) {
                    Image(systemName: mc.nullFalsePromotionRate <= 0.02 ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(mc.nullFalsePromotionRate <= 0.02 ? AppTheme.emerald : AppTheme.amber)
                    Text(mc.summary)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated(scheme)))
            }

            if !arena.armStats.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("8 路影子挑战者排行榜（vs 32 注配对机选对照）")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))

                    ForEach(Array(arena.armStats.enumerated()), id: \.element.id) { idx, st in
                        let isChamp = st.arm == arena.activeChampionArm
                        HStack(spacing: 6) {
                            Text("#\(idx + 1)")
                                .font(.system(size: 10, weight: .bold))
                                .monoNumeric()
                                .foregroundStyle(isChamp ? AppTheme.emerald : AppTheme.textSecondary(scheme))
                                .frame(width: 22, alignment: .leading)
                            Text(st.arm.shortTitle + (isChamp ? " ★" : ""))
                                .font(.caption2.weight(isChamp ? .bold : .semibold))
                                .foregroundStyle(isChamp ? AppTheme.emerald : AppTheme.textPrimary(scheme))
                                .lineLimit(1)
                            Spacer()
                            Text(String(format: "红%.2f · W1 %.2f · EV¥%.2f", st.meanRedHits, st.meanWasserstein1, st.meanAfterTaxEV))
                                .font(.system(size: 10))
                                .monoNumeric()
                                .foregroundStyle(AppTheme.textSecondary(scheme))
                        }
                        .padding(.vertical, 3)
                    }
                    Text(String(format: "机选基准：平均红球 %.2f · W1 球距 %.2f · 蓝命中 %.1f%%", arena.controlMeanRedHits, arena.controlMeanWasserstein1, arena.controlBlueHitRate * 100))
                        .font(.system(size: 10))
                        .monoNumeric()
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated(scheme)))
            }

            if !arena.recentPostMortems.isEmpty {
                DisclosureGroup("最近逐期 6 维自我复盘（共 \(arena.recentPostMortems.count) 期）") {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(arena.recentPostMortems.prefix(15)) { pm in
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text("第 \(pm.issue) 期 · 命中 \(pm.redHits)+\(pm.blueHit ? 1 : 0)")
                                        .font(.caption2.weight(.bold))
                                        .monoNumeric()
                                        .foregroundStyle(AppTheme.textPrimary(scheme))
                                    Spacer()
                                    Text(String(format: "W1 %.2f (胜随机%.0f%%)", pm.wasserstein1, pm.wassersteinBeatControlPct))
                                        .font(.system(size: 10))
                                        .monoNumeric()
                                        .foregroundStyle(AppTheme.textSecondary(scheme))
                                }
                                Text("荐 \(pm.pickedFormatted) ｜ 开 \(pm.drawnFormatted)")
                                    .font(.system(size: 10))
                                    .monoNumeric()
                                    .foregroundStyle(AppTheme.textSecondary(scheme))
                                Text("最佳：\(pm.topHelpingExpert) · 拖累：\(pm.topHurtingExpert)")
                                    .font(.system(size: 10))
                                    .foregroundStyle(AppTheme.textSecondary(scheme))
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(AppTheme.cardElevated(scheme)))
                        }
                    }
                    .padding(.top, 6)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary(scheme))
            }
        }
        .bentoCard()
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

    // MARK: - 软件无线更新与免电脑续签 (SideStore / AltStore)

    private func otaUpdateCard(config: Binding<LocalStore.AppConfig>) -> some View {
        let cur = AppUpdateService.currentAppVersion()
        let activeStore = AppUpdateService.resolvedStore(preferred: config.preferredSideloadStore.wrappedValue)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("软件无线更新与免电脑续签")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Text("当前 v\(cur.version) (Build \(cur.build)) · 通道：\(activeStore.rawValue)")
                        .font(.caption2)
                        .monoNumeric()
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                }
                Spacer()
                Button {
                    Task { await appState.checkForAppUpdate(silent: false) }
                } label: {
                    if appState.isCheckingUpdate {
                        ProgressView()
                    } else {
                        Text("检查更新")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                            .foregroundStyle(AppTheme.textPrimary(scheme))
                    }
                }
                .disabled(appState.isCheckingUpdate)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("签名商店（自动识别优先 SideStore，免电脑手机独立续签）")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary(scheme))
                Picker("签名商店", selection: config.preferredSideloadStore) {
                    ForEach(SideloadStorePreference.allCases) { pref in
                        Text(pref.title).tag(pref)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: config.preferredSideloadStore.wrappedValue) { _, _ in
                    appState.saveConfigChanges()
                }
            }

            if let update = appState.availableUpdate {
                VStack(alignment: .leading, spacing: 6) {
                    Text("新版本可用：v\(update.version) (Build \(update.buildVersion))")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.emerald)
                    Text(update.changelog)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                    Button {
                        Haptics.medium()
                        if let url = AppUpdateService.installURL(
                            for: update.downloadURL,
                            mirrorPrefix: config.updateMirrorPrefix.wrappedValue,
                            store: activeStore
                        ) {
                            openURL(url)
                        }
                    } label: {
                        Text("一键跳转 \(activeStore.rawValue) 无线更新")
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(AppTheme.emerald))
                            .foregroundStyle(.white)
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.emeraldSoft))
            }

            HStack(spacing: 8) {
                Button {
                    Haptics.light()
                    if let srcURL = AppUpdateService.sourceURL(
                        mirrorPrefix: config.updateMirrorPrefix.wrappedValue,
                        store: activeStore
                    ) {
                        openURL(srcURL)
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.down.app")
                        Text("订阅 \(activeStore.rawValue) 更新源")
                    }
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                    .foregroundStyle(AppTheme.textPrimary(scheme))
                }

                Button {
                    Haptics.light()
                    if let homeURL = AppUpdateService.openStoreHomeURL(store: activeStore) {
                        openURL(homeURL)
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.clockwise.circle")
                        Text("打开续签")
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(AppTheme.emeraldSoft))
                    .foregroundStyle(AppTheme.emerald)
                }
            }

            Text("SideStore 用户开启本地环回 VPN（LocalDevVPN / StosVPN）后点「打开续签 → Refresh All」，即可脱离电脑在手机独立续签 7 天。")
                .font(.system(size: 10))
                .foregroundStyle(AppTheme.textSecondary(scheme))

            TextField("可选下载加速前缀 (https://... ，无代理时可填)", text: config.updateMirrorPrefix)
                .textFieldStyle(.roundedBorder)
                .font(.caption2)
                .autocorrectionDisabled()
                .onSubmit { appState.saveConfigChanges() }
        }
        .bentoCard()
    }

    // MARK: - 免费双轨云端保险库与电脑端衔接

    private func cloudVaultCard(config: Binding<LocalStore.AppConfig>) -> some View {
        let configured = appState.hasCloudTokenConfigured
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("免费云端保险库与电脑端衔接")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                    Text(configured ? "私有库 \(config.cloudRepoOwner.wrappedValue)/\(config.cloudRepoName.wrappedValue) 已就绪" : "支持 GitHub 私有库静默同步 + iCloud 云盘导出")
                        .font(.caption2)
                        .foregroundStyle(configured ? AppTheme.emerald : AppTheme.textSecondary(scheme))
                }
                Spacer()
                Button("配置私有库") {
                    draftOwner = config.cloudRepoOwner.wrappedValue
                    draftRepo = config.cloudRepoName.wrappedValue
                    draftFilePath = config.cloudFilePath.wrappedValue
                    draftPAT = KeychainHelper.load() ?? ""
                    showCloudConfigSheet = true
                }
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                .foregroundStyle(AppTheme.textPrimary(scheme))
            }

            Toggle("录单 / 策略升级后自动云同步", isOn: config.autoCloudSyncEnabled)
                .font(.caption)
                .onChange(of: config.autoCloudSyncEnabled.wrappedValue) { _, _ in
                    appState.saveConfigChanges()
                }

            Button {
                Task { await appState.syncCloudVault(manual: true) }
            } label: {
                HStack {
                    if appState.isCloudSyncing {
                        ProgressView().tint(AppTheme.primaryCTAForeground(scheme))
                    } else {
                        Image(systemName: "icloud.and.arrow.up")
                    }
                    Text(appState.isCloudSyncing ? "双向合并同步中..." : "一键云端双向同步（选号本 + 策略日志）")
                }
                .font(.caption.weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Capsule().fill(AppTheme.primaryCTA(scheme)))
                .foregroundStyle(AppTheme.primaryCTAForeground(scheme))
            }
            .disabled(appState.isCloudSyncing)

            HStack(spacing: 10) {
                Button {
                    vaultExportDoc = VaultJSONDocument(snapshot: appState.buildVaultSnapshot())
                    showVaultExporter = true
                } label: {
                    Text("导出到 iCloud 云盘")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                }

                Button {
                    showVaultImporter = true
                } label: {
                    Text("从文件合并导入")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(AppTheme.cardElevated(scheme)))
                        .foregroundStyle(AppTheme.textPrimary(scheme))
                }
            }

            if !appState.journal.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("最近升级与备份日志")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.textSecondary(scheme))
                    ForEach(appState.journal.prefix(3)) { entry in
                        Text("• [\(entry.action.rawValue)] \(entry.fromVersion)→\(entry.toVersion) · \(entry.summary)")
                            .font(.system(size: 11))
                            .foregroundStyle(AppTheme.textSecondary(scheme))
                            .lineLimit(1)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.cardElevated(scheme)))
            }
        }
        .bentoCard()
    }

    private var cloudConfigModal: some View {
        NavigationStack {
            Form {
                Section("GitHub 免费私有备份仓库") {
                    TextField("用户名 (如 659195803guo)", text: $draftOwner)
                        .autocorrectionDisabled()
                    TextField("私有仓库名 (如 caipiao-vault)", text: $draftRepo)
                        .autocorrectionDisabled()
                    TextField("文件路径 (如 vault/ssq_vault.json)", text: $draftFilePath)
                        .autocorrectionDisabled()
                }
                Section("Fine-Grained PAT（仅加密存手机 Keychain）") {
                    SecureField("粘贴 github_pat_...（仅需私有库 Contents 读写权）", text: $draftPAT)
                        .autocorrectionDisabled()
                    if KeychainHelper.load() != nil {
                        Button("清除已保存令牌", role: .destructive) {
                            KeychainHelper.delete()
                            draftPAT = ""
                            appState.showToast("已清除本地令牌")
                        }
                    }
                }
                Section {
                    Text("提示：请新建一个 Private 私有仓库专门存放个人购彩记录，切勿写入公开代码库。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("配置私有云端库")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { showCloudConfigSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        appState.config.cloudRepoOwner = draftOwner.trimmingCharacters(in: .whitespacesAndNewlines)
                        appState.config.cloudRepoName = draftRepo.trimmingCharacters(in: .whitespacesAndNewlines)
                        appState.config.cloudFilePath = draftFilePath.trimmingCharacters(in: .whitespacesAndNewlines)
                        appState.saveConfigChanges()
                        KeychainHelper.save(token: draftPAT)
                        showCloudConfigSheet = false
                        Haptics.success()
                        appState.showToast("私有云配置已保存")
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}
