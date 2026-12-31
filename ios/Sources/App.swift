import SwiftUI
import AVFoundation

struct GameVersion: Identifiable, Hashable {
    let id: String      // folder in the repository
    let name: String
    let detail: String
    let icon: String    // file in assets/img
}

let versions: [GameVersion] = [
    .init(id: "1.4.5", name: "1.4.5", detail: "Latest version", icon: "thefall"),
    .init(id: "1.4.4", name: "1.4.4", detail: "Speedrunner", icon: "1.4.4"),
    .init(id: "1.4", name: "1.4", detail: "Original", icon: "1.4"),
    .init(id: "reverse", name: "Reverse", detail: "Mod", icon: "reverse"),
    .init(id: "kaizo", name: "Kaizo", detail: "Mod", icon: "kaizo1"),
    .init(id: "crashtestleveleditor", name: "Level Editor", detail: "Crash Test", icon: "crashtest"),
    .init(id: "crashtest1.4.4b", name: "1.4.4b", detail: "Crash Test", icon: "astronaut"),
    .init(id: "1.4.1", name: "1.4.1", detail: "Classic", icon: "1.4.1"),
    .init(id: "1.4.2", name: "1.4.2", detail: "Classic", icon: "1.4.2"),
    .init(id: "1.4.3", name: "1.4.3", detail: "Classic", icon: "1.4.3"),
    .init(id: "dimensions_v101", name: "Dimensions", detail: "v1.0.1", icon: "dimensions"),
    .init(id: "dimensions_qa_v7", name: "Dimensions", detail: "Beta v7", icon: "dimensions"),
    .init(id: "dimensions_qa_v4", name: "Dimensions", detail: "Beta v4", icon: "dimensions"),
    .init(id: "dimensions_qa_v3", name: "Dimensions", detail: "Beta v3", icon: "dimensions"),
]

final class AppDelegate: NSObject, UIApplicationDelegate {
    static var orientations: UIInterfaceOrientationMask = .all
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        Self.orientations
    }
    static func set(_ mask: UIInterfaceOrientationMask) {
        orientations = mask
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            scene.windows.first?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask))
        }
    }
}

@main
struct OvOApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
    }
    var body: some Scene {
        WindowGroup { RootView().preferredColorScheme(.dark) }
    }
}
