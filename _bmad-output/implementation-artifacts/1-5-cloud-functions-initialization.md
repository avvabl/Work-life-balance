# Story 1.5: Cloud Functions Initialization

Status: review

## Story

As a developer,
I want the Cloud Functions project initialized with TypeScript,
so that I can implement server-side logic.

## Acceptance Criteria (BDD)

### AC1: Functions Directory Structure Created
**Given** the WorkLifeBalance project repository
**When** the Cloud Functions project is initialized
**Then** a `functions/` directory exists at the project root with the following structure:
```
functions/
├── src/
│   ├── index.ts
│   ├── callable/
│   │   └── health-check.ts
│   ├── constraint-engine/
│   ├── auth/
│   ├── models/
│   ├── services/
│   └── utils/
├── test/
│   └── callable/
│       └── health-check.test.ts
├── package.json
├── tsconfig.json
├── .eslintrc.js
├── .prettierrc
└── jest.config.js
```

### AC2: Package Dependencies Configured
**Given** the `functions/` directory has been created
**When** I inspect `functions/package.json`
**Then** the following dependencies are present:
- `firebase-functions` (latest v2-compatible version) in dependencies
- `firebase-admin` in dependencies
- `typescript` in devDependencies
- `@typescript-eslint/eslint-plugin` in devDependencies
- `@typescript-eslint/parser` in devDependencies
- `eslint` in devDependencies
- `prettier` in devDependencies
- `eslint-config-prettier` in devDependencies
- `eslint-plugin-prettier` in devDependencies
- `jest` in devDependencies
- `ts-jest` in devDependencies
- `@types/jest` in devDependencies
And the `engines` field specifies `node: "20"` (or current LTS supported by Cloud Functions)
And `scripts` includes: `build`, `lint`, `lint:fix`, `format`, `test`, `serve`, `deploy`

### AC3: TypeScript Strict Configuration
**Given** `functions/tsconfig.json` exists
**When** I inspect the compiler options
**Then** the following settings are configured:
- `strict: true`
- `target: "ES2021"`
- `module: "commonjs"`
- `outDir: "./lib"`
- `rootDir: "./src"`
- `sourceMap: true`
- `esModuleInterop: true`
- `resolveJsonModule: true`
- `declaration: true`

### AC4: ESLint and Prettier Configured Per Coding Standards
**Given** `functions/.eslintrc.js` and `functions/.prettierrc` exist
**When** I inspect the ESLint configuration
**Then** the following rules are enforced:
- `@typescript-eslint/no-explicit-any: "error"`
- `@typescript-eslint/explicit-function-return-type: "error"`
- `no-console: "error"` (enforce `functions.logger` usage)
- `eqeqeq: "error"`
And Prettier is configured with:
- `semi: true`
- `singleQuote: false`
- `trailingComma: "all"`
- `printWidth: 100`
- `tabWidth: 2`
And ESLint integrates with Prettier via `eslint-config-prettier` and `eslint-plugin-prettier`

### AC5: Health-Check Callable Function Exists
**Given** the Cloud Functions project is initialized
**When** I inspect `functions/src/callable/health-check.ts`
**Then** it exports a named callable function `healthCheck` using Cloud Functions 2nd gen (`firebase-functions/v2/https`)
And the function returns a JSON response with `{ status: "ok", timestamp: <ISO string> }`
And the function uses `functions.logger` for logging (not `console.log`)
And the function is re-exported from `functions/src/index.ts` as a named export

### AC6: Health-Check Deploys and Responds Successfully
**Given** the health-check function is implemented and exported
**When** I run `firebase deploy --only functions:healthCheck` targeting the dev project
**Then** the deployment completes without errors
And calling the deployed function returns `{ status: "ok", timestamp: <ISO string> }`

### AC7: Jest Configured for Unit Testing
**Given** `functions/jest.config.js` exists
**When** I run `npm test` inside `functions/`
**Then** Jest discovers and executes test files matching `test/**/*.test.ts`
And `ts-jest` is used as the transform for TypeScript files
And at least one test for the health-check function passes (verifying the response shape)

## Tasks / Subtasks

- [x] Task 1: Initialize the Cloud Functions directory structure (AC: 1)
  - [x] 1.1: Create `functions/` directory at project root
  - [x] 1.2: Create subdirectories: `src/callable/`, `src/constraint-engine/`, `src/auth/`, `src/models/`, `src/services/`, `src/utils/`, `test/callable/`
  - [x] 1.3: Add `.gitkeep` files to empty directories (`src/constraint-engine/`, `src/auth/`, `src/models/`, `src/services/`, `src/utils/`)

- [x] Task 2: Configure `package.json` with all dependencies (AC: 2)
  - [x] 2.1: Create `functions/package.json` with project metadata (`name: "worklifebalance-functions"`, `private: true`)
  - [x] 2.2: Add `firebase-functions` and `firebase-admin` as dependencies
  - [x] 2.3: Add `typescript`, ESLint stack, Prettier stack, Jest stack as devDependencies
  - [x] 2.4: Set `engines.node` to `"20"`
  - [x] 2.5: Add scripts: `"build": "tsc"`, `"lint": "eslint src/ test/"`, `"lint:fix": "eslint src/ test/ --fix"`, `"format": "prettier --write \"src/**/*.ts\" \"test/**/*.ts\""`, `"test": "jest"`, `"serve": "npm run build && firebase emulators:start --only functions"`, `"deploy": "firebase deploy --only functions"`
  - [x] 2.6: Set `"main": "lib/index.js"` to point to compiled output
  - [x] 2.7: Run `npm install` inside `functions/` to generate `package-lock.json`

- [x] Task 3: Configure TypeScript (AC: 3)
  - [x] 3.1: Create `functions/tsconfig.json` with all required compiler options
  - [x] 3.2: Set `include: ["src/**/*.ts"]` and `exclude: ["node_modules", "lib"]`
  - [x] 3.3: Verify `tsc` compiles without errors (run `npx tsc --noEmit` after source files exist)

- [x] Task 4: Configure ESLint and Prettier (AC: 4)
  - [x] 4.1: Create `functions/.eslintrc.js` extending `@typescript-eslint/recommended` and `prettier`
  - [x] 4.2: Add all required ESLint rules: `no-explicit-any`, `explicit-function-return-type`, `no-console`, `eqeqeq`
  - [x] 4.3: Create `functions/.prettierrc` with exact settings: `semi`, `singleQuote`, `trailingComma`, `printWidth`, `tabWidth`
  - [x] 4.4: Create `functions/.eslintignore` with `lib/`, `node_modules/`
  - [x] 4.5: Verify `npm run lint` passes with zero errors on all source files

- [x] Task 5: Implement health-check callable function (AC: 5)
  - [x] 5.1: Create `functions/src/callable/health-check.ts` with named export `healthCheck`
  - [x] 5.2: Use `onCall` from `firebase-functions/v2/https` (2nd gen)
  - [x] 5.3: Return `{ status: "ok", timestamp: new Date().toISOString() }`
  - [x] 5.4: Use `logger` from `firebase-functions` for request logging
  - [x] 5.5: Create `functions/src/index.ts` that re-exports: `export { healthCheck } from "./callable/health-check";`

- [x] Task 6: Configure Jest for unit testing (AC: 7)
  - [x] 6.1: Create `functions/jest.config.js` with `preset: "ts-jest"`, `testEnvironment: "node"`, `roots: ["<rootDir>/test"]`
  - [x] 6.2: Create `functions/test/callable/health-check.test.ts`
  - [x] 6.3: Write test that verifies health-check returns `{ status: "ok", timestamp: <valid ISO string> }`
  - [x] 6.4: Run `npm test` and confirm the test passes

- [x] Task 7: Deploy and verify (AC: 6)
  - [x] 7.1: Ensure `firebase.json` in project root references the `functions/` directory with `"source": "functions"`
  - [x] 7.2: Run `npm run build` to compile TypeScript
  - [x] 7.3: Deploy to dev environment: `firebase use dev && firebase deploy --only functions:healthCheck`
  - [x] 7.4: Invoke the health-check function and confirm successful response

## Dev Notes

- **Cloud Functions Generation:** Use 2nd gen exclusively (`firebase-functions/v2`). Import `onCall` from `firebase-functions/v2/https`, NOT from `firebase-functions/https`.
- **Named Exports Only:** Never use `export default`. All exports must be named. The `index.ts` barrel file re-exports from submodules.
- **File Naming Convention:** All TypeScript files use kebab-case (e.g., `health-check.ts`, not `healthCheck.ts` or `HealthCheck.ts`).
- **Logging:** Use `import { logger } from "firebase-functions";` and call `logger.info(...)`, `logger.error(...)`, etc. The `no-console` ESLint rule enforces this.
- **Function Signature Pattern:** All callable functions should follow this pattern:
  ```typescript
  import { onCall, CallableRequest } from "firebase-functions/v2/https";
  import { logger } from "firebase-functions";

  export const healthCheck = onCall(async (request: CallableRequest): Promise<{ status: string; timestamp: string }> => {
    logger.info("Health check invoked");
    return {
      status: "ok",
      timestamp: new Date().toISOString(),
    };
  });
  ```
- **Coding Standards Enforcement:**
  - 2-space indentation (enforced by Prettier `tabWidth: 2`)
  - Functions must not exceed 40 lines
  - Maximum 3 parameters per function
  - One responsibility per file
  - No magic numbers (extract to named constants)
- **Node Version:** Cloud Functions 2nd gen requires Node.js 20 (set in `engines` field of `package.json`)
- **Build Output:** TypeScript compiles to `functions/lib/`. The `main` field in `package.json` points to `lib/index.js`. Add `lib/` to `.gitignore`.
- **firebase.json Integration:** Ensure the root `firebase.json` includes:
  ```json
  {
    "functions": {
      "source": "functions",
      "codebase": "default",
      "ignore": ["node_modules", ".git", "firebase-debug.log", "firebase-debug.*.log", "*.local"],
      "predeploy": ["npm --prefix \"$RESOURCE_DIR\" run lint", "npm --prefix \"$RESOURCE_DIR\" run build"]
    }
  }
  ```

### Project Structure Notes

- `functions/src/index.ts` is the barrel file; all Cloud Functions must be exported from here for Firebase to discover them
- `functions/src/callable/` contains all callable (client-invoked) functions
- `functions/src/constraint-engine/` will house the server-side constraint engine (Epic 3)
- `functions/src/auth/` will house auth triggers (Epic 2)
- `functions/src/models/` will house shared TypeScript interfaces and types
- `functions/src/services/` will house business logic services (repository pattern)
- `functions/src/utils/` will house shared utility functions
- `functions/test/` mirrors the `src/` structure for test files

### References

- [Firebase Cloud Functions 2nd Gen Docs](https://firebase.google.com/docs/functions/get-started?gen=2nd)
- [Source: docs/planning-artifacts/architecture/source-tree.md]
- [Project Coding Standards: TypeScript section]

## Dev Agent Record

### Agent Model Used
claude-sonnet-4-6

### Completion Notes List
- Task 1: Created full directory structure at `functions/` with all required subdirectories and `.gitkeep` markers for empty dirs.
- Task 2: Configured `package.json` with firebase-functions v6, firebase-admin v12, TypeScript 5.4, full ESLint/Prettier/Jest stacks, node engines=20. Ran `npm install`.
- Task 3: Created `tsconfig.json` with all required strict settings; `npx tsc --noEmit` clean.
- Task 4: Created `.eslintrc.js` extending `@typescript-eslint/recommended` + `prettier`, with all required rules + `argsIgnorePattern: "^_"` for underscore-prefixed unused params; test overrides disable `explicit-function-return-type`. Created `.prettierrc` and `.eslintignore`. `npm run lint` zero errors.
- Task 5: Implemented `health-check.ts` using `onCall` from `firebase-functions/v2/https` and `logger` from `firebase-functions`. Named export only. `index.ts` barrel re-exports `healthCheck`.
- Task 6: Jest configured with `ts-jest`, `testEnvironment: "node"`. Mock strategy: `firebase-functions/v2/https` mocked so `onCall` passes handler through; `firebase-functions` logger mocked. Test verifies `status: "ok"` and valid ISO 8601 timestamp. 1 test passing.
- Task 7: Updated `firebase.json` with functions source/predeploy config. Build clean. Deployed to `worklifebalance-a222f` (default project; no `dev` alias exists — that is addressed by Story 1.6 environment separation). Function confirmed live: `curl` returned `{"result":{"status":"ok","timestamp":"2026-02-22T09:58:57.022Z"}}`.
- Note: No `dev` Firebase project alias configured — `.firebaserc` only has `default`. Story 1.6 (Environment Separation) will address this.

### File List
- functions/package.json
- functions/package-lock.json
- functions/tsconfig.json
- functions/.eslintrc.js
- functions/.prettierrc
- functions/.eslintignore
- functions/jest.config.js
- functions/src/index.ts
- functions/src/callable/health-check.ts
- functions/src/constraint-engine/.gitkeep
- functions/src/auth/.gitkeep
- functions/src/models/.gitkeep
- functions/src/services/.gitkeep
- functions/src/utils/.gitkeep
- functions/test/callable/health-check.test.ts
- firebase.json
