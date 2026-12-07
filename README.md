# Puvana Driver

Puvana Driver is a Flutter mobile app for managing last-mile delivery work. It
connects drivers and administrators to the Puvana backend: drivers can plan
and complete daily routes, while administrators can manage driver accounts
and review delivery history.

The app is built with **Flutter and Dart**, uses **Riverpod** for application
state, **GoRouter** for navigation, and integrates device location and Google
Maps for route-aware workflows. The interface supports **English and Arabic**.

## Project at a glance

| Area | Implementation |
| --- | --- |
| Client | Flutter / Dart |
| State management | Riverpod |
| Navigation | GoRouter with role-aware redirects |
| Maps and location | `google_maps_flutter`, `geolocator` |
| HTTP and session storage | `http`, `flutter_secure_storage` |
| Localization | English and Arabic |
| Platforms | Android and iOS project files are included |

## Features

### Driver experience

- Sign in with an administrator-issued worker code and password.
- Review driver profile and switch between online and offline states.
- Save delivery locations and select all or a subset of locations for a daily
  route.
- Start the planned route, view the current stop and its status, and mark a
  stop as delivered or not delivered.
- Add or remove pending stops and request a revised route while a route is
  active.
- View route directions, distance, and ETA, with current device location used
  to refresh navigation estimates.
- When online, submit location updates to the backend using device
  geolocation.

### Administrator experience

- Sign in through the administrator portal.
- List drivers and create driver accounts with a name, worker code, and
  password.
- Inspect an individual driver's delivery history and activate, suspend, or
  delete the account.

### Language and interface

- Switch between English and Arabic from the profile screen.
- Shared theme, typography, buttons, stop cards, and status badges keep the
  primary workflows consistent.
- Role-aware route redirects send unauthenticated users to login and keep
  driver and administrator screens separated in the app.

## Application structure

```text
lib/
├── app.dart                 # Material app, localization, and GoRouter setup
├── core/
│   ├── localization/        # Locale state and English/Arabic strings
│   ├── network/             # HTTP client, API base URL, endpoint paths
│   ├── theme/               # Colors, text styles, and app theme
│   └── widgets/             # Reusable buttons, badges, and stop cards
├── features/
│   ├── auth/                # Driver/admin authentication state and login
│   ├── admin/               # Driver list, creation, and detail workflows
│   ├── daily_route/         # Route planning and active delivery
│   ├── home/                # Driver home
│   ├── profile/             # Driver profile and preferences
│   └── saved_locations/     # Saved delivery locations and map picker
├── models/                  # Driver, route, stop, and saved-location models
└── services/                # API access, directions, geolocation, tracking
```

Services isolate API and platform interactions from the feature screens.
Riverpod providers connect services to feature state, while route and driver
models represent backend data in the client.

## Main workflows

### Driver route workflow

1. Authenticate with the backend and store the returned access token using
   platform secure storage.
2. Save delivery locations, then plan the day's route from the current
   coordinates.
3. Start the route and work through its ordered stops.
4. Report each stop as delivered or not delivered; the backend advances to
   the next pending stop.
5. If the remaining route changes, add or remove pending stops and request a
   new ordering from the driver's current position.

### Navigation and location

The app requests location permission when it needs the device position. The
navigation service requests directions from the backend first and can fall
back to Google Directions. While navigation is active, it refreshes the route
periodically and uses the device position to update distance-to-destination
and arrival state. Driver online tracking sends location updates through the
backend API.

### Administrator workflow

Administrators use a separate login and route branch in the same mobile app.
The admin screens use the same authenticated API client to manage drivers
and retrieve their route history.

## Backend

This app is designed to work with
[Puvana Backend](https://github.com/Abdelrahmannassar10/Puvana), a NestJS REST
API backed by MongoDB. The client currently uses the deployed API base URL
declared in `lib/core/network/api_endpoints.dart`. To point the app to a
different backend, update that base URL and ensure the backend has its
database, JWT, and routing configuration set up.

The API uses bearer tokens for protected requests. The client handles
unauthorized responses by clearing the local session and returning the user
to the unauthenticated flow.

## Getting started

### Requirements

- Flutter SDK and Dart SDK satisfying the constraint in `pubspec.yaml`
- Android Studio / Android SDK for Android builds, or Xcode for iOS builds
- A reachable Puvana backend
- Platform setup for Google Maps and location permissions when using
  map- or location-dependent screens

### Install dependencies

```bash
flutter pub get
```

### Run the app

```bash
flutter run
```

Choose an Android or iOS device/emulator. The API base URL is configured in
`lib/core/network/api_endpoints.dart`; an emulator may need a host-reachable
URL when using a backend running on the development machine.

### Run tests and static analysis

```bash
flutter test
flutter analyze
```

## Configuration and operational notes

- The API base URL is a source-level constant, not an environment-specific
  build setting.
- Location-dependent workflows require user permission and device location
  services.
- Configure and restrict platform map credentials according to the Android
  and iOS deployment requirements. Do not commit unrestricted credentials.
- The app stores the access token and user role in secure storage. Do not
  store passwords in the client.

## Related project

The API server, route-planning logic, schemas, and endpoint reference live in
[Puvana Backend](https://github.com/Abdelrahmannassar10/Puvana).

## CV-ready project description

**Puvana Driver — Delivery Operations App** — Developed a cross-platform
Flutter application for driver and administrator delivery workflows. Built
role-aware navigation and Riverpod state management; integrated a JWT-secured
NestJS API, secure session storage, device geolocation, Google Maps, and
route visualization. Implemented route planning and updates,
delivery-stop status tracking, driver online-location reporting, admin driver
management, and English/Arabic localization.
