import SwiftUI

@main
struct BadloApp: App {
    #if DEBUG
    init() {
        let arguments = ProcessInfo.processInfo.arguments
        AppGroup.isDemo = arguments.contains("--demo")
        if AppGroup.isDemo {
            Provider.allCases.forEach(APIKey.delete)
            AIModel.chosen = .sonnet
            if !arguments.contains("--without-key") { APIKey.save("sk-ant-demo", for: .claude) }
        }
        if !arguments.contains("--keep-trace") { AppGroup.defaults?.removeObject(forKey: "trace") }
    }
    #endif

    var body: some Scene {
        WindowGroup {
            RootView().tint(Tone.blue)
        }
    }
}
