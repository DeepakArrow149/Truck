enum TripStatus { created, loaded, inTransit, dispatched, closed }

extension TripStatusX on TripStatus {
  String get storageKey {
    switch (this) {
      case TripStatus.created:
        return 'CREATED';
      case TripStatus.loaded:
        return 'LOADED';
      case TripStatus.inTransit:
        return 'IN_TRANSIT';
      case TripStatus.dispatched:
        return 'DISPATCHED';
      case TripStatus.closed:
        return 'CLOSED';
    }
  }

  String get label {
    switch (this) {
      case TripStatus.created:
        return 'Created';
      case TripStatus.loaded:
        return 'Loaded';
      case TripStatus.inTransit:
        return 'In Transit';
      case TripStatus.dispatched:
        return 'Dispatched';
      case TripStatus.closed:
        return 'Closed';
    }
  }

  static TripStatus fromStorage(String key) {
    return TripStatus.values.firstWhere(
      (s) => s.storageKey == key,
      orElse: () => TripStatus.created,
    );
  }

  /// Legal forward transitions for the FSM.
  List<TripStatus> get nextStates {
    switch (this) {
      case TripStatus.created:
        return <TripStatus>[TripStatus.loaded];
      case TripStatus.loaded:
        return <TripStatus>[TripStatus.inTransit];
      case TripStatus.inTransit:
        return <TripStatus>[TripStatus.dispatched];
      case TripStatus.dispatched:
        return <TripStatus>[TripStatus.closed];
      case TripStatus.closed:
        return const <TripStatus>[];
    }
  }

  bool get isActive => this != TripStatus.closed;
}

enum FuelType { diesel, cng, petrol }

extension FuelTypeX on FuelType {
  String get storageKey => name.toUpperCase();
  String get label {
    switch (this) {
      case FuelType.diesel:
        return 'Diesel';
      case FuelType.cng:
        return 'CNG';
      case FuelType.petrol:
        return 'Petrol';
    }
  }

  String get unit {
    switch (this) {
      case FuelType.diesel:
      case FuelType.petrol:
        return 'L';
      case FuelType.cng:
        return 'kg';
    }
  }

  static FuelType fromStorage(String key) {
    return FuelType.values.firstWhere(
      (f) => f.storageKey == key,
      orElse: () => FuelType.diesel,
    );
  }
}
