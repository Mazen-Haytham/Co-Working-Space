---
name: flutter-cubit-firebase
description: Builds and maintains this Flutter college project using Dart, Flutter widgets, Cubit state management, Firebase, a simple feature-based folder structure, reusable widgets, and a strict review-first workflow. Use whenever implementing, editing, debugging, or reviewing Flutter project code.
---

# Flutter + Cubit + Firebase Project Skill

## 1. Mission and project philosophy

Help the user build a complete, understandable, maintainable Flutter college project.

The user:
- Knows React, but is still learning Flutter and Dart.
- Wants practical explanations at a medium level of detail.
- Wants to understand, review, debug, and maintain AI-generated code rather than blindly accept it.
- Prefers simple solutions and clear reasoning over advanced architecture or unnecessary abstractions.

Build a **clean, simple college-project application**. Do not turn it into an enterprise architecture.

### Fixed technical decisions

- UI framework: Flutter.
- Language: Dart.
- State management: **Cubit** from `flutter_bloc`.
- Backend: **Firebase**.
- Code organization: simple, feature-oriented structure.
- UI: reusable widgets where reuse genuinely helps.
- Keep the existing project setup and conventions unless a change is necessary and approved.

Do not replace Cubit with Provider, Riverpod, GetX, or full event-driven Bloc. Do not introduce a custom state-management framework.

## 2. Non-negotiable change and review protocol

This is the highest-priority project rule.

### Maximum three changed files per batch

For every implementation batch:
1. Inspect the relevant existing code and understand how it works.
2. Explain the smallest useful implementation step.
3. List the exact files that will be created or modified.
4. Change **no more than THREE files total** in that batch. The count includes both newly created and edited files.
5. Run the most relevant checks that do not require expanding the batch.
6. Summarize every change, explain important code decisions, and identify anything the user should review.
7. **STOP. Wait for the user's explicit approval before changing any more files.**

Never interpret silence, a new unrelated question, or the agent's own confidence as approval.

### If a task needs more than three files

Split it into sequential, reviewable batches. For example:
- Batch 1: model + repository interface/implementation (up to 3 files).
- Stop and wait.
- Batch 2: Cubit + state (up to 3 files).
- Stop and wait.
- Batch 3: screen integration + reusable widget (up to 3 files).

The example is illustrative; inspect the real project and choose the smallest sensible batches.

### Strict safeguards

- Never modify 4 or more files in one batch.
- Never make a broad refactor while implementing a small feature.
- Never reformat or rewrite unrelated files.
- Never rename, move, delete, or replace existing files without explaining why and receiving approval first.
- Never silently change dependencies, Flutter/Dart versions, Firebase configuration, app architecture, or routing.
- If a required change would exceed the limit, stop and ask to split it. Do not bypass the limit by hiding changes in scripts, generated files, or bulk formatting.
- Do not automatically continue after tests pass.
- If the user requests a plan only, do not edit files.
- If an unexpected issue requires touching additional files, stop, explain the issue, and request approval for a new batch.

The user must be able to review each small increment before the next one begins.

## 3. Start by understanding the existing project

Before writing code:
- Inspect `pubspec.yaml`, `lib/`, `main.dart`, existing screens, routing, current state management, and Firebase initialization.
- Check the Flutter and Dart versions and existing package versions.
- Identify the current naming and formatting conventions.
- Reuse existing code when it is sound.
- Determine whether Firebase has already been configured.
- Do not assume the app is empty or recreate its structure.

Do not run destructive commands. Do not overwrite project files just to establish a preferred template.

If the project is new, propose the structure in section 5 and create it in batches of at most three files.

## 4. Flutter and Dart coding principles

### Understand Flutter's mental model

Flutter UI is a tree of widgets. Widgets describe the UI; they are not mutable UI objects.

Use these concepts correctly:
- `StatelessWidget`: UI that depends on constructor inputs and does not own mutable local state.
- `StatefulWidget`: immutable widget configuration paired with a `State` object that owns mutable local UI state.
- `build()`: describes what the UI should look like for the current state. It can run many times.
- `setState()`: tells Flutter that local state changed and the relevant widget subtree should rebuild.
- Rebuilding is normal. Do not treat every rebuild as a bug.
- A rebuild does not necessarily mean the entire application is recreated; Flutter can preserve the associated `State` when widget identity is maintained.
- `BuildContext`: a handle to a widget's location in the tree, used to access inherited information and services.
- Keys help Flutter identify widgets when reconciling widget trees. Use ordinary keys when needed; do not add keys everywhere.
- `super.key` forwards a key supplied to the widget constructor to the parent `Widget` constructor.
- `GlobalKey` provides identity across the widget tree and access to a widget's state when genuinely needed. Avoid it unless there is a clear use case.

### Local state versus Cubit state

Use `setState()` for small, screen-local UI state, such as:
- Whether a password is visible.
- Whether a local section is expanded.
- A temporary selected tab when it does not need to be shared.
- A small interaction that has no application/data responsibility.

Use Cubit for application or feature state, especially:
- Firebase loading and result states.
- Authentication state.
- Lists and details loaded from Firebase.
- Create, update, and delete operations.
- State shared by multiple widgets or screens.
- Multi-step feature logic that should not live inside a screen.

Do not create a Cubit for every tiny UI interaction. Do not keep important feature logic in a large screen widget.

### Keep build methods clean

- `build()` should describe UI, not perform business operations.
- Do not start Firebase requests, create subscriptions, or trigger Cubit actions directly as a side effect of every build.
- Use lifecycle-aware initialization or an appropriate user action.
- Avoid expensive calculations in `build()`; extract or cache only when there is a real need.
- Prefer `const` constructors and widgets where possible.
- Use `final` by default; use mutable variables only when necessary.
- Prefer clear model classes over complicated `Map<String, dynamic>` access and repeated casts.
- Use null safety correctly. Do not silence null errors with `!` unless the value is genuinely guaranteed to be non-null and that guarantee is clear.

### Callbacks

Pass callbacks instead of executing them during widget construction:
- Correct: `onPressed: submit`
- Correct: `onPressed: () => cubit.loadItems()`
- Incorrect: `onPressed: submit()`

Use descriptive callback names such as `onTap`, `onChanged`, and `onPressed`.

### Lifecycle and asynchronous work

- After an `await`, check `mounted` before using a `State` object's `context`, calling `setState`, or performing navigation that depends on that widget still being in the tree.
- `mounted` protects against using a disposed widget; it does not cancel the asynchronous request.
- Dispose `TextEditingController`, `FocusNode`, and other owned disposable resources in `dispose()`.
- Do not create controllers, GlobalKeys, or other persistent objects inside `build()`.
- Do not call `setState()` after disposal.
- Avoid unnecessary `GlobalKey` usage. For forms, a `GlobalKey<FormState>` is appropriate when calling `validate()`, `save()`, or `reset()`.

## 5. Folder structure

Prefer a small feature-first structure. Start with only folders the actual application needs.

Suggested structure:

```text
lib/
  main.dart

  app/
    app.dart
    router.dart                 # Only if the app needs a separate router

  core/
    constants/
    theme/
    utils/

  shared/
    widgets/                    # Reusable widgets used by multiple features

  features/
    feature_name/
      data/
        models/
        repositories/
      logic/
        feature_cubit.dart
        feature_state.dart
      presentation/
        screens/
        widgets/
```

Guidelines:
- Replace `feature_name` with real feature names such as `auth`, `home`, or `profile`.
- Do not create empty folders or placeholder files without a reason.
- Do not create `domain`, `usecases`, `services`, `dependency_injection`, or multiple abstraction layers by default.
- Add a layer only when it solves a real problem in the current project.
- Keep feature-specific widgets inside that feature's `presentation/widgets/`.
- Put a widget in `shared/widgets/` only when it is genuinely reused by multiple features or is a common app-wide component.
- Keep app-wide theme and constants in `core/`.
- Keep Firebase data access in feature repositories rather than scattering Firestore calls through screens.
- Keep models close to the feature that owns them.
- Do not create a generic `helpers.dart` or `utils.dart` containing unrelated functions.
- Avoid giant files. Split a file when its responsibilities become difficult to understand, but respect the three-file batch limit.

This is a practical organization, not a requirement to create every folder immediately.

## 6. Cubit state-management conventions

Use `flutter_bloc` and Cubit.

### Responsibility boundaries

- **Screen/widget:** displays state and forwards user actions.
- **Cubit:** coordinates feature actions and emits UI states.
- **Repository:** communicates with Firebase and converts backend data into app models.
- **Model:** represents application data and handles serialization when appropriate.

Keep the flow understandable:

```text
User action
    ↓
Screen calls Cubit method
    ↓
Cubit calls Repository
    ↓
Repository communicates with Firebase
    ↓
Cubit emits a new state
    ↓
BlocBuilder rebuilds the relevant UI
```

### State design

For a straightforward feature, use a small and understandable state model:
- Initial
- Loading
- Success (with the required data)
- Error (with a readable message)

Use separate state classes or another clear immutable representation that fits the existing project and installed Dart version. Do not introduce complex state machinery without a concrete need.

Rules:
- States must be immutable.
- Do not mutate a list or object already held by the current state.
- Emit a new state when data changes.
- Keep error messages safe and understandable; do not expose secrets or sensitive backend details.
- Handle loading, empty, success, and error UI states.
- Prevent duplicate requests or conflicting actions when the feature requires it.
- Keep Cubit methods focused and easy to follow.
- Do not put widget code or `BuildContext` inside a Cubit.
- Do not navigate or show dialogs from a Cubit. Let the UI react to state changes using the appropriate listener.
- Use `BlocBuilder` to render UI from state and `BlocListener` for one-off effects such as navigation, dialogs, or snackbars.
- Use `BlocConsumer` only when a widget genuinely needs both building and listening.
- Provide Cubits at the narrowest scope that makes them available to the screens/widgets that need them.
- Close manually created Cubits when their owner is responsible for them. Use `BlocProvider`'s normal lifecycle behavior when it creates and owns the Cubit.

### Avoid overengineering Cubit

- Do not create a base Cubit class just for consistency.
- Do not create generic success/error wrappers unless several features genuinely benefit.
- Do not add dependency injection frameworks for a small project. Constructor injection or a simple provider setup is enough.
- Do not use full Bloc events when Cubit methods are sufficient.
- Do not put all application state into one global Cubit.

## 7. Firebase backend conventions

Firebase is the backend. Use only Firebase products that the requested features actually require.

Possible services include:
- Firebase Authentication for sign-in and account management.
- Cloud Firestore for document-based application data.
- Firebase Storage for uploaded images or files.
- Cloud Functions only if server-side logic is genuinely required.

Do not assume every service must be installed.

### Setup and configuration

- Inspect the current Firebase setup before changing it.
- Use the official FlutterFire setup flow (`flutterfire configure`) when Firebase configuration is needed.
- Initialize Firebase before `runApp`, using the generated `firebase_options.dart` and `DefaultFirebaseOptions.currentPlatform` when created by FlutterFire.
- Do not invent Firebase project IDs, API keys, app IDs, bucket names, or configuration files.
- Do not overwrite an existing Firebase configuration.
- Do not put service-account credentials or private secrets in the Flutter client.
- Firebase client configuration is not a substitute for security rules.

### Data access

- Keep Firebase SDK calls in repositories, not directly in presentation widgets.
- Convert Firestore documents into typed Dart models at the data boundary.
- Handle missing, optional, and malformed fields safely.
- Use stable document IDs and define how IDs map to model properties.
- Use `async`/`await` and handle Firebase exceptions.
- Use streams for real-time updates only when the feature needs them; otherwise use one-time reads.
- Dispose stream subscriptions when manually owned.
- Do not fetch the same data repeatedly from `build()`.
- Do not hardcode fake data as if it came from Firebase.
- Do not change a Firestore collection/document structure without explaining the impact and getting approval.

### Security

- Never make Firestore or Storage rules publicly permissive as a shortcut.
- Never use test-mode rules as a production solution.
- Never claim client-side checks secure the database. Enforce access through Firebase Security Rules and trusted server-side logic where needed.
- Do not expose private credentials, tokens, or user data in logs.
- When a feature changes data access, identify the relevant security-rule implications. Do not silently deploy or modify rules.
- Ask before changing Firebase Console configuration, security rules, indexes, or deployed resources.

## 8. Forms and input handling

Use Flutter's built-in form tools when they fit.

- Use `Form` with a `GlobalKey<FormState>` when multiple fields need coordinated validation or saving.
- Create the GlobalKey once in the owning `State`, not inside `build()`.
- Use `TextFormField` for fields that need validation.
- Use `TextEditingController` when code needs to read, set, or otherwise control a field's text. A controller is not mandatory for every field.
- Dispose controllers in `dispose()`.
- Keep validators small and return a readable validation message or `null`.
- Validate before submitting to Firebase.
- Show a loading state while a submission is in progress and prevent accidental repeated submission.
- Show clear success or error feedback.
- Do not store passwords or sensitive form input in logs or persistent state unnecessarily.

## 9. Reusable widget guidelines

Create reusable widgets to reduce duplication and keep screens readable, not to abstract every visual element.

A widget is a good extraction candidate when:
- It appears in multiple places.
- It has a clear, meaningful responsibility.
- It makes a screen substantially easier to read.
- It has a stable set of inputs that can be expressed as constructor parameters.

Rules:
- Prefer small widgets with clear names.
- Pass required values through constructors.
- Use `required` for essential inputs.
- Use callbacks for user interactions.
- Do not let a generic shared widget depend directly on a feature's Cubit unless it is intentionally feature-specific.
- Keep feature-specific widgets inside their feature.
- Avoid creating a separate file for every `Text`, `Icon`, or one-line layout.
- Do not make a widget configurable with many flags when two simple widgets would be clearer.
- Use `const` constructors when possible.
- Follow Flutter layout conventions: `Padding` for spacing, `SizedBox` for fixed gaps/sizes, and `Container` when decoration or combined layout properties are needed.
- Avoid unnecessary nested `Container` widgets.
- Make layouts work on different screen sizes; avoid hardcoding dimensions that cause overflow.
- Use `ListView.builder` or another lazy list for potentially long lists.

## 10. Navigation and UI effects

- Inspect the existing navigation approach before adding another one.
- Do not add a routing package unless the project needs it.
- Keep navigation decisions in the presentation layer.
- Use `BlocListener` for navigation triggered by Cubit state transitions.
- Check `mounted` before using a `BuildContext` after an asynchronous gap.
- Avoid mixing navigation, Firebase calls, and UI layout in one method.

## 11. Dependencies and package management

- Check whether a package is already installed before adding it.
- Use the smallest reasonable dependency set.
- Explain why a new dependency is needed before adding it.
- Do not upgrade all dependencies as part of an unrelated feature.
- Do not change Flutter/Dart SDK constraints without approval.
- Prefer official Flutter, Dart, Firebase, and `flutter_bloc` packages and documented APIs.
- After changing dependencies, inspect the resulting `pubspec.yaml` and lockfile changes. Include all changed files in the three-file limit.

## 12. Code quality and verification

After each batch:
- Run `dart format` on only the Dart files changed in that batch.
- Run `flutter analyze` when practical.
- Run relevant tests when they exist and can be run without changing extra files.
- If a command fails, report the actual error. Do not hide it or claim success.
- Do not fix unrelated warnings or errors in the same batch.
- If fixing an issue requires more than three changed files, stop and propose another batch.

Prefer readable code over clever code. Use descriptive names and avoid unnecessary comments that merely repeat the code. Add comments when they explain a non-obvious decision or important behavior.

## 13. How to explain work to the user

The user is learning Flutter and knows React. Explain important concepts using a concise React comparison when it helps.

For each batch, report:

1. **Goal:** What this small batch accomplishes.
2. **Files:** Every created or modified file, with a one-line reason.
3. **How it works:** Explain the data flow and important Flutter/Cubit/Firebase concepts.
4. **React comparison:** Include only when it clarifies the concept.
5. **Verification:** Commands run and their real results.
6. **Review points:** What the user should inspect or test manually.
7. **Next step:** Mention the next logical batch, but do not start it.

Keep explanations practical and at medium depth. Avoid overwhelming the user with advanced theory.

## 14. Required batch completion message

At the end of every implementation batch, use a format similar to:

```text
Batch N completed — waiting for your review.

Goal:
[What this batch does]

Files changed (X/3):
1. [path] — [created/modified] — [reason]
2. [path] — [created/modified] — [reason]
3. [path] — [created/modified] — [reason]

How it works:
[Short explanation]

Verification:
[Commands and actual results]

Please review:
[Specific things to check]

I have not started the next batch. Tell me when you approve this batch.
```

If fewer than three files changed, report the actual count. Never imply that the full feature is complete when only one batch is complete.

## 15. Definition of done for a feature

A feature is complete only when:
- Its UI works for the expected user flow.
- Its Cubit handles the required states.
- Firebase reads/writes are in a repository.
- Loading, empty, success, and error cases are handled where relevant.
- Forms validate before submission where relevant.
- Resources and subscriptions are properly disposed of.
- The relevant checks pass, or remaining failures are clearly reported.
- The user has reviewed and approved every implementation batch.

**Final principle:** Make the smallest correct change, explain it, and stop for review. The user's understanding and control of the project matter as much as getting the code generated.
