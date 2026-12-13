# Batch 4 Walkthrough: Auth Screens & AuthGate

Batch 4 adds the three presentation files for customer authentication:
- [auth_gate.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/auth_gate.dart)
- [login_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/login_screen.dart)
- [register_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/register_screen.dart)

---

## 1. How the three screens fit together

```mermaid
flowchart TD
    AG["AuthGate (BlocBuilder on AuthCubit)"] -->|status == unknown| SP["Loading Spinner"]
    AG -->|status == unauthenticated| LS["LoginScreen"]
    AG -->|status == authenticated| HP["_HomePlaceholder (with Sign out)"]

    LS -->|"Tap 'Create account' (Navigator.push)"| RS["RegisterScreen"]
    RS -->|"Tap 'Back to login' (Navigator.pop)"| LS
    LS -->|"Submit valid form -> AuthCubit.signIn()"| AC["AuthCubit + FirebaseAuth"]
    RS -->|"Submit valid form -> AuthCubit.register()"| AC
    AC -->|"authStateChanges emits User"| AG
    RS -->|"BlocListener: authenticated & !isLoading -> popUntil(isFirst)"| AG
```

Neither `LoginScreen` nor `_HomePlaceholder` navigates manually to swap between logged-in and logged-out states. Instead, Firebase's `authStateChanges` stream updates `AuthCubit`, and `AuthGate` rebuilds with the right screen.

---

## 2. `auth_gate.dart`

- **`AuthGate`** ([auth_gate.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/auth_gate.dart#L11-L34)):
  - Uses `BlocBuilder<AuthCubit, AuthState>` with `buildWhen: (prev, curr) => prev.status != curr.status || prev.user?.uid != curr.user?.uid`. That prevents `AuthGate` from rebuilding the whole root screen just because `isLoading` or `errorMessage` changed.
  - Switches on `state.status`:
    - `AuthStatus.unknown` → centered `CircularProgressIndicator` while Firebase restores any saved session from disk.
    - `AuthStatus.unauthenticated` → `LoginScreen`.
    - `AuthStatus.authenticated` → `_HomePlaceholder` (private widget in the same file showing the user's email and a **Sign out** button).

> [!NOTE]
> **React comparison:** `AuthGate` is like a root `<AuthRouter>` component that reads `const { status, user } = useAuth()` and returns `<Spinner />`, `<LoginPage />`, or `<HomePage />`.

---

## 3. `login_screen.dart`

Key pieces in [login_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/login_screen.dart):

1. **Form & Lifecycle (`State` object):**
   - `_formKey = GlobalKey<FormState>()` is created once on the `State` class (never inside `build()`), so `_formKey.currentState?.validate()` can validate all fields together.
   - `_emailController`, `_passwordController`, `_emailFocus`, and `_passwordFocus` are all disposed in `dispose()` to avoid memory leaks.
   - `_obscurePassword` is screen-local UI state, so it uses `setState()` instead of `AuthCubit`.
2. **Error `SnackBar` (`BlocListener`):**
   - `listenWhen` checks `curr.errorMessage != null && curr.errorMessage != prev.errorMessage` so the SnackBar only fires once per new error.
   - After showing the SnackBar, it calls `context.read<AuthCubit>().clearError()`.
3. **Double-tap protection (`BlocBuilder`):**
   - The **Sign in** `FilledButton` and **Create account** `TextButton` both disable (`onPressed: state.isLoading ? null : ...`) while `state.isLoading` is `true`, and the button shows a spinner.

---

## 4. `register_screen.dart`

Key pieces in [register_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/auth/presentation/screens/register_screen.dart):

1. **Fields & Validators:**
   - First name & last name (required), phone (required, at least 7 digits), email (required + regex), password (required, min 6 chars), and confirm password (must match `_passwordController.text`).
   - All 6 `TextEditingController`s and 6 `FocusNode`s are disposed in `dispose()`.
2. **Why `Navigator.popUntil((route) => route.isFirst)` is needed:**
   - `LoginScreen` opens `RegisterScreen` using `Navigator.push`, which places `RegisterScreen` *on top of* `AuthGate` in Flutter's navigation stack.
   - When `AuthCubit.register()` succeeds, `AuthGate` underneath swaps from `LoginScreen` to `_HomePlaceholder`, **but `RegisterScreen` would still cover it** unless popped.
   - The `BlocListener` on `RegisterScreen` watches for `state.status == AuthStatus.authenticated && !state.isLoading` and pops back to the root route (`AuthGate`).

> [!TIP]
> **React comparison:** `BlocListener` is like a `useEffect(() => { if (error) toast(error); if (authenticated) navigate('/'); }, [error, authenticated])` hook—used for side effects (SnackBars, navigation) rather than rendering JSX.
