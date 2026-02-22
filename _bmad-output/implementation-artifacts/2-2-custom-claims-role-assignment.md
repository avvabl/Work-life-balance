# Story 2.2: Custom Claims Role Assignment

Status: ready-for-dev

## Story

As a super admin,
I want custom claims (role) to be set on user tokens via Cloud Functions,
so that role-based access control is enforced throughout the system.

## Acceptance Criteria (BDD)

### AC1: Default Role Assigned on User Creation
**Given** a new user signs in for the first time via Firebase Auth
**When** the `onUserCreated` Auth trigger fires
**Then** a Firestore document is created at `users/{userId}` with:
  - `uid`: the user's Firebase UID
  - `email`: the user's email address
  - `displayName`: the user's display name from Google
  - `role`: `"employee"` (default)
  - `assignedAdminId`: `""` (empty string)
  - `pairGroupId`: `null`
  - `sickDaysUsed`: `0`
  - `sickDaysTotal`: `14`
  - `lastPtoEndDate`: `null`
  - `isActive`: `true`
  - `createdAt`: server timestamp
  - `updatedAt`: server timestamp
**And** custom claims `{ role: "employee" }` are set on the user's auth token via Admin SDK

### AC2: Super Admin Can Set User Role
**Given** an authenticated user with `role: "superAdmin"` custom claim
**When** they call the `setUserRole` callable function with `{ userId: "<target>", role: "admin" }`
**Then** the target user's custom claims are updated to `{ role: "admin" }`
**And** the target user's Firestore document at `users/{userId}` has its `role` field updated to `"admin"`
**And** the `updatedAt` field is set to the server timestamp
**And** the function returns `{ success: true }`

### AC3: Non-Super-Admin Cannot Set Roles
**Given** an authenticated user with `role: "employee"` or `role: "admin"` custom claim
**When** they call the `setUserRole` callable function
**Then** the function throws an `HttpsError` with code `permission-denied`
**And** no changes are made to the target user's claims or Firestore document

### AC4: Role Validation
**Given** a super admin calls `setUserRole`
**When** the `role` parameter is not one of `"employee"`, `"admin"`, or `"superAdmin"`
**Then** the function throws an `HttpsError` with code `invalid-argument`
**And** the error message describes the valid role values

### AC5: Auth Verification Middleware Created
**Given** a callable Cloud Function needs to verify the caller is authenticated
**When** `verifyAuth` is called with the request context
**Then** it verifies `request.auth` exists and is non-null
**And** it throws `HttpsError("unauthenticated", ...)` if auth is missing

### AC6: Role Verification Middleware Created
**Given** a callable Cloud Function needs to verify the caller has a specific role
**When** `verifyRole` is called with the request context and required role(s)
**When** the caller's token has a matching role in custom claims
**Then** the request proceeds
**And** if the caller's role does not match, it throws `HttpsError("permission-denied", ...)`

### AC7: TypeScript User Model Defined
**Given** the `functions/src/models/` directory exists
**When** I inspect `functions/src/models/user.ts`
**Then** it exports a `UserRole` type: `"employee" | "admin" | "superAdmin"`
**And** it exports a `UserDocument` interface matching the Firestore `users/{userId}` schema
**And** it exports a `SetUserRoleRequest` interface with `userId: string` and `role: UserRole`
**And** all types use named exports (no default exports)

### AC8: User Service Manages Claims
**Given** the `functions/src/services/` directory exists
**When** I inspect `functions/src/services/user-service.ts`
**Then** it exports named functions for user operations:
  - `createUserDocument(uid, email, displayName): Promise<void>`
  - `setUserRole(userId, role): Promise<void>`
**And** `setUserRole` updates both custom claims (via Admin SDK `auth().setCustomUserClaims`) and the Firestore document
**And** all operations use `firebase-admin` (not client SDK)

## Tasks / Subtasks

- [ ] Task 1: Create TypeScript user model (AC: 7)
  - [ ] 1.1: Create `functions/src/models/user.ts`:
    ```typescript
    import { Timestamp } from "firebase-admin/firestore";

    export type UserRole = "employee" | "admin" | "superAdmin";

    export const VALID_ROLES: readonly UserRole[] = [
      "employee",
      "admin",
      "superAdmin",
    ] as const;

    export interface UserDocument {
      uid: string;
      email: string;
      displayName: string;
      role: UserRole;
      assignedAdminId: string;
      pairGroupId: string | null;
      sickDaysUsed: number;
      sickDaysTotal: number;
      lastPtoEndDate: Timestamp | null;
      isActive: boolean;
      createdAt: Timestamp;
      updatedAt: Timestamp;
    }

    export interface SetUserRoleRequest {
      userId: string;
      role: UserRole;
    }
    ```

- [ ] Task 2: Create auth verification middleware (AC: 5)
  - [ ] 2.1: Create `functions/src/auth/verify-auth.ts`:
    ```typescript
    import { CallableRequest } from "firebase-functions/v2/https";
    import { HttpsError } from "firebase-functions/v2/https";

    /**
     * Verifies that the request is from an authenticated user.
     * Throws HttpsError("unauthenticated") if not.
     */
    export function verifyAuth(
      request: CallableRequest,
    ): void {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Authentication required. Please sign in.",
        );
      }
    }
    ```

- [ ] Task 3: Create role verification middleware (AC: 6)
  - [ ] 3.1: Create `functions/src/auth/verify-role.ts`:
    ```typescript
    import { CallableRequest } from "firebase-functions/v2/https";
    import { HttpsError } from "firebase-functions/v2/https";
    import { UserRole } from "../models/user";

    /**
     * Verifies the authenticated user has one of the
     * required roles in their custom claims.
     * Must be called AFTER verifyAuth.
     */
    export function verifyRole(
      request: CallableRequest,
      allowedRoles: readonly UserRole[],
    ): void {
      const tokenRole = request.auth?.token?.role as
        | UserRole
        | undefined;

      if (!tokenRole || !allowedRoles.includes(tokenRole)) {
        throw new HttpsError(
          "permission-denied",
          `Requires one of: ${allowedRoles.join(", ")}. ` +
            `Current role: ${tokenRole ?? "none"}.`,
        );
      }
    }
    ```

- [ ] Task 4: Create user service (AC: 8)
  - [ ] 4.1: Create `functions/src/services/user-service.ts`:
    ```typescript
    import { getAuth } from "firebase-admin/auth";
    import { getFirestore, FieldValue } from "firebase-admin/firestore";
    import { logger } from "firebase-functions";
    import {
      UserRole,
      UserDocument,
      VALID_ROLES,
    } from "../models/user";

    const USERS_COLLECTION = "users";
    const DEFAULT_SICK_DAYS_TOTAL = 14;

    /**
     * Creates a new user document in Firestore with
     * default values and sets default custom claims.
     */
    export async function createUserDocument(
      uid: string,
      email: string,
      displayName: string,
    ): Promise<void> {
      const db = getFirestore();
      const now = FieldValue.serverTimestamp();

      const userDoc: Omit<
        UserDocument,
        "createdAt" | "updatedAt"
      > & {
        createdAt: typeof now;
        updatedAt: typeof now;
      } = {
        uid,
        email,
        displayName,
        role: "employee",
        assignedAdminId: "",
        pairGroupId: null,
        sickDaysUsed: 0,
        sickDaysTotal: DEFAULT_SICK_DAYS_TOTAL,
        lastPtoEndDate: null,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      };

      await db
        .collection(USERS_COLLECTION)
        .doc(uid)
        .set(userDoc);

      await getAuth().setCustomUserClaims(uid, {
        role: "employee",
      });

      logger.info("Created user document", { uid, email });
    }

    /**
     * Updates a user's role in both custom claims
     * and their Firestore document.
     */
    export async function setUserRole(
      userId: string,
      role: UserRole,
    ): Promise<void> {
      if (!VALID_ROLES.includes(role)) {
        throw new Error(`Invalid role: ${role}`);
      }

      await getAuth().setCustomUserClaims(userId, { role });

      const db = getFirestore();
      await db
        .collection(USERS_COLLECTION)
        .doc(userId)
        .update({
          role,
          updatedAt: FieldValue.serverTimestamp(),
        });

      logger.info("Updated user role", { userId, role });
    }
    ```

- [ ] Task 5: Create `onUserCreated` Auth trigger (AC: 1)
  - [ ] 5.1: Create `functions/src/callable/on-user-created.ts`:
    ```typescript
    import {
      beforeUserCreated,
    } from "firebase-functions/v2/identity";
    import { logger } from "firebase-functions";
    import { createUserDocument } from "../services/user-service";

    /**
     * Auth trigger: fires when a new user is created
     * in Firebase Auth. Creates their Firestore document
     * and sets default custom claims.
     */
    export const onUserCreated = beforeUserCreated(
      async (event) => {
        const { uid, email, displayName } = event.data;

        logger.info("New user created", {
          uid,
          email,
        });

        await createUserDocument(
          uid,
          email ?? "",
          displayName ?? "",
        );

        // Set default custom claims on the new token
        return {
          customClaims: {
            role: "employee",
          },
        };
      },
    );
    ```
    **Note:** Alternatively, use `functions.auth.user().onCreate()` (v1) or `onAuthCreate` from `firebase-functions/v2/identity`. The `beforeUserCreated` blocking function is preferred because it can set custom claims on the initial token. If blocking functions are not enabled for the project, fall back to a non-blocking `onCreate` trigger and accept that the first token will lack claims (requiring a token refresh).

- [ ] Task 6: Create `setUserRole` callable function (AC: 2, 3, 4)
  - [ ] 6.1: Create `functions/src/callable/set-user-role.ts`:
    ```typescript
    import {
      onCall,
      CallableRequest,
      HttpsError,
    } from "firebase-functions/v2/https";
    import { logger } from "firebase-functions";
    import { verifyAuth } from "../auth/verify-auth";
    import { verifyRole } from "../auth/verify-role";
    import {
      SetUserRoleRequest,
      VALID_ROLES,
    } from "../models/user";
    import { setUserRole } from "../services/user-service";

    /**
     * Callable function to update a user's role.
     * Restricted to superAdmin only.
     */
    export const setUserRoleFn = onCall(
      async (
        request: CallableRequest<SetUserRoleRequest>,
      ): Promise<{ success: boolean }> => {
        verifyAuth(request);
        verifyRole(request, ["superAdmin"]);

        const { userId, role } = request.data;

        if (!userId || typeof userId !== "string") {
          throw new HttpsError(
            "invalid-argument",
            "userId is required and must be a string.",
          );
        }

        if (!role || !VALID_ROLES.includes(role)) {
          throw new HttpsError(
            "invalid-argument",
            `role must be one of: ${VALID_ROLES.join(", ")}.`,
          );
        }

        logger.info("setUserRole called", {
          callerUid: request.auth?.uid,
          targetUserId: userId,
          newRole: role,
        });

        await setUserRole(userId, role);

        return { success: true };
      },
    );
    ```

- [ ] Task 7: Update barrel exports (AC: 1, 2)
  - [ ] 7.1: Edit `functions/src/index.ts` to add exports:
    ```typescript
    export { healthCheck } from "./callable/health-check";
    export { onUserCreated } from "./callable/on-user-created";
    export { setUserRoleFn as setUserRole } from "./callable/set-user-role";
    ```

- [ ] Task 8: Create unit tests (AC: 1, 2, 3, 4, 5, 6)
  - [ ] 8.1: Create `functions/test/auth/verify-auth.test.ts`:
    - Test: throws `unauthenticated` when `request.auth` is null
    - Test: passes when `request.auth` is present
  - [ ] 8.2: Create `functions/test/auth/verify-role.test.ts`:
    - Test: throws `permission-denied` when role does not match
    - Test: passes when role matches one of the allowed roles
    - Test: throws `permission-denied` when no role in claims
  - [ ] 8.3: Create `functions/test/callable/set-user-role.test.ts`:
    - Test: rejects non-superAdmin callers
    - Test: rejects invalid role values
    - Test: succeeds for superAdmin with valid params

- [ ] Task 9: Deploy and verify (AC: 1, 2)
  - [ ] 9.1: Run `npm run lint` and fix any issues
  - [ ] 9.2: Run `npm run build` to compile
  - [ ] 9.3: Run `npm test` and verify all tests pass
  - [ ] 9.4: Deploy: `firebase deploy --only functions`
  - [ ] 9.5: Enable Blocking Functions in Firebase Console (Identity Platform) if using `beforeUserCreated`
  - [ ] 9.6: Test by creating a new user and verifying the Firestore document is created

## Dev Notes

- **Cloud Functions 2nd Gen:** All functions use 2nd gen imports from `firebase-functions/v2`. Import `onCall` and `HttpsError` from `firebase-functions/v2/https`. Import auth triggers from `firebase-functions/v2/identity`.
- **Blocking Functions vs Auth Triggers:** The `beforeUserCreated` blocking function (from `firebase-functions/v2/identity`) can set custom claims on the initial token, avoiding the need for a token refresh. However, it requires enabling Identity Platform in the Firebase Console (Settings > Authentication > Sign-in method > Identity Platform). If Identity Platform is not enabled, use the non-blocking `user().onCreate()` trigger instead, and force a token refresh on the iOS client after first sign-in.
- **Named Exports Only:** All Cloud Functions must be named exports from `index.ts`. Firebase discovers functions by scanning the exports object. The re-export alias (`setUserRoleFn as setUserRole`) ensures the deployed function name is `setUserRole`.
- **HttpsError Codes:** Use standard gRPC status codes: `unauthenticated` (no auth), `permission-denied` (wrong role), `invalid-argument` (bad input), `not-found` (user does not exist), `internal` (unexpected server error).
- **Custom Claims Limitations:**
  - Custom claims are limited to 1000 bytes total per user.
  - Claims propagate on the NEXT token refresh (typically ~1 hour), unless the client forces a refresh via `getIDTokenResult(forcingRefresh: true)`.
  - Keep claims minimal: only store `role`. Do NOT store user profile data in claims.
- **Admin SDK Initialization:** The `firebase-admin` SDK auto-initializes in Cloud Functions environment. Call `initializeApp()` once in `index.ts` if needed, or rely on lazy initialization. Do NOT pass credentials in production (they are provided by the runtime).
- **Firestore Server Timestamps:** Use `FieldValue.serverTimestamp()` for `createdAt` and `updatedAt` fields. Never use `new Date()` or `Date.now()` for timestamps stored in Firestore.
- **File Naming:** All TypeScript files use kebab-case: `verify-auth.ts`, `user-service.ts`, `set-user-role.ts`, etc.
- **Testing Strategy:** Unit tests mock `firebase-admin` modules. Use `jest.mock("firebase-admin/auth")` and `jest.mock("firebase-admin/firestore")` to isolate tests from Firebase infrastructure.

### Project Structure Notes

After completion, new files in `functions/`:

```
functions/src/
├── index.ts                          (MODIFIED: new exports)
├── callable/
│   ├── health-check.ts               (existing from Story 1-5)
│   ├── on-user-created.ts            (NEW)
│   └── set-user-role.ts              (NEW)
├── auth/
│   ├── verify-auth.ts                (NEW)
│   └── verify-role.ts                (NEW)
├── models/
│   └── user.ts                       (NEW)
├── services/
│   └── user-service.ts               (NEW)
functions/test/
├── auth/
│   ├── verify-auth.test.ts           (NEW)
│   └── verify-role.test.ts           (NEW)
├── callable/
│   ├── health-check.test.ts          (existing from Story 1-5)
│   └── set-user-role.test.ts         (NEW)
```

### References

- [Firebase Custom Claims](https://firebase.google.com/docs/auth/admin/custom-claims)
- [Firebase Cloud Functions 2nd Gen - Auth Triggers](https://firebase.google.com/docs/functions/auth-events?gen=2nd)
- [Firebase Blocking Functions](https://firebase.google.com/docs/auth/extend-with-blocking-functions)
- [Firebase Admin SDK - Auth](https://firebase.google.com/docs/auth/admin/manage-users)
- [Firebase HttpsError Reference](https://firebase.google.com/docs/reference/functions/providers_https_.httpserror)

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
