import SwiftUI

struct RootView: View {
    @State private var playing: GameVersion?
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let version = playing {
                GameScreen(version: version) { playing = nil }
            } else {
                SelectionView { playing = $0 }
            }
        }
    }
}

struct SelectionView: View {
    let play: (GameVersion) -> Void
    @AppStorage("modloader") private var selected = "ovo"
    private let columns = [GridItem(.adaptive(minimum: 150, maximum: 230), spacing: 14)]
    private var modloader: Modloader { modloaders.first { $0.id == selected } ?? modloaders[0] }

    var body: some View {
        VStack(spacing: 0) {
            Menu {
                Picker("Modloader", selection: $selected) {
                    ForEach(modloaders) { Text("\($0.name) (\($0.detail))").tag($0.id) }
                }
            } label: {
                HStack(spacing: 8) {
                    Text(modloader.name).font(.title3.bold())
                    Image(systemName: "chevron.down").font(.subheadline.bold())
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Color(white: 0.14), in: Capsule())
            }
            .padding(.vertical, 8)
            ScrollView {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(modloader.versions) { version in
                        Button { play(version) } label: { VersionCard(version: version) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .id(modloader.id)
        }
        .onAppear { AppDelegate.set(.all) }
    }
}

struct VersionCard: View {
    let version: GameVersion
    private var icon: UIImage? {
        Bundle.main.url(forResource: version.icon, withExtension: "png", subdirectory: "web/icons")
            .flatMap { UIImage(contentsOfFile: $0.path) }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                LinearGradient(colors: [Color(red: 0.36, green: 0.52, blue: 0.96),
                                        Color(red: 0.52, green: 0.66, blue: 0.95)],
                               startPoint: .top, endPoint: .bottom)
                if let icon {
                    // The site's icons are tiny pixel art, so scale without smoothing.
                    Image(uiImage: icon).resizable().interpolation(.none).scaledToFit().padding(18)
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            Text(version.name).font(.headline).foregroundStyle(.white).lineLimit(1)
            Text(version.detail).font(.subheadline).foregroundStyle(.gray).lineLimit(1)
        }
        .padding(10)
        .background(Color(white: 0.12), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color(white: 0.22)))
    }
}

struct GameScreen: View {
    let version: GameVersion
    let exit: () -> Void
    @State private var confirming = false
    // Position of the back button as a fraction of the screen, so it survives rotation.
    @AppStorage("backX") private var backX = 0.5
    @AppStorage("backY") private var backY = 0.06
    @State private var drag: CGPoint?

    var body: some View {
        GeometryReader { area in
            ZStack {
                GameWebView(version: version, exit: exit)
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.black.opacity(0.45), in: Circle())
                    .contentShape(Circle())
                    .position(drag ?? CGPoint(x: backX * area.size.width, y: backY * area.size.height))
                    .gesture(DragGesture(minimumDistance: 8, coordinateSpace: .named("game"))
                        .onChanged { drag = $0.location }
                        .onEnded {
                            backX = min(max($0.location.x / area.size.width, 0.04), 0.96)
                            backY = min(max($0.location.y / area.size.height, 0.06), 0.94)
                            drag = nil
                        })
                    .onTapGesture { confirming = true }
                    .accessibilityLabel("Back to version selection")
            }
            .coordinateSpace(name: "game")
        }
        .alert("Back to the version list?", isPresented: $confirming) {
            Button("Stay", role: .cancel) {}
            Button("Leave") { exit() }
        } message: {
            Text("Progress in the current level may be lost.")
        }
        .persistentSystemOverlays(.hidden)
        .statusBarHidden()
        .onAppear { AppDelegate.set(.landscape) }
    }
}
