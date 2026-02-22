---
stepsCompleted: [1, 2, 3, 4, 5]
inputDocuments:
  - planning-artifacts/product-brief-WorkLifeBalance-2026-02-14.md
  - planning-artifacts/prd/index.md (sharded - 7 files)
  - planning-artifacts/architecture/project-context-analysis.md
workflowType: architecture
project_name: WorkLifeBalance
user_name: Commander
date: 2026-02-16
---

# Architecture Decision Document — WorkLifeBalance

## Table of Contents

- [Architecture Decision Document](#table-of-contents)
  - [Project Context Analysis](./project-context-analysis.md)
    - [Requirements Overview](./project-context-analysis.md#requirements-overview)
    - [Technical Constraints & Dependencies](./project-context-analysis.md#technical-constraints-dependencies)
    - [Cross-Cutting Concerns Identified](./project-context-analysis.md#cross-cutting-concerns-identified)
  - [Starter Template Evaluation](./starter-template-evaluation.md)
    - [Primary Technology Domain](./starter-template-evaluation.md#primary-technology-domain)
    - [Starter Options Considered](./starter-template-evaluation.md#starter-options-considered)
    - [Selected Starter](./starter-template-evaluation.md#selected-starter-xcode-swiftui-app--firebase-cli)
    - [Architectural Decisions Provided by Starter](./starter-template-evaluation.md#architectural-decisions-provided-by-starter)
  - [Core Architectural Decisions](./core-architectural-decisions.md)
    - [Decision Priority Analysis](./core-architectural-decisions.md#decision-priority-analysis)
    - [Data Architecture](./core-architectural-decisions.md#data-architecture)
    - [Authentication & Security](./core-architectural-decisions.md#authentication--security)
    - [API & Communication Patterns](./core-architectural-decisions.md#api--communication-patterns)
    - [Frontend Architecture](./core-architectural-decisions.md#frontend-architecture)
    - [Infrastructure & Deployment](./core-architectural-decisions.md#infrastructure--deployment)
    - [Decision Impact Analysis](./core-architectural-decisions.md#decision-impact-analysis)
  - [Tech Stack](./tech-stack.md)
    - [Client Application](./tech-stack.md#client-application)
    - [Backend (Firebase)](./tech-stack.md#backend-firebase)
    - [Infrastructure & Tooling](./tech-stack.md#infrastructure--tooling)
  - [High-Level Architecture](./high-level-architecture.md)
    - [System Overview](./high-level-architecture.md#system-overview)
    - [Data Flow — Leave Request Submission](./high-level-architecture.md#data-flow--leave-request-submission)
    - [Data Flow — Constraint Context Loading](./high-level-architecture.md#data-flow--constraint-context-loading)
  - [Data Models](./data-models.md)
    - [Firestore Document Schemas](./data-models.md#firestore-document-schemas)
  - [Database Schema](./database-schema.md)
    - [Firestore Collections & Access Patterns](./database-schema.md#firestore-collections--access-patterns)
    - [Composite Indexes Required](./database-schema.md#composite-indexes-required)
    - [Firestore Security Rules](./database-schema.md#firestore-security-rules)
  - [Error Handling Strategy](./error-handling-strategy.md)
    - [Error Categories](./error-handling-strategy.md#error-categories)
    - [Cloud Functions Error Pattern](./error-handling-strategy.md#cloud-functions-error-pattern-typescript)
    - [SwiftUI Error Handling Pattern](./error-handling-strategy.md#swiftui-error-handling-pattern-swift)
    - [Error Display Patterns](./error-handling-strategy.md#error-display-patterns)
    - [Logging Strategy](./error-handling-strategy.md#logging-strategy)
  - [Coding Standards](./coding-standards.md)
    - [Swift (Client)](./coding-standards.md#swift-client)
    - [TypeScript (Cloud Functions)](./coding-standards.md#typescript-cloud-functions)
    - [Shared Standards](./coding-standards.md#shared-standards-both-codebases)
  - [Core Workflows](./core-workflows.md)
    - [Leave Request Submission](./core-workflows.md#workflow-1-leave-request-submission)
    - [Admin Approval](./core-workflows.md#workflow-2-admin-approval)
    - [Request Editing](./core-workflows.md#workflow-3-request-editing)
    - [Constraint Evaluation (Dual Execution)](./core-workflows.md#workflow-4-constraint-evaluation-dual-execution)
    - [Super Admin System Configuration](./core-workflows.md#workflow-5-super-admin-system-configuration)
    - [Year Boundary Handling](./core-workflows.md#workflow-6-year-boundary-handling)
  - [External APIs & Third-Party Services](./external-apis.md)
    - [Firebase Services](./external-apis.md#firebase-services-google-managed)
    - [Google Sign-In Flow](./external-apis.md#google-sign-in-flow)
    - [Phase 2+ External APIs](./external-apis.md#phase-2-external-apis-future-reference)
    - [API Key / Secret Management](./external-apis.md#api-key--secret-management)
  - [Source Tree](./source-tree.md)
    - [Monorepo Structure](./source-tree.md#monorepo-structure)
    - [Key Structural Decisions](./source-tree.md#key-structural-decisions)
