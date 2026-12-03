import SwiftUI

struct MobileContentView: View {
    @Bindable var state: GameState
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @State private var sheet: Panel?

    private enum Panel: String, Identifiable {
        case settings, history, result
        var id: String { rawValue }
    }

    var body: some View {
        ZStack {
            MapView(style: state.mapStyle, densityVisible: state.densityVisible,
                    shape: state.shape, interactive: state.drawingEnabled,
                    tool: state.tool, focus: state.focus, pulseToken: state.pulseToken,
                    region: state.region == .world ? nil : state.region,
                    upcoming: state.upcomingRegion,
                    onCommit: state.commit, onSpace: { _ in },
                    onEscape: state.clearShape, onFirstRender: state.mapDidRender)
                .ignoresSafeArea()

            VStack {
                HStack(alignment: .top) {
                    TargetCard(state: state)
                        .allowsHitTesting(false)
                    Spacer(minLength: 8)
                    mapMenu
                }
                Spacer()
                if state.densityVisible {
                    DensityLegend()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(12)
            .safeAreaInset(edge: .bottom, spacing: 8) { controls.padding(.horizontal, 12) }

            if state.grid == nil {
                ContentUnavailableView("Population data missing", systemImage: "exclamationmark.triangle",
                                       description: Text("Reinstall Populus to restore the game data."))
                    .padding()
                    .background(.regularMaterial, in: .rect(cornerRadius: 24))
            }
            if state.showTutorial && !state.showsSplash {
                Color.black.opacity(0.3).ignoresSafeArea()
                GeometryReader { geometry in
                    ScrollView {
                        TutorialView { state.showTutorial = false }
                            .padding(16)
                            .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollIndicators(.hidden)
                }
            }
            if state.showsSplash { SplashView() }
        }
        .preferredColorScheme(state.mapStyle == .night ? .dark : nil)
        .sheet(item: $sheet) { panel in
            NavigationStack {
                switch panel {
                case .settings:
                    SettingsView(state: state)
                        .navigationTitle("Settings")
                        .toolbar { dismissButton }
                case .history:
                    HistorySidebar(state: state)
                        .navigationTitle("History")
                        .toolbar { dismissButton }
                        .onChange(of: state.resultID) { sheet = nil }
                case .result:
                    ScrollView {
                        if let result = state.result, let shape = state.shape {
                            RevealPanel(target: state.target, result: result,
                                        highScoreRank: state.highScoreRank, shape: shape,
                                        region: state.region, style: state.mapStyle,
                                        onNext: { sheet = nil; state.next() },
                                        onRetry: { sheet = nil; state.retry() })
                                .id(state.resultID)
                                .padding(.horizontal, 8)
                                .padding(.bottom)
                        }
                    }
                    .navigationTitle("Result")
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Heatmap", systemImage: "flame") { state.toggleDensity() }
                                .tint(state.densityVisible ? .orange : nil)
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("View map") { sheet = nil }
                        }
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .presentationDetents(panel == .result ? [.height(320), .large] : [.large])
            .presentationDragIndicator(.visible)
            .presentationBackgroundInteraction(panel == .result ? .enabled(upThrough: .height(320)) : .disabled)
        }
        .onChange(of: state.resultID) {
            if state.phase == .revealed, sheet != .history { sheet = .result }
        }
        .onChange(of: scenePhase) {
            Audio.shared.setActive(scenePhase == .active)
        }
    }

    private var dismissButton: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button("Done") { sheet = nil }
        }
    }

    private var mapMenu: some View {
        Menu {
            Button("Settings", systemImage: "gearshape") { sheet = .settings }
            Button("History", systemImage: "clock.arrow.circlepath") { sheet = .history }
            Button(state.mapStyle == .day ? "Switch to night" : "Switch to day",
                   systemImage: state.mapStyle == .day ? "moon.stars" : "sun.max") {
                state.mapStyle = state.mapStyle == .day ? .night : .day
            }
            Button("New round", systemImage: "arrow.forward") { state.next() }
                .disabled(state.phase == .revealing)
            Button("How to play", systemImage: "questionmark.circle") { state.showTutorial = true }
        } label: {
            Image(systemName: "ellipsis")
                .font(.title3.weight(.semibold))
                .frame(width: 44, height: 44)
                .glassEffect(.regular, in: .circle)
        }
        .accessibilityLabel("Map menu")
    }

    private var compact: Bool { verticalSizeClass == .compact }

    private var controls: some View {
        Group {
            if compact {
                HStack(spacing: 12) { toolButtons; actionButtons }
            } else {
                VStack(spacing: 8) {
                    if state.phase == .drawing {
                        Text(state.tool == .pan ? "Drag to move · pinch to zoom" :
                             state.tool == .polygon ? "Tap points · tap the first point to close" : "Drag to draw · select the hand to move the map")
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .glassEffect(.regular, in: .capsule)
                            .allowsHitTesting(false)
                    }
                    toolButtons
                    actionButtons
                }
            }
        }
        .frame(maxWidth: .infinity)
        // Leave the bottom of the map clear for Apple's attribution.
        .padding(.bottom, 48)
    }

    @ViewBuilder private var toolButtons: some View {
        if state.phase == .drawing {
            HStack(spacing: 2) {
                ForEach(Tool.allCases) { tool in
                    Button { state.tool = tool } label: {
                        Image(systemName: tool.symbol)
                            .font(.title3)
                            .frame(minWidth: 44, minHeight: 44)
                            .foregroundStyle(state.tool == tool ? .white : .primary)
                            .background(state.tool == tool ? Color.accentColor : .clear, in: .capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tool.title)
                    .accessibilityAddTraits(state.tool == tool ? .isSelected : [])
                }
            }
            .padding(4)
            .glassEffect(.regular, in: .capsule)
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            if state.phase == .drawing {
                Button("Undo", systemImage: "arrow.uturn.backward", action: state.undo)
                    .labelStyle(.iconOnly)
                    .disabled(!state.canUndo)
                Button("Clear", systemImage: "trash", action: state.clearShape)
                    .labelStyle(.iconOnly)
                    .disabled(state.shape == nil)
            } else if state.phase == .revealed {
                Button("Heatmap", systemImage: "flame", action: state.toggleDensity)
                    .labelStyle(.iconOnly)
                    .tint(state.densityVisible ? .orange : nil)
                Button("Result") { sheet = .result }
            }
            Button(action: state.primaryAction) {
                HStack {
                    if state.phase == .revealing { ProgressView() }
                    Text(state.phase == .drawing ? "Guess" : state.phase == .revealing ? "Counting…" : "Next round")
                }
                .frame(minWidth: 110, minHeight: 32)
            }
            .buttonStyle(.glassProminent)
            .disabled(state.phase == .drawing ? !state.canGuess : state.phase == .revealing)
        }
        .buttonStyle(.glass)
        .controlSize(.large)
    }
}
