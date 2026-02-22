## Coding Standards

### Swift (Client)

| Convention | Standard | Example |
|-----------|----------|---------|
| Formatting | Swift standard formatting (Xcode default) | — |
| Linting | SwiftLint | Enforced via build phase |
| Line length | 120 characters max | — |
| Indentation | 4 spaces | — |
| Types | `PascalCase` | `LeaveRequestViewModel` |
| Properties/functions | `camelCase` | `remainingSickDays`, `fetchConstraints()` |
| Files | Match type name | `LeaveRequestViewModel.swift` |
| Protocols | `PascalCase` with `-able`/`-ing`/`-Service` suffix | `ConstraintEvaluating`, `LeaveRequestService` |
| Enums | `PascalCase` type, `camelCase` cases | `LeaveType.paternal` |
| Constants | `camelCase` (static let) | `static let maxPtoDays = 10` |
| Access control | Explicit — default `private`, expose only what's needed | `private var`, `internal func` |
| Optionals | Prefer `guard let` early return over nested `if let` | — |
| Async | `async/await` exclusively — no completion handlers | — |
| Comments | Only where logic isn't self-evident | — |

### SwiftLint Rules (key overrides)

```yaml
# .swiftlint.yml
line_length:
  warning: 120
  error: 150
type_body_length:
  warning: 300
  error: 500
file_length:
  warning: 500
  error: 800
function_body_length:
  warning: 40
  error: 60
nesting:
  type_level: 2
identifier_name:
  min_length: 2
  excluded:
    - id
    - to
```

### TypeScript (Cloud Functions)

| Convention | Standard | Example |
|-----------|----------|---------|
| Formatting | Prettier | Auto-format on save |
| Linting | ESLint with TypeScript plugin | Enforced in CI |
| Line length | 100 characters max | — |
| Indentation | 2 spaces | — |
| Types/interfaces | `PascalCase` | `LeaveRequest`, `ConstraintResult` |
| Functions/variables | `camelCase` | `submitLeaveRequest`, `cooldownDays` |
| Files | `kebab-case` | `leave-request.ts`, `constraint-engine.ts` |
| Constants | `UPPER_SNAKE_CASE` for true constants, `camelCase` for config | `MAX_PTO_DAYS`, `defaultCooldownDays` |
| Enums | `PascalCase` type, `PascalCase` values | `LeaveType.Paternal` |
| Null handling | Strict null checks enabled, use `undefined` over `null` in TS | — |
| Exports | Named exports only — no default exports | `export function submitLeaveRequest()` |
| Error handling | Always use `HttpsError` — never throw raw errors | — |
| Comments | Only where logic isn't self-evident | — |

### ESLint + Prettier Config (key rules)

```json
// .eslintrc.json
{
  "extends": [
    "eslint:recommended",
    "plugin:@typescript-eslint/recommended",
    "prettier"
  ],
  "rules": {
    "@typescript-eslint/no-explicit-any": "error",
    "@typescript-eslint/explicit-function-return-type": "error",
    "no-console": "error",
    "eqeqeq": "error"
  }
}

// .prettierrc
{
  "semi": true,
  "singleQuote": false,
  "trailingComma": "all",
  "printWidth": 100,
  "tabWidth": 2
}
```

### Shared Standards (Both Codebases)

| Rule | Detail |
|------|--------|
| One responsibility per file | Each file contains one primary type/function |
| No magic numbers | Extract to named constants |
| No force unwraps (Swift) / no `any` (TypeScript) | Enforced by linting |
| Functions under 40 lines | Break up if longer |
| Max 3 parameters | Use a config/options object or struct beyond 3 |
| Test file naming | `[FileName]Tests.swift` / `[file-name].test.ts` |
| Git branch naming | `feature/short-description`, `fix/short-description` |
| Git commit messages | Imperative mood, under 72 chars: "Add cooldown validation to constraint engine" |
