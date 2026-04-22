import 'package:flutter_test/flutter_test.dart';
import 'package:truck_trip/shared/models/enums.dart';

void main() {
  group('TripStatus FSM', () {
    test('created → loaded', () {
      expect(TripStatus.created.nextStates, <TripStatus>[TripStatus.loaded]);
    });

    test('loaded → inTransit', () {
      expect(TripStatus.loaded.nextStates, <TripStatus>[TripStatus.inTransit]);
    });

    test('inTransit → dispatched', () {
      expect(TripStatus.inTransit.nextStates,
          <TripStatus>[TripStatus.dispatched]);
    });

    test('dispatched → closed', () {
      expect(
          TripStatus.dispatched.nextStates, <TripStatus>[TripStatus.closed]);
    });

    test('closed is terminal', () {
      expect(TripStatus.closed.nextStates, isEmpty);
      expect(TripStatus.closed.isActive, isFalse);
    });

    test('storage key round-trip', () {
      for (final s in TripStatus.values) {
        expect(TripStatusX.fromStorage(s.storageKey), s);
      }
    });
  });
}
