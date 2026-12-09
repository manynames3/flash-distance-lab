import SwiftUI

@main
struct FlashLabApp: App {
    @State private var model = LabModel()

    init() { Theme.registerFonts() }

    var body: some Scene {
        WindowGroup {
            TabView {
                LabView()
                    .tabItem { Label("Lab", systemImage: "camera.aperture") }
                PracticeView()
                    .tabItem { Label("Practice", systemImage: "checklist") }
                    .badge(LabModel.tasks.count - model.done.count)
                LearnView()
                    .tabItem { Label("Learn", systemImage: "book") }
            }
            .tint(Theme.red)
            .environment(model)
        }
    }
}
