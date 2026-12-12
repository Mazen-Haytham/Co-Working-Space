# Batch 11 Explained — Vendor Bookings & Live Schedule

Batch 11 builds the **Vendor Bookings Schedule** UI so a vendor can tap any venue in [VendorVenuesScreen](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/venues/presentation/screens/vendor_venues_screen.dart) and see live bookings per room and time slot for any chosen date.

---

## 1. How Data Flows (Firestore → Cubits → UI)

```mermaid
flowchart LR
    A["Firestore: bookings & rooms & timeSlots"] --> B["BookingCubit.watchVenueBookings(venue.id)"]
    A --> C["RoomCubit.fetchRoomsByVenue(venue.id)"]
    A --> D["TimeSlotCubit.ensureDefaultTimeSlots()"]
    B --> E["VenueBookingsScreen"]
    C --> E
    D --> E
    E -- "Filters by _selectedDate & groups seats" --> F["RoomSlotRow (one per room)"]
    G["DateSelector"] -- "onDateSelected(date)" --> E
```

- **No Firestore calls in widgets**: [VenueBookingsScreen](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/bookings/presentation/screens/venue_bookings_screen.dart) only talks to `BookingCubit`, `RoomCubit`, and `TimeSlotCubit`.
- **Real-time updates**: `BookingCubit.watchVenueBookings(widget.venue.id)` listens to Firestore `.snapshots()`. Whenever a customer books or cancels a seat, `VenueBookingsScreen` automatically rebuilds with the new seat counts.

---

## 2. The Three Files in Batch 11

### 1) [date_selector.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/bookings/presentation/widgets/date_selector.dart)
- **What it does**: Renders a horizontal scrollable strip of **14 days** starting from today (`Today`, `Mon 14 Dec`, etc.).
- **Styling**: Flat 12px-radius chips — selected day is **Spruce (`#14342E`)** with white text; unselected days are **White** with a **Stone (`#CBD5D1`)** border.
- **State**: Pure stateless widget (`selectedDate` + `onDateSelected` callback). `VenueBookingsScreen` owns `_selectedDate` in local `setState` (just like a controlled `selectedDate` prop in React).

---

### 2) [room_slot_row.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/bookings/presentation/widgets/room_slot_row.dart)
- **What it does**: Renders one card per room:
  - **Left (`88px`)**: Room name and total seat capacity (e.g., `6 seats`).
  - **Right (`Expanded`)**: 5 equal-width slot blocks (`09:00`, `11:00`, `13:00`, `15:00`, `17:00`).
- **Visual states**:
  - **Free (`bookedSeats == 0`)**: White background, Stone (`#CBD5D1`) outline, `"Free"` label.
  - **Booked (`bookedSeats > 0`)**: Filled **Marigold (`#F2B32C`)** background with high-contrast **Slate (`#1E2A2B`)** text showing the booked seat count.
- **360px Phone Safety**: All 5 slot blocks use `Expanded` inside a `Row` and wrap their text in `FittedBox(fit: BoxFit.scaleDown)` so narrow screens never overflow.
- **Accessibility**: Each slot block has a `Semantics` label such as `"Room A, 11:00, booked, 4 seats"` or `"Room A, 09:00, free"`.

---

### 3) [venue_bookings_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/bookings/presentation/screens/venue_bookings_screen.dart)
- **On open (`initState`)**:
  1. Sets `_selectedDate` to today (normalized to year/month/day).
  2. Starts `BookingCubit.watchVenueBookings(widget.venue.id)`.
  3. Loads rooms via `RoomCubit.fetchRoomsByVenue(widget.venue.id)`.
  4. Ensures the 5 fixed time slots exist via `TimeSlotCubit.ensureDefaultTimeSlots()` if empty.
- **Aggregation (`_groupBookedSeats`)**:
  - Ignores bookings for other venues, cancelled bookings (`status == 'cancelled'`), and bookings on other dates.
  - Sums `seatsBooked` into `Map<String, Map<String, int>>` keyed by `[roomId][timeSlotId]`.
- **UI states**:
  - **Loading**: Centered Spruce `CircularProgressIndicator`.
  - **Error**: Shared `ErrorState` with a `"Try again"` button that re-triggers both `watchVenueBookings` and `fetchRoomsByVenue`.
  - **Empty rooms**: Shared `EmptyState` prompting the vendor to add rooms to the venue first.
  - **Success**: `ListView.separated` of `RoomSlotRow`s, sorted by `startTime`.

---

## 3. How Users Reach It

1. In [vendor_venues_screen.dart](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/venues/presentation/screens/vendor_venues_screen.dart), tapping any [VenueCard](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/features/venues/presentation/widgets/venue_card.dart) pushes `AppRoutes.venueBookings` with `arguments: venue`.
2. [AppRouter.onGenerateRoute](file:///d:/4th%20Year/E-commerce/Project/Co-Working-Space/lib/app/router.dart) opens `VenueBookingsScreen(venue: venue)`.
