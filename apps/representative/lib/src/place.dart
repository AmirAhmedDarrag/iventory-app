import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:khazanti_data/khazanti_data.dart';

/// Where the representative is, asked for only while they record something.
/// Nothing follows them between one operation and the next.
abstract class PlaceFinder {
  /// Whether the location is on and allowed, asking to allow it where that was
  /// not answered yet. Throws a [FieldException] that says what is in the way.
  Future<void> check();

  /// The place now. Throws as [check] does, or when it cannot be found.
  Future<Place> find();

  /// Opens the page of the phone's settings where [error] is put right.
  Future<void> settle(FieldError error);
}

class PhonePlace implements PlaceFinder {
  /// Long enough to fill in a form, short enough to still be the same shop.
  static const _fresh = Duration(minutes: 1);

  /// Inside a building the satellites may be out of sight; where the phone was a
  /// moment ago still says which shop it is. When it was measured goes with it.
  static const _recent = Duration(minutes: 10);

  Place? _last;
  Future<Place>? _finding;

  static Duration _age(Place place) =>
      DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(place.at)).abs();

  static Place _of(Position p) => (
        latitude: p.latitude,
        longitude: p.longitude,
        accuracy: p.accuracy,
        at: p.timestamp.toUtc().millisecondsSinceEpoch,
        mock: p.isMocked,
      );

  @override
  Future<void> check() async {
    if (!await Geolocator.isLocationServiceEnabled()) throw const FieldException(FieldError.locationOff);
    var allowed = await Geolocator.checkPermission();
    if (allowed == LocationPermission.denied) allowed = await Geolocator.requestPermission();
    if (allowed != LocationPermission.always && allowed != LocationPermission.whileInUse) {
      throw const FieldException(FieldError.locationDenied);
    }
    // To within a few kilometres does not say which customer it was.
    if (await Geolocator.getLocationAccuracy() == LocationAccuracyStatus.reduced) {
      throw const FieldException(FieldError.locationDenied, 'rough');
    }
  }

  @override
  Future<Place> find() async {
    await check();
    final last = _last;
    if (last != null && _age(last) < _fresh) return last;
    return _finding ??= _measure().whenComplete(() => _finding = null);
  }

  Future<Place> _measure() async {
    try {
      return _last = _of(await Geolocator.getCurrentPosition(
          locationSettings:
              const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20))));
    } on LocationServiceDisabledException {
      throw const FieldException(FieldError.locationOff);
    } on PermissionDeniedException {
      throw const FieldException(FieldError.locationDenied);
    } on Exception {
      final before = await Geolocator.getLastKnownPosition();
      if (before != null && _age(_of(before)) < _recent) return _of(before);
      throw const FieldException(FieldError.locationUnknown);
    }
  }

  @override
  Future<void> settle(FieldError error) async {
    if (error == FieldError.locationOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}

/// One place, for the demo and the tests: no phone is asked where it is.
class FixedPlace implements PlaceFinder {
  FixedPlace([this.latitude = 30.0444, this.longitude = 31.2357]);
  final double latitude, longitude;

  /// Stands in the way until it is put right.
  FieldError? trouble;

  @override
  Future<void> check() async {
    if (trouble case final error?) throw FieldException(error);
  }

  @override
  Future<Place> find() async {
    await check();
    return (
      latitude: latitude,
      longitude: longitude,
      accuracy: 8.0,
      at: DateTime.now().toUtc().millisecondsSinceEpoch,
      mock: false,
    );
  }

  @override
  Future<void> settle(FieldError error) async => trouble = null;
}
