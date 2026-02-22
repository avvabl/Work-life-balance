import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            DashboardView()
        }
    }
}

#Preview {
    NavigationStack {
        ContentView()
    }
    .environment(ServiceContainer())
}
