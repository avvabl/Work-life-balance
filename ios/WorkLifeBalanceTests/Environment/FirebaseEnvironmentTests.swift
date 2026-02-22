import XCTest

/// Tests that the Firebase environment separation is correctly configured.
///
/// AC3: The correct GoogleService-Info.plist is bundled per build configuration.
/// AC1/AC2 (structural): .firebaserc JSON structure is validated at the source level.
final class FirebaseEnvironmentTests: XCTestCase {

    // MARK: - Helpers

    /// Loads the GoogleService-Info.plist from the main app bundle.
    /// Unit tests are hosted inside the app, so Bundle.main is the app bundle where
    /// the pre-build copy script places the env-specific plist.
    private func loadFirebasePlist() throws -> [String: Any] {
        guard let plistURL = Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") else {
            throw XCTSkip("GoogleService-Info.plist not found in bundle — ensure the 'Copy Firebase Config Plist' build phase ran.")
        }
        let data = try Data(contentsOf: plistURL)
        guard let plist = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else {
            XCTFail("GoogleService-Info.plist at \(plistURL.path) could not be parsed as a dictionary")
            throw XCTSkip("Plist parse failed")
        }
        return plist
    }

    // MARK: - AC3: Bundle contains GoogleService-Info.plist (copied by pre-build script)

    func test_googleServiceInfoPlistExistsInBundle() throws {
        let plistURL = Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist")
        XCTAssertNotNil(
            plistURL,
            "GoogleService-Info.plist must exist in the app bundle. " +
            "Ensure the 'Copy Firebase Config Plist' build phase ran successfully."
        )
    }

    func test_googleServiceInfoPlistContainsRequiredKeys() throws {
        let plist = try loadFirebasePlist()

        let requiredKeys = [
            "CLIENT_ID",
            "REVERSED_CLIENT_ID",
            "API_KEY",
            "GCM_SENDER_ID",
            "PLIST_VERSION",
            "BUNDLE_ID",
            "PROJECT_ID",
            "STORAGE_BUCKET",
            "GOOGLE_APP_ID"
        ]

        for key in requiredKeys {
            guard let value = plist[key] as? String else {
                XCTFail("GoogleService-Info.plist is missing required key '\(key)' or value is not a String")
                continue
            }
            XCTAssertFalse(
                value.isEmpty,
                "GoogleService-Info.plist key '\(key)' must not be empty"
            )
            XCTAssertFalse(
                value.hasPrefix("REPLACE_WITH_"),
                "GoogleService-Info.plist key '\(key)' still contains a placeholder value: \(value)"
            )
        }
    }

    func test_googleServiceInfoPlistBundleIdMatchesApp() throws {
        let plist = try loadFirebasePlist()
        guard let bundleId = plist["BUNDLE_ID"] as? String else {
            XCTFail("GoogleService-Info.plist BUNDLE_ID key is missing or not a String")
            return
        }

        XCTAssertEqual(
            bundleId,
            "com.worklifebalance.app",
            "BUNDLE_ID in GoogleService-Info.plist must match the app's bundle identifier"
        )
    }

    func test_googleServiceInfoPlistProjectIdIsNonEmpty() throws {
        let plist = try loadFirebasePlist()
        guard let projectId = plist["PROJECT_ID"] as? String else {
            XCTFail("GoogleService-Info.plist PROJECT_ID key is missing or not a String")
            return
        }

        XCTAssertFalse(
            projectId.isEmpty,
            "PROJECT_ID in GoogleService-Info.plist must not be empty"
        )
    }

    // MARK: - AC3: Debug build uses Dev configuration

    #if DEBUG
    func test_debugBuildUsesDevFirebaseProject() throws {
        let plist = try loadFirebasePlist()
        guard let projectId = plist["PROJECT_ID"] as? String else {
            XCTFail("GoogleService-Info.plist PROJECT_ID key is missing or not a String")
            return
        }

        // TODO: Update expected value to "worklifebalance-dev" once the dev Firebase
        // project is provisioned and GoogleService-Info-Dev.plist is replaced with real credentials.
        XCTAssertEqual(
            projectId,
            "worklifebalance-a222f",
            "Debug build must use the dev Firebase project. " +
            "If 'worklifebalance-dev' has been provisioned, update GoogleService-Info-Dev.plist and this assertion."
        )
    }
    #endif

    // MARK: - AC3: Staging build uses Staging configuration

    #if STAGING
    func test_stagingBuildUsesStagingFirebaseProject() throws {
        let plist = try loadFirebasePlist()
        guard let projectId = plist["PROJECT_ID"] as? String else {
            XCTFail("GoogleService-Info.plist PROJECT_ID key is missing or not a String")
            return
        }

        XCTAssertEqual(
            projectId,
            "worklifebalance-staging",
            "Staging build must use the staging Firebase project (worklifebalance-staging)"
        )
    }
    #endif

    // MARK: - AC3: Release build uses Prod configuration

    #if !DEBUG && !STAGING
    func test_releaseBuildUsesProdFirebaseProject() throws {
        let plist = try loadFirebasePlist()
        guard let projectId = plist["PROJECT_ID"] as? String else {
            XCTFail("GoogleService-Info.plist PROJECT_ID key is missing or not a String")
            return
        }

        XCTAssertEqual(
            projectId,
            "worklifebalance-prod",
            "Release build must use the production Firebase project (worklifebalance-prod)"
        )
    }
    #endif

    // MARK: - AC1/AC2: .firebaserc structure validation

    /// Returns the URL of `.firebaserc` at the repo root, or skips the test if PROJECT_DIR is unavailable.
    private func firebasercURL() throws -> URL {
        guard let projectDir = ProcessInfo.processInfo.environment["PROJECT_DIR"] else {
            throw XCTSkip("PROJECT_DIR environment variable not set; skipping .firebaserc check (set automatically in Xcode)")
        }
        return URL(fileURLWithPath: projectDir)
            .deletingLastPathComponent()
            .appendingPathComponent(".firebaserc")
    }

    func test_firebasercExistsAtProjectRoot() throws {
        let url = try firebasercURL()
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: url.path),
            ".firebaserc must exist at the project root: \(url.path)"
        )
    }

    func test_firebasercContainsRequiredAliases() throws {
        let url = try firebasercURL()
        let data = try Data(contentsOf: url)

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let projects = json["projects"] as? [String: String] else {
            XCTFail(".firebaserc must contain a top-level 'projects' object with string values at \(url.path)")
            return
        }

        XCTAssertNotNil(projects["dev"], ".firebaserc must contain a 'dev' project alias")
        XCTAssertNotNil(projects["staging"], ".firebaserc must contain a 'staging' project alias")
        XCTAssertNotNil(projects["default"], ".firebaserc must contain a 'default' project alias")
    }

    func test_firebasercProjectIdsAreNonEmpty() throws {
        let url = try firebasercURL()
        let data = try Data(contentsOf: url)

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let projects = json["projects"] as? [String: String] else {
            XCTFail(".firebaserc must contain a top-level 'projects' object with string values at \(url.path)")
            return
        }

        for (alias, projectId) in projects {
            XCTAssertFalse(
                projectId.isEmpty,
                ".firebaserc alias '\(alias)' must have a non-empty project ID"
            )
        }
    }
}
