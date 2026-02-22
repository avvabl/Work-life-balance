# Story 2.6: Cloud Functions Auth Verification

Status: ready-for-dev

## Story

As a developer,
I want Cloud Functions to verify auth tokens and role claims on every callable function invocation,
so that only authenticated and authorized users can execute server-side operations.

## Acceptance Criteria (BDD)

### AC1: Auth Verification Utility Created
**Given** the `functions/src/auth/` directory exists
**When** I inspect `functions/src/auth/verify-auth.ts`
**Then** it exports a named function `verifyAuth` that accepts a `CallableRequest` parameter
**And** the function extracts `request.auth` from the callable request
**And** if `request.auth` is `undefined` or `null`, it throws `HttpsError("unauthenticated", "Authentication required.")`
**And** if `request.auth` is present, it returns an object containing `{ uid: string; role: string | undefined; email: string | undefined }`
**And** the function is under 40 lines

### AC2: Role Verification Utility Created
**Given** the `functions/src/auth/` directory exists
**When** I inspect `functions/src/auth/verify-role.ts`
**Then** it exports a named function `verifyRole` that accepts `auth` (the return type of `verifyAuth`) and `requiredRole` as parameters
**And** the function checks `auth.role` against the required role using a role hierarchy: `superAdmin > admin > employee`
**And** if the user's role is missing or insufficient, it throws `HttpsError("permission-denied", "Insufficient permissions. Required role: {requiredRole}.")`
**And** if the user's role meets or exceeds the required role, the function returns without throwing
**And** the function is under 40 lines

### AC3: Role Hierarchy Enforced Correctly
**Given** the `verifyRole` function exists
**When** a superAdmin calls a function requiring "employee" role
**Then** access is granted (superAdmin >= employee)
**When** a superAdmin calls a function requiring "admin" role
**Then** access is granted (superAdmin >= admin)
**When** an admin calls a function requiring "employee" role
**Then** access is granted (admin >= employee)
**When** an admin calls a function requiring "admin" role
**Then** access is granted (admin >= admin)
**When** an employee calls a function requiring "admin" role
**Then** access is denied with `HttpsError("permission-denied")`
**When** an employee calls a function requiring "superAdmin" role
**Then** access is denied with `HttpsError("permission-denied")`

### AC4: Health-Check Function Updated to Use Auth Verification
**Given** the `healthCheck` callable function exists from Story 1-5
**When** I inspect `functions/src/callable/health-check.ts`
**Then** it calls `verifyAuth(request)` before returning the health status
**And** if the caller is unauthenticated, the function throws `unauthenticated` error
**And** if the caller is authenticated, the function returns `{ status: "ok", timestamp: <ISO string>, uid: <caller uid> }`

### AC5: Admin-Only Test Function Created
**Given** the auth verification utilities exist
**When** I inspect `functions/src/callable/admin-test.ts`
**Then** it exports a named callable function `adminTest` using Cloud Functions 2nd gen
**And** the function calls `verifyAuth(request)` and then `verifyRole(auth, "admin")`
**And** if both checks pass, it returns `{ message: "Admin access confirmed", uid: <caller uid>, role: <caller role> }`
**And** the function is re-exported from `functions/src/index.ts`

### AC6: Shared Auth Types Defined
**Given** the `functions/src/auth/` directory exists
**When** I inspect `functions/src/auth/auth-types.ts`
**Then** it exports a `VerifiedAuth` interface with `{ uid: string; role: string | undefined; email: string | undefined }`
**And** it exports a `UserRole` type alias: `"employee" | "admin" | "superAdmin"`
**And** it exports a `ROLE_HIERARCHY` constant that maps each role to a numeric level

### AC7: Unit Tests Pass for Auth Utilities
**Given** test files exist at `functions/test/auth/verify-auth.test.ts` and `functions/test/auth/verify-role.test.ts`
**When** I run `npm test` inside `functions/`
**Then** all tests pass
**And** `verify-auth.test.ts` covers: unauthenticated request throws, authenticated request returns auth info, auth with custom claims extracts role
**And** `verify-role.test.ts` covers: missing role throws, insufficient role throws, exact role match passes, higher role passes, all role hierarchy combinations

## Tasks / Subtasks

- [ ] Task 1: Create auth types file (AC: 6)
  - [ ] 1.1: Create `functions/src/auth/auth-types.ts` with the following content:
    ```typescript
    export type UserRole = "employee" | "admin" | "superAdmin";

    export interface VerifiedAuth {
      uid: string;
      role: UserRole | undefined;
      email: string | undefined;
    }

    export const ROLE_HIERARCHY: Record<UserRole, number> = {
      employee: 1,
      admin: 2,
      superAdmin: 3,
    };
    ```

- [ ] Task 2: Create auth verification utility (AC: 1)
  - [ ] 2.1: Remove `.gitkeep` from `functions/src/auth/` if it exists
  - [ ] 2.2: Create `functions/src/auth/verify-auth.ts` with the following content:
    ```typescript
    import { HttpsError, CallableRequest } from "firebase-functions/v2/https";
    import { logger } from "firebase-functions";
    import { VerifiedAuth, UserRole } from "./auth-types";

    /**
     * Extracts and verifies authentication from a callable function request.
     * Throws HttpsError("unauthenticated") if the request has no auth context.
     *
     * @param request - The CallableRequest from a Cloud Function invocation.
     * @returns VerifiedAuth object with uid, role, and email.
     */
    export const verifyAuth = (request: CallableRequest): VerifiedAuth => {
      if (!request.auth) {
        logger.warn("Unauthenticated request rejected");
        throw new HttpsError("unauthenticated", "Authentication required.");
      }

      const role = request.auth.token.role as UserRole | undefined;
      const email = request.auth.token.email as string | undefined;

      logger.info("Auth verified", { uid: request.auth.uid, role });

      return {
        uid: request.auth.uid,
        role,
        email,
      };
    };
    ```

- [ ] Task 3: Create role verification utility (AC: 2, 3)
  - [ ] 3.1: Create `functions/src/auth/verify-role.ts` with the following content:
    ```typescript
    import { HttpsError } from "firebase-functions/v2/https";
    import { logger } from "firebase-functions";
    import { VerifiedAuth, UserRole, ROLE_HIERARCHY } from "./auth-types";

    /**
     * Verifies that the authenticated user has the required role or higher.
     * Uses role hierarchy: superAdmin > admin > employee.
     * Throws HttpsError("permission-denied") if the user lacks the required role.
     *
     * @param auth - The verified auth object from verifyAuth().
     * @param requiredRole - The minimum role required to access the function.
     */
    export const verifyRole = (
      auth: VerifiedAuth,
      requiredRole: UserRole,
    ): void => {
      const userLevel = auth.role ? ROLE_HIERARCHY[auth.role] : 0;
      const requiredLevel = ROLE_HIERARCHY[requiredRole];

      if (userLevel < requiredLevel) {
        logger.warn("Insufficient permissions", {
          uid: auth.uid,
          userRole: auth.role,
          requiredRole,
        });
        throw new HttpsError(
          "permission-denied",
          `Insufficient permissions. Required role: ${requiredRole}.`,
        );
      }

      logger.info("Role verified", {
        uid: auth.uid,
        role: auth.role,
        requiredRole,
      });
    };
    ```

- [ ] Task 4: Update health-check to use auth verification (AC: 4)
  - [ ] 4.1: Modify `functions/src/callable/health-check.ts`:
    ```typescript
    import { onCall, CallableRequest } from "firebase-functions/v2/https";
    import { logger } from "firebase-functions";
    import { verifyAuth } from "../auth/verify-auth";

    export const healthCheck = onCall(
      async (request: CallableRequest): Promise<{
        status: string;
        timestamp: string;
        uid: string;
      }> => {
        const auth = verifyAuth(request);

        logger.info("Health check invoked", { uid: auth.uid });

        return {
          status: "ok",
          timestamp: new Date().toISOString(),
          uid: auth.uid,
        };
      },
    );
    ```

- [ ] Task 5: Create admin-test callable function (AC: 5)
  - [ ] 5.1: Create `functions/src/callable/admin-test.ts`:
    ```typescript
    import { onCall, CallableRequest } from "firebase-functions/v2/https";
    import { logger } from "firebase-functions";
    import { verifyAuth } from "../auth/verify-auth";
    import { verifyRole } from "../auth/verify-role";

    export const adminTest = onCall(
      async (request: CallableRequest): Promise<{
        message: string;
        uid: string;
        role: string | undefined;
      }> => {
        const auth = verifyAuth(request);
        verifyRole(auth, "admin");

        logger.info("Admin test function invoked", {
          uid: auth.uid,
          role: auth.role,
        });

        return {
          message: "Admin access confirmed",
          uid: auth.uid,
          role: auth.role,
        };
      },
    );
    ```
  - [ ] 5.2: Update `functions/src/index.ts` to re-export the new function:
    ```typescript
    export { healthCheck } from "./callable/health-check";
    export { adminTest } from "./callable/admin-test";
    ```
    **Note:** Preserve any other existing exports (e.g., `setUserRole` if it exists from earlier stories).

- [ ] Task 6: Create unit tests for verify-auth (AC: 7)
  - [ ] 6.1: Create `functions/test/auth/` directory
  - [ ] 6.2: Create `functions/test/auth/verify-auth.test.ts`:
    ```typescript
    import { verifyAuth } from "../../src/auth/verify-auth";
    import { CallableRequest } from "firebase-functions/v2/https";

    // Helper to create a mock CallableRequest
    const mockRequest = (
      auth?: { uid: string; token: Record<string, unknown> },
    ): CallableRequest => {
      return {
        auth: auth
          ? { uid: auth.uid, token: auth.token }
          : undefined,
        data: {},
        rawRequest: {} as never,
      } as CallableRequest;
    };

    describe("verifyAuth", () => {
      it("throws unauthenticated when request.auth is undefined", () => {
        const request = mockRequest();
        expect(() => verifyAuth(request)).toThrow();
        try {
          verifyAuth(request);
        } catch (error: unknown) {
          const err = error as { code: string; message: string };
          expect(err.code).toBe("unauthenticated");
          expect(err.message).toBe("Authentication required.");
        }
      });

      it("returns uid when authenticated without custom claims", () => {
        const request = mockRequest({
          uid: "user123",
          token: { email: "user@example.com" },
        });
        const result = verifyAuth(request);
        expect(result.uid).toBe("user123");
        expect(result.role).toBeUndefined();
        expect(result.email).toBe("user@example.com");
      });

      it("extracts role from custom claims", () => {
        const request = mockRequest({
          uid: "admin1",
          token: { role: "admin", email: "admin@example.com" },
        });
        const result = verifyAuth(request);
        expect(result.uid).toBe("admin1");
        expect(result.role).toBe("admin");
        expect(result.email).toBe("admin@example.com");
      });

      it("extracts superAdmin role from custom claims", () => {
        const request = mockRequest({
          uid: "super1",
          token: { role: "superAdmin", email: "super@example.com" },
        });
        const result = verifyAuth(request);
        expect(result.uid).toBe("super1");
        expect(result.role).toBe("superAdmin");
      });
    });
    ```

- [ ] Task 7: Create unit tests for verify-role (AC: 7)
  - [ ] 7.1: Create `functions/test/auth/verify-role.test.ts`:
    ```typescript
    import { verifyRole } from "../../src/auth/verify-role";
    import { VerifiedAuth } from "../../src/auth/auth-types";

    const makeAuth = (role?: string): VerifiedAuth => ({
      uid: "testUser",
      role: role as VerifiedAuth["role"],
      email: "test@example.com",
    });

    describe("verifyRole", () => {
      describe("employee role required", () => {
        it("allows employee", () => {
          expect(() => verifyRole(makeAuth("employee"), "employee")).not.toThrow();
        });

        it("allows admin (higher role)", () => {
          expect(() => verifyRole(makeAuth("admin"), "employee")).not.toThrow();
        });

        it("allows superAdmin (highest role)", () => {
          expect(() => verifyRole(makeAuth("superAdmin"), "employee")).not.toThrow();
        });

        it("denies user with no role", () => {
          expect(() => verifyRole(makeAuth(), "employee")).toThrow();
          try {
            verifyRole(makeAuth(), "employee");
          } catch (error: unknown) {
            const err = error as { code: string };
            expect(err.code).toBe("permission-denied");
          }
        });
      });

      describe("admin role required", () => {
        it("denies employee", () => {
          expect(() => verifyRole(makeAuth("employee"), "admin")).toThrow();
          try {
            verifyRole(makeAuth("employee"), "admin");
          } catch (error: unknown) {
            const err = error as { code: string; message: string };
            expect(err.code).toBe("permission-denied");
            expect(err.message).toContain("admin");
          }
        });

        it("allows admin", () => {
          expect(() => verifyRole(makeAuth("admin"), "admin")).not.toThrow();
        });

        it("allows superAdmin", () => {
          expect(() => verifyRole(makeAuth("superAdmin"), "admin")).not.toThrow();
        });
      });

      describe("superAdmin role required", () => {
        it("denies employee", () => {
          expect(() => verifyRole(makeAuth("employee"), "superAdmin")).toThrow();
        });

        it("denies admin", () => {
          expect(() => verifyRole(makeAuth("admin"), "superAdmin")).toThrow();
        });

        it("allows superAdmin", () => {
          expect(() => verifyRole(makeAuth("superAdmin"), "superAdmin")).not.toThrow();
        });
      });
    });
    ```

- [ ] Task 8: Run tests and lint (AC: 7)
  - [ ] 8.1: Run `cd functions && npm test` -- verify all tests pass
  - [ ] 8.2: Run `cd functions && npm run lint` -- verify no lint errors
  - [ ] 8.3: Run `cd functions && npm run build` -- verify TypeScript compiles

- [ ] Task 9: Deploy and verify (AC: 4, 5)
  - [ ] 9.1: Run `firebase deploy --only functions:healthCheck,functions:adminTest`
  - [ ] 9.2: Call `healthCheck` without auth -- expect `unauthenticated` error
  - [ ] 9.3: Call `healthCheck` with a valid auth token -- expect success with uid
  - [ ] 9.4: Call `adminTest` with an employee token -- expect `permission-denied` error
  - [ ] 9.5: Call `adminTest` with an admin token -- expect success

## Dev Notes

- **File Paths:**
  - NEW: `functions/src/auth/auth-types.ts`
  - NEW: `functions/src/auth/verify-auth.ts`
  - NEW: `functions/src/auth/verify-role.ts`
  - NEW: `functions/src/callable/admin-test.ts`
  - MODIFIED: `functions/src/callable/health-check.ts` (add auth verification)
  - MODIFIED: `functions/src/index.ts` (add `adminTest` export)
  - NEW: `functions/test/auth/verify-auth.test.ts`
  - NEW: `functions/test/auth/verify-role.test.ts`

- **Cloud Functions 2nd Gen Pattern:** All callable functions use `onCall` from `firebase-functions/v2/https`. The `CallableRequest` type provides `request.auth` which contains `uid` and `token` (including custom claims). This is different from 1st gen where auth was under `context.auth`.

- **HttpsError Codes:** Firebase Cloud Functions use specific error codes from `firebase-functions/v2/https`:
  - `"unauthenticated"` (HTTP 401) -- no valid auth token
  - `"permission-denied"` (HTTP 403) -- valid auth but insufficient role
  - These map to `FunctionsErrorCode` on the iOS client side.

- **CallableRequest.auth Shape:**
  ```typescript
  request.auth = {
    uid: string;
    token: {
      email?: string;
      email_verified?: boolean;
      role?: string;      // custom claim set by setUserRole
      // ... other standard and custom claims
    };
  }
  ```

- **Role Hierarchy Design:** The `ROLE_HIERARCHY` constant maps roles to numeric levels (employee=1, admin=2, superAdmin=3). This allows simple numeric comparison instead of complex if/else chains. A user with level N can access anything requiring level <= N.

- **No `default` Exports:** Per coding standards, all exports are named. The `index.ts` barrel file re-exports individual functions.

- **Logging:** Use `logger` from `firebase-functions` (never `console.log`). The `no-console` ESLint rule enforces this. Log at appropriate levels:
  - `logger.info` for successful auth/role verification
  - `logger.warn` for rejected auth/role attempts

- **Testing Pattern:** Tests mock the `CallableRequest` object directly. No need for Firebase emulator for unit tests of pure verification logic. The mock shape only needs `auth`, `data`, and `rawRequest` fields.

- **ESLint Compatibility:** The `as never` cast on `rawRequest` in test mocks satisfies TypeScript's type checker without importing Express types. This is acceptable in test files only.

- **Existing index.ts Exports:** When updating `functions/src/index.ts`, preserve any existing exports. Check for `setUserRole` or other functions from earlier Epic 2 stories.

### Project Structure Notes

After completion:

```
functions/
├── src/
│   ├── index.ts                    (MODIFIED: add adminTest export)
│   ├── callable/
│   │   ├── health-check.ts         (MODIFIED: add verifyAuth call)
│   │   └── admin-test.ts           (NEW)
│   ├── auth/
│   │   ├── auth-types.ts           (NEW)
│   │   ├── verify-auth.ts          (NEW)
│   │   └── verify-role.ts          (NEW)
│   ├── models/
│   ├── services/
│   └── utils/
├── test/
│   ├── callable/
│   │   └── health-check.test.ts    (existing from Story 1-5)
│   └── auth/
│       ├── verify-auth.test.ts     (NEW)
│       └── verify-role.test.ts     (NEW)
├── package.json
├── tsconfig.json
└── jest.config.js
```

### References

- [Firebase Cloud Functions Callable Functions (2nd gen)](https://firebase.google.com/docs/functions/callable?gen=2nd)
- [Firebase HttpsError Reference](https://firebase.google.com/docs/reference/functions/providers_https_.httpserror)
- [Firebase Auth Custom Claims](https://firebase.google.com/docs/auth/admin/custom-claims)
- Story 1-5: Cloud Functions Initialization (predecessor)
- Story 2-5: Firestore Security Rules with Claims (parallel -- uses same custom claims)

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
