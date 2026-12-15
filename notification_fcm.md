# Push Notification Architecture — Deep Guide & Diagrams

This guide explains **everything** about how booking notifications work across the **Customer App** and the **Vendor App**, why both apps need different pieces, and what happens in every app state (foreground, background, terminated).

> [!NOTE]
> **Why notifications need a "sender" and a "receiver":** Mobile phones cannot push notifications directly to other phones over Bluetooth or local Wi-Fi across the internet. Instead, **Firebase Cloud Messaging (FCM)** acts as the post office. The **Vendor App** registers a mailbox address (its **FCM token**) in Firestore, and the **Customer App** sends an authenticated HTTP request to FCM telling it to deliver a message to those saved addresses.

---

## 1. The Whole System at a Glance

```mermaid
flowchart LR
    VA["Vendor App"] -->|"1. Saves device FCM token"| VT["Firestore: vendorTokens/{token}"]
    CA["Customer App"] -->|"2. Confirms booking"| BK["Firestore: bookings + roomAvailability"]
    CA -->|"3. Reads all tokens"| VT
    CA -->|"4. Signs request with service_account.json"| FCM["FCM HTTP v1 API"]
    FCM -->|"5. Pushes message"| VA
    VA -->|"6. Tap notification"| VBS["VenueBookingsScreen"]
```

### Files Involved

| App / Folder | File | Role |
| --- | --- | --- |
| **Vendor App** | [main.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/vendor_app/lib/main.dart) | Registers background handler & initializes `PushNotificationService` |
| **Vendor App** | [push_notification_service.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/vendor_app/lib/core/services/push_notification_service.dart) | Asks permissions, creates Android channel, saves FCM token, displays foreground banner, handles notification tap routing |
| **Vendor App** | [AndroidManifest.xml](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/vendor_app/android/app/src/main/AndroidManifest.xml) | Declares `POST_NOTIFICATIONS` permission & default FCM channel `vendor_bookings` |
| **Vendor App** | [router.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/vendor_app/lib/app/router.dart) | Provides global `AppRouter.navigatorKey` so notifications can navigate without a `BuildContext` |
| **Customer App** | [booking_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/booking/presentation/screens/booking_screen.dart) | Fires `_notifyVendor()` right after `BookingCubit.createBooking()` succeeds |
| **Customer App** | [vendor_token_repository.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/booking/data/repositories/vendor_token_repository.dart) | Reads all tokens from `vendorTokens` & deletes stale tokens |
| **Customer App** | [fcm_sender_service.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/core/services/fcm_sender_service.dart) | Loads `assets/firebase/service_account.json`, gets an OAuth2 access token, sends FCM HTTP v1 POST |
| **Alternative** | [index.js](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/functions/index.js) | Cloud Function (`notifyVendorOnBooking`) — server-side alternative (requires Firebase Blaze plan) |

---

## 2. Part 1 — Vendor App Setup (The Receiver)

When the Vendor App launches ([main.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/vendor_app/lib/main.dart#L13-L21)):

```dart
await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
try {
  await PushNotificationService().initialize();
} catch (e) {
  debugPrint('Push notification setup skipped: $e');
}
```

Notice the `try/catch`: if notification initialization fails (for example on an unsupported platform or emulator without Play Services), the vendor app still boots normally.

Inside `PushNotificationService.initialize()` ([push_notification_service.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/vendor_app/lib/core/services/push_notification_service.dart#L42-L62)), **five** things happen in order:

### Step 1: Request Permissions (`_requestPermissions`)
- Requests iOS/general FCM permission (`alert`, `badge`, `sound`).
- Requests Android 13+ runtime `POST_NOTIFICATIONS` permission via `AndroidFlutterLocalNotificationsPlugin.requestNotificationsPermission()`.

### Step 2: Create the Local Notification Channel (`_initLocalNotifications`)
- Initializes `flutter_local_notifications` with an `onDidReceiveNotificationResponse` callback (handles taps when the notification was shown locally in the foreground).
- Creates a high-importance `AndroidNotificationChannel`:
  - `channelId`: `'vendor_bookings'`
  - `channelName`: `'Booking Notifications'`
  - `importance`: `Importance.high` (makes it pop up as a heads-up banner with sound!)
- **Why does the ID `'vendor_bookings'` appear in 3 places?**
  1. `PushNotificationService.channelId` (Android channel created by Vendor App)
  2. `AndroidManifest.xml` (`com.google.firebase.messaging.default_notification_channel_id`)
  3. `FcmSenderService._androidChannelId` (sent inside the FCM payload by Customer App)
  If those IDs didn't match, Android might downgrade or drop the heads-up notification when the app is in the background.

### Step 3: Register & Refresh the FCM Token (`_registerToken` + `onTokenRefresh`)
- Calls `_messaging.getToken()` to get this device's unique FCM registration token.
- Saves it to Firestore at `vendorTokens/{token}`:
  ```text
  vendorTokens/{token}
    ├── token     : String
    ├── platform  : String ("android", "iOS", etc.)
    └── updatedAt : serverTimestamp
  ```
- Also listens to `_messaging.onTokenRefresh` so if Google rotates the token later, Firestore stays updated automatically.
- **Why use the token itself as the document ID?** Because the vendor app has **no login/accounts**. Using the token as the doc ID makes saving idempotent (no duplicate docs for the same device) and lets anyone delete a dead token cleanly with `.doc(token).delete()`.

### Step 4 & 5: Wire Up Foreground, Background, and Terminated Handlers
Explained in Section 4 below!

---

## 3. Part 2 — Customer App Trigger (The Sender)

In [booking_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/customer_app/lib/features/booking/presentation/screens/booking_screen.dart#L173-L191), a `BlocListener<BookingCubit, BookingState>` waits for the Firestore booking transaction to finish:

```mermaid
sequenceDiagram
    actor C as Customer
    participant BS as BookingScreen
    participant BC as BookingCubit
    participant FS as Firestore
    participant FCM_S as FcmSenderService
    participant GA as Google Auth + FCM v1

    C->>BS: Tap Confirm Booking
    BS->>BC: createBooking(...)
    BC->>FS: Transaction (roomAvailability + bookings)
    FS-->>BC: Success
    BC-->>BS: emits !isLoading & no error
    BS->>BS: _notifyVendor() (unawaited) + _showSuccessDialog()
    BS->>FCM_S: notifyNewBooking(...)
    FCM_S->>FCM_S: Load assets/firebase/service_account.json
    FCM_S->>FS: VendorTokenRepository.fetchTokens()
    FS-->>FCM_S: List of vendor tokens
    FCM_S->>GA: Exchange service account for OAuth2 token
    loop For each vendor token
        FCM_S->>GA: POST fcm.googleapis.com/v1/.../messages:send
        alt 404 or 400 UNREGISTERED
            FCM_S->>FS: deleteToken(token)
        end
    end
```

### Important Design Decisions in `FcmSenderService`

1. **Fire-and-forget (`unawaited`) + best-effort (`try/catch`):**
   - Look at `booking_screen.dart` line 121: `_notifyVendor()` uses `unawaited(...)`, and `FcmSenderService.notifyNewBooking()` wraps everything in `try/catch` and **never throws**.
   - **Why?** The booking is **already saved** in Firestore! Even if `service_account.json` is missing, the vendor has no tokens yet, or the customer's network drops during the FCM call, the customer should still see `"Booking confirmed"` instead of a fake booking failure.
2. **Why does `FcmSenderService` need `service_account.json` and `googleapis_auth`?**
   - Modern **FCM HTTP v1** does not use static legacy server keys. It requires a short-lived **OAuth 2.0 access token** scoped to `https://www.googleapis.com/auth/firebase.messaging`.
   - `clientViaServiceAccount(credentials, _scopes)` reads `assets/firebase/service_account.json`, signs a JWT locally using the private key inside that JSON, and exchanges it with Google's OAuth server for an access token.
   - `client?.close()` runs in `finally` to close the HTTP client cleanly.
3. **What is inside the FCM payload?**
   ```json
   {
     "message": {
       "token": "<vendor_fcm_token>",
       "notification": {
         "title": "New booking",
         "body": "Room A at Space X, Dec 14, 09:00, 2 guests"
       },
       "data": { "venueId": "<venueId>" },
       "android": {
         "priority": "HIGH",
         "notification": { "channel_id": "vendor_bookings" }
       }
     }
   }
   ```
   - `notification`: What Android/iOS renders in the system tray when the app is in the background.
   - `data`: Invisible key-value map (`venueId`) used by the Vendor App to know **which venue's bookings screen** to open when the vendor taps the notification.
   - `android.priority: HIGH` & `channel_id: vendor_bookings`: Wakes the device and puts the alert on the high-importance channel.
4. **Automatic Stale Token Cleanup:**
   - If a vendor uninstalls the app or clears app data, FCM returns HTTP `404` or HTTP `400` with `errorCode: "UNREGISTERED"`.
   - `FcmSenderService._isUnregisteredResponse` detects that and calls `VendorTokenRepository.deleteToken(token)` so dead tokens don't pile up in Firestore.

---

## 4. The 3 Vendor App States (Why Every Hook Exists)

Android and `firebase_messaging` behave **differently** depending on whether the Vendor App is open, minimized, or completely closed. That is why `PushNotificationService` has **three separate listeners**!

```mermaid
flowchart TD
    MSG["FCM Message Arrives on Vendor Phone"] --> STATE{"Vendor App State?"}

    STATE -->|"1. Foreground (open on screen)"| FG["FirebaseMessaging.onMessage"]
    FG -->|"Android hides system banners in foreground!"| LOCAL["flutter_local_notifications.show()"]
    LOCAL -->|"User taps banner"| TAP1["onDidReceiveNotificationResponse(payload: venueId)"]

    STATE -->|"2. Background (minimized)"| BG["Android OS shows tray notification automatically"]
    BG -->|"firebaseMessagingBackgroundHandler wakes isolate if needed"| BG_WAIT["Waiting in tray"]
    BG_WAIT -->|"User taps notification"| TAP2["FirebaseMessaging.onMessageOpenedApp"]

    STATE -->|"3. Terminated (swiped away / killed)"| TERM["Android OS shows tray notification"]
    TERM -->|"User taps notification -> launches app"| TAP3["getInitialMessage() inside initialize()"]

    TAP1 --> NAV["_handleVenueNavigation(venueId)"]
    TAP2 --> NAV
    TAP3 -->|"addPostFrameCallback"| NAV
    NAV --> FETCH["VenueRepository.fetchById(venueId)"]
    FETCH --> PUSH["AppRouter.navigatorKey.pushNamed('/venues/bookings', venue)"]
```

### Why Each Piece Is Necessary

1. **Foreground (`onMessage` -> `flutter_local_notifications`)**
   - By default on Android, when your app is already open on screen, FCM delivers the message silently to Dart and **does not show a notification banner**.
   - `_showForegroundNotification` manually calls `_localNotifications.show(...)` with `payload: venueId` so the vendor still sees a heads-up alert while using the app.
2. **Background (`onBackgroundMessage` + `onMessageOpenedApp`)**
   - `firebaseMessagingBackgroundHandler` must be a **top-level function** annotated with `@pragma('vm:entry-point')` because Android spawns a separate background Dart isolate (which does not share memory with `MyApp`, so it calls `Firebase.initializeApp` itself).
   - When the user taps the system tray notification while the app is minimized, `onMessageOpenedApp` fires and reads `message.data['venueId']`.
3. **Terminated (`getInitialMessage`)**
   - When the app was completely killed, `onMessageOpenedApp` won't catch the launch tap because listeners weren't registered yet.
   - Calling `await _messaging.getInitialMessage()` during startup checks if the app was cold-launched by tapping a notification.
   - **Why `WidgetsBinding.instance.addPostFrameCallback`?** Because `initialize()` runs in `main()` *before* `runApp(MyApp())` mounts the `Navigator`! Waiting for the first frame ensures `AppRouter.navigatorKey.currentState` is no longer `null` before pushing `VenueBookingsScreen`.

### Global Navigation Without `BuildContext`

`PushNotificationService` is a plain Dart service, not a widget, so it has no `BuildContext`. That is why [router.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/apps/vendor_app/lib/app/router.dart#L20-L21) creates `AppRouter.navigatorKey` and passes it to `MaterialApp(navigatorKey: AppRouter.navigatorKey)` in `main.dart`. When the vendor taps any notification, `_handleVenueNavigation` fetches the `Venue` from Firestore and pushes `AppRoutes.venueBookings` directly onto that navigator key.

---

## 5. Two Notification Implementations in the Repo (Demo vs Production)

You might notice there is **also** a Cloud Function in [functions/index.js](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/functions/index.js). Why do both exist?

| Aspect | Customer App `FcmSenderService` (Active) | Cloud Function `notifyVendorOnBooking` (Alternative) |
| --- | --- | --- |
| **Trigger** | `BookingScreen._notifyVendor()` right after booking | Firestore `onDocumentCreated('bookings/{bookingId}')` |
| **Where secret lives** | `assets/firebase/service_account.json` inside Customer App (gitignored) | Automatically authenticated via Firebase Admin SDK on Google servers |
| **Firebase plan** | Works on free **Spark** plan | Requires **Blaze** (pay-as-you-go) plan to deploy |
| **Security** | **Demo-only** (an attacker decompiling a real APK could extract the service account key) | **Production-safe** (keys never leave the server) |

> [!WARNING]
> **Never deploy the Cloud Function while `FcmSenderService` is also active** unless you disable one of them — otherwise every booking will send **two** notifications to every vendor device! Also **never commit** `service_account.json` to Git (it is already blocked by `.gitignore`).

### Honest Limitations to Mention If Asked

1. **Broadcast to all vendors:** Because the Vendor App has no vendor authentication/accounts, every device registered in `vendorTokens` receives notifications for **every** venue, not only its own venues.
2. **Client-side secret in Customer App:** Bundling `service_account.json` in `assets/firebase/` is acceptable only for a local/college demo without a Blaze plan; in production, Cloud Functions (`functions/index.js`) or a backend server should send FCM messages.
