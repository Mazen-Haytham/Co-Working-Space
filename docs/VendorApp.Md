# Vendor App UI — Unified Implementation Plan

## Goal Description

Build the **Vendor App UI** (no authentication) on top of the existing Cubit + Firebase + Cloudinary codebase, using:
- **Colors**: Mist `#EEF2F0` background, White `#FFFFFF` surfaces, Spruce `#14342E` primary, Slate `#1E2A2B` text, Stone `#CBD5D1` borders/dividers, Marigold `#F2B32C` accent for booked slots, Brick `#B4443A` errors.
- **Typography**: `Bricolage Grotesque` (display, headline, title) and `Figtree` (body, label) via `google_fonts`, clear scale (`28 / 22 / 18 / 16 / 14`), body line length under 80 characters.
- **Style**: Flat style, `BorderRadius.circular(12)` everywhere, no gradients.
- **Navigation**: Plain `Navigator.push` / `Navigator.pop` (no routing package).
- **Rule**: Strict **max 3 files per batch**, stop and wait for review after each batch.

---

## Already Implemented (Removed from Pending Batches)

- `image_picker: ^1.2.4` and `http: ^1.6.0` in [pubspec.yaml](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/pubspec.yaml)
- **Cloudinary image upload** (replaces Firebase Storage): [cloudinary_service.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/core/services/cloudinary_service.dart), [venue_repository.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/venues/data/repositories/venue_repository.dart), [venue_cubit.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/venues/logic/venue_cubit.dart), [venue_state.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/venues/logic/venue_state.dart), and [venue_image_picker.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/venues/presentation/widgets/venue_image_picker.dart)
- **Categories CRUD**: `CategoryCubit` already has `fetchCategories`, `createCategory`, `updateCategory`, `deleteCategory`
- **Rooms CRUD & Availability**: `RoomCubit` already has `createRoom`, `fetchRoomsByVenue`, `fetchRoomAvailability`, `watchRoomAvailability`
- **Venue Bookings Stream**: `BookingRepository` and `BookingCubit` already have `fetchBookingsByVenue` and `watchVenueBookings(venueId)`

---

## Design Decisions & Explanations

### Why `fetchCategories()` instead of `watchCategories()`?
[CategoryRepository](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/categories/data/repositories/category_repository.dart) and [CategoryCubit](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/categories/logic/category_cubit.dart) use one-time `fetchCategories()` (`.get()`). Because `CategoryCubit` already updates `state.categories` locally whenever `createCategory`, `updateCategory`, or `deleteCategory` succeeds, `fetchCategories()` is sufficient without Firestore streaming.

---

## Proposed Batches (Max 3 Files Each)

### Batch 1 — Add `google_fonts` (1 file)
- #### [MODIFY] [pubspec.yaml](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/pubspec.yaml)
  Add `google_fonts` for `Bricolage Grotesque` and `Figtree`. Run `flutter pub get` and stop for review.

---

### Batch 2 — Core Theme & `main.dart` (3 files)
- #### [NEW] `lib/core/theme/app_colors.dart`
  `AppColors` with the 7 palette colors as `static const`.
- #### [NEW] `lib/core/theme/app_theme.dart`
  `AppTheme.light` (`ThemeData` with Spruce `ColorScheme`, Mist scaffold background, `GoogleFonts` text theme on `28 / 22 / 18 / 16 / 14` scale, `InputDecorationTheme` with white fill / Stone border / Spruce focus / radius `12`, filled & outlined button themes with min height `52` and radius `12`, flat `AppBar` on Mist with `0` elevation).
- #### [MODIFY] [main.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/main.dart)
  Only add `theme: AppTheme.light` (no other changes).

---

### Batch 3 — Shared Reusable Widgets (3 files)
- #### [NEW] `lib/shared/widgets/app_primary_button.dart`
  `label`, `onPressed`, `isLoading` (disables itself while loading; action-verb labels like `"Save venue"`).
- #### [NEW] `lib/shared/widgets/empty_state.dart`
  `title`, `message`, optional `actionLabel` and `onAction`.
- #### [NEW] `lib/shared/widgets/error_state.dart`
  `message`, `onRetry`.
  *(All `const` constructors, `required` params, zero Cubit dependencies.)*

---

### Batch 4A — Category Search by Name (2 files)
- #### [MODIFY] [category_repository.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/categories/data/repositories/category_repository.dart)
  Add `searchByName(String query)`: fetches categories and filters case-insensitively by `name` (more forgiving than Firestore's case-sensitive prefix query for a small collection).
- #### [MODIFY] [category_cubit.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/categories/logic/category_cubit.dart)
  Add `searchCategories(String query)` calling `_categoryRepository.searchByName(query)` (or `fetchCategories()` when `query.trim().isEmpty`).

---

### Batch 4B — Vendor Home: Categories UI (3 files)
- #### [NEW] `lib/features/categories/presentation/screens/vendor_categories_screen.dart`
  Fetches/watches categories in `initState` via `context.read<CategoryCubit>()`, includes a search bar wired to `searchCategories(query)`, renders loading/empty/error/success with `BlocBuilder`, and shows add/edit/remove feedback via `BlocListener` + `SnackBar`.
- #### [NEW] `lib/features/categories/presentation/widgets/category_tile.dart`
  Displays category name with **Edit** (opens sheet pre-filled to rename via `CategoryCubit.updateCategory(id, name)`) and **Delete** (confirmation dialog `"Remove Podcast Studios?"` -> `deleteCategory(id)`).
- #### [NEW] `lib/features/categories/presentation/widgets/add_category_sheet.dart`
  Bottom sheet with `Form`, one validated text field, and `"Add category"` / `"Save changes"` button (supports both creating a new category and editing an existing category's name).

---

### Batch 5 — Vendor Venues List (3 files)
- #### [NEW] `lib/features/venues/presentation/widgets/venue_card.dart`
  Flat white card (radius `12`, Stone border) showing venue name, `Image.network` with placeholder & `errorBuilder`, and room count.
- #### [NEW] `lib/features/venues/presentation/screens/vendor_venues_screen.dart`
  Lists venues for `categoryId` + `categoryName` using `ListView.builder` (loading/empty/error/success) with an `"Add venue"` FAB (temporary no-op TODO until Batch 9).
- #### [MODIFY] `lib/features/categories/presentation/screens/vendor_categories_screen.dart`
  Tapping a category pushes `VendorVenuesScreen` via `Navigator.push`.

---

### Batch 6 — Add `geolocator` (1 file)
- #### [MODIFY] [pubspec.yaml](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/pubspec.yaml)
  Add `geolocator` (`image_picker` is already installed). Run `flutter pub get` and stop for review.

---

### Batch 7 — Platform Permissions (2 files)
- #### [MODIFY] `android/app/src/main/AndroidManifest.xml`
  Add location and camera permissions.
- #### [MODIFY] `ios/Runner/Info.plist`
  Add `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, and `NSLocationWhenInUseUsageDescription`.

---

### Batch 8 — Venue Form Widgets (3 files)
- #### [MODIFY] [venue_image_picker.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/venues/presentation/widgets/venue_image_picker.dart)
  Update into a 16:9 box that opens a bottom sheet (`"Take photo"` / `"Choose from gallery"`) while keeping `VenueCubit` integration.
- #### [NEW] `lib/features/venues/presentation/widgets/location_capture_tile.dart`
  Shows `"Location not captured"` or lat/long; `"Use my location"` button requests permission via `geolocator`, handles denied / permanently denied / disabled service errors, and returns `(lat, lng)` via callback.
- #### [NEW] `lib/features/venues/presentation/widgets/room_editor.dart`
  Editable list of rooms (name field + seat stepper clamped `1–6`), `"Add room"` and remove-room actions, controllers created & disposed in `State`.

---

### Batch 9A — Seed Fixed Time Slots in Firestore (2 files)
- #### [MODIFY] [time_slot_repository.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/time_slots/data/repositories/time_slot_repository.dart)
  Add `seedDefaultTimeSlots()` using deterministic document IDs (`slot_09_00`, `slot_11_00`, `slot_13_00`, `slot_15_00`, `slot_17_00`) for the 5 fixed 2-hour slots (`09:00–11:00`, `11:00–13:00`, `13:00–15:00`, `15:00–17:00`, `17:00–19:00`, labels `09:00`–`17:00`). Using `doc(id).set(..., SetOptions(merge: true))` or checking if `_col.limit(1).get()` is empty ensures seeding is idempotent and never duplicates slots.
- #### [MODIFY] [time_slot_cubit.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/time_slots/logic/time_slot_cubit.dart)
  Add `ensureDefaultTimeSlots()` which calls `seedDefaultTimeSlots()` if `fetchAll()` is empty and updates `state.timeSlots`.

---

### Batch 9B — Add Venue Screen & Time Slots Preview (3 files)
- #### [NEW] `lib/features/venues/presentation/widgets/time_slots_preview.dart`
  Read-only chips showing the 5 fixed slots (`09:00`, `11:00`, `13:00`, `15:00`, `17:00`) from `TimeSlotCubit` (calling `ensureDefaultTimeSlots()` if empty).
- #### [NEW] `lib/features/venues/presentation/screens/add_venue_screen.dart`
  **Detailed breakdown of `add_venue_screen.dart`:**
  - **Local State (`State<AddVenueScreen>`)**:
    - `GlobalKey<FormState> _formKey` for coordinated field validation.
    - `TextEditingController _nameController` and `_descriptionController` (created in `State`, disposed in `dispose()`).
    - `double? _latitude` and `double? _longitude` updated by `LocationCaptureTile`.
    - `List<RoomDraft> _rooms` (name + seats) managed via `RoomEditor`.
  - **UI Composition (SingleChildScrollView -> Form)**:
    1. **Name & Description** (`TextFormField`s with non-empty validators).
    2. **Venue Image** (`VenueImagePicker` — reads/writes `VenueCubit.state.selectedImage`).
    3. **Location** (`LocationCaptureTile` — captures GPS coordinates via `geolocator`).
    4. **Rooms** (`RoomEditor` — dynamic list of room names + seat steppers `1–6`).
    5. **Time Slots** (`TimeSlotsPreview` — read-only chips for the 5 fixed slots).
    6. **Save Button** (`AppPrimaryButton(label: 'Save venue', isLoading: ...)`).
  - **Validation on Tap**:
    1. `_formKey.currentState!.validate()` must pass.
    2. `VenueCubit.state.selectedImage != null` (shows `SnackBar` if missing).
    3. `_latitude != null && _longitude != null` (shows `SnackBar` if location not captured).
    4. `_rooms.isNotEmpty` and all room names non-empty.
    5. Calls a temporary `TODO` callback in Batch 9B (wired to real Cubits in Batch 10).
- #### [MODIFY] `lib/features/venues/presentation/screens/vendor_venues_screen.dart`
  Wire `"Add venue"` FAB to `Navigator.push` `AddVenueScreen`.

---

### Batch 10 — Wire Venue + Rooms Save Flow (1–2 files)
- #### [MODIFY] `lib/features/venues/presentation/screens/add_venue_screen.dart`
  Replace the `TODO` callback with the real save flow:
  1. Build `Venue` (`categoryId` passed from `VendorVenuesScreen`, `latitude`, `longitude`, `name`, `description`).
  2. Call `VenueCubit.createVenue(venue)` (uploads image to Cloudinary and writes venue to Firestore in a transaction).
  3. On success, call `RoomCubit.createRoom(Room(...))` for each room in `_rooms` using the newly created venue ID.
  4. Show error `SnackBar` on failure or pop back to `VendorVenuesScreen` on completion.
  *(Optionally also set `home: const VendorCategoriesScreen()` in `main.dart`.)*

---

### Batch 11 — Vendor Bookings & Schedule (3 files)
- #### [NEW] `lib/features/bookings/presentation/widgets/date_selector.dart`
  Horizontal date selector.
- #### [NEW] `lib/features/bookings/presentation/widgets/room_slot_row.dart`
  Room name & seats on the left; 5 slot blocks (`09:00–17:00`) on the right (free = outlined Stone, booked = filled Marigold `#F2B32C` with seat count, accessible contrast, semantic labels like `"Room A, 11:00, booked, 4 seats"`, safe on `360px` width).
- #### [NEW] `lib/features/bookings/presentation/screens/venue_bookings_screen.dart`
  Uses `BookingCubit.watchVenueBookings(venueId)` and `RoomCubit.watchRoomAvailability(...)` to render live bookings per room.

---

### Batch 12 — Booking Notifications via FCM + Cloud Functions + Tap Routing (Plan Only, No Edits)

**Selected Approach: Option B — Firebase Cloud Messaging (FCM) + Cloud Functions + Tap-to-Bookings Routing**

#### Step-by-Step Flow
1. **Token registration (Vendor app startup)**: Vendor app requests notification permission (`FirebaseMessaging.instance.requestPermission()`), gets the device FCM token (`getToken()`), and saves it in Firestore (e.g. `vendorTokens/{token}` or `vendors/default.fcmToken`).
2. **Customer books**: Customer app writes a new document to Firestore `bookings/{bookingId}` (including `venueId`, `roomId`, `timeSlotId`, `seatsBooked`).
3. **Cloud Function triggers**: A deployed Firebase Cloud Function (`onDocumentCreated('bookings/{bookingId}')`) reads the vendor FCM token(s) from Firestore and sends a push message via `firebase-admin` with:
   - `notification`: `{ title: "New Booking", body: "..." }`
   - `data`: `{ "venueId": "<venueId>", "bookingId": "<bookingId>" }`
4. **Notification arrives**:
   - **Foreground**: `FirebaseMessaging.onMessage` receives the message and displays a local banner via `flutter_local_notifications` (passing `venueId` as payload).
   - **Background / Terminated**: OS displays the push notification automatically.
5. **User taps notification -> Routes to Bookings Page**:
   - **Foreground tap**: `flutter_local_notifications` `onDidReceiveNotificationResponse` reads `venueId` from payload.
   - **Background tap**: `FirebaseMessaging.onMessageOpenedApp` reads `message.data['venueId']`.
   - **Terminated (cold start) tap**: `FirebaseMessaging.instance.getInitialMessage()` reads `message.data['venueId']` on app launch.
   - All three call a shared helper `_navigateToVenueBookings(String venueId)` using a `GlobalKey<NavigatorState>` on `MaterialApp` to `Navigator.push` `VenueBookingsScreen(venueId: venueId)`.

#### Packages, Files & Proposed Batches (Max 3 Files Each)
- **Packages**: `firebase_messaging`, `flutter_local_notifications` (plus Firebase Cloud Functions on the backend, requiring Blaze plan).
- **Batch 12A (Packages & Android/iOS setup — 3 files)**:
  - `pubspec.yaml` (add `firebase_messaging`, `flutter_local_notifications`)
  - `android/app/src/main/AndroidManifest.xml` (`POST_NOTIFICATIONS` permission + default notification channel metadata)
  - `ios/Runner/Info.plist` (push / background remote-notification capability)
- **Batch 12B (FCM Service & Navigator Key — 2 files)**:
  - `lib/core/services/push_notification_service.dart` (permission request, token save to Firestore, foreground local notification, and tap handlers for foreground/background/terminated)
  - `lib/main.dart` (attach `navigatorKey` to `MaterialApp` and initialize `PushNotificationService`)
- **Batch 12C (Cloud Function — 2 files)**:
  - `functions/package.json` & `functions/index.js` (`onDocumentCreated('bookings/{bookingId}')` sending FCM notification + `venueId` data payload)

---

## Verification Plan

- Manually verify each screen and user flow in the running app:
  1. Theme colors, `Bricolage Grotesque` / `Figtree` typography, and `12`px flat styling.
  2. Category search, create, rename, and delete with confirmation dialog.
  3. Venue creation with Cloudinary image upload, GPS location capture, room editor, and seeded time slots.
  4. Live venue bookings schedule with Marigold `#F2B32C` booked-slot highlights.
