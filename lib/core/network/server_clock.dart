/// Follows the SERVER clock (remote mode). Reservation/review deadlines come
/// from the server, so countdowns must not trust the device clock.
class ServerClock {
  Duration _offset = Duration.zero;

  Duration get offset => _offset;

  DateTime now() => DateTime.now().add(_offset);

  void update(DateTime serverTime) {
    _offset = serverTime.difference(DateTime.now());
  }
}
