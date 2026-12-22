# Security and prototype limitations

- The original Firebase project IDs, generated options, Android Google services JSON and FlutterFire project mapping are excluded. Use a development project and generate the files locally.
- The original venue image bundle was unused by the Flutter source and is not included in the public snapshot; remote sample image URLs remain in demo data.
- Local seed emails use a reserved example domain, and seed phone numbers and unused legacy demo passwords have been removed. No real customer accounts, booking exports, or database dumps are included.
- The demo data and mock payment gateway are for development; never enter real payment details or treat a simulated receipt as evidence of payment.
- Only user profiles persist in Firestore. Venues, slots, bookings, reviews and promotions are local demo data rather than synchronized multi-user records.
- The original Firestore rules are retained for review, not presented as production security. Their proposed slot and booking writes are more permissive than a production booking system should allow. Validate role authority, ownership and immutable fields; enforce slot transactions, pricing, refunds and payment verification on a trusted backend.
- Production Android releases need a unique application ID, proper release signing and reviewed permissions. The original Gradle configuration uses debug signing for release.
- Android is the only platform included in the source archive.
