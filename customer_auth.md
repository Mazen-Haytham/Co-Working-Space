# Customer App Authentication — Deep Guide & Diagrams

This guide explains how authentication works in `apps/customer_app`, from app launch to sign-out, in plain language with diagrams you can walk someone through step by step.

> [!NOTE]
> **The Big Idea (Two-Part Identity):** Firebase separates **who you are** (login credentials & session token in **Firebase Auth**) from **your profile data** (name & phone in **Cloud Firestore** at `customers/{uid}`). The customer app checks **both** before letting a user into the home screen.

---

## 1. The Architecture at a Glance

Authentication follows the project's strict layered architecture (`Screen -> Cubit -> Repository -> Firebase`). No screen ever talks to `FirebaseAuth` directly.

```mermaid
flowchart LR
    S["Auth Screens & AuthGate"] -->|"calls methods"| AC["AuthCubit"]
    S -->|"checks / saves profile"| CC["CustomerCubit"]
    AC -->|"login / register / stream"| AR["AuthRepository"]
    AC -->|"creates profile on register"| CR["CustomerRepository"]
    CC -->|"fetch / create profile"| CR
    AR -->|"Auth SDK"| FA["Firebase Auth"]
    CR -->|"customers/{uid}"| FS["Cloud Firestore"]
```

### Who Does What?

| File | Layer | Responsibility |
| --- | --- | --- |
| [main.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/main.dart) | App Entry | Initializes Firebase, provides `AuthCubit` and `CustomerCubit` globally, sets `home: const AuthGate()` |
| [auth_repository.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/data/repositories/auth_repository.dart) | Data | Wraps `FirebaseAuth` (`authStateChanges`, `signIn`, `register`, `signOut`) |
| [customer_repository.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/packages/coworking_core/lib/src/features/customers/data/repositories/customer_repository.dart) | Data (shared) | Reads/writes `customers/{uid}` in Firestore using `_auth.currentUser.uid` as the document ID |
| [auth_state.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/logic/auth_state.dart) | Logic | Immutable state: `status` (`unknown` / `authenticated` / `unauthenticated`), `user`, `isLoading`, `errorMessage` |
| [auth_cubit.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/logic/auth_cubit.dart) | Logic | Listens to `authStateChanges`, coordinates `signIn`, `register` + profile save, `signOut`, maps error codes |
| [customer_cubit.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/packages/coworking_core/lib/src/features/customers/logic/customer_cubit.dart) | Logic (shared) | Holds `CustomerState` (`customer`, `isLoading`, `errorMessage`) for profile fetch/create/update |
| [auth_gate.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/auth_gate.dart) | Presentation | Reactive root switchboard (`AuthGate` + `_AuthenticatedGate`) |
| [login_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/login_screen.dart) | Presentation | Email/password login form + link to `RegisterScreen` |
| [register_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/register_screen.dart) | Presentation | Sign-up form (name, phone, email, password, confirm) |
| [complete_profile_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/complete_profile_screen.dart) | Presentation | Fallback screen if Auth succeeded but `customers/{uid}` is missing |

> [!TIP]
> **React comparison:** Think of `MultiBlocProvider` in [main.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/main.dart) as wrapping `<App />` in Auth + Customer Context Providers. `AuthGate` is like a protected `<Route>` wrapper that reads `useAuth()` and `useCustomer()` and renders the right page without manually calling `navigate()` on login or logout.

---

## 2. How `AuthState` and `AuthCubit` Work

### The Three States of `AuthStatus`

1. **`AuthStatus.unknown`** (initial default)
   - When the app boots, Firebase hasn't checked disk storage for a saved session yet.
   - `AuthGate` shows a loading spinner so the user does **not** see a flash of the login screen if they are already logged in.
2. **`AuthStatus.authenticated`** (`user != null`)
   - Firebase restored a session or the user just signed in/registered.
3. **`AuthStatus.unauthenticated`** (`user == null`)
   - No active session or the user just signed out.

### The Magic Listener (`authStateChanges`)

Inside `AuthCubit`'s constructor ([auth_cubit.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/logic/auth_cubit.dart#L16-L27)), it immediately subscribes to `_authRepository.authStateChanges`:

- Whenever Firebase emits a `User` -> `AuthCubit` emits `AuthStatus.authenticated` with that `user`.
- Whenever Firebase emits `null` -> `AuthCubit` emits `AuthStatus.unauthenticated` with `clearUser: true`.
- That single stream drives **startup session restore**, **login**, **registration**, and **sign-out** automatically.
- `AuthCubit.close()` cancels `_authSubscription` when the app closes so there are no memory leaks.

### Subtle `copyWith` Detail (Worth Knowing!)

In [auth_state.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/logic/auth_state.dart#L27-L40):
- `errorMessage` is **not** preserved across `copyWith(...)` calls unless explicitly passed (`errorMessage: errorMessage`). That means any new state emission (like starting a loading spinner) automatically clears old errors.
- `user` requires `clearUser: true` to become `null` (because passing `user: null` normally means "keep the existing user").

---

## 3. Screen-by-Screen Routing & Decision Tree

```mermaid
flowchart TD
    APP["App Starts (home: AuthGate)"] --> AG{"AuthGate reads AuthCubit.status"}
    AG -->|"unknown"| SP1["Loading Spinner"]
    AG -->|"unauthenticated"| LS["LoginScreen"]
    LS -->|"Tap Create account"| RS["RegisterScreen (pushed on stack)"]
    RS -->|"Back to login"| LS
    RS -->|"Register succeeds -> popUntil first"| AG
    AG -->|"authenticated"| AUTH_G["_AuthenticatedGate (key: ValueKey uid)"]
    AUTH_G -->|"initState -> fetchCustomerProfile"| CHECK{"Profile fetched?"}
    CHECK -->|"Waiting"| SP2["Loading Spinner"]
    CHECK -->|"customer == null"| CP["CompleteProfileScreen"]
    CP -->|"Save profile -> createCustomerProfile"| HS["HomeScreen"]
    CP -->|"Tap Sign out"| AG
    CHECK -->|"customer != null"| HS
    HS -->|"Tap Sign out"| AG
```

### Why Does `AuthGate` Use `ValueKey(user.uid)` on `_AuthenticatedGate`?

Look at line 38 of [auth_gate.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/auth_gate.dart#L37-L41):
```dart
return _AuthenticatedGate(
  key: ValueKey(user.uid),
  uid: user.uid,
  email: user.email,
);
```
Because `_AuthenticatedGate` is a `StatefulWidget` with a local `_hasCheckedProfile` flag, passing `ValueKey(user.uid)` guarantees that **if User A logs out and User B logs in**, Flutter creates a brand-new `State` object (`_hasCheckedProfile = false`) and re-fetches User B's profile instead of reusing User A's old widget state!

Also notice `buildWhen` on `AuthGate`:
```dart
buildWhen: (prev, curr) =>
    prev.status != curr.status || prev.user?.uid != curr.user?.uid,
```
`AuthGate` ignores `isLoading` and `errorMessage` changes. So when you type a wrong password on `LoginScreen`, `AuthGate` does **not** rebuild or wipe out your form!

---

## 4. Detailed Flows

### Flow A: App Launch (Session Restore)

1. `main()` runs `await Firebase.initializeApp(...)` before `runApp(...)`.
2. `MultiBlocProvider` creates `AuthCubit` (status starts as `AuthStatus.unknown`).
3. `AuthGate` displays a spinner.
4. Firebase Auth checks its cached local token and emits either `User` or `null` on `authStateChanges`.
5. If `User` is emitted -> `_AuthenticatedGate` runs `CustomerCubit.fetchCustomerProfile()` -> reads `customers/{uid}` -> shows `HomeScreen` (if found) or `CompleteProfileScreen` (if missing).

---

### Flow B: Sign In (`LoginScreen`)

```mermaid
sequenceDiagram
    actor U as Customer
    participant LS as LoginScreen
    participant AC as AuthCubit
    participant AR as AuthRepository
    participant FA as Firebase Auth
    participant AG as AuthGate

    U->>LS: Enter email & password, tap Sign in
    LS->>LS: _formKey.validate()
    LS->>AC: signIn(email, password)
    AC->>AC: emit(isLoading: true)
    AC->>AR: signIn(email, password)
    AR->>FA: signInWithEmailAndPassword
    alt Wrong password / error
        FA-->>AC: throws FirebaseAuthException
        AC->>AC: _mapFirebaseAuthError(code)
        AC->>AC: emit(isLoading: false, errorMessage)
        AC-->>LS: BlocListener shows red SnackBar & calls clearError()
    else Valid credentials
        FA-->>AC: authStateChanges emits User
        AC->>AC: emit(status: authenticated, user)
        AC->>AC: emit(isLoading: false)
        AC-->>AG: AuthGate switches to _AuthenticatedGate
    end
```

**Key details in [login_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/login_screen.dart):**
- **Form validation:** Checks email format with RegExp and password length >= 6 before calling `AuthCubit`.
- **Local vs Cubit state:** `_obscurePassword` (eye icon toggle) uses `setState()` because it only matters to this screen. `isLoading` and `errorMessage` live in `AuthCubit`.
- **One-off errors:** `BlocListener<AuthCubit, AuthState>` watches `curr.errorMessage != null && curr.errorMessage != prev.errorMessage`, shows a `SnackBar`, and immediately calls `context.read<AuthCubit>().clearError()` so rotating the screen won't replay the error.
- **Duplicate tap guard:** `if (state.isLoading) return;` in `AuthCubit.signIn`, plus the button disables while `state.isLoading` is `true`.

---

### Flow C: Registration (`RegisterScreen`)

Registration is a **two-step** operation inside `AuthCubit.register(...)`:
1. Create the login account in **Firebase Auth**.
2. Save the profile document (`firstName`, `lastName`, `email`, `phone`) in **Cloud Firestore** at `customers/{uid}` (note: the password is **never** stored in Firestore).

```mermaid
sequenceDiagram
    actor U as Customer
    participant RS as RegisterScreen
    participant AC as AuthCubit
    participant AR as AuthRepository
    participant CR as CustomerRepository
    participant FB as Firebase Auth & Firestore

    U->>RS: Fill form & tap Create account
    RS->>RS: _formKey.validate()
    RS->>AC: register(firstName, lastName, email, phone, password)
    AC->>AC: emit(isLoading: true)
    AC->>AR: register(email, password)
    AR->>FB: createUserWithEmailAndPassword
    FB-->>AC: createdUser (uid) + authStateChanges fires
    AC->>CR: createCustomerProfile(Customer)
    CR->>FB: set customers/{uid}
    alt Firestore write succeeds
        AC->>AC: emit(authenticated, user, isLoading: false)
        AC-->>RS: BlocListener pops back to AuthGate
        Note over RS: AuthGate loads HomeScreen
    else Firestore write fails
        AC->>AC: emit(authenticated, user, isLoading: false, errorMessage)
        Note over RS: User stays signed in; CompleteProfileScreen catches them
    end
```

**Why does `RegisterScreen` call `Navigator.of(context).popUntil((route) => route.isFirst)`?**
- When you tap "Create account" on `LoginScreen`, `RegisterScreen` is **pushed** onto the Navigator stack on top of `AuthGate`.
- Underneath `RegisterScreen`, `AuthGate` silently swaps `LoginScreen` for `HomeScreen` as soon as `AuthStatus.authenticated` emits!
- If `RegisterScreen` didn't pop itself, the user would stay stuck looking at `RegisterScreen` even though `HomeScreen` is already mounted right behind it.
- Checking `!state.isLoading` before popping ensures `RegisterScreen` waits until **both** Firebase Auth creation **and** the Firestore `customers/{uid}` write finish before popping back to `AuthGate`.

---

### Flow D: Fallback Profile Screen (`CompleteProfileScreen`)

When does a user ever see [complete_profile_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/complete_profile_screen.dart)?
- Suppose Step 1 of registration (Firebase Auth) succeeded, so the user is logged in, **but** Step 2 (saving `customers/{uid}` to Firestore) failed due to a dropped connection, or an account was created directly in the Firebase Console.
- `_AuthenticatedGate` fetches `customers/{uid}` via `CustomerCubit.fetchCustomerProfile()`, gets `null`, and shows `CompleteProfileScreen` instead of `HomeScreen`.
- It displays the user's `email` and asks for `firstName`, `lastName`, and `phone`.
- Tapping **Save profile** calls `CustomerCubit.createCustomerProfile(customer)` -> writes `customers/{uid}` -> updates `CustomerState.customer` -> `_AuthenticatedGate`'s `BlocBuilder` automatically switches to `HomeScreen`!
- There is also a **Sign out** button so the user is never trapped on this screen.

---

### Flow E: Sign Out (`HomeScreen` or `CompleteProfileScreen`)

1. User taps the logout icon in [home_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/home/presentation/screens/home_screen.dart#L70-L81) (or **Sign out** on `CompleteProfileScreen`).
2. `context.read<AuthCubit>().signOut()` calls `FirebaseAuth.instance.signOut()`.
3. `authStateChanges` emits `null`.
4. `AuthCubit` emits `AuthStatus.unauthenticated` (`clearUser: true`).
5. `AuthGate` automatically tears down `_AuthenticatedGate` + `HomeScreen` and renders `LoginScreen`.

---

## 5. Friendly Error Mapping

`AuthCubit._mapFirebaseAuthError` converts raw Firebase error codes into human-friendly messages so users never see ugly technical codes:

| Firebase Code | Message Shown to User |
| --- | --- |
| `invalid-email` | "That email address isn't valid." |
| `user-not-found`, `wrong-password`, `invalid-credential` | "Incorrect email or password." |
| `user-disabled` | "This account has been disabled." |
| `email-already-in-use` | "An account already exists for this email." |
| `weak-password` | "Password is too weak (use at least 6 characters)." |
| `too-many-requests` | "Too many attempts. Try again later." |
| `network-request-failed` | "No internet connection." |
| `operation-not-allowed` | "Email/password sign-in is not enabled." |
| Any other code | "Something went wrong. Please try again." |
