# Instant — Local Service Reservation System

**Graduation project | Flutter · Dart · Firebase Authentication · Cloud Firestore**

Instant is an Android reservation prototype for discovering and booking local services, including restaurants, cafés, salons and sports venues. Customers can browse services and reserve time slots; venue owners can manage their listing and booking operations.

## Project features

| Customer experience | Venue owner experience |
| --- | --- |
| Category filters, search, venue details and favorites | Venue listing and service management |
| Time-slot reservations with capacity checks | Opening hours, capacity and closing days |
| Multi-slot service bookings, cancellation and reviews | Daily booking status and booking-pattern overview |
| Promotions and simulated checkout | Complete, cancel or mark appointments as no-show |

The interface supports Arabic and English, RTL layouts, light/dark appearance and EGP pricing.

## Architecture

```mermaid
flowchart TD
    UI[Flutter customer and owner screens] --> P[Riverpod providers]
    P --> A[Auth repository]
    A --> FA[Firebase Authentication]
    A --> F[Firestore user profiles]
    P --> R[Venue, booking and review repositories]
    R --> L[In-memory LocalStore]
    R --> G[Mock payment gateway]
```

Authentication and user profiles use Firebase. The supplied implementation still stores venue, booking, slot, review and promotion data in memory; this portion is **not** a shared persistent reservation database. The payment gateway is simulated and does not move money.

## Repository organization

```text
Instant/
├── mobile/                 Flutter Android application
│   ├── lib/
│   │   ├── core/           Routing, theme, localization, utilities
│   │   ├── data/           Models, repositories, providers, local store
│   │   ├── features/
│   │   │   ├── auth/       Login and registration
│   │   │   ├── customer/   Discovery, booking and checkout
│   │   │   └── owner/      Venue and booking management
│   │   └── shared/         Reusable widgets
│   ├── android/            Android platform configuration
│   ├── config/             Compile-only Firebase placeholder template
│   └── test/               Unit tests for data models and pricing
├── backend/                Firestore rules and Firebase CLI configuration
├── docs/                   Architecture, data model and setup notes
└── .github/workflows/       Flutter quality checks
```

## My role

**Abdelrahman Yasser — Team Manager & Database Contributor**

- Coordinated team responsibilities and consolidated the team's code into the graduation project.
- Contributed to the database component.
- Organized the public portfolio repository and documented the system architecture.

This is a collaborative academic project; the repository showcases the team's work and does not attribute every implementation to an individual.

## Getting started

See [Android setup](docs/setup.md), [data architecture](docs/data-model.md), and [security & limitations](docs/security.md). Use a separate development Firebase project; the original project's configuration and credentials are deliberately excluded.

**Status:** academic prototype, not production-ready. The source archive did not include executable build verification; see quality checks for current results.

[GitHub portfolio — Udo0](https://github.com/Udo0)
