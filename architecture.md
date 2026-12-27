# Architecture

The default app now starts in `lib/src/app/connected_patient_flow.dart`. Each connected screen is named `clinic_*.dart` within its feature.
`ClinicApi` uses Dio to call Laravel. The backend directory contains Sanctum, Eloquent, Filament, and the Pest tests.
See [the backend](backend/README.md) and [test results](docs/TEST_RESULTS_AR.md).

## Original Flutter UI prototype

```text
lib/
├── main.dart
└── src/
    ├── app/                 # app setup, router, patient shell
    ├── design_system/       # theme, foundations, components, patterns
    └── features/            # product screens, local widgets, mock data
```

A feature should add only the folders it uses:

```text
features/booking/
├── screens/
├── widgets/
└── mock_data.dart
```

Do not add repositories, services, use cases, DTO layers, dependency injection,
or app-wide state management for mock UI. Use local Flutter state and pass data
and callbacks explicitly.

Shared visual controls belong in `design_system/components/`. Reusable patient
compositions belong in `design_system/patterns/`. Feature-specific widgets stay
with their feature.

The starter follows the same structure at `features/starter/screens/`; it does
not add a `presentation/` layer.

Patient screens compose their `Scaffold`, app bar, and bottom navigation through
`PatientShell`. Root screens can display either the Aafiatak brand or a section
title, while route changes remain outside the shell.

Routing is defined under `lib/src/app/routing/` with `go_router`. Widgets and
domain patterns do not own navigation or data access.
