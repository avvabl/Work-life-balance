# Environment Separation

WorkLifeBalance uses three Firebase environments: **dev**, **staging**, and **production**.
Each environment has an isolated Firestore database, Authentication instance, and Functions deployment.

---

## Firebase Project Aliases

| Alias | Firebase Project ID | Purpose |
|-------|--------------------|---------|
| `dev` | `worklifebalance-dev` | Local development — safe to experiment, test new features |
| `staging` | `worklifebalance-staging` | Pre-production — mirrors production configuration |
| `default` | `worklifebalance-a222f` | Production — live user data |

> **Note:** `dev` and `staging` are placeholders until those Firebase projects are provisioned.
> Replace the project IDs in `.firebaserc` once the projects are created in the Firebase Console.

---

## Switching Environments (Firebase CLI)

```bash
# Switch to development
firebase use dev

# Switch to staging
firebase use staging

# Switch to production
firebase use default

# Check which environment is currently active
firebase use
```

> **Requirement:** You must be authenticated with the Firebase CLI (`firebase login`)
> and have access to the respective Firebase project.

### Deploying to a Specific Environment

```bash
# Deploy everything to the currently active project
firebase deploy

# Deploy only Cloud Functions to dev
firebase use dev && firebase deploy --only functions

# Deploy only Firestore rules to staging
firebase use staging && firebase deploy --only firestore:rules
```

---

## iOS Build Environments

The iOS app has three build configurations, each bundling a different `GoogleService-Info.plist`:

| Xcode Configuration | Firebase Plist | Environment |
|---------------------|---------------|-------------|
| `Debug` | `GoogleService-Info-Dev.plist` | Development |
| `Staging` | `GoogleService-Info-Staging.plist` | Staging |
| `Release` | `GoogleService-Info-Prod.plist` | Production |

Plist files live at: `ios/WorkLifeBalance/Resources/Firebase/`

### Switching iOS Environments in Xcode

**Option A — Via Scheme (recommended):**

| Scheme | Build Config | Use for |
|--------|-------------|---------|
| `WorkLifeBalance-Dev` | Debug | Daily development |
| `WorkLifeBalance-Staging` | Staging | Pre-release validation |
| `WorkLifeBalance-Release` | Release | Production archive |

Select the scheme from the Xcode toolbar (next to the device selector) and run/build as normal.

**Option B — Via Build Configuration:**

In Xcode, hold `Option` and click **Run**, then select **Info → Build Configuration**.

### How the Correct Plist Is Bundled

A pre-build script phase reads the `FIREBASE_PLIST_NAME` build setting (set per-configuration)
and copies the correct plist to `GoogleService-Info.plist` in the app bundle before compile.
`FirebaseApp.configure()` then reads from that location at app launch.

### Verifying the Active Environment at Runtime

The `PROJECT_ID` in `GoogleService-Info.plist` identifies the active environment:

| `PROJECT_ID` | Environment |
|-------------|-------------|
| `worklifebalance-a222f` | Development (`worklifebalance-dev` once provisioned) |
| `worklifebalance-staging` | Staging |
| `worklifebalance-prod` | Production |

---

## Data Isolation

Each environment is fully isolated:

- **Firestore:** Separate database per project — documents, collections, and data are not shared.
- **Authentication:** Separate user accounts per project — sign-in users in dev are unknown to production.
- **Cloud Functions:** Deployed independently to each project; `firebase use <alias>` before `firebase deploy` targets the correct project.
- **Firebase Storage:** Separate storage bucket per project.

> **Warning:** Never use production credentials in development builds once separate Firebase projects are provisioned.
> **Temporary state:** Until `worklifebalance-dev` and `worklifebalance-staging` Firebase projects are created,
> `GoogleService-Info-Dev.plist` intentionally references `worklifebalance-a222f` (the only real project).
> Replace it with real dev/staging credentials as soon as those projects exist.
>
> Never run `firebase deploy` while `default` is the active alias unless you intend a production deployment.

---

## Adding Real Firebase Projects

When `worklifebalance-dev` and `worklifebalance-staging` Firebase projects are provisioned:

1. Download each project's `GoogleService-Info.plist` from the Firebase Console:
   - **Firebase Console → Project Settings → Your apps → GoogleService-Info.plist**
2. Replace the placeholder plists:
   - `ios/WorkLifeBalance/Resources/Firebase/GoogleService-Info-Dev.plist`
   - `ios/WorkLifeBalance/Resources/Firebase/GoogleService-Info-Staging.plist`
3. Update `.firebaserc` with the real project IDs.
4. Run `firebase use dev` and test connectivity.
