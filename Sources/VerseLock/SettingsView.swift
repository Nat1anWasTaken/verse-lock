import ServiceManagement
import SwiftUI

/// The window's own state. Not `@State`, whose macro needs a plugin that ships
/// only with Xcode, and this builds with the command line tools alone.
@MainActor
final class SettingsModel: ObservableObject {
    @Published var showAdvanced = false
    @Published private(set) var loginError: String?
    @Published private(set) var openAtLogin = SMAppService.mainApp.status == .enabled

    func setOpenAtLogin(_ on: Bool) {
        let service = SMAppService.mainApp
        loginError = nil
        do {
            if on { try service.register() } else { try service.unregister() }
        } catch {
            loginError = error.localizedDescription
        }
        openAtLogin = service.status == .enabled
    }
}

struct SettingsView: View {
    @ObservedObject var model: SettingsModel
    let preview: () -> Void
    let signIn: () -> Void

    @AppStorage("enabled") private var enabled = true
    @AppStorage("idleSeconds") private var idle = 5.0
    @AppStorage("pluggedInSeconds") private var pluggedIn = 600.0
    @AppStorage("showOnBattery") private var showOnBattery = true
    @AppStorage("batterySeconds") private var battery = 60.0
    @AppStorage("background") private var background = Settings.Background.still
    @AppStorage("showInLowPowerMode") private var showInLowPowerMode = false
    @AppStorage("returnAfterInput") private var returnAfterInput = true
    @AppStorage("fadeSeconds") private var fade = 1.2
    @AppStorage("url") private var address = Settings.defaultURL

    var body: some View {
        Form {
            Section {
                Toggle("Show Verse on the lock screen", isOn: $enabled)
                Toggle("Open at login", isOn: Binding(get: { model.openAtLogin }, set: model.setOpenAtLogin))
                if let loginError = model.loginError { Text(loginError).foregroundStyle(.red) }
            }

            Section {
                DurationPicker("Fade in after", value: $idle, choices: [2, 5, 10, 30, 60])
                DurationPicker("Turn off after", value: $pluggedIn, choices: [60, 300, 600, 1800, 3600, 0])
                Toggle("Show on battery", isOn: $showOnBattery)
                if showOnBattery {
                    DurationPicker("On battery, turn off after", value: $battery, choices: [30, 60, 300, 600, 1800, 0])
                }
            } footer: {
                if pluggedIn == 0 || (showOnBattery && battery == 0) {
                    Footnote("With Never, the display stays on for as long as music plays.")
                }
            }
            .disabled(!enabled)

            Section {
                Picker("Moving background", selection: $background) {
                    Text("Off").tag(Settings.Background.still)
                    Text("When plugged in").tag(Settings.Background.movingWhenPluggedIn)
                    Text("Always").tag(Settings.Background.moving)
                }
            } footer: {
                Footnote("Off uses the least power. Lyrics move either way.")
            }
            .disabled(!enabled)

            Section {
                DisclosureGroup("Advanced", isExpanded: $model.showAdvanced) {
                    Toggle("Show in Low Power Mode", isOn: $showInLowPowerMode)
                    Toggle("Come back after you touch the mouse or keyboard", isOn: $returnAfterInput)
                    Picker("Fade", selection: $fade) {
                        Text("Quick").tag(0.4)
                        Text("Normal").tag(1.2)
                        Text("Slow").tag(3.0)
                        if ![0.4, 1.2, 3].contains(fade) { Text("Custom").tag(fade) }
                    }
                    TextField("Verse address", text: $address)
                    if Settings.validURL(address) == nil {
                        Text("Enter an address that starts with https://. Until then the usual one is used.").foregroundStyle(.red)
                    }
                    Button("Restore Defaults") { Settings.reset() }
                }
            }

            Section {
                HStack {
                    Button("Sign In to Spotify…", action: signIn)
                    Spacer()
                    Button("Preview", action: preview)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .frame(minHeight: 480, idealHeight: 560)
    }
}

private struct Footnote: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.callout).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A menu of durations in seconds, 0 meaning never. A value set with `defaults
/// write` that isn't among the choices is listed too, so it isn't lost.
private struct DurationPicker: View {
    let title: String
    @Binding var value: Double
    let choices: [Double]

    init(_ title: String, value: Binding<Double>, choices: [Double]) {
        self.title = title
        _value = value
        self.choices = choices
    }

    var body: some View {
        Picker(title, selection: $value) {
            ForEach(choices.contains(value) ? choices : [value] + choices, id: \.self) { seconds in
                Text(Self.name(seconds)).tag(seconds)
            }
        }
    }

    private static func name(_ seconds: Double) -> String {
        guard seconds > 0 else { return "Never" }
        return Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide))
    }
}
