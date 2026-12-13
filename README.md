# Co-Working Space

A dual-app Flutter and Firebase platform for managing and booking co-working spaces in real time.

![Flutter](https://img.shields.io/badge/Flutter-%3E%3D3.47.0-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%5E3.14.0-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Core%205.2%20%7C%20Firestore%207.2%20%7C%20Auth%207.1-DD2C00?logo=firebase&logoColor=white)
![Cubit](https://img.shields.io/badge/State-flutter__bloc%20%5E9.1.1%20(Cubit)-4A154B)
![Cloudinary](https://img.shields.io/badge/Media-Cloudinary%20REST%20API-3448C5?logo=cloudinary&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Screenshots](#screenshots)
- [Architecture](#architecture)
- [Data Model](#data-model)
- [Key Flows](#key-flows)
- [Booking Rules](#booking-rules)
- [Tech Stack](#tech-stack)
- [Getting Started](#getting-started)
- [Testing the Full Scenario](#testing-the-full-scenario)
- [Security Notes and Known Limitations](#security-notes-and-known-limitations)
- [Project Conventions](#project-conventions)
- [Team and Course](#team-and-course)
- [License](#license)

---

## Overview

**Co-Working Space** is a monorepo containing two Flutter mobile applications backed by a shared Dart package (`coworking_core`) and Cloud Firestore:

- **Vendor App (`apps/vendor_app`)** — Used by space owners/operators to organize venue categories, publish new venues with photos and GPS coordinates, configure rooms (1–6 seats each), monitor live room bookings by date and time slot, and receive push notifications on new bookings.
- **Customer App (`apps/customer_app`)** — Used by customers to register or sign in, browse categories, search venues by name, inspect venue details, pick a room from an interactive room plan, book an available time slot with real-time seat locking, and manage or cancel their reservations.

---

## Features

### Vendor App

| Feature | Status |
| --- | --- |
| Add, rename, and delete venue categories | ✅ Done |
| Add venues with image from camera or gallery | ✅ Done |
| Upload venue images to Cloudinary (5 MB max) | ✅ Done |
| Capture venue GPS location via device GPS | ✅ Done |
| Configure rooms with 1–6 seats per room | ✅ Done |
| Seed and use 5 fixed 2-hour time slots (`09:00`–`19:00`) | ✅ Done |
| Live booked-rooms schedule per date and slot | ✅ Done |
| Receive FCM push notifications and open venue bookings on tap | ✅ Done |

### Customer App

| Feature | Status |
| --- | --- |
| Email/password registration, login, profile completion, and sign-out | ✅ Done |
| Browse venue categories | ✅ Done |
| Search venues by name | ✅ Done |
| View venue details (image, description, GPS coordinates) | ✅ Done |
| Interactive room plan to select a room | ✅ Done |
| Choose guests (1–6, capped at room seats), date (today or later), and unreserved slot | ✅ Done |
| Real-time slot locking via Firestore transaction and live availability stream | ✅ Done |
| View personal bookings and cancel reservations (releases slot) | ✅ Done |
| Send FCM v1 push notification to registered vendor devices on booking | ✅ Done |

> **Backend & Rules Note:** `firestore.rules` is **🚧 In progress** (not yet versioned in the repository). A Cloud Function alternative (`functions/index.js`) exists in the repo, while client-side FCM v1 delivery is currently wired in `customer_app`.

---

## Screenshots

> Add `.png` screenshots under [`docs/screenshots/`](docs/screenshots/.gitkeep) and replace the placeholder text below when ready.

<table>
  <tr>
    <th>Vendor App</th>
    <th>Customer App</th>
  </tr>
  <tr>
    <td>
      <table>
        <tr><th>Screen</th><th>Preview</th></tr>
        <tr><td>Categories</td><td><em>Placeholder</em> (<code>docs/screenshots/vendor_categories.png</code>)</td></tr>
        <tr><td>Add Venue &amp; Rooms</td><td><em>Placeholder</em> (<code>docs/screenshots/vendor_add_venue.png</code>)</td></tr>
        <tr><td>Booked Rooms</td><td><em>Placeholder</em> (<code>docs/screenshots/vendor_bookings.png</code>)</td></tr>
      </table>
    </td>
    <td>
      <table>
        <tr><th>Screen</th><th>Preview</th></tr>
        <tr><td>Login / Home</td><td><em>Placeholder</em> (<code>docs/screenshots/customer_home.png</code>)</td></tr>
        <tr><td>Room Plan</td><td><em>Placeholder</em> (<code>docs/screenshots/customer_room_plan.png</code>)</td></tr>
        <tr><td>Booking Form</td><td><em>Placeholder</em> (<code>docs/screenshots/customer_booking.png</code>)</td></tr>
      </table>
    </td>
  </tr>
</table>

---

## Architecture

### Monorepo Dependency Graph

Both Flutter apps depend on the shared `coworking_core` package via a local path dependency (`../../packages/coworking_core`).

```mermaid
flowchart TB
    VA["Vendor App"] --> CORE["coworking_core"]
    CA["Customer App"] --> CORE
    CORE --> FS["Cloud Firestore"]
    CORE --> AUTH["Firebase Auth"]
    CORE --> CLD["Cloudinary API"]
    CA --> FCM["FCM HTTP v1"]
    FCM --> VA
    FN["Cloud Functions (optional)"] -.-> FS
```

### Layered App Architecture

Every feature follows a strict unidirectional flow: **Firebase calls live only in repositories**, never in screens or Cubits.

```mermaid
flowchart LR
    S["Screen / Widget"] -->|"dispatches action"| C["Cubit"]
    C -->|"calls method"| R["Repository"]
    R -->|"reads / writes"| FB["Firebase / Cloudinary"]
    FB -->|"models / streams"| R
    R -->|"returns data"| C
    C -->|"emits state"| S
```

### Repository Structure (3 Levels Deep)

```text
Co-Working-Space/
├── apps/
│   ├── customer_app/
│   │   ├── assets/
│   │   ├── lib/
│   │   └── pubspec.yaml
│   └── vendor_app/
│       ├── assets/
│       ├── lib/
│       ├── test/
│       └── pubspec.yaml
├── docs/
│   ├── screenshots/
│   └── VendorApp.Md
├── functions/
│   ├── index.js
│   ├── package.json
│   └── package-lock.json
├── packages/
│   └── coworking_core/
│       ├── lib/
│       └── pubspec.yaml
├── AGENTS.md
├── LICENSE
├── README.md
└── firebase.json
```
