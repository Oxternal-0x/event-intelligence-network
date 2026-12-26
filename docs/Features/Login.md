### Role
iOS Engineer (Swift 6, SwiftUI, SwiftData, CloudKit)

### Goal
Implement the Login feature for the Event Intelligence Network  iOS app following the existing project documentation and architecture, ensuring a clean MVVM structure and future-ready CloudKit integration.

### Context
Repository structure:
├── AGENTS.md
├── README.md
├── docs/
│   ├── PRD.md
│   ├── Architecture.md
│   ├── UI-Guidelines.md
│   ├── Roadmap.md
│   └── Features/
│       ├── Login.md
│       ├── Settings.md
│       ├── Search.md
│       ├── Premium.md
└── App/

Key constraints from docs:
- Swift 6
- SwiftUI only (no UIKit)
- MVVM architecture
- SwiftData for local persistence
- CloudKit-ready design (even if not fully wired yet)
- async/await for concurrency
- Protocol-based dependency injection
- Apple Human Interface Guidelines compliance

Feature scope:
Login feature (see docs/Features/Login.md):
- User can authenticate into the app
- Session state is persisted locally
- Login state drives navigation (logged-in vs logged-out UI)
- Must be offline-safe (session persistence even without network)
- Prepare abstraction layer for future CloudKit / Sign in with Apple integration

### Assumptions
- Authentication method can be stubbed (e.g., “Sign in with Apple” placeholder service)
- No backend implementation is required yet
- Focus is on architecture, state management, and UI flow

### Success Criteria
- App shows logged-out state when no session exists
- User can trigger login flow from UI
- Successful login creates and persists session using SwiftData
- App restores logged-in state on relaunch
- Navigation automatically switches based on auth state
- No authentication logic leaks into SwiftUI views (must be MVVM clean)
- Code compiles without warnings
- Architecture remains consistent with docs/Architecture.md

### Constraints
- Do not modify unrelated features or files outside Login scope
- Do not introduce new architecture patterns outside MVVM described in docs
- Keep UI minimal and aligned with docs/UI-Guidelines.md
- Avoid overengineering authentication (no full OAuth implementation yet)
- Ensure testable separation of concerns via protocols

### Validation
- Launch app → should start in logged-out state (if no session exists)
- Perform login action → UI transitions to authenticated state
- Kill and restart app → session persists correctly
- Verify state logic is in ViewModel, not Views
- Run build + unit tests (if added)
- Ensure no compile-time warnings or broken navigation flows

### Deliverable
- Implement Login feature in App/ using MVVM:
  - LoginView (SwiftUI)
  - LoginViewModel
  - AuthService protocol + stub implementation
  - Session model (SwiftData entity)
  - Session persistence layer
  - App-level state routing (logged-in vs logged-out flow)

- Include lightweight unit tests for:
  - LoginViewModel state transitions
  - Session persistence logic

- Provide a short summary of:
  - Files created/modified
  - How authentication state flows through the app
  - How to manually verify the feature

