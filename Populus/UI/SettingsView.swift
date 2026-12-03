import SwiftUI

struct SettingsView: View {
    @Bindable var state: GameState
    @Bindable var audio = Audio.shared
    #if os(macOS)
    @Bindable var updates = UpdateChecker.shared
    #endif

    var body: some View {
        Form {
            Section {
                ForEach(RoundType.allCases, id: \.self) { type in
                    Toggle(type.title, isOn: Binding(
                        get: { state.allowedTypes.contains(type) },
                        set: { on in
                            if on { state.allowedTypes.insert(type) } else { state.allowedTypes.remove(type) }
                        }))
                        // At least one type has to stay on.
                        .disabled(state.allowedTypes == [type])
                }
            } header: {
                Text("Rounds")
            } footer: {
                Text("Changes apply from the next round.")
                    .foregroundStyle(.secondary)
            }

            Section("Sound") {
                Toggle("Music", isOn: $audio.musicOn)
                Slider(value: $audio.musicVolume, in: 0...1) {
                    Text("Music volume")
                } minimumValueLabel: {
                    Image(systemName: "speaker.fill")
                } maximumValueLabel: {
                    Image(systemName: "speaker.wave.3.fill")
                }
                .disabled(!audio.musicOn)
                Toggle("Sound Effects", isOn: $audio.effectsOn)
            }

            #if os(macOS)
            Section("Updates") {
                Toggle("Check for updates on launch", isOn: $updates.checksOnLaunch)
                LabeledContent("Version \(UpdateChecker.currentVersion)") {
                    Button("Check Now") { updates.checkNow() }
                }
            }
            #else
            Section("About") {
                LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")
                Link("Populus on GitHub", destination: Links.repo)
                Text("Population: GHS-POP, European Commission JRC, CC BY 4.0. Borders and places: Natural Earth. Night lights: NASA VIIRS Black Marble via GIBS. Music: Komiku, CC0. Inspired by Headcount from FlightQ.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            #endif
        }
        .formStyle(.grouped)
        #if os(macOS)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
        #endif
    }
}
