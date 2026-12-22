# Data model and persistence

## Current implementation

The application uses two distinct persistence layers. Firebase Authentication manages sign-in and registration; `users/{uid}` in Firestore stores the account profile (`name`, `email`, `phone`, `role`, and server-generated `createdAt`). The app uses that role to select the customer or owner experience.

The remaining entities are held in a local in-memory store and reset at restart.

| Entity | Current storage | Purpose / relationship |
| --- | --- | --- |
| AppUser | Firestore profile; local demo seed also exists | Customer or venue owner |
| Venue | LocalStore | Owned by an account; category, address, services, hours, capacity |
| Booking | LocalStore | Links customer and venue; date, slot, price, status, payment reference |
| Slot counter | LocalStore | Composite venue/date/start key; counts reserved units |
| Review | LocalStore | Links venue, customer and completed booking |
| PromoCode | LocalStore | Discount type, value, category and eligibility constraints |
| Preferences | SharedPreferences | Per-account favorites and appearance |

```mermaid
erDiagram
  APP_USER ||--o{ VENUE : owns
  APP_USER ||--o{ BOOKING : creates
  VENUE ||--o{ BOOKING : receives
  VENUE ||--o{ SLOT_COUNTER : offers
  BOOKING ||--o| REVIEW : permits
  VENUE ||--o{ REVIEW : receives
```

This diagram represents logical relationships in the application models, not a deployed SQL schema.

The booking repository validates availability and holds all affected slots before simulated payment; it releases them if payment fails. This is a **single-process** prototype. For cross-device availability and persistence, server-authoritative transactions and authorization checks are required. The original Firestore rules reference future venue, slot and booking collections, but the supplied repositories do not write those records to Firestore.
