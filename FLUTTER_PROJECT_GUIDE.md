# Co-Working Space — Flutter Technical Guide

## 1. Project Overview and Purpose

Co-Working Space is a dual-app Flutter system backed by Firebase and Cloudinary. It connects customers looking to reserve desks or meeting rooms with venue vendors who manage workspaces and track bookings.

The repository is structured as a **monorepo** (multiple related packages in one repository):

- **`apps/customer_app`** (`co_working_customer`): Lets customers sign in or register, browse workspace categories, search venues, inspect room layouts, book time slots, and cancel bookings.
- **`apps/vendor_app`** (`co_working_space`): Lets vendors manage workspace categories, create venues (with photos, GPS coordinates, and rooms), view live per-room booking schedules, and receive push notifications for new bookings.
- **`packages/coworking_core`**: A shared Dart/Flutter package containing the data models, Firestore repositories, Cubits, states, and image upload service used by both apps so business logic is not duplicated.
- **`functions/`**: A Node.js Firebase Cloud Functions backend that listens for new booking documents and sends push notifications to vendor devices.

---

## 2. Project Folder Structure

```text
Co-Working-Space/
├── firebase.json                     # FlutterFire & Cloud Functions config
├── functions/
│   ├── index.js                      # Cloud Function: notifyVendorOnBooking
│   └── package.json
├── packages/
│   └── coworking_core/
│       ├── pubspec.yaml
│       └── lib/
│           ├── coworking_core.dart   # Public barrel file exporting core modules
│           └── src/
│               ├── core/services/
│               │   └── cloudinary_service.dart
│               └── features/
│                   ├── bookings/     # Booking model, BookingRepository, BookingCubit, BookingState
│                   ├── categories/   # Category model, CategoryRepository, CategoryCubit, CategoryState
│                   ├── customers/    # Customer model, CustomerRepository, CustomerCubit, CustomerState
│                   ├── rooms/        # Room, RoomAvailability, RoomRepository, RoomAvailabilityRepository, RoomCubit, RoomState
│                   ├── time_slots/   # TimeSlot model, TimeSlotRepository, TimeSlotCubit, TimeSlotState
│                   └── venues/       # Venue model, VenueRepository, VenueCubit, VenueState
└── apps/
    ├── customer_app/
    │   ├── pubspec.yaml
    │   └── lib/
    │       ├── main.dart             # Customer app entry point
    │       ├── firebase_options.dart # Generated FlutterFire config
    │       ├── app/
    │       │   ├── router.dart       # AppRoutes & AppRouter
    │       │   └── route_args.dart   # VenuesArgs, BookingArgs
    │       ├── core/
    │       │   ├── services/fcm_sender_service.dart
    │       │   └── theme/            # app_colors.dart, app_theme.dart
    │       ├── shared/widgets/       # app_search_field.dart, state_views.dart, venue_image.dart
    │       └── features/
    │           ├── auth/             # AuthRepository, AuthCubit, AuthState, AuthGate, LoginScreen, RegisterScreen, CompleteProfileScreen
    │           ├── booking/          # VendorTokenRepository, BookingScreen, MyBookingsView, BookingCard, DatePill, GuestStepper, TimeSlotPicker, TimeSlotChip
    │           ├── home/             # HomeScreen, CategoryTile
    │           ├── rooms/            # RoomPlanScreen, RoomPlan, RoomTable
    │           └── venues/           # VenuesScreen, VenueDetailsScreen, VenueCard
    └── vendor_app/
        ├── pubspec.yaml
        └── lib/
            ├── main.dart             # Vendor app entry point
            ├── firebase_options.dart # Generated FlutterFire config
            ├── app/
            │   ├── router.dart       # AppRoutes & AppRouter
            │   └── route_args.dart   # CategoryVenuesArgs
            ├── core/
            │   ├── services/push_notification_service.dart
            │   └── theme/            # app_colors.dart, app_theme.dart
            ├── shared/widgets/       # app_primary_button.dart, empty_state.dart, error_state.dart
            └── features/
                ├── bookings/         # VenueBookingsScreen, DateSelector, RoomSlotRow
                ├── categories/       # VendorCategoriesScreen, AddCategorySheet, CategoryTile
                └── venues/           # VendorVenuesScreen, AddVenueScreen, LocationCaptureTile, RoomEditor, TimeSlotsPreview, VenueCard, VenueImagePicker
```

---

## 3. Responsibilities of Important Folders and Files

### Shared Package (`packages/coworking_core`)

- **`lib/coworking_core.dart`**: Single entry point (`library`) that exports all shared models, repositories, Cubits, states, and `CloudinaryService`. Both apps import `package:coworking_core/coworking_core.dart`.
- **`src/core/services/cloudinary_service.dart`**: Validates image size (max 5 MB) and uploads venue photos to Cloudinary via an HTTP multipart `POST` request, returning a `secure_url`.
- **`src/features/*/data/models/`**: Typed Dart classes (`Category`, `Venue`, `Room`, `RoomAvailability`, `TimeSlot`, `Booking`, `Customer`). Each provides `fromDoc(DocumentSnapshot<Map<String, dynamic>>)` to parse Firestore documents safely and `toMap()` to serialize data for writes.
- **`src/features/*/data/repositories/`**: Classes (`CategoryRepository`, `VenueRepository`, `RoomRepository`, `RoomAvailabilityRepository`, `TimeSlotRepository`, `BookingRepository`, `CustomerRepository`) that own all Cloud Firestore queries, transactions, and real-time streams.
- **`src/features/*/logic/`**: `Cubit` classes and `Equatable` state classes (`*State`) that coordinate repository calls and emit immutable UI states.

### App-Level Infrastructure (`apps/customer_app` & `apps/vendor_app`)

- **`lib/main.dart`**: Initializes Flutter bindings, Firebase, background/push services (in `vendor_app`), and registers root Cubits inside `MultiBlocProvider`.
- **`lib/app/router.dart` & `route_args.dart`**: Centralizes named routes (`AppRoutes`), route generation (`AppRouter.onGenerateRoute`), a `GlobalKey<NavigatorState>` (`AppRouter.navigatorKey`), and typed argument classes (`VenuesArgs`, `BookingArgs`, `CategoryVenuesArgs`).
- **`lib/core/theme/`**: Defines `AppColors` and `AppTheme.light` (cool white-blue/periwinkle with `Plus Jakarta Sans` in `customer_app`; mist/spruce/marigold with `Bricolage Grotesque` and `Figtree` in `vendor_app`).
- **`lib/shared/widgets/`**: Reusable UI components shared across multiple screens in an app (e.g., `AppLoadingView`, `AppEmptyView`, `AppErrorView`, `VenueImage`, `AppPrimaryButton`).

### App-Specific Services & Auth

- **`apps/customer_app/lib/features/auth/`**: `AuthRepository` wraps `FirebaseAuth` (`signIn`, `register`, `signOut`, `authStateChanges`). `AuthCubit` listens to auth state changes and creates the `customers/{uid}` document via `CustomerRepository` during registration. `AuthGate` routes users to `LoginScreen`, `CompleteProfileScreen`, or `HomeScreen`.
- **`apps/customer_app/lib/core/services/fcm_sender_service.dart`**: Sends best-effort FCM HTTP v1 notifications to tokens fetched by `VendorTokenRepository` when a customer creates a booking.
- **`apps/vendor_app/lib/core/services/push_notification_service.dart`**: Requests notification permissions, saves the vendor device's FCM token to `vendorTokens/{token}`, displays foreground notifications via `flutter_local_notifications`, and navigates to `VenueBookingsScreen` when a notification is tapped.

---

## 4. Application Entry Point and Initialization

### Customer App (`apps/customer_app/lib/main.dart`)

Startup happens in `main()` before `runApp()`:

1. `WidgetsFlutterBinding.ensureInitialized()` prepares Flutter's platform channels so async plugins can run before `runApp()`.
2. `await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` connects the app to the `co-working-space-4fc57` Firebase project.
3. Shared repositories (`RoomRepository`, `RoomAvailabilityRepository`, `CustomerRepository`) are instantiated so multiple Cubits can share the same instances.
4. `MultiBlocProvider` creates 7 root-level Cubits: `CategoryCubit`, `VenueCubit`, `RoomCubit`, `TimeSlotCubit`, `BookingCubit`, `CustomerCubit`, and `AuthCubit`.
5. `MyApp` builds a `MaterialApp` whose `home` is `AuthGate()`.

`AuthGate` uses `BlocBuilder<AuthCubit, AuthState>` to react to `AuthStatus`:
- `AuthStatus.unknown` → shows a loading spinner while Firebase restores any cached session.
- `AuthStatus.unauthenticated` → renders `LoginScreen`.
- `AuthStatus.authenticated` → mounts `_AuthenticatedGate`, which calls `CustomerCubit.fetchCustomerProfile()`. If `customers/{uid}` does not exist, it shows `CompleteProfileScreen`; otherwise it shows `HomeScreen`.

### Vendor App (`apps/vendor_app/lib/main.dart`)

Startup in `vendor_app` follows the same Firebase + `MultiBlocProvider` pattern, with two additions for push notifications:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  try {
    await PushNotificationService().initialize();
  } catch (e) {
    debugPrint('Push notification setup skipped: $e');
  }
  ...
```

- `FirebaseMessaging.onBackgroundMessage(...)` registers the top-level `firebaseMessagingBackgroundHandler` to handle messages when the app is terminated or in the background.
- `PushNotificationService().initialize()` requests permissions, sets up the `vendor_bookings` Android notification channel, writes the FCM token to Firestore, and attaches tap listeners.
- `MyApp` uses `initialRoute: AppRouter.initialRoute` (`'/'`), which opens `VendorCategoriesScreen` directly (the vendor app has no login gate).

---

## 5. Application Architecture

Both apps use a **Feature-First Layered Architecture** powered by **Cubit** (from `flutter_bloc`):

```text
┌───────────────────────────────────────────────────────────┐
│                     Presentation Layer                    │
│  Screens & Widgets (StatelessWidget / StatefulWidget)     │
│  - Displays state via BlocBuilder / context.watch         │
│  - Handles navigation/snackbars via BlocListener          │
└─────────────────────────────┬─────────────────────────────┘
                              │ calls Cubit methods
                              ▼
┌───────────────────────────────────────────────────────────┐
│                   State Management (Logic)                │
│  Cubits & Equatable States (in coworking_core + auth)     │
│  - Coordinates async operations and error mapping         │
│  - Emits immutable State snapshots                        │
└─────────────────────────────┬─────────────────────────────┘
                              │ calls Repository methods
                              ▼
┌───────────────────────────────────────────────────────────┐
│                        Data Layer                         │
│  Repositories, Models, & Services                         │
│  - Converts Firestore docs <-> Typed Dart Models          │
│  - Executes Firestore queries, streams, & transactions    │
│  - Calls external APIs (Cloudinary, FCM)                  │
└─────────────────────────────┬─────────────────────────────┘
                              │
                              ▼
               Firebase (Auth, Firestore, FCM)
                    & Cloudinary HTTP API
```

### Key Architectural Choices

- **Equatable States:** Every state class (`CategoryState`, `VenueState`, `RoomState`, `TimeSlotState`, `BookingState`, `CustomerState`, `AuthState`) extends `Equatable` and overrides `props`. `flutter_bloc` compares the previous and new state by value and only rebuilds widgets when a property actually changes.
- **Root vs. Screen-Scoped Cubits:**
  - App-wide Cubits live in `MultiBlocProvider` in `main.dart` (e.g., `CategoryCubit`, `TimeSlotCubit`, `BookingCubit`, `AuthCubit`, `CustomerCubit`).
  - When a screen needs isolated state that should not overwrite another screen's data, it provides a **screen-scoped Cubit**. For example, `VenuesScreen` wraps its body in `BlocProvider<VenueCubit>` so searching venues does not overwrite a category-filtered venue list on a previous route. Similarly, `RoomPlanScreen` and `BookingScreen` each create their own `BlocProvider<RoomCubit>`.

---

## 6. Separation of Concerns

| Layer / Component | Owns | Must NOT Do |
| :--- | :--- | :--- |
| **Models** (`Venue`, `Booking`, etc.) | Data fields, `fromDoc`, `toMap`, deterministic ID helpers (e.g., `RoomAvailability.buildId`) | Call Firestore, hold UI state, or import Flutter `material.dart` |
| **Repositories** (`VenueRepository`, etc.) | Firestore collection references, queries, streams, `runTransaction`, Auth SDK calls | Emit UI states, hold mutable lists, or import `BuildContext` |
| **Services** (`CloudinaryService`, `FcmSenderService`, `PushNotificationService`) | HTTP multipart uploads, OAuth2/FCM HTTP v1 requests, local notification plugin setup | Manage feature lists or build UI widgets |
| **Cubits** (`BookingCubit`, `AuthCubit`, etc.) | Calling repositories, managing `StreamSubscription`s (and cancelling them in `close()`), emitting immutable states | Import `BuildContext`, push routes, or show dialogs/snackbars |
| **Screens & Widgets** | Rendering UI from state, form validation, `TextEditingController`/`FocusNode` disposal, navigation, snackbars/dialogs | Call `FirebaseFirestore.instance` or `FirebaseAuth.instance` directly |

### Local UI State (`setState`) vs. Cubit State

- **`setState()`** is used for ephemeral, widget-local UI state: password visibility toggles (`_obscurePassword` in `LoginScreen`), bottom navigation index (`_currentIndex` in `HomeScreen`), selected date/slot/guest count before submission (`BookingScreen`), and in-progress room drafts (`RoomEditor`).
- **Cubit** is used for data fetched from or written to Firebase, real-time streams, authentication status, and state shared across multiple screens.

---

## 7. How Widgets, Cubits, Repositories, Services, and Firebase Communicate

1. **Dependency Injection via Constructors:** Repositories accept optional `FirebaseFirestore?`, `FirebaseAuth?`, or service instances in their constructors (defaulting to `.instance`). Cubits receive their repositories through constructor injection in `main.dart` or screen-level `BlocProvider`s.
2. **UI → Cubit:** Widgets trigger actions using `context.read<SomeCubit>().someMethod(...)`.
3. **Cubit → UI (Rebuilding):** Widgets read state using `BlocBuilder` (with `buildWhen` where appropriate, such as `AuthGate` or loading buttons) or `context.watch` / `context.select` (e.g., `MyBookingsView` reading `VenueCubit`, `RoomCubit`, and `TimeSlotCubit` to resolve IDs to display names).
4. **Cubit → UI (One-Off Side Effects):** `BlocListener` or `BlocConsumer` reacts to state transitions to show `SnackBar`s, open `AlertDialog`s, or pop routes (for example, `BookingScreen` listening to `BookingCubit` to show a confirmation dialog or error snackbar).

---

## 8. How Data Flows Between Different Layers (Step-by-Step)

### Flow A: One-Time Data Fetch (`HomeScreen` Loading Categories)

1. **Widget initiates the operation:** In `apps/customer_app/lib/features/home/presentation/screens/home_screen.dart`, `_HomeScreenState.initState()` schedules a post-frame callback that checks `mounted` and calls:
   ```dart
   context.read<CategoryCubit>().fetchCategories();
   ```
2. **Cubit sets loading state and calls Repository:** In `CategoryCubit.fetchCategories()` (`packages/coworking_core/lib/src/features/categories/logic/category_cubit.dart`):
   ```dart
   emit(state.copyWith(isLoading: true, errorMessage: null));
   try {
     final categories = await _categoryRepository.fetchAll();
     emit(state.copyWith(isLoading: false, categories: categories));
   } catch (e) { ... }
   ```
3. **Repository queries Firestore and maps models:** `CategoryRepository.fetchAll()` runs `await _col.get()` on the `'categories'` collection and maps each `DocumentSnapshot` using `snap.docs.map(Category.fromDoc).toList()`.
4. **Cubit emits the updated state:** `CategoryCubit` emits a new `CategoryState` with `isLoading: false` and the `List<Category>`.
5. **UI rebuilds:** `BlocBuilder<CategoryCubit, CategoryState>` inside `_buildExploreBody` in `HomeScreen` receives the new state:
   - Shows `AppLoadingView` while `isLoading && categories.isEmpty`.
   - Shows `AppErrorView` if `errorMessage != null && categories.isEmpty`.
   - Shows `AppEmptyView` if `categories.isEmpty`.
   - Renders a `GridView.builder` of `CategoryTile` widgets when `categories` is populated.

---

### Flow B: Real-Time Stream with `docChanges` (`VenueBookingsScreen`)

1. **Widget subscribes on mount:** In `apps/vendor_app/lib/features/bookings/presentation/screens/venue_bookings_screen.dart`, `initState()` triggers:
   - `context.read<BookingCubit>().watchVenueBookings(widget.venue.id)`
   - `context.read<RoomCubit>().fetchRoomsByVenue(widget.venue.id)`
   - `context.read<TimeSlotCubit>().ensureDefaultTimeSlots()` (which seeds the 5 default slots in `'timeSlots'` if the collection is empty).
2. **Repository opens a Firestore snapshot stream:** `BookingRepository.venueBookingsChangesStream(venueId)` queries `_bookingsCol.where('venueId', isEqualTo: venueId).snapshots()` and maps each `QuerySnapshot` to `snap.docChanges`.
3. **Cubit applies incremental deltas:** `BookingCubit._subscribeToBookingChanges()` cancels any previous `_bookingsSubscription` and listens to the stream:
   - On the initial snapshot, it builds the list from scratch.
   - On subsequent snapshots, it loops over `docChanges` and handles `DocumentChangeType.added`, `modified`, and `removed` by matching `booking.id`, avoiding re-parsing unchanged documents.
   - Emits `BookingState(isLoading: false, bookings: updatedBookings)`.
   - Cancels `_bookingsSubscription` in `BookingCubit.close()`.
4. **UI combines multiple Cubit states:** `VenueBookingsScreen` nests `BlocBuilder<RoomCubit, RoomState>`, `BlocBuilder<BookingCubit, BookingState>`, and `BlocBuilder<TimeSlotCubit, TimeSlotState>`. It filters out cancelled bookings, matches `_selectedDate`, sums `seatsBooked` per room and time slot, and renders `RoomSlotRow` widgets.

---

### Flow C: Atomic Write Transaction + Notification (`BookingScreen`)

1. **Widget validates and submits:** In `apps/customer_app/lib/features/booking/presentation/screens/booking_screen.dart`, `_BookingViewState` maintains `_guests`, `_selectedDate`, and `_selectedSlotId`. When the user taps **Book room**, `_submitBooking()` sets `_awaitingBookingResult = true` and calls `context.read<BookingCubit>().createBooking(...)`.
2. **Repository runs a Firestore Transaction:** `BookingRepository.createBooking()` verifies `_auth.currentUser != null`, validates `seatsBooked` (`1..6`), fetches the `Room` via `RoomRepository.fetchById(roomId)`, and runs `_firestore.runTransaction((tx) async { ... })`:
   - Calls `RoomAvailabilityRepository.reserveSeatsInTransaction(tx, ...)` on `roomAvailability/{roomId}_{YYYY-MM-DD}_{timeSlotId}`. If `bookedSeats > 0` already exists or `seatsToBook > totalSeats`, it throws an `Exception` and aborts the transaction.
   - Otherwise, writes `bookedSeats` to `roomAvailability` and writes the new document to `bookings` with `status: 'confirmed'` and `FieldValue.serverTimestamp()`.
3. **Cubit emits result:** `BookingCubit.createBooking()` emits `isLoading: false` (and refreshes `bookings` if no stream is active, or lets the active stream deliver the `added` change).
4. **UI reacts via `BlocListener`:**
   - On error, `BookingScreen` displays a `SnackBar` and re-subscribes to `watchRoomAvailability`.
   - On success, `BookingScreen` calls `_notifyVendor()`, which invokes `FcmSenderService.notifyNewBooking(...)` (reading `assets/firebase/service_account.json` and posting to FCM HTTP v1 for each token in `vendorTokens`), and displays the confirmation `AlertDialog`.
   - Meanwhile, on the backend, `functions/index.js` (`notifyVendorOnBooking`) also triggers on `bookings/{bookingId}` creation to send a multicast FCM notification to `vendorTokens`.

---

## 9. Dart Concepts Used in This Project

### Classes and Constructors

A **class** defines a blueprint for objects holding data and methods. This project uses several Dart constructor patterns:

- **Const constructors with `required` named parameters** on immutable models (e.g., `Venue`, `Room`, `Booking`, `Customer`):
  ```dart
  const Room({
    required this.id,
    required this.venueId,
    required this.name,
    required this.type,
    required this.seatsNumber,
  });
  ```
- **`factory` constructors** to build objects from Firestore snapshots instead of exposing raw `Map` parsing in UI code: `Venue.fromDoc`, `Category.fromDoc`, `Room.fromDoc`, `RoomAvailability.fromDoc`, `TimeSlot.fromDoc`, `Booking.fromDoc`, and `Customer.fromDoc`.
- **Optional dependency injection constructors** in repositories and services (`BookingRepository({FirebaseFirestore? firestore, FirebaseAuth? auth, ...})`) so tests can pass mocks while production code defaults to `.instance`.
- **`abstract final class` namespaces** for static constants and helpers that should never be instantiated or subclassed: `AppColors`, `AppTheme`, `AppRoutes`, and `AppRouter`.

### Null Safety

Dart enforces **sound null safety** at compile time: non-nullable types (like `String`) can never hold `null`, while nullable types end with `?` (like `String?`).

- **Nullable fields for optional/absent data:** `Booking.bookingDate` and `Booking.createdAt` are `DateTime?`; state classes store `String? errorMessage` and `XFile? selectedImage`.
- **Null-aware operators (`?.` and `??`):** Used in `fromDoc` factories to guard against missing or differently typed Firestore fields:
  ```dart
  seatsBooked: (data['seatsBooked'] as num?)?.toInt() ?? 0,
  status: data['status'] as String? ?? 'confirmed',
  ```
- **Non-null assertion (`!`):** Tells the compiler a nullable value is guaranteed non-null at that point. Used only after explicit checks, such as `args.categoryId!` after `if (args.categoryId != null)` in `VenuesScreen` or `bookingState.errorMessage!` after checking `!= null`.
- **`late` variables:** Promises Dart that a non-nullable variable will be initialized before first read, such as `late DateTime _selectedDate` (set in `initState` in `BookingScreen` and `VenueBookingsScreen`) and `late final CollectionReference<Map<String, dynamic>> _bookingsCol` in `BookingRepository`.

### `final` vs `const`

- **`final`** means a variable can only be assigned once, and its value can be determined at **runtime** (e.g., `final venues = await _venueRepository.fetchAll();` or `final _formKey = GlobalKey<FormState>();`).
- **`const`** means a value is a **compile-time constant** that Flutter can canonicalize and reuse without re-allocating on rebuilds (e.g., `const SizedBox(height: 12)`, `const BookingState()`, and `RoomSlotRow._defaultSlots`).

### `Future` and `async` / `await`

A `Future<T>` represents a single asynchronous operation that finishes later with a value of type `T` or an error.

- Every Firestore one-time read/write (`fetchAll`, `createBooking`, `signIn`) and Cloudinary upload (`uploadVenueImage`) returns a `Future` and uses `async` / `await` so UI stays responsive.
- **`unawaited(...)`** (`dart:async`) is used in `BookingScreen._notifyVendor()` when calling `_fcmSender.notifyNewBooking(...)`, intentionally firing off the best-effort notification without blocking the confirmation dialog.

### `Stream` and `StreamSubscription`

A `Stream<T>` delivers a sequence of asynchronous events over time rather than a single value.

- Used for Firebase Auth state (`AuthRepository.authStateChanges`) and live Firestore listeners (`BookingRepository.customerBookingsChangesStream()`, `BookingRepository.venueBookingsChangesStream()`, `VenueRepository.venuesStream()`, `RoomAvailabilityRepository.watchAvailabilityForRoomDate()`).
- Cubits store the active listener in a `StreamSubscription<...>?` field (`_authSubscription`, `_venuesSubscription`, `_bookingsSubscription`, `_availabilitySubscription`) so they can cancel an old stream before starting a new one and cancel it in `close()`.

### `try` / `catch` (with `on` and `finally`)

- **`on SpecificException catch (e)`** catches a specific exception type first. `AuthCubit` uses `on FirebaseAuthException catch (e)` to map Firebase error codes (`invalid-credential`, `email-already-in-use`, etc.) to readable messages, and `LocationCaptureTile` uses `on _LocationException catch (error)`.
- **`catch (e)`** catches any remaining errors in Cubit methods and converts them into `state.copyWith(isLoading: false, errorMessage: ...)`.
- **`finally`** guarantees cleanup even when an error occurs: `FcmSenderService.notifyNewBooking` closes the OAuth HTTP client in `finally { client?.close(); }`, and `AddVenueScreen._submit` resets `_isSaving = false`.

### Generics (`<T>`)

Generics parameterize classes and methods with a type so Dart checks types at compile time:
- Typed Firestore snapshots: `CollectionReference<Map<String, dynamic>>` and `DocumentSnapshot<Map<String, dynamic>>`.
- Cubit & Bloc widgets: `Cubit<VenueState>`, `BlocBuilder<CategoryCubit, CategoryState>`.
- Navigation & dialogs: `MaterialPageRoute<void>`, `showModalBottomSheet<String>`, `showDialog<bool>`.
- Async UI builders: `FutureBuilder<Uint8List>` in `VenueImagePicker` to preview selected image bytes.

### Lists and Maps

- **`List<T>`** holds ordered collections (`List<Venue>`, `List<RoomDraft>`). Immutable copies are created before mutating in Cubits (`List<Venue>.from(state.venues)`) so old states are never mutated in place. Widgets also use Dart's **collection `if` and `for`** syntax (`RoomPlan`, `RoomSlotRow`, `TimeSlotsPreview`).
- **`Map<K, V>`** holds key-value pairs:
  - `Map<String, dynamic>` for Firestore documents (`toMap()`).
  - Lookup maps built in `MyBookingsView` (`{for (final v in venues) v.id: v.name}`) to resolve `venueId`, `roomId`, and `timeSlotId` in `O(1)` time.
  - Nested map `Map<String, Map<String, int>>` in `VenueBookingsScreen._groupBookedSeats` to aggregate booked seat counts by `[roomId][timeSlotId]`.

### Enums and Other Dart Features in the Code

- **Enums:** `AuthStatus { unknown, authenticated, unauthenticated }` in `auth_state.dart` cleanly represents the three mutually exclusive auth states; `DocumentChangeType` (`added`, `modified`, `removed`) from `cloud_firestore` drives incremental stream updates.
- **`typedef`:** `typedef LocationSelected = void Function(double latitude, double longitude);` in `location_capture_tile.dart` gives a readable name to a two-argument callback.
- **Library privacy (`_`):** Identifiers starting with `_` (such as `_col`, `_RoomColumn`, `_SlotBlock`) are private to their `.dart` file, not just their class.
- **Cascade operator (`..`):** Chains multiple calls on the same object, such as `List<Category>.from(state.categories)..add(newCategory)` and `ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(...)`.
- **`firstOrNull`:** Safely retrieves the first matching element or `null` in `BookingScreen._notifyVendor()` (`timeSlots.where((s) => s.id == slotId).firstOrNull`).

---

## 10. Flutter Concepts Used in This Project

### `StatelessWidget` vs `StatefulWidget`

In Flutter, widgets are immutable descriptions of UI configuration:
- **`StatelessWidget`** has no mutable local state; it builds UI purely from constructor arguments and inherited/Cubit state. Examples: `CategoryTile`, `VenueCard`, `VenueDetailsScreen`, `RoomPlan`, `RoomTable`, `BookingCard`, `DatePill`, `GuestStepper`, `TimeSlotChip`, `AppPrimaryButton`.
- **`StatefulWidget`** pairs an immutable widget class with a persistent `State<T>` object that survives widget rebuilds and owns mutable local fields (controllers, selected dates, temporary flags). Examples: `HomeScreen`, `LoginScreen`, `RegisterScreen`, `BookingScreen`, `MyBookingsView`, `VendorCategoriesScreen`, `AddVenueScreen`, `VenueBookingsScreen`, `AppSearchField`.

### Widget Tree

Flutter composes UI by nesting widgets in a tree. In `customer_app`, the root tree looks like:

```text
MultiBlocProvider
  └── MyApp (MaterialApp)
        └── AuthGate (BlocBuilder<AuthCubit, AuthState>)
              └── _AuthenticatedGate (BlocBuilder<CustomerCubit, CustomerState>)
                    └── HomeScreen (Scaffold)
                          ├── AppBar
                          ├── SafeArea -> _buildExploreBody / MyBookingsView
                          └── NavigationBar
```

Each widget focuses on one small part of layout, styling, or state listening.

### `BuildContext`

`BuildContext` is a widget's handle to its location in the widget tree. Widgets use `context` to climb up the tree and access inherited services:
- `Theme.of(context).textTheme` for typography.
- `Navigator.of(context)` / `Navigator.pushNamed(context, ...)` for route navigation.
- `ScaffoldMessenger.of(context)` for snackbars.
- `context.read<Cubit>()` / `context.watch<Cubit>()` for Cubit access.

When opening dialogs or bottom sheets (e.g., `showDialog` in `MyBookingsView` or `showModalBottomSheet` in `VenueImagePicker`), the builder receives its own `dialogContext` or `sheetContext`. Calling `Navigator.of(dialogContext).pop()` closes only the overlay instead of popping the underlying screen.

### The `build()` Method

`build(BuildContext context)` returns the widget subtree describing what the UI should look like *right now* for the current state. Because Flutter may call `build()` frequently (on `setState()`, parent rebuilds, or Cubit emissions), `build()` in this project never initiates Firestore queries, stream subscriptions, or navigation directly—side effects live in `initState()`, callbacks, or `BlocListener`.

### Widget Lifecycle (`initState()` and `dispose()`)

A `StatefulWidget`'s `State` object follows a lifecycle managed by Flutter:

1. **`initState()`** runs **once** when the `State` is first inserted into the tree. Screens use it to initialize local values and trigger initial Cubit loads. Several screens (`_AuthenticatedGate`, `HomeScreen`, `BookingScreen`, `MyBookingsView`) wrap Cubit calls in `WidgetsBinding.instance.addPostFrameCallback((_) { ... })` so any synchronous state emission happens safely after the initial build frame completes.
2. **`didUpdateWidget()`** runs when the parent passes new constructor arguments to an existing `StatefulWidget`. `AppSearchField` uses it to detach its listener from an old external `TextEditingController` and attach it to the new one.
3. **`dispose()`** runs **once** when the widget is permanently removed from the tree. Every screen/widget that creates disposable objects cleans them up here:
   - `TextEditingController` and `FocusNode` instances in `LoginScreen`, `RegisterScreen`, `CompleteProfileScreen`, `HomeScreen`, `VenuesScreen`, `AddVenueScreen`, `AddCategorySheet`, `VendorCategoriesScreen`, and `AppSearchField`.
   - `Timer? _searchDebounce` in `VendorCategoriesScreen` (`_searchDebounce?.cancel()`).
   - `RoomDraft` controllers in `RoomEditor`.

### `mounted`

After an `await` (for example, waiting on `showDatePicker`, `showModalBottomSheet`, `Geolocator.getCurrentPosition`, or `fetchCustomerProfile`), the user might have navigated away and the `State` might already be disposed. Checking `if (!mounted) return;` before calling `setState()`, `Navigator`, `ScaffoldMessenger`, or `context.read` prevents `"setState() called after dispose()"` and deactivated-widget errors.

### `setState()` and Widget Rebuilding

Calling `setState(() { ... })` updates local fields on a `State` object and marks that widget subtree as dirty so Flutter re-runs its `build()` method on the next frame. Examples:
- Toggling `_obscurePassword` in `LoginScreen` and `RegisterScreen`.
- Switching `_currentIndex` (Explore vs. My Bookings) in `HomeScreen`.
- Updating `_guests`, `_selectedDate`, and `_selectedSlotId` in `BookingScreen` or `_selectedRoom` in `RoomPlanScreen`.

### Controllers and Keys

- **`TextEditingController`**: Reads, sets, and clears text input values and notifies listeners (`AppSearchField` listens to show/hide its clear `X` icon).
- **`FocusNode`**: Moves keyboard focus from field to field when pressing Next/Done (`_emailFocus` → `_passwordFocus` in `LoginScreen`; `_firstNameFocus` → `_lastNameFocus` → `_phoneFocus` → ... in `RegisterScreen`).
- **`GlobalKey<FormState>`**: Created once as a `final` field in `State` (`LoginScreen`, `RegisterScreen`, `CompleteProfileScreen`, `AddCategorySheet`, `AddVenueScreen`) so `_formKey.currentState?.validate()` validates all `TextFormField`s together before submitting.
- **`GlobalKey<NavigatorState>`**: `AppRouter.navigatorKey` lets `PushNotificationService` push `AppRoutes.venueBookings` from outside a widget's `BuildContext` when a vendor taps a push notification.

### Reusable Widgets

Widgets are extracted when they are reused across screens or simplify complex layouts:
- **App-wide (`shared/widgets/`):** `AppLoadingView`, `AppEmptyView`, `AppErrorView`, `AppSearchField`, and `VenueImage` in `customer_app`; `AppPrimaryButton`, `EmptyState`, and `ErrorState` in `vendor_app`.
- **Feature-specific (`features/*/presentation/widgets/`):** `RoomTable` (draws proportional tables and chairs from `room.seatsNumber`), `GuestStepper`, `DatePill`, `TimeSlotChip`, `TimeSlotPicker`, `BookingCard`, `VenueImagePicker`, `LocationCaptureTile`, `RoomEditor`, `DateSelector`, and `RoomSlotRow`.

---

## 11. Cubit and State Management

### What State Management Means

State is any data that changes over time and affects what appears on screen (whether the user is signed in, the list of venues, whether a request is loading, or an error message). **State management** is the pattern for storing that data, updating it cleanly when async work completes, and automatically rebuilding only the widgets that depend on it—even across multiple screens.

### What Cubit Is and How It Works

A **Cubit** (from `flutter_bloc`) is a class that holds one current `state` object (`Cubit<StateType>`).
1. A Cubit starts with an initial state passed to `super(...)` (e.g., `super(const VenueState())`).
2. Widgets call regular Dart methods on the Cubit (e.g., `cubit.fetchVenues()`).
3. Inside those methods, the Cubit calls repositories and emits new state snapshots using `emit(newState)`.
4. Any `BlocBuilder`, `BlocListener`, `BlocConsumer`, or `context.watch` subscribed to that Cubit reacts to the emitted state.

### Cubit vs Bloc

`flutter_bloc` provides two state-management classes:
- **`Bloc<Event, State>`** requires creating Event classes for every user action, calling `bloc.add(LoadVenuesEvent())`, and registering `on<LoadVenuesEvent>(...)` handlers. It is useful when you need advanced event transformations (like custom event queueing/throttling).
- **`Cubit<State>`** skips Event classes: the UI calls methods directly on the Cubit. All state management in this project uses **Cubit** because its operations are direct CRUD calls, auth actions, and Firestore streams.

### States and `emit()`

All state classes in this project are **immutable** and extend `Equatable`. Because `props` lists the state's fields, `emit(newState)` only notifies listeners when the new state differs by value from the previous state.

When emitting a new state, Cubits use `copyWith(...)` so existing data (like `venues` or `bookings`) stays on screen while `isLoading: true` runs in the background:

```dart
BookingState copyWith({
  List<Booking>? bookings,
  bool? isLoading,
  String? errorMessage,
}) {
  return BookingState(
    bookings: bookings ?? this.bookings,
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage,
  );
}
```

Notice how errors are cleared across states:
- In `BookingState`, `CustomerState`, `RoomState`, `AuthState`, and `CategoryState`, passing nothing for `errorMessage` resets it to `null` automatically on the next `copyWith(...)`.
- In `VenueState` and `TimeSlotState`, `errorMessage` is preserved unless `clearError: true` is passed (and `VenueState` uses `clearSelectedImage: true` to reset `selectedImage`).

### `BlocProvider`

`BlocProvider` creates a Cubit, supplies it down the widget subtree, and automatically calls `cubit.close()` when that subtree is disposed:
- **Root-level (`MultiBlocProvider` in `main.dart`):** Shares `CategoryCubit`, `TimeSlotCubit`, `BookingCubit`, `CustomerCubit`, `VenueCubit`, `RoomCubit`, and `AuthCubit` across routes.
- **Screen-level (`BlocProvider` inside a screen's `build`):** Isolates state to a single route instance. `VenuesScreen` creates a local `VenueCubit`, while `RoomPlanScreen` and `BookingScreen` each create a local `RoomCubit` so their room lists and availability streams do not collide with other screens.

### `context.read()` vs `context.watch()` (and `context.select()`)

- **`context.read<T>()`**: Looks up the Cubit **once without listening** for future changes. Use it inside callbacks (`onPressed`, `onTap`) and `initState()` (e.g., `context.read<BookingCubit>().cancelBooking(booking.id)`). Calling `context.watch` inside a callback throws an error; calling `context.read` inside `build()` will not rebuild the UI when state changes.
- **`context.watch<T>()`**: Subscribes the current `build()` method to rebuild whenever `T`'s state changes. `MyBookingsView` uses `context.watch<VenueCubit>().state.venues`, `context.watch<RoomCubit>().state.rooms`, and `context.watch<TimeSlotCubit>().state.timeSlots` to display venue names, room names, and slot labels as soon as they finish loading.
- **`context.select<T, R>()`**: Subscribes only to a specific derived value (`R`) and rebuilds only if `R` changes. Used in `VenueDetailsScreen._resolveCategoryName` to read `CategoryCubit.state.categories`.

### `BlocBuilder` vs `BlocListener` (and `BlocConsumer`)

| Widget | Purpose | When to Use | Example in Project |
| :--- | :--- | :--- | :--- |
| **`BlocBuilder<C, S>`** | Rebuilds UI from `state` | Rendering loading, empty, error, or data widgets | `HomeScreen` (`CategoryCubit`), `AuthGate` (`AuthCubit` with `buildWhen`) |
| **`BlocListener<C, S>`** | Executes one-off side effects | Showing `SnackBar`s, `AlertDialog`s, or navigating | `LoginScreen` & `RegisterScreen` (`AuthCubit`), `BookingScreen` (`RoomCubit` & `BookingCubit` inside `MultiBlocListener`) |
| **`BlocConsumer<C, S>`** | Both `listener` and `builder` | Same widget needs both UI rendering and side effects | `MyBookingsView` (`BookingCubit` renders list and shows cancel snackbar) |

`buildWhen` and `listenWhen` filter unnecessary callbacks—for example, `VendorCategoriesScreen` uses `listenWhen: (prev, curr) => prev.isLoading && !curr.isLoading` to show feedback snackbars only when an operation finishes.

### `setState()` vs Cubit in This Project

| Use `setState()` when... | Use Cubit when... |
| :--- | :--- |
| State belongs strictly to one widget | State comes from Firebase or Cloudinary |
| No repository/async business logic is involved | Multiple screens/widgets need the same data |
| Example: `_obscurePassword`, `_currentIndex`, `_selectedSlotId`, `_selectedDate`, `_guests`, `_rooms` draft list | Example: `AuthCubit`, `VenueCubit`, `BookingCubit`, `RoomCubit`, `CategoryCubit`, `TimeSlotCubit`, `CustomerCubit` |

### Loading, Success, and Error States

Screens follow a consistent UI pattern using `isLoading`, data fields, and `errorMessage`:
1. **Initial load:** `isLoading == true` and list is empty → show spinner (`AppLoadingView` or `CircularProgressIndicator`).
2. **Error on empty data:** `errorMessage != null` and list is empty → show `AppErrorView` / `ErrorState` with a **Try again** button.
3. **Empty result:** `!isLoading` and list is empty → show `AppEmptyView` / `EmptyState`.
4. **Success (with data):** Render the list/grid. If a refresh or mutation fails while data is already visible, the list stays on screen and a `BlocListener` displays a `SnackBar` with `errorMessage`.

### Cubit Lifecycle

1. **Creation:** `BlocProvider` creates the Cubit lazily on first lookup (`context.read`/`watch`/`BlocBuilder`).
2. **Active phase:** Methods emit loading/success/error states; stream methods store `StreamSubscription`s.
3. **Disposal (`close()`):** When the owning `BlocProvider` unmounts, `flutter_bloc` calls `close()`. `AuthCubit`, `VenueCubit`, `BookingCubit`, and `RoomCubit` override `close()` to cancel their active `StreamSubscription`s before calling `super.close()`, preventing memory leaks and updates after disposal.

---

### Complete Project Cubit Reference

#### 1. `AuthCubit` (`apps/customer_app/lib/features/auth/logic/auth_cubit.dart`)

- **State (`AuthState`):** `status` (`AuthStatus`: `unknown`, `authenticated`, `unauthenticated`), `user` (`User?`), `isLoading` (`bool`), `errorMessage` (`String?`).
- **Variables:** `_authRepository`, `_customerRepository`, `_authSubscription`.
- **Constructor behavior:** Subscribes to `_authRepository.authStateChanges` immediately, emitting `AuthStatus.authenticated` (with `user`) or `AuthStatus.unauthenticated` (`clearUser: true`).
- **Functions:**
  - `signIn({email, password})` — Called by `LoginScreen._submit()`. Guards against duplicate taps (`if (state.isLoading) return;`), calls `_authRepository.signIn`, maps `FirebaseAuthException` codes via `_mapFirebaseAuthError`.
  - `register({firstName, lastName, email, phone, password})` — Called by `RegisterScreen._submit()`. Creates the Auth account, then writes `customers/{uid}` via `_customerRepository.createCustomerProfile`.
  - `signOut()` — Called by `HomeScreen` and `CompleteProfileScreen`. Calls `_authRepository.signOut()`.
  - `clearError()` — Called by `LoginScreen` and `RegisterScreen` after showing a snackbar so `errorMessage` resets to `null`.
  - `close()` — Cancels `_authSubscription`.
- **UI reaction:** `AuthGate` rebuilds whenever `status` or `user?.uid` changes, switching between loading, `LoginScreen`, `_AuthenticatedGate`, and `HomeScreen`. `RegisterScreen`'s `BlocListener` pops back to `AuthGate` when `status == AuthStatus.authenticated && !isLoading`.

#### 2. `CustomerCubit` (`packages/coworking_core/lib/src/features/customers/logic/customer_cubit.dart`)

- **State (`CustomerState`):** `customer` (`Customer?`), `isLoading` (`bool`), `errorMessage` (`String?`).
- **Variables:** `_customerRepository`.
- **Functions:**
  - `fetchCustomerProfile()` — Called by `_AuthenticatedGate.initState()` in `AuthGate`. Reads `customers/{uid}` and sets `state.customer` (or `null` if missing).
  - `createCustomerProfile(Customer)` — Called by `CompleteProfileScreen._submit()` when an authenticated user lacks a Firestore profile. Writes `customers/{uid}` and updates `state.customer`.
  - `updateCustomerProfile(Customer)` — Updates `customers/{uid}` in Firestore and state (defined in `coworking_core`; no edit screen currently calls it in UI).
- **UI reaction:** `_AuthenticatedGate`'s `BlocBuilder<CustomerCubit, CustomerState>` switches from `CompleteProfileScreen` to `HomeScreen` as soon as `customerState.customer != null`.

#### 3. `CategoryCubit` (`packages/coworking_core/lib/src/features/categories/logic/category_cubit.dart`)

- **State (`CategoryState`):** `categories` (`List<Category>`), `selectedCategory` (`Category?`), `isLoading` (`bool`), `errorMessage` (`String?`).
- **Variables:** `_categoryRepository`.
- **Functions:**
  - `fetchCategories()` — Called by `HomeScreen` (customer) and `VendorCategoriesScreen` (vendor) to load all `'categories'`.
  - `fetchCategoryById(id)` — Loads a single category into `selectedCategory`.
  - `searchCategories(query)` — Called by `VendorCategoriesScreen` (debounced 400ms on typing or immediately on clear).
  - `createCategory(name)` — Called by `VendorCategoriesScreen._openAddSheet()`. Creates in Firestore and appends to a copy of `state.categories`.
  - `updateCategory(id, name)` — Called by `VendorCategoriesScreen._openEditSheet()`. Updates Firestore and replaces the matching item in `state.categories`.
  - `deleteCategory(id)` — Called by `VendorCategoriesScreen._deleteCategory()`. Deletes from Firestore and removes from `state.categories`.
- **UI reaction:** `HomeScreen` rebuilds its `GridView` of `CategoryTile`s; `VendorCategoriesScreen` rebuilds its `ListView` and triggers snackbar feedback via `BlocListener` when `isLoading` transitions from `true` to `false`.

#### 4. `VenueCubit` (`packages/coworking_core/lib/src/features/venues/logic/venue_cubit.dart`)

- **State (`VenueState`):** `venues` (`List<Venue>`), `selectedVenue` (`Venue?`), `selectedImage` (`XFile?`), `isLoading` (`bool`), `errorMessage` (`String?`).
- **Variables:** `_venueRepository`, `_venuesSubscription`.
- **Functions:**
  - `fetchVenues()` — Called by `MyBookingsView._loadData()` so booking cards can look up venue names.
  - `watchVenues()` — Subscribes to `venuesStream()` and applies `docChanges` deltas.
  - `fetchVenueById(id)` — Loads one venue into `selectedVenue`.
  - `fetchVenuesByCategory(categoryId)` — Called by `VenuesScreen` (customer, screen-scoped) and `VendorVenuesScreen` (vendor, root-scoped).
  - `searchVenues(query)` — Called by `VenuesScreen` when searching by name.
  - `selectImage(XFile?)` / `clearSelectedImage()` — Called by `VenueImagePicker` and `AddVenueScreen.initState()` to hold or clear the picked image before submission.
  - `createVenue(Venue)` — Called by `AddVenueScreen._submit()`. Requires `state.selectedImage != null`; calls `_venueRepository.create()` (which uploads to Cloudinary and writes to `'venues'`), appends the created `Venue` to `state.venues`, clears `selectedImage`, and returns the `Venue?` (so `AddVenueScreen` can attach rooms using `venue.id`).
  - `updateVenue(Venue)` / `deleteVenue(id)` — Implemented in Cubit/Repository (no vendor edit/delete UI wired yet).
  - `close()` — Cancels `_venuesSubscription`.

#### 5. `RoomCubit` (`packages/coworking_core/lib/src/features/rooms/logic/room_cubit.dart`)

- **State (`RoomState`):** `rooms` (`List<Room>`), `selectedRoom` (`Room?`), `availabilities` (`List<RoomAvailability>`), `isLoading` (`bool`), `errorMessage` (`String?`).
- **Variables:** `_roomRepository`, `_availabilityRepository`, `_availabilitySubscription`.
- **Functions:**
  - `fetchRoomsByVenue(venueId)` — Called by `RoomPlanScreen` (customer, screen-scoped) and `VenueBookingsScreen` (vendor).
  - `fetchAllRooms()` — Called by `MyBookingsView` (to resolve room names on booking cards) and `VendorVenuesScreen` (to display `"X rooms"` on each `VenueCard`).
  - `createRoom(Room)` — Called in a loop by `AddVenueScreen._submit()` after `createVenue()` succeeds, saving each `RoomDraft` and adding it to `state.rooms`.
  - `fetchRoomById(id)`, `updateRoom(Room)`, `deleteRoom(id)` — Implemented in Cubit/Repository.
  - `fetchRoomAvailability({roomId, date})` — One-time read of `'roomAvailability'`.
  - `watchRoomAvailability({roomId, date})` — Called by `BookingScreen._watchAvailability()` whenever the screen opens, date changes, or a booking fails. Streams `RoomAvailability` records for that room and date into `state.availabilities`.
  - `close()` — Cancels `_availabilitySubscription`.
- **UI reaction:** `BookingScreen` listens to `RoomCubit` to clear `_selectedSlotId` if the chosen slot becomes booked in real time, and rebuilds `TimeSlotPicker` with disabled chips for `bookedSeats > 0`.

#### 6. `TimeSlotCubit` (`packages/coworking_core/lib/src/features/time_slots/logic/time_slot_cubit.dart`)

- **State (`TimeSlotState`):** `timeSlots` (`List<TimeSlot>`), `selectedTimeSlot` (`TimeSlot?`), `isLoading` (`bool`), `errorMessage` (`String?`).
- **Variables:** `_timeSlotRepository`.
- **Functions:**
  - `fetchTimeSlots()` — Called by `BookingScreen` and `MyBookingsView` when `state.timeSlots.isEmpty`.
  - `ensureDefaultTimeSlots()` — Called by `TimeSlotsPreview` (`AddVenueScreen`) and `VenueBookingsScreen`. Fetches `'timeSlots'`, and if empty, calls `seedDefaultTimeSlots()` to batch-write the 5 default two-hour slots (`slot_09_00` through `slot_17_00`).
  - `fetchTimeSlotById`, `createTimeSlot`, `updateTimeSlot`, `deleteTimeSlot` — Implemented in Cubit/Repository (no management UI currently exposed).

#### 7. `BookingCubit` (`packages/coworking_core/lib/src/features/bookings/logic/booking_cubit.dart`)

- **State (`BookingState`):** `bookings` (`List<Booking>`), `isLoading` (`bool`), `errorMessage` (`String?`).
- **Variables:** `_bookingRepository`, `_bookingsSubscription`.
- **Functions:**
  - `createBooking({venueId, roomId, bookingDate, timeSlotId, seatsBooked})` — Called by `BookingScreen._submitBooking()`. Runs an atomic Firestore transaction via `_bookingRepository.createBooking`. If no stream is active (`_bookingsSubscription == null`), re-fetches customer bookings; otherwise lets the active stream add the new document.
  - `cancelBooking(bookingId)` — Called by `MyBookingsView._confirmCancel()`. Runs an atomic transaction freeing `roomAvailability` (`bookedSeats: 0`) and setting `status: 'cancelled'`.
  - `fetchBookingsForCurrentCustomer()`, `fetchBookingsByRoom(roomId)`, `fetchBookingsByVenue(venueId)` — One-time queries.
  - `watchCustomerBookings()` — Called by `MyBookingsView._loadData()` to stream the signed-in customer's bookings.
  - `watchVenueBookings(venueId)` — Called by `VenueBookingsScreen.initState()` to stream all bookings for one venue.
  - `close()` — Cancels `_bookingsSubscription`.

#### Step-by-Step Example: Cancelling a Booking (`MyBookingsView` + `BookingCubit`)

1. User taps **Cancel booking** on a confirmed `BookingCard` in `MyBookingsView`.
2. `_confirmCancel()` shows a confirmation `AlertDialog` and awaits the user's choice (`showDialog<bool>`).
3. After checking `if (!mounted || confirmed != true) return;`, `MyBookingsView` sets `_awaitingCancelResult = true` and calls `context.read<BookingCubit>().cancelBooking(booking.id)`.
4. `BookingCubit.cancelBooking` emits `BookingState(isLoading: true, errorMessage: null)` (disabling the cancel buttons on `BookingCard`s) and calls `_bookingRepository.cancelBooking(bookingId)`.
5. `BookingRepository.cancelBooking` executes a Firestore transaction: reads `bookings/{bookingId}`, resets `roomAvailability/{roomId}_{YYYY-MM-DD}_{timeSlotId}` `bookedSeats` to `0`, and updates `bookings/{bookingId}` `status` to `'cancelled'`.
6. Because `MyBookingsView` called `watchCustomerBookings()`, the Firestore stream receives `DocumentChangeType.modified`, updates the matching `Booking` in `state.bookings`, and `cancelBooking` emits `isLoading: false`.
7. `BlocConsumer<BookingCubit, BookingState>` in `MyBookingsView` fires both:
   - `listener`: sees `_awaitingCancelResult && !bookingState.isLoading`, resets `_awaitingCancelResult = false`, and shows `"Booking cancelled"` (or `errorMessage`) in a `SnackBar`.
   - `builder`: rebuilds `BookingCard` with the updated `'cancelled'` status chip and hides the **Cancel booking** button.

---

## 12. Firebase Initialization

### `firebase_core` and `Firebase.initializeApp()`

`firebase_core` is the foundation package that connects Flutter to the native Firebase SDKs on Android, iOS, and Web. Every other Firebase package (`firebase_auth`, `cloud_firestore`, `firebase_messaging`) depends on `Firebase.initializeApp()` having completed first.

Both apps initialize Firebase asynchronously at the start of `main()` before `runApp()`:

```dart
WidgetsFlutterBinding.ensureInitialized();
await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
```

- `WidgetsFlutterBinding.ensureInitialized()` is required before `await` in `main()` so Flutter's native platform channels are ready.
- In `vendor_app`, `PushNotificationService().initialize()` runs immediately after `Firebase.initializeApp()`, and `firebaseMessagingBackgroundHandler` calls `Firebase.initializeApp()` again because Android/iOS run background FCM messages in a separate Dart isolate that does not share memory with `main()`.

### Firebase Configuration (`firebase_options.dart` & `firebase.json`)

Both apps connect to the same Firebase project (`co-working-space-4fc57`, `messagingSenderId: 424581035238`), generated by the FlutterFire CLI:

- **`apps/customer_app/lib/firebase_options.dart`**: Configures `android` (App ID `...:android:e5f3ad66b081106499b727`), `ios`, and `web` (`macos`, `windows`, and `linux` throw `UnsupportedError`).
- **`apps/vendor_app/lib/firebase_options.dart`**: Configures `android` (App ID `...:android:4c2114ec9224456b99b727`), `ios`, `macos`, `web`, and `windows` (`linux` throws `UnsupportedError`).
- **`firebase.json`**: Tracks the FlutterFire `vendor_app` configuration and points Firebase CLI deployments to `functions/` (`codebase: "default"`).

`DefaultFirebaseOptions.currentPlatform` inspects `kIsWeb` and `defaultTargetPlatform` at runtime and returns the matching `FirebaseOptions` object.

---

## 13. Firebase Authentication

Firebase Authentication is implemented **only in `customer_app`** (see `apps/customer_app/lib/features/auth/`). `vendor_app` includes `firebase_auth` in `pubspec.yaml` but has no authentication flow and opens directly to `VendorCategoriesScreen`.

### Registration, Login, and Logout

All SDK calls are isolated in `AuthRepository`:

- **Login (`signIn`):** Calls `_auth.signInWithEmailAndPassword(email: email.trim(), password: password)`.
- **Registration (`register`):** Calls `_auth.createUserWithEmailAndPassword(...)`, which creates the Firebase Auth user and signs them in immediately. `AuthCubit.register()` then creates a matching Firestore profile document at `customers/{uid}` via `CustomerRepository.createCustomerProfile(customer)` so passwords are never stored in Firestore.
- **Logout (`signOut`):** Calls `_auth.signOut()`, clearing the local session token.

### Authentication State and `authStateChanges()`

`AuthRepository` exposes `Stream<User?> get authStateChanges => _auth.authStateChanges();`.

When `AuthCubit` is created in `main.dart`, its constructor immediately subscribes to `authStateChanges`:

```dart
_authSubscription = _authRepository.authStateChanges.listen((user) {
  if (user != null) {
    emit(state.copyWith(status: AuthStatus.authenticated, user: user));
  } else {
    emit(state.copyWith(status: AuthStatus.unauthenticated, clearUser: true));
  }
});
```

`AuthGate` wraps `BlocBuilder<AuthCubit, AuthState>` and switches screens automatically based on `AuthStatus` (`unknown` → loading spinner, `unauthenticated` → `LoginScreen`, `authenticated` → `_AuthenticatedGate`).

### Session Persistence and App Reopen Flow

Firebase Auth persists the signed-in user's refresh/ID tokens securely on the device by default—our code does not manually save tokens to `SharedPreferences`.

When the customer closes and reopens the app:
1. `AuthCubit` starts with `AuthStatus.unknown`, so `AuthGate` shows a loading indicator.
2. `Firebase.initializeApp()` initializes Auth, and the Firebase Auth SDK restores the persisted session from device storage.
3. `authStateChanges()` emits either the restored `User` or `null`.
4. If `User` is non-null, `AuthCubit` emits `AuthStatus.authenticated`, and `AuthGate` mounts `_AuthenticatedGate(uid: user.uid)`.
5. `_AuthenticatedGate` calls `CustomerCubit.fetchCustomerProfile()` to read `customers/{uid}`. If the document exists, `HomeScreen` opens; if the Auth user exists without a Firestore profile (e.g., profile write failed during registration), `CompleteProfileScreen` opens instead.

---

## 14. Cloud Firestore

### Collections and Document IDs

| Collection | Document ID Strategy | Fields | Used By |
| :--- | :--- | :--- | :--- |
| `categories` | Auto-generated (`_col.add`) | `name` | `CategoryRepository` |
| `venues` | Auto-generated (`_col.doc()`) | `name`, `description`, `imageUrl`, `categoryId`, `location: {latitude, longitude}` | `VenueRepository` |
| `rooms` | Auto-generated (`_col.add`) | `venueId`, `name`, `type`, `seatsNumber` | `RoomRepository` |
| `timeSlots` | Deterministic (`slot_09_00`, `slot_11_00`, ...) or auto-ID | `startTime`, `endTime`, `label` | `TimeSlotRepository` |
| `roomAvailability` | Deterministic `{roomId}_{YYYY-MM-DD}_{timeSlotId}` | `roomId`, `date`, `timeSlotId`, `bookedSeats`, `totalSeats` | `RoomAvailabilityRepository` |
| `bookings` | Auto-generated (`_bookingsCol.doc()`) | `customerId`, `venueId`, `roomId`, `bookingDate`, `timeSlotId`, `seatsBooked`, `status`, `createdAt` | `BookingRepository` |
| `customers` | Firebase Auth UID (`currentUser.uid`) | `firstName`, `lastName`, `email`, `phone` | `CustomerRepository` |
| `vendorTokens` | FCM device token string | `token`, `platform`, `updatedAt` | `PushNotificationService`, `VendorTokenRepository`, `functions/index.js` |

### CRUD Operations, Queries, and Snapshots

- **Create / Update / Delete:** Repositories use `.add(map)` (auto ID), `.doc(id).set(map)` (specific ID like `customers/{uid}` or `vendorTokens/{token}`), `.doc(id).update(map)`, `.doc(id).delete()`, and `_col.firestore.batch()` in `TimeSlotRepository.seedDefaultTimeSlots()`.
- **Queries and Filters:**
  - Server-side `.where(...)` filters: `VenueRepository.fetchByCategory` (`categoryId`), `RoomRepository.fetchRoomsByVenue` (`venueId`), `BookingRepository.fetchBookingsForCurrentCustomer` (`customerId`), `BookingRepository.fetchBookingsByVenue` (`venueId`), and `RoomAvailabilityRepository.watchAvailabilityForRoomDate` (filtering both `roomId` and `date`).
  - Client-side text filtering: `CategoryRepository.searchByName` and `VenueRepository.searchByName` call `fetchAll()` and filter with `.toLowerCase().contains(...)` because Firestore does not support case-insensitive substring queries natively.
- **`DocumentSnapshot` vs `QuerySnapshot`:**
  - `DocumentSnapshot<Map<String, dynamic>>` represents one document returned by `.doc(id).get()`. Repositories check `if (!doc.exists) return null;` before calling `Model.fromDoc(doc)`.
  - `QuerySnapshot<Map<String, dynamic>>` represents the result set of a collection or `.where()` query, exposing `.docs` (all matching documents) and `.docChanges` (only what changed since the previous snapshot).

### `Future` (`get()`) vs `Stream` (`snapshots()`)

- **One-time reads (`get()` → `Future`):** Used when data only needs to be loaded once or on manual refresh, e.g., `CategoryRepository.fetchAll()`, `VenueRepository.fetchByCategory()`, `RoomRepository.fetchRoomsByVenue()`, and `CustomerRepository.fetchCustomerProfile()`.
- **Real-time listeners (`snapshots()` → `Stream`):** Used where live updates matter without manual refresh:
  - `RoomAvailabilityRepository.watchAvailabilityForRoomDate()` streams `List<RoomAvailability>` directly so `BookingScreen` immediately disables slots taken by other users.
  - `VenueRepository.venuesStream()` and `BookingRepository` (`customerBookingsChangesStream`, `venueBookingsChangesStream`) emit `Stream<List<DocumentChange<Map<String, dynamic>>>>` using `snap.docChanges`.

### Deep Dive: Firestore Snapshots and `docChanges()`

In `VenueCubit.watchVenues()` and `BookingCubit._subscribeToBookingChanges()`, the app tracks changes incrementally rather than rebuilding the list from `snap.docs` on every update:

```dart
bool isInitialSnapshot = true;

_bookingsSubscription = stream.listen((docChanges) {
  final List<Booking> updatedBookings = isInitialSnapshot
      ? []
      : List<Booking>.from(state.bookings);
  isInitialSnapshot = false;

  for (final change in docChanges) {
    final booking = Booking.fromDoc(change.doc);
    switch (change.type) {
      case DocumentChangeType.added: ...
      case DocumentChangeType.modified: ...
      case DocumentChangeType.removed: ...
    }
  }
  emit(state.copyWith(isLoading: false, bookings: updatedBookings));
});
```

1. **When a listener is first created:** Calling `.snapshots()` opens a live listener on the Firestore query (e.g., `_bookingsCol.where('venueId', isEqualTo: venueId)`).
2. **What the initial snapshot contains:** The very first `QuerySnapshot` contains every existing document matching the query. In `snap.docChanges`, every one of those documents has `change.type == DocumentChangeType.added`. Our `isInitialSnapshot = true` flag ensures we start from `[]` and populate the initial list cleanly.
3. **When a document is added:** Firestore sends the new document, and `snap.docChanges` emits one `DocumentChange` with `DocumentChangeType.added`. Our Cubit checks `indexWhere` to avoid duplicates and appends it to `updatedBookings`.
4. **When a document is updated or deleted:**
   - Updated (e.g., a booking's `status` changes to `'cancelled'`): `snap.docChanges` emits `DocumentChangeType.modified`, and the Cubit replaces only that item in `updatedBookings`.
   - Deleted: `snap.docChanges` emits `DocumentChangeType.removed`, and the Cubit calls `updatedBookings.removeWhere((b) => b.id == booking.id)`.
5. **What `docChanges()` returns:** A `List<DocumentChange<Map<String, dynamic>>>`, where each item holds the `DocumentSnapshot` (`change.doc`) and `change.type` (`added`, `modified`, or `removed`) for **only the documents that changed** since the previous snapshot.
6. **Full collection vs. changes on subsequent snapshots:** Inside Firestore's SDK, `QuerySnapshot.docs` always holds the complete current query result (backed by Firestore's local cache), while **`snap.docChanges` only contains the deltas** from the previous snapshot. Over the network, Firestore's persistent stream pushes only document changes (not the entire collection repeatedly). Locally in our Cubits, because `isInitialSnapshot` is now `false`, we copy `state.bookings` and run `Booking.fromDoc(change.doc)` **only on the changed documents**, leaving unchanged `Booking` instances in memory untouched.
7. **Firebase SDK vs. Application Logic:**
   - **Firebase SDK handles:** Maintaining the gRPC/WebSocket stream, local persistence cache, and computing `snap.docChanges`.
   - **Our Cubit handles:** Cancelling previous `StreamSubscription`s, managing `isInitialSnapshot`, updating the immutable Dart `List`, and calling `emit(...)` / `close()`.

### Firestore Transactions

When multiple reads and writes must succeed or fail together atomically, repositories use `_firestore.runTransaction((tx) async { ... })`:

- **Creating a booking (`BookingRepository.createBooking`):** Inside one transaction, `RoomAvailabilityRepository.reserveSeatsInTransaction` reads `roomAvailability/{roomId}_{YYYY-MM-DD}_{timeSlotId}` via `tx.get(availRef)`. If `bookedSeats > 0` already exists or `seatsToBook > totalSeats`, it throws an `Exception` and aborts. Otherwise it writes `bookedSeats` via `tx.set`/`tx.update` and creates the `bookings` document via `tx.set(bookingRef, ...)`. If two customers book the same slot simultaneously, Firestore retries the conflicting transaction and the second one sees `bookedSeats > 0` and fails cleanly.
- **Cancelling a booking (`BookingRepository.cancelBooking`):** Reads the booking inside `tx.get`, returns early if already `'cancelled'`, resets `roomAvailability.bookedSeats` to `0` via `RoomAvailabilityRepository.releaseSeatsInTransaction`, and updates `bookings/{id}` `status` to `'cancelled'`.
- **Creating a venue (`VenueRepository.create`):** Wraps Cloudinary upload + `tx.set(docRef, ...)` in `runTransaction`. Note that Firestore transactions only guarantee rollback for Firestore writes, not external Cloudinary HTTP uploads.

### Error Handling

- Repositories check preconditions (e.g., `_auth.currentUser == null`) and throw `Exception` or return `Stream.error(...)`.
- Cubits wrap async calls in `try/catch` and stream `.listen(..., onError: ...)` to emit `errorMessage` with `isLoading: false`.
- UI screens display `AppErrorView` / `ErrorState` on initial load failures or `SnackBar`s via `BlocListener` when mutations fail.

---

## 15. Push Notifications (FCM)

Push notifications alert vendors whenever a customer books a room. **Topic subscriptions are not used** in this project; instead, notifications target individual FCM registration tokens stored in the `vendorTokens` Firestore collection.

### Firebase/OS Responsibilities vs. Application Logic

| Responsibility | Handled By | Where |
| :--- | :--- | :--- |
| Generating & rotating device FCM tokens, delivering messages over APNs/FCM | **Firebase / OS** | `firebase_messaging` SDK & Google/Apple push servers |
| Displaying notifications automatically when app is backgrounded/terminated | **OS / FCM SDK** | Uses `vendor_bookings` channel configured in `AndroidManifest.xml` |
| Waking background isolate on data/notification messages | **Firebase SDK** | Calls top-level `firebaseMessagingBackgroundHandler` |
| Requesting runtime permissions & registering Android channel `vendor_bookings` | **Our App** | `PushNotificationService._requestPermissions()`, `_initLocalNotifications()` |
| Saving & refreshing tokens in Firestore `vendorTokens/{token}` | **Our App** | `PushNotificationService._registerToken()`, `_saveToken()` |
| Rendering foreground notification banners | **Our App** | `PushNotificationService._showForegroundNotification()` via `flutter_local_notifications` |
| Navigating to `VenueBookingsScreen` on tap | **Our App** | `PushNotificationService._handleVenueNavigation()` via `AppRouter.navigatorKey` |
| Sending notification payloads on booking creation | **Our App / Backend** | `FcmSenderService` (`customer_app`) and `notifyVendorOnBooking` (`functions/index.js`) |

### Vendor Setup, Token Lifecycle, and Permissions (`PushNotificationService`)

In `apps/vendor_app/lib/core/services/push_notification_service.dart`, `initialize()` runs during `main()`:
1. **Permissions:** Calls `_messaging.requestPermission(alert: true, badge: true, sound: true)` (for iOS/macOS) and `androidPlugin?.requestNotificationsPermission()` (for Android 13+, paired with `POST_NOTIFICATIONS` in `apps/vendor_app/android/app/src/main/AndroidManifest.xml`).
2. **Local Notifications & Channel:** Initializes `FlutterLocalNotificationsPlugin` and creates the high-importance `AndroidNotificationChannel` with `channelId = 'vendor_bookings'`. `AndroidManifest.xml` also sets `com.google.firebase.messaging.default_notification_channel_id` to `vendor_bookings` so system-handled background notifications use the same high-importance channel.
3. **Token Generation & Refresh:** Calls `_messaging.getToken()` and writes `vendorTokens/{token}` with `{token, platform, updatedAt}`. Also listens to `_messaging.onTokenRefresh.listen(_saveToken)` so rotated tokens stay up to date in Firestore.

### Foreground, Background, and Terminated Handling

- **Foreground (app open):** `FirebaseMessaging` does not show a system banner while the app is in the foreground. Instead, `FirebaseMessaging.onMessage` fires `_showForegroundNotification(message)`, which displays a local banner using `_localNotifications.show(..., payload: venueId)`. Tapping that local notification triggers `onDidReceiveNotificationResponse`, passing `response.payload` (`venueId`) to `_handleVenueNavigation()`.
- **Background (app minimized):** The OS shows the notification automatically. `firebaseMessagingBackgroundHandler` (annotated with `@pragma('vm:entry-point')` in `push_notification_service.dart`) initializes Firebase if invoked in the background isolate. When the user taps the notification, `FirebaseMessaging.onMessageOpenedApp` fires and calls `_handleVenueNavigation(message.data['venueId'])`.
- **Terminated (app closed):** The OS shows the notification. When the user taps it to launch the app, `PushNotificationService.initialize()` calls `await _messaging.getInitialMessage()`, extracts `data['venueId']`, and schedules `_handleVenueNavigation(initialVenueId)` inside `WidgetsBinding.instance.addPostFrameCallback` once the widget tree is mounted.
- **Deep-link Navigation (`_handleVenueNavigation`):** Fetches the `Venue` via `VenueRepository.fetchById(venueId)` and pushes `AppRoutes.venueBookings` using `AppRouter.navigatorKey.currentState?.pushNamed(...)`.

### End-to-End Notification Trigger Flow (Customer → Vendor)

There are currently **two** notification senders in the repository:

1. **Client-side sender (`apps/customer_app`):** When `BookingScreen`'s `BlocListener<BookingCubit, BookingState>` sees booking creation succeed, it calls `_notifyVendor()` → `FcmSenderService.notifyNewBooking(...)`. This loads `assets/firebase/service_account.json`, obtains an OAuth2 access token via `googleapis_auth`, fetches all tokens via `VendorTokenRepository.fetchTokens()`, posts to `https://fcm.googleapis.com/v1/projects/<projectId>/messages:send`, and deletes any token returning HTTP `404` or `UNREGISTERED`.
2. **Server-side Cloud Function (`functions/index.js`):** `notifyVendorOnBooking` uses `onDocumentCreated('bookings/{bookingId}', ...)` to read `vendorTokens` and `venues/{venueId}`, call `getMessaging().sendEachForMulticast(...)`, and delete unregistered/invalid tokens from `vendorTokens`. *(Note: If the Cloud Function is deployed alongside the client-side `FcmSenderService`, both will fire for each new booking.)*

---

## 16. Important Files Breakdown

> **Note:** For the 7 Cubits (`AuthCubit`, `CustomerCubit`, `CategoryCubit`, `VenueCubit`, `RoomCubit`, `TimeSlotCubit`, `BookingCubit`) and their full variable/method lists, see **Section 11**. This section covers the remaining core files: models, repositories, services, routers, screens, and key widgets.

### Shared Core (`packages/coworking_core`)

#### Models (`lib/src/features/*/data/models/`)
- **`category.dart` (`Category`)**: Holds `id`, `name`. Uses `fromDoc` and `toMap` for `'categories'`.
- **`venue.dart` (`Venue`)**: Holds `id`, `name`, `description`, `imageUrl`, `categoryId`, `latitude`, `longitude`. `fromDoc` safely reads nested `location['latitude']` and `location['longitude']` as `num?` and converts with `.toDouble() ?? 0.0` so integer/double mixes in Firestore never crash. `toMap()` omits `id` because Firestore stores it as the document key.
- **`room.dart` (`Room`)**: Holds `id`, `venueId`, `name`, `type` (`'Room'` / `'Workstation'`), `seatsNumber`.
- **`room_availability.dart` (`RoomAvailability`)**: Tracks `bookedSeats` vs `totalSeats` for a `(roomId, date, timeSlotId)` combination. Provides `formatDate(DateTime)` (`YYYY-MM-DD`) and `buildId(roomId, date, timeSlotId)` so every slot lookup hits a deterministic document ID (`O(1)` `doc.get()` without needing a query).
- **`time_slot.dart` (`TimeSlot`)**: Holds `id`, `startTime`, `endTime`, `label`.
- **`booking.dart` (`Booking`)**: Holds `id`, `customerId`, `venueId`, `roomId`, `bookingDate`, `timeSlotId`, `seatsBooked`, `status` (`'confirmed'` / `'cancelled'`), `createdAt`. Safely converts Firestore `Timestamp?` via `?.toDate()`.
- **`customer.dart` (`Customer`)**: Holds `id` (Auth UID), `firstName`, `lastName`, `email`, `phone`. Excludes passwords by design.

#### Repositories (`lib/src/features/*/data/repositories/`)
- **`category_repository.dart` (`CategoryRepository`)**: Standard CRUD (`create`, `fetchAll`, `fetchById`, `searchByName`, `update`, `delete`) on `'categories'`. `searchByName` fetches all documents and filters in Dart for case-insensitive matching.
- **`venue_repository.dart` (`VenueRepository`)**: Injects `FirebaseFirestore?` and `CloudinaryService?`. `create(Venue, {required XFile image})` uploads the image inside `runTransaction` and writes to `'venues'`. `update(Venue, {XFile? newImage})` uploads a replacement image only if `newImage != null`. `venuesStream()` exposes `snapshots().map((s) => s.docChanges)`.
- **`room_repository.dart` (`RoomRepository`)**: CRUD on `'rooms'` plus `fetchRoomsByVenue(venueId)`.
- **`room_availability_repository.dart` (`RoomAvailabilityRepository`)**: Reads/streams `'roomAvailability'` and exposes transaction-only helpers `reserveSeatsInTransaction(tx, ...)` and `releaseSeatsInTransaction(tx, ...)`. Requiring a `Transaction tx` parameter guarantees seat counters are never modified outside an atomic transaction.
- **`time_slot_repository.dart` (`TimeSlotRepository`)**: CRUD on `'timeSlots'` plus `seedDefaultTimeSlots()`, which uses a Firestore `WriteBatch` with fixed IDs (`slot_09_00`..`slot_17_00`) so calling it multiple times is idempotent.
- **`booking_repository.dart` (`BookingRepository`)**: Coordinates `_auth`, `_roomRepository`, and `_roomAvailabilityRepository` to run atomic `createBooking` and `cancelBooking` transactions, plus `fetchBookingsForCurrentCustomer`, `fetchBookingsByRoom`, `fetchBookingsByVenue`, `customerBookingsChangesStream`, and `venueBookingsChangesStream`.
- **`customer_repository.dart` (`CustomerRepository`)**: Reads/creates/updates `customers/{currentUser.uid}`, enforcing `_auth.currentUser != null`.

#### Shared Service (`lib/src/core/services/`)
- **`cloudinary_service.dart` (`CloudinaryService`)**: Validates image bytes `<= 5 MB`, sends an unsigned `http.MultipartRequest` (`POST`) with `upload_preset = 'venue_images'` to Cloudinary (`_cloudName = 'x7euanhl'`), and returns `secure_url`. Used instead of Firebase Storage so image hosting stays decoupled from Firebase billing/Storage rules.

---

### Customer App (`apps/customer_app/lib/`)

- **`app/router.dart` & `route_args.dart` (`AppRoutes`, `AppRouter`, `VenuesArgs`, `BookingArgs`)**: Centralizes named routes (`/`, `/venues`, `/venue`, `/rooms`, `/booking`), `navigatorKey`, and typed route arguments.
- **`core/theme/app_colors.dart` & `app_theme.dart`**: Defines the periwinkle/white-blue palette, `softShadow`/`strongShadow`, and `Plus Jakarta Sans` typography.
- **`core/services/fcm_sender_service.dart` (`FcmSenderService`)** & **`features/booking/data/repositories/vendor_token_repository.dart` (`VendorTokenRepository`)**: Reads `assets/firebase/service_account.json`, authenticates via `googleapis_auth`, queries `vendorTokens`, sends FCM HTTP v1 requests, and removes stale (`404` / `UNREGISTERED`) tokens. Wraps everything in `try/catch` so notification errors never break a confirmed booking.
- **`features/auth/data/repositories/auth_repository.dart` (`AuthRepository`)**: Wraps `FirebaseAuth` (`authStateChanges`, `currentUser`, `signIn`, `register`, `signOut`).
- **`features/auth/presentation/screens/auth_gate.dart` (`AuthGate`, `_AuthenticatedGate`)**: Root widget reacting to `AuthCubit` (`buildWhen` checks `status` and `user?.uid`). `_AuthenticatedGate` uses `Key: ValueKey(user.uid)` so switching users resets `_hasCheckedProfile` and re-fetches `CustomerCubit.fetchCustomerProfile()`.
- **`features/auth/presentation/screens/login_screen.dart` (`LoginScreen`)**, **`register_screen.dart` (`RegisterScreen`)**, **`complete_profile_screen.dart` (`CompleteProfileScreen`)**: Form-validated auth screens (`GlobalKey<FormState>`, `TextEditingController`, `FocusNode`, `BlocListener` for errors/navigation).
- **`features/home/presentation/screens/home_screen.dart` (`HomeScreen`)**: Hosts the `NavigationBar` switching between Explore (search bar + `CategoryCubit` `GridView` of `CategoryTile`s) and `MyBookingsView`.
- **`features/venues/presentation/screens/venues_screen.dart` (`VenuesScreen`)**: Creates a screen-scoped `BlocProvider<VenueCubit>` to display either category venues or search results (`VenueCard`) without overwriting other routes.
- **`features/venues/presentation/screens/venue_details_screen.dart` (`VenueDetailsScreen`)**: Displays `VenueImage`, resolves category name via `context.select<CategoryCubit, List<Category>>`, shows coordinates and description, and navigates to `RoomPlanScreen`.
- **`features/rooms/presentation/screens/room_plan_screen.dart` (`RoomPlanScreen`)**, **`room_plan.dart`**, **`room_table.dart`**: Creates a screen-scoped `RoomCubit` to fetch rooms for a venue. `RoomPlan` splits rooms into even/odd columns; `RoomTable` uses `LayoutBuilder` to draw proportional tables and left/right chairs (`ceil(n/2)` vs `floor(n/2)`).
- **`features/booking/presentation/screens/booking_screen.dart` (`BookingScreen`)**: Creates a screen-scoped `RoomCubit` for live slot availability. Combines `GuestStepper`, `DatePill`, and `TimeSlotPicker`/`TimeSlotChip` with `MultiBlocListener` (clearing selected slot if it becomes taken, handling booking success/error, triggering `_notifyVendor()`).
- **`features/booking/presentation/widgets/my_bookings_view.dart` (`MyBookingsView`)** & **`booking_card.dart`**: Streams customer bookings (`BookingCubit.watchCustomerBookings()`), watches `VenueCubit`/`RoomCubit`/`TimeSlotCubit` to map IDs to names, sorts newest first, and handles cancellation via `BlocConsumer`.

---

### Vendor App (`apps/vendor_app/lib/`)

- **`app/router.dart` & `route_args.dart` (`AppRoutes`, `AppRouter`, `CategoryVenuesArgs`)**: Routes `/`, `/venues`, `/venues/add`, `/venues/bookings`, plus `AppRouter.navigatorKey` used by push notification navigation.
- **`core/services/push_notification_service.dart` (`PushNotificationService`, `firebaseMessagingBackgroundHandler`)**: Manages FCM permissions, `vendor_bookings` channel, `vendorTokens/{token}` storage/refresh, foreground `flutter_local_notifications`, and deep-linking notification taps to `VenueBookingsScreen`.
- **`features/categories/presentation/screens/vendor_categories_screen.dart` (`VendorCategoriesScreen`)**, **`add_category_sheet.dart`**, **`category_tile.dart`**: Lists categories with a 400ms debounced `Timer` search, modal bottom sheet for add/edit, and delete confirmation dialog.
- **`features/venues/presentation/screens/vendor_venues_screen.dart` (`VendorVenuesScreen`)**: Fetches category venues (`VenueCubit`) and all rooms (`RoomCubit`) to display `VenueCard`s with room count labels.
- **`features/venues/presentation/screens/add_venue_screen.dart` (`AddVenueScreen`)**: Multi-section form integrating `VenueImagePicker` (image stored in `VenueCubit.state.selectedImage`), `LocationCaptureTile` (`geolocator` permissions + GPS coordinates), `RoomEditor` (dynamic `RoomDraft` list, 1–6 seats each), and `TimeSlotsPreview` (`ensureDefaultTimeSlots()`). Saves the venue first via `VenueCubit.createVenue`, then loops to save each room via `RoomCubit.createRoom`.
- **`features/bookings/presentation/screens/venue_bookings_screen.dart` (`VenueBookingsScreen`)**, **`date_selector.dart`**, **`room_slot_row.dart`**: Combines `RoomCubit`, `BookingCubit.watchVenueBookings()`, and `TimeSlotCubit` to display a live room-by-slot schedule grid (white = Free, marigold = Booked with seat count) for any selected date.

### Backend Cloud Function (`functions/index.js`)
- **`notifyVendorOnBooking`**: `onDocumentCreated('bookings/{bookingId}', ...)` trigger using `firebase-admin` (`getFirestore`, `getMessaging`) to fetch `vendorTokens` and `venues/{venueId}`, send multicast notifications on channel `vendor_bookings`, and delete invalid/unregistered tokens.

---

## 17. Complete Execution Flows

### 1. Application Startup
- **Customer App:** `main()` → `Firebase.initializeApp()` → creates `MultiBlocProvider` (7 Cubits) → renders `MyApp` → `home: AuthGate()`.
- **Vendor App:** `main()` → `Firebase.initializeApp()` → registers `firebaseMessagingBackgroundHandler` → `PushNotificationService().initialize()` (permissions, local notification channel, saves token to `vendorTokens`, checks `getInitialMessage()`) → creates `MultiBlocProvider` (6 Cubits) → renders `MyApp` → `initialRoute: '/'` (`VendorCategoriesScreen`).

### 2. Authentication Restoration (Customer App)
1. `AuthCubit` constructor listens to `AuthRepository.authStateChanges` (`_auth.authStateChanges()`).
2. Initially `AuthState.status == AuthStatus.unknown` → `AuthGate` renders a spinner.
3. Firebase Auth restores the local cached session and emits `User?`.
4. If `User == null` → `AuthCubit` emits `AuthStatus.unauthenticated` → `AuthGate` renders `LoginScreen`.
5. If `User != null` → `AuthCubit` emits `AuthStatus.authenticated` → `AuthGate` mounts `_AuthenticatedGate` → `initState` calls `CustomerCubit.fetchCustomerProfile()` → `CustomerRepository` reads `customers/{uid}` → if found, `HomeScreen` renders; if `null`, `CompleteProfileScreen` renders.

### 3. Login & Registration (Customer App)
- **Login:** User submits form in `LoginScreen` → `_formKey.currentState?.validate()` → `AuthCubit.signIn()` → `AuthRepository.signIn()` → `signInWithEmailAndPassword` → on error, `AuthCubit` maps `FirebaseAuthException.code` and `LoginScreen`'s `BlocListener` shows a `SnackBar`; on success, `authStateChanges` emits `User` and `AuthGate` transitions to `_AuthenticatedGate` → `HomeScreen`.
- **Registration:** User submits `RegisterScreen` → `AuthCubit.register()` → `AuthRepository.register()` creates Auth user → `CustomerRepository.createCustomerProfile()` writes `customers/{uid}` → `AuthCubit` emits `AuthStatus.authenticated` → `RegisterScreen`'s `BlocListener` calls `Navigator.popUntil((r) => r.isFirst)` revealing `AuthGate` → `HomeScreen`.

### 4. Fetching Firestore Data (`HomeScreen` & `RoomPlanScreen`)
- `HomeScreen.initState` → `CategoryCubit.fetchCategories()` → `CategoryRepository.fetchAll()` (`_col.get()`) → `Category.fromDoc` → emits `CategoryState(categories: ...)` → `GridView.builder` displays `CategoryTile`s.
- Tapping a venue's **Choose a room** button opens `RoomPlanScreen` → creates screen-scoped `RoomCubit` → `fetchRoomsByVenue(venue.id)` → `RoomRepository.fetchRoomsByVenue` (`where('venueId', isEqualTo: venueId).get()`) → `RoomPlan` renders `RoomTable` widgets.

### 5. Real-Time Updates (`BookingScreen` & `VenueBookingsScreen`)
- **Slot Availability (`BookingScreen`):** `RoomCubit.watchRoomAvailability(roomId, date)` → `RoomAvailabilityRepository.watchAvailabilityForRoomDate()` (`.where('roomId', ...).where('date', ...).snapshots()`) → `RoomCubit` emits `availabilities` → `BookingScreen`'s `BlocListener` clears `_selectedSlotId` if taken, and `TimeSlotPicker` grays out booked chips live.
- **Bookings (`MyBookingsView` / `VenueBookingsScreen`):** `BookingCubit.watchCustomerBookings()` / `watchVenueBookings(venueId)` → `BookingRepository` `.snapshots().map((s) => s.docChanges)` → `_subscribeToBookingChanges` applies `added`/`modified`/`removed` deltas → UI rebuilds immediately when a booking is created or cancelled.

### 6. Searching and Filtering
- **Customer Explore Search:** Typing in `AppSearchField` on `HomeScreen` and submitting calls `Navigator.pushNamed(AppRoutes.venues, arguments: VenuesArgs(searchQuery: trimmed))` → `VenuesScreen` creates a screen-scoped `VenueCubit` and calls `searchVenues(query)` → `VenueRepository.searchByName` fetches `'venues'` and filters `.name.toLowerCase().contains(...)`.
- **Customer Category Filter:** Tapping `CategoryTile` pushes `VenuesScreen` with `VenuesArgs(categoryId, categoryName)` → `VenueCubit.fetchVenuesByCategory(categoryId)` → Firestore `.where('categoryId', isEqualTo: categoryId).get()`.
- **Vendor Debounced Category Search:** Typing in `VendorCategoriesScreen` resets a 400ms `Timer` (`_searchDebounce`) before calling `CategoryCubit.searchCategories(query)` → `CategoryRepository.searchByName`.

### 7. Booking & Reservation Operations
- **Create Booking:** User picks `_guests`, `_selectedDate`, `_selectedSlotId` in `BookingScreen` → `_submitBooking()` → `BookingCubit.createBooking()` → `BookingRepository.createBooking()` validates auth & `seatsBooked` (1–6), fetches `Room`, runs `runTransaction`:
  1. `RoomAvailabilityRepository.reserveSeatsInTransaction` verifies `bookedSeats == 0` and `seatsToBook <= totalSeats`, then sets/updates `roomAvailability/{roomId}_{YYYY-MM-DD}_{timeSlotId}`.
  2. Writes `bookings/{newId}` with `status: 'confirmed'` and `serverTimestamp()`.
  3. On completion, `BookingScreen` triggers `FcmSenderService.notifyNewBooking` and shows the confirmation dialog.
- **Cancel Booking:** User confirms dialog in `MyBookingsView` → `BookingCubit.cancelBooking(id)` → `BookingRepository.cancelBooking(id)` runs `runTransaction`: skips if already `'cancelled'`, calls `releaseSeatsInTransaction` (`bookedSeats: 0`), updates `bookings/{id}` to `status: 'cancelled'`.

### 8. Vendor Venue & Room Creation
1. In `AddVenueScreen`, vendor fills name/description, picks image via `VenueImagePicker` (`VenueCubit.selectImage`), captures GPS via `LocationCaptureTile` (`Geolocator.getCurrentPosition`), adds rooms in `RoomEditor`, and views seeded slots in `TimeSlotsPreview`.
2. `_submit()` calls `VenueCubit.createVenue(venue)` → `VenueRepository.create` uploads image via `CloudinaryService.uploadVenueImage` and writes `'venues'` doc inside `runTransaction`.
3. Using the returned `venue.id`, `AddVenueScreen` loops over `_rooms` and calls `RoomCubit.createRoom(room)` for each room, then pops back to `VendorVenuesScreen`.

### 9. Push Notification Handling (Vendor App)
1. **Trigger:** Either `FcmSenderService.notifyNewBooking` (`customer_app`) or `notifyVendorOnBooking` (`functions/index.js`) sends an FCM message with `data: { venueId }` and Android channel `vendor_bookings` to tokens in `vendorTokens`.
2. **Delivery:**
   - Foreground: `FirebaseMessaging.onMessage` → `_showForegroundNotification` → `flutter_local_notifications.show(payload: venueId)` → tap fires `onDidReceiveNotificationResponse`.
   - Background: OS shows notification; tap fires `FirebaseMessaging.onMessageOpenedApp`.
   - Terminated: OS shows notification; launch checks `_messaging.getInitialMessage()`.
3. **Navigation:** `_handleVenueNavigation(venueId)` calls `VenueRepository.fetchById(venueId)` and pushes `AppRoutes.venueBookings` via `AppRouter.navigatorKey`.

### 10. Logout (Customer App)
User taps the sign-out icon in `HomeScreen` (or **Sign out** in `CompleteProfileScreen`) → `AuthCubit.signOut()` → `AuthRepository.signOut()` (`_auth.signOut()`) → `authStateChanges` emits `null` → `AuthCubit` emits `AuthStatus.unauthenticated` (`clearUser: true`) → `AuthGate` immediately switches back to `LoginScreen`.

---

## 18. Important Technical Comparisons

| Comparison | Key Difference | What Our Project Uses & Why |
| :--- | :--- | :--- |
| **`StatelessWidget` vs `StatefulWidget`** | `StatelessWidget` has no mutable `State` object; `StatefulWidget` owns a persistent `State` across rebuilds. | `StatelessWidget` for pure display cards (`VenueCard`, `RoomTable`, `BookingCard`); `StatefulWidget` when owning controllers, timers, or local form selections (`LoginScreen`, `BookingScreen`, `AddVenueScreen`). |
| **`setState()` vs `Cubit`** | `setState()` triggers local rebuilds inside one widget; `Cubit` manages shared/async feature state outside the UI tree. | `setState()` for UI-only state (`_obscurePassword`, `_currentIndex`, `_selectedSlotId`); `Cubit` for all Firebase/Cloudinary data and auth state. |
| **`Cubit` vs `Bloc`** | `Bloc` uses Event classes + `add(Event)` + `on<Event>`; `Cubit` exposes direct methods + `emit()`. | **Cubit** everywhere (`flutter_bloc`), avoiding Event-class boilerplate for direct CRUD and stream actions. |
| **`context.read()` vs `context.watch()`** | `read()` fetches the Cubit once without listening; `watch()` subscribes `build()` to rebuild on state changes. | `read()` in `initState` and button callbacks (`onPressed`); `watch()` (and `select()`) inside `build()` (e.g., `MyBookingsView` reading `VenueCubit`, `RoomCubit`, `TimeSlotCubit`). |
| **`BlocBuilder` vs `BlocListener`** | `BlocBuilder` returns a widget on state change; `BlocListener` runs side effects once (snackbars, dialogs, navigation). | `BlocBuilder` for rendering UI, `BlocListener` for errors/navigation (`LoginScreen`, `BookingScreen`), and `BlocConsumer` when one widget needs both (`MyBookingsView`). |
| **`Future` vs `Stream`** | `Future` completes once with one value/error; `Stream` emits multiple events over time. | `Future` for one-time reads/writes (`fetchAll`, `createBooking`); `Stream` for auth state (`authStateChanges`) and live Firestore updates. |
| **`get()` vs `snapshots()`** | `get()` fetches data once (`Future<Snapshot>`); `snapshots()` opens a real-time listener (`Stream<Snapshot>`). | `get()` for categories, venue details, and room lists; `snapshots()` for room slot availability, customer bookings, and vendor venue bookings. |
| **`snap.docs` vs `snap.docChanges`** | `snap.docs` returns all matching docs on every snapshot; `snap.docChanges` returns only docs added/modified/removed since the last snapshot. | **`docChanges`** in `VenueCubit.watchVenues()` and `BookingCubit._subscribeToBookingChanges()` so unchanged models are not re-parsed on every update. |
| **Push (FCM) vs Local Notifications** | FCM delivers remote messages from servers; `flutter_local_notifications` displays native notifications locally on the device. | **Both together** in `vendor_app`: FCM delivers remote alerts when backgrounded/terminated and triggers `onMessage` in foreground, where `flutter_local_notifications` renders the banner. |
| **Repository vs Service** | Repositories abstract CRUD/queries for a specific domain collection/model; Services encapsulate external SDK/API mechanics. | Repositories for Firestore collections & Auth (`BookingRepository`, `AuthRepository`); Services for Cloudinary HTTP uploads (`CloudinaryService`), FCM HTTP v1 (`FcmSenderService`), and notification setup (`PushNotificationService`). |

---

## 19. Teaching Assistant Questions & Answers

### Flutter & Dart

**Q1. Why does `main()` call `WidgetsFlutterBinding.ensureInitialized()` before `Firebase.initializeApp()`?**
Because `Firebase.initializeApp()` uses asynchronous platform channels to talk to native Android/iOS code. Calling `ensureInitialized()` ensures Flutter's binding and platform channels are ready before `runApp()` is called.

**Q2. Why do screens like `HomeScreen`, `BookingScreen`, and `MyBookingsView` wrap `context.read<...>()` inside `WidgetsBinding.instance.addPostFrameCallback` in `initState()`?**
`initState()` runs before the first `build()` finishes. Calling a Cubit method that synchronously calls `emit(isLoading: true)` during `initState()` can conflict with an ongoing build phase. `addPostFrameCallback` waits until the first frame completes and then checks `if (!mounted) return;` before triggering the Cubit.

**Q3. Why do we check `if (!mounted) return;` after `await` calls like `showDatePicker` or `Geolocator.getCurrentPosition()`?**
While awaiting an async operation, the user could press Back and dispose the widget. Using `setState()`, `context.read()`, or `Navigator` on an unmounted `State` throws a runtime error, so checking `mounted` guards against acting on a disposed widget.

**Q4. What would happen if we forgot to dispose `TextEditingController`, `FocusNode`, or `Timer` in `dispose()`?**
They stay in memory listening for changes or holding timers even after the screen closes (a memory leak), and an active `Timer` (like `_searchDebounce` in `VendorCategoriesScreen`) could fire after the screen is gone.

**Q5. Why do models use `factory Model.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc)` instead of reading `Map` keys inside widgets?**
Using `fromDoc` keeps Firestore field names, `Timestamp` conversions, and null defaults (`??`) in one place at the data boundary. If a Firestore field changes, we update one model file rather than hunting through UI screens.

**Q6. What is the difference between `final` and `const` in Dart, and why does it matter in `build()`?**
`const` values (like `const SizedBox(height: 12)`) are created once at compile time and reused across rebuilds. `final` variables are assigned once at runtime (like `final textTheme = Theme.of(context).textTheme;`). Using `const` widgets reduces object allocation during UI rebuilds.

**Q7. Why does `RoomTable` use `LayoutBuilder` and how does it size the table and chairs?**
`RoomTable` needs the actual available column width (`constraints.maxWidth`) to compute a proportional `tableWidth = max(48, maxWidth - 24)` (reserving 24px for the 8px chairs + 4px gaps on each side). It splits `room.seatsNumber` into `(seats + 1) ~/ 2` left chairs and `seats ~/ 2` right chairs and scales `tableHeight` based on `maxSideSeats`.

**Q8. Why does `AppRouter` have a `GlobalKey<NavigatorState> navigatorKey`?**
`PushNotificationService` handles notification taps outside the widget tree where no `BuildContext` exists. Passing `AppRouter.navigatorKey` to `MaterialApp` lets `PushNotificationService._handleVenueNavigation` call `AppRouter.navigatorKey.currentState?.pushNamed(...)` from anywhere.

---

### Architecture

**Q9. Why is `packages/coworking_core` a separate package instead of putting files inside `customer_app` or `vendor_app`?**
Both apps share the exact same Firestore collections, models (`Venue`, `Room`, `Booking`, `TimeSlot`, `Category`, `Customer`), repositories, and Cubits. A shared local package prevents duplicating business logic and ensures both apps serialize/deserialize Firestore documents identically.

**Q10. Why do `VenuesScreen`, `RoomPlanScreen`, and `BookingScreen` create their own `BlocProvider` instead of always using the root Cubits from `main.dart`?**
To isolate screen state. For example, if `VenuesScreen` reused the root `VenueCubit`, searching venues in one screen or navigating between categories would overwrite the list held by another route (or `MyBookingsView` needing all venues to resolve booking venue names).

**Q11. Why do repositories accept optional dependencies in their constructors (e.g., `FirebaseFirestore? firestore`)?**
Constructor dependency injection lets production code omit arguments (defaulting to `FirebaseFirestore.instance`) while allowing unit tests to inject fake/mock Firestore or Auth instances without modifying the repository code.

**Q12. What is the difference between `VenueRepository` and `CloudinaryService`?**
`CloudinaryService` is a pure technical service for HTTP multipart image uploads. `VenueRepository` is a domain repository for the `'venues'` Firestore collection that coordinates `CloudinaryService` during `create()` and `update()`.

---

### Cubit & State Management

**Q13. Why did this project choose `Cubit` instead of full `Bloc` or `setState()` everywhere?**
`setState()` cannot easily share auth or Firestore state across unrelated screens and mixes Firebase logic into UI code. `Cubit` gives clean separation of concerns (UI → Cubit → Repository) without `Bloc`'s extra Event classes and `on<Event>` mapping boilerplate.

**Q14. Why do all state classes extend `Equatable`?**
`Equatable` overrides `==` and `hashCode` using `props`. When a Cubit emits a new state whose properties match the current state by value, `flutter_bloc` skips unnecessary widget rebuilds.

**Q15. Why does `copyWith()` preserve existing lists (e.g., `venues: venues ?? this.venues`) when emitting `isLoading: true`?**
So existing data stays visible on screen during refreshes or mutations instead of flashing a blank screen or spinner over already-loaded items.

**Q16. Why does `BookingState.copyWith` use `errorMessage: errorMessage` instead of `errorMessage ?? this.errorMessage`?**
So any new operation (`emit(state.copyWith(isLoading: true))`) automatically clears the previous `errorMessage` back to `null` unless a new error string is explicitly passed. (`VenueState` and `TimeSlotState` achieve the same via an explicit `clearError: true` flag.)

**Q17. What happens if you call `context.watch<BookingCubit>()` inside an `onPressed` callback?**
`flutter_bloc` / `provider` throws an exception because `watch()` registers the widget's `build()` to rebuild on changes, which is invalid inside an event handler. Callbacks must use `context.read<BookingCubit>()` for one-time method calls.

**Q18. Why does `MyBookingsView` use `BlocConsumer<BookingCubit, BookingState>` while `LoginScreen` uses `BlocListener` + `BlocBuilder` separately?**
In `MyBookingsView`, the same widget both renders the bookings list (`builder`) and displays the `"Booking cancelled"` / error snackbar (`listener`) from `BookingCubit`, so `BlocConsumer` combines both cleanly. `LoginScreen` only needs to rebuild the small `FilledButton` and `TextButton` for `isLoading` (using `buildWhen`), while listening for errors at the top of the screen.

**Q19. What is the purpose of `close()` in `BookingCubit`, `VenueCubit`, `RoomCubit`, and `AuthCubit`?**
Those Cubits hold active `StreamSubscription`s. Overriding `close()` cancels the subscriptions when the `BlocProvider` disposes the Cubit, preventing memory leaks and preventing stream callbacks from calling `emit()` on a closed Cubit.

---

### Firebase Authentication

**Q20. How does `customer_app` restore the user's session when reopened without asking them to log in again?**
Firebase Auth persists credentials locally on the device. On startup, `AuthCubit` listens to `authStateChanges()`, which automatically emits the restored `User` once Firebase finishes initializing, causing `AuthGate` to transition from `AuthStatus.unknown` directly to `AuthStatus.authenticated`.

**Q21. Why are customer details (`firstName`, `lastName`, `phone`) stored in `customers/{uid}` instead of only using Firebase Auth?**
Firebase Auth only manages credentials (email/password) and basic auth metadata. Storing a Firestore document at `customers/{uid}` (keyed by the Auth UID) lets the app store custom profile fields cleanly without ever storing passwords in Firestore.

**Q22. What problem does `CompleteProfileScreen` solve?**
If `createUserWithEmailAndPassword` succeeds during registration, the user is signed in to Firebase Auth, but if the subsequent Firestore write to `customers/{uid}` fails (e.g., network drop), the user would be stuck authenticated without a profile. `_AuthenticatedGate` detects `customerState.customer == null` and routes them to `CompleteProfileScreen` to finish saving their profile (or sign out).

---

### Cloud Firestore

**Q23. Why does `RoomAvailability` use `{roomId}_{YYYY-MM-DD}_{timeSlotId}` as its document ID instead of an auto-generated ID?**
A deterministic ID lets `BookingRepository` and `RoomAvailabilityRepository` point directly to `_col.doc(availId)` inside a Firestore transaction (`tx.get(availRef)`), without running a query—which Firestore transactions cannot easily lock for non-existent documents.

**Q24. How does `BookingRepository.createBooking()` prevent two customers from booking the same room and time slot at the exact same moment?**
It uses `_firestore.runTransaction`. Inside the transaction, `reserveSeatsInTransaction` reads `roomAvailability/{availId}` via `tx.get`. If two users submit simultaneously, Firestore detects the concurrent read/write on `availRef`, retries the second transaction, and the second attempt sees `bookedSeats > 0` and throws `'This time slot is already booked.'`.

**Q25. Explain a limitation of the current `reserveSeatsInTransaction` logic.**
Currently, if `bookedSeats > 0` for a room, date, and slot, the transaction rejects any additional booking even if `bookedSeats < totalSeats` (meaning a 6-seat room booked by 2 guests locks all 6 seats for that slot).

**Q26. When `BookingCubit.watchVenueBookings()` is active and one new booking is added, does Firestore re-send the whole collection to our Cubit?**
No—`snap.docChanges` emits only the single `DocumentChange` with `DocumentChangeType.added`. Because `isInitialSnapshot` is `false` after the first snapshot, `_subscribeToBookingChanges` only parses that one new `Booking` and appends it to a copy of `state.bookings`.

**Q27. Why do `CategoryRepository.searchByName` and `VenueRepository.searchByName` fetch all documents and filter in Dart instead of using `.where()`?**
Cloud Firestore does not natively support case-insensitive substring (`contains`) queries. Fetching the collection and filtering with `.toLowerCase().contains(trimmed)` works for a small college-project dataset, though larger production datasets would require search indexing (e.g., Algolia/Typesense) or prefix queries.

**Q28. How does `TimeSlotRepository.seedDefaultTimeSlots()` avoid creating duplicate time slots?**
It uses a `WriteBatch` writing to fixed document IDs (`slot_09_00`, `slot_11_00`, `slot_13_00`, `slot_15_00`, `slot_17_00`) with `batch.set(...)`, and `TimeSlotCubit.ensureDefaultTimeSlots()` only seeds if `fetchAll()` returns empty.

---

### Push Notifications & Services

**Q29. Why does `vendor_app` use `flutter_local_notifications` in addition to `firebase_messaging`?**
On Android and iOS, FCM does not automatically display a visual notification banner when the app is in the **foreground**. `PushNotificationService` listens to `FirebaseMessaging.onMessage` and uses `flutter_local_notifications` to display the banner and attach the `venueId` payload for tap handling.

**Q30. How does tapping a notification open the exact venue's schedule (`VenueBookingsScreen`) in all three app states?**
- **Foreground:** `onDidReceiveNotificationResponse` reads `response.payload` (`venueId`).
- **Background:** `FirebaseMessaging.onMessageOpenedApp` reads `message.data['venueId']`.
- **Terminated:** `getInitialMessage()` reads `data['venueId']` on launch after the first frame.
All three call `_handleVenueNavigation(venueId)`, which fetches the `Venue` from Firestore and pushes `AppRoutes.venueBookings` using `AppRouter.navigatorKey`.

**Q31. Why are both `FcmSenderService` (in `customer_app`) and `notifyVendorOnBooking` (in `functions/index.js`) present, and what is the trade-off?**
`FcmSenderService` was written as a client-side workaround (useful if Cloud Functions are not deployed on a Blaze plan), whereas `functions/index.js` is the secure server-side trigger. Having a service-account JSON bundled in `customer_app` assets is unsafe for production and, if the Cloud Function is also deployed, both will trigger and send duplicate notifications for every booking.

**Q32. What happens to invalid or uninstalled vendor device tokens in `vendorTokens`?**
Both `FcmSenderService` and `functions/index.js` inspect FCM responses for `UNREGISTERED` / `messaging/registration-token-not-registered` / `invalid-registration-token` (or HTTP `404`) and automatically delete the stale token document from `vendorTokens`.

---

## 20. Project Verification & Known Gaps

A cross-check of this guide against the repository confirms all models, repositories, Cubits, states, screens, widgets, services, and `functions/index.js` are documented accurately without inventing features. Note the following **incomplete or unimplemented features** present in the current codebase (useful to clarify if asked during review):

1. **No Vendor Authentication:** `vendor_app` includes `firebase_auth` in `pubspec.yaml` but has no login screen or auth gate, and `Venue` has no `vendorId` ownership field.
2. **No Edit/Delete UI for Venues or Rooms:** `VenueRepository`/`VenueCubit` and `RoomRepository`/`RoomCubit` implement `update` and `delete` (and `VenueImagePicker` supports `existingImageUrl`), but `vendor_app` only exposes `AddVenueScreen`.
3. **No Customer Profile Edit UI:** `CustomerCubit.updateCustomerProfile` exists in `coworking_core`, but `customer_app` has no profile settings screen.
4. **No TimeSlot Management UI & Hardcoded `Room.type`:** `TimeSlotCubit` supports full CRUD, yet only the 5 default seeded slots are shown; `AddVenueScreen` hardcodes `type: 'Room'` when saving rooms.
5. **Broadcast Vendor Notifications:** `vendorTokens` is not tied to specific vendors or venues, so all registered vendor devices receive alerts for every booking.
6. **Minimal Automated Tests & No Versioned `firestore.rules`:** Only `apps/vendor_app/test/widget_test.dart` exists, and Firestore security rules are not stored in the repository.
