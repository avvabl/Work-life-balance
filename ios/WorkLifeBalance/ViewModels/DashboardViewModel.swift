import Foundation
import Observation

/// ViewModel for the employee dashboard.
/// Demonstrates the standard ViewModel pattern for this project.
///
/// Pattern rules:
/// - Use @Observable macro (NOT ObservableObject/@Published)
/// - Import Foundation and Observation only (NEVER import SwiftUI)
/// - Inject service dependencies via initializer
/// - Use async/await for all asynchronous operations
/// - Expose state as plain properties (observation is automatic)
@Observable
final class DashboardViewModel {
    // MARK: - Published State

    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private(set) var leaveRequests: [LeaveRequest] = []

    // MARK: - Dependencies

    private let leaveRequestService: LeaveRequestServiceProtocol
    private let authService: AuthServiceProtocol

    // MARK: - Initialization

    init(
        leaveRequestService: LeaveRequestServiceProtocol,
        authService: AuthServiceProtocol
    ) {
        self.leaveRequestService = leaveRequestService
        self.authService = authService
    }

    // MARK: - Actions

    /// Loads the dashboard data for the current user.
    @MainActor
    func loadDashboard() async {
        isLoading = true
        errorMessage = nil

        do {
            guard let user = await authService.currentUser else {
                errorMessage = "Not authenticated"
                isLoading = false
                return
            }

            leaveRequests = try await leaveRequestService.fetchRequests(for: user.id)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
