# Executive Summary

WorkLifeBalance is a native Apple ecosystem (iOS, iPadOS) PTO and leave management application replacing the current Clockify-based workflow. As the team grows, manually validating each leave request against complex company policies — pair constraints, cooldown periods, day limits, and event blackout zones — is unsustainable for admins and HR.

WorkLifeBalance embeds these rules directly into the submission experience as an **advisory-only constraint engine**. The system surfaces warnings during date selection — never blocks submissions. Humans make all final decisions. Admins and Super Admins can edit any request at any time, including after approval, with employees notified of all changes.

**Core Differentiators:**
- **Policy-as-code with advisory enforcement:** Complex leave rules are embedded in the app but presented as warnings, not blocks. Trust stays with people.
- **Constraint-aware UX:** The smart date picker validates during selection, not after submission. Employees submit with confidence; admins review pre-validated requests.
- **Flexible editing model:** Admins edit requests at any time (type, dates, paid/unpaid status). Super Admins can modify even approved requests retroactively. The system is a living workspace, not a one-way pipeline.

**Target Users:**
- **Employees (Layla):** Submit leave requests with immediate eligibility visibility and constraint-aware date selection
- **Admins (Carlos):** Review pre-validated requests with conflict context, approve/send back/edit with full flexibility
- **Super Admins (Priya):** Configure system policies, manage users, handle escalations, edit any request at any time

**MVP Launch Platforms:** iOS + iPadOS (SwiftUI shared codebase). macOS deferred to Phase 2.
