import SwiftUI
import AVFoundation

struct GameVersion: Identifiable, Hashable {
    let id: String      // folder in the bundled sites
    let name: String
    let detail: String
    let icon: String    // file in web/icons
}

struct Modloader: Identifiable {
    let id: String
    let name: String
    let detail: String
    let versions: [GameVersion]
}

let modloaders: [Modloader] = [
    .init(id: "ovo", name: "Arjun99's Modloader", detail: "ovo-modded-2", versions: [
        .init(id: "ovo/1.4.5", name: "1.4.5", detail: "Latest version", icon: "thefall"),
        .init(id: "ovo/1.4.4", name: "1.4.4", detail: "Speedrunner", icon: "1.4.4"),
        .init(id: "ovo/1.4", name: "1.4", detail: "Original", icon: "1.4"),
        .init(id: "ovo/reverse", name: "Reverse", detail: "Mod", icon: "reverse"),
        .init(id: "ovo/kaizo", name: "Kaizo", detail: "Mod", icon: "kaizo1"),
        .init(id: "ovo/crashtestleveleditor", name: "Level Editor", detail: "Crash Test", icon: "crashtest"),
        .init(id: "ovo/crashtest1.4.4b", name: "1.4.4b", detail: "Crash Test", icon: "astronaut"),
        .init(id: "ovo/1.4.1", name: "1.4.1", detail: "Classic", icon: "1.4.1"),
        .init(id: "ovo/1.4.2", name: "1.4.2", detail: "Classic", icon: "1.4.2"),
        .init(id: "ovo/1.4.3", name: "1.4.3", detail: "Classic", icon: "1.4.3"),
        .init(id: "ovo/dimensions_v101", name: "Dimensions", detail: "v1.0.1", icon: "dimensions"),
        .init(id: "ovo/dimensions_qa_v7", name: "Dimensions", detail: "Beta v7", icon: "dimensions"),
        .init(id: "ovo/dimensions_qa_v4", name: "Dimensions", detail: "Beta v4", icon: "dimensions"),
        .init(id: "ovo/dimensions_qa_v3", name: "Dimensions", detail: "Beta v3", icon: "dimensions"),
    ]),
    .init(id: "uhh", name: "1.4.4 Gameplay Variants", detail: "1.4.4 variants", versions: [
        .init(id: "uhh/versions/collisions", name: "Collisions", detail: "Changed", icon: "1.4.4"),
        .init(id: "uhh/versions/randomgravity", name: "Random Gravity", detail: "Changed", icon: "astronaut"),
        .init(id: "uhh/versions/doublejumpandgrav", name: "Double Jump", detail: "With gravity", icon: "thefall"),
        .init(id: "uhh/versions/player/0.5x", name: "Player 0.5x", detail: "Player size or speed", icon: "1.4.4"),
        .init(id: "uhh/versions/player/1x", name: "Player 1x", detail: "Player size or speed", icon: "1.4.4"),
        .init(id: "uhh/versions/player/2x", name: "Player 2x", detail: "Player size or speed", icon: "1.4.4"),
        .init(id: "uhh/versions/movearea/0.5x", name: "Move Area 0.5x", detail: "Moving areas", icon: "1.4"),
        .init(id: "uhh/versions/movearea/1x", name: "Move Area 1x", detail: "Moving areas", icon: "1.4"),
        .init(id: "uhh/versions/movearea/2x", name: "Move Area 2x", detail: "Moving areas", icon: "1.4"),
        .init(id: "uhh/versions/reverse/collisions", name: "Collisions", detail: "Reverse", icon: "reverse"),
        .init(id: "uhh/versions/reverse/randomgravity", name: "Random Gravity", detail: "Reverse", icon: "reverse"),
        .init(id: "uhh/versions/reverse/randomjumpstrength", name: "Random Jump", detail: "Reverse", icon: "reverse"),
        .init(id: "uhh/versions/dimensions", name: "Dimensions", detail: "3D", icon: "dimensions"),
    ]),
    .init(id: "uhoh", name: "drakeerv's Modloader", detail: "uhoh", versions: [
        .init(id: "uhoh/versions/1.4.4", name: "1.4.4", detail: "Speedrunner", icon: "1.4.4"),
        .init(id: "uhoh/versions/1.4.4b", name: "1.4.4b", detail: "Crash Test", icon: "astronaut"),
        .init(id: "uhoh/versions/CrashTestLevelEditor", name: "Level Editor", detail: "Crash Test", icon: "crashtest"),
        .init(id: "uhoh/versions/1.4", name: "1.4", detail: "Original", icon: "1.4"),
        .init(id: "uhoh/versions/1.4.1", name: "1.4.1", detail: "Classic", icon: "1.4.1"),
        .init(id: "uhoh/versions/1.4.2", name: "1.4.2", detail: "Classic", icon: "1.4.2"),
        .init(id: "uhoh/versions/1.4.3", name: "1.4.3", detail: "Classic", icon: "1.4.3"),
        .init(id: "uhoh/versions/reverse", name: "Reverse", detail: "Mod", icon: "reverse"),
        .init(id: "uhoh/versions/doublejump", name: "Double Jump", detail: "Mod", icon: "thefall"),
        .init(id: "uhoh/versions/dimensions_v101", name: "Dimensions", detail: "v1.0.1", icon: "dimensions"),
        .init(id: "uhoh/versions/2.0.2alpha", name: "OvO 2", detail: "2.0.2 alpha", icon: "thefall"),
    ]),
    .init(id: "dim", name: "OvO Dimensions Modloader", detail: "dimensions-modded", versions: [
        .init(id: "dim/versions/dimensions_v102", name: "Dimensions", detail: "v1.0.2", icon: "dimensions"),
        .init(id: "dim/versions/dimensions_v101", name: "Dimensions", detail: "v1.0.1", icon: "dimensions"),
        .init(id: "dim/versions/dimensions_v100", name: "Dimensions", detail: "v1.0.0", icon: "dimensions"),
        .init(id: "dim/versions/dimensions_qa_v7", name: "Dimensions", detail: "Beta v7", icon: "dimensions"),
        .init(id: "dim/versions/dimensions_qa_v4", name: "Dimensions", detail: "Beta v4", icon: "dimensions"),
        .init(id: "dim/versions/dimensions_qa_v3", name: "Dimensions", detail: "Beta v3", icon: "dimensions"),
        .init(id: "dim/versions/dimensions_early", name: "Dimensions", detail: "Early build", icon: "dimensions"),
    ]),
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
