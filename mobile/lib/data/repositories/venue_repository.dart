import '../local_store.dart';
import '../models/venue.dart';

class VenueRepository {
  VenueRepository(this._store);

  final LocalStore _store;

  Stream<List<Venue>> watchActive() => _store.watch(() => _store.venues.values
      .where((v) => v.active)
      .toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())));

  Stream<Venue?> watchVenue(String id) => _store.watch(() => _store.venues[id]);

  /// An owner manages exactly one place in this version.
  Stream<Venue?> watchOwnerVenue(String ownerId) => _store.watch(() {
        for (final v in _store.venues.values) {
          if (v.ownerId == ownerId) return v;
        }
        return null;
      });

  Future<void> save(Venue venue) async {
    final id = venue.id.isEmpty ? _store.nextId('v') : venue.id;
    _store.venues[id] = venue.copyWith(id: id);
    _store.changed();
  }
}
