import SwiftUI

struct DashboardView: View {
    @Environment(ServiceContainer.self) private var services
    @State private var viewModel: DashboardViewModel?

    var body: some View {
        Group {
            if let vm = viewModel {
                content(for: vm)
            } else {
                ProgressView()
            }
        }
        .navigationTitle("Dashboard")
        .task {
            if viewModel == nil {
                let vm = DashboardViewModel(
                    leaveRequestService: services.leaveRequestService,
                    authService: services.authService
                )
                viewModel = vm
                await vm.loadDashboard()
            }
        }
    }

    @ViewBuilder
    private func content(for vm: DashboardViewModel) -> some View {
        if vm.isLoading {
            ProgressView("Loading…")
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        } else if let error = vm.errorMessage {
            VStack(spacing: 12) {
                Text(error)
                    .foregroundStyle(.red)
                Button("Retry") {
                    Task { await vm.loadDashboard() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        } else if vm.leaveRequests.isEmpty {
            ContentUnavailableView("No leave requests", systemImage: "tray")
        } else {
            List(vm.leaveRequests) { request in
                VStack(alignment: .leading, spacing: 4) {
                    Text(request.leaveType.rawValue.capitalized)
                        .font(.headline)
                    Text(formatStatus(request.status.rawValue))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    private func formatStatus(_ raw: String) -> String {
        raw.replacingOccurrences(of: "_", with: " ").capitalized
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
    .environment(ServiceContainer())
}
