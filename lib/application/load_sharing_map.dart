import '../domain/repositories.dart';
import '../domain/repository_failure.dart';
import '../models/penawaran.dart';
import '../models/saved_location.dart';

class LoadSharingMap {
  const LoadSharingMap(this._locations, this._offers);

  final LocationRepository _locations;
  final SharedPostRepository _offers;

  Future<({List<MapPin> pins, List<Penawaran> ownOffers})> call() async {
    final ownOffers = _loadOwnOffers();
    final pins = await _locations.getPins();
    return (pins: pins, ownOffers: await ownOffers);
  }

  Future<List<Penawaran>> _loadOwnOffers() async {
    try {
      return await _offers.penawaranMilikSendiri();
    } on SharedPostException {
      return const [];
    } on FormatException {
      return const [];
    }
  }
}
