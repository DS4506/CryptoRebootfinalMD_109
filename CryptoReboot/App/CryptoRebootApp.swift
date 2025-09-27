import SwiftUI
import CoreData

@main
struct CryptoRebootApp: App {
    // Use the runtime container’s context
    private let context = Persistence.container.viewContext

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, context)
        }
    }
}
