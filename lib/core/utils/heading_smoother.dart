import 'dart:async';
import 'dart:math' as math;

/// Shortest signed way, in degrees `(-180, 180]`, from [from] to [to].
double shortestTurn(double from, double to) {
  final d = (to - from) % 360;
  return d > 180 ? d - 360 : d;
}

/// Turns jittery compass readings into a calm, continuous angle.
///
/// [angle] glides toward the target along the shortest way and is never
/// wrapped, so crossing 0°/360° cannot spin a pointer the long way round.
class HeadingSmoother {
  HeadingSmoother({
    this.timeConstant = const Duration(milliseconds: 160),
    this.restBand = 0.4,
  });

  /// Time to cover about two thirds of the way to a new reading.
  final Duration timeConstant;

  /// Differences below this many degrees are sensor noise and are ignored.
  final double restBand;

  double? _angle;
  double get angle => _angle ?? 0;

  /// Moves toward [target] by the share due after [elapsed]. The first call
  /// lands on the target at once.
  void advance(double target, Duration elapsed) {
    final current = _angle;
    if (current == null) {
      _angle = shortestTurn(0, target);
      return;
    }
    final turn = shortestTurn(current, target);
    if (turn.abs() < restBand) return;
    final share = 1 -
        math.exp(-elapsed.inMicroseconds / timeConstant.inMicroseconds);
    _angle = current + turn * share;
  }
}

/// Decides whether the user faces the target, without flickering at the edge:
/// it takes [enter] degrees to be on target and more than [exit] to leave it.
class FacingDetector {
  FacingDetector({this.enter = 5, this.exit = 9});

  final double enter;
  final double exit;

  bool _facing = false;
  bool get isFacing => _facing;

  /// Takes the angle to the target; returns whether [isFacing] changed.
  bool update(double angle) {
    final off = shortestTurn(0, angle).abs();
    final next = off <= (_facing ? exit : enter);
    final changed = next != _facing;
    _facing = next;
    return changed;
  }
}

/// Drops momentary `null` readings once a real one has arrived. Before that a
/// `null` passes through, so the UI can say there is no usable compass.
Stream<double?> dropDropouts(Stream<double?> readings) {
  var hasReading = false;
  return readings.where((r) {
    if (r != null) hasReading = true;
    return r != null || !hasReading;
  });
}

/// Says `null` when [readings] stay silent for [patience] from the start, as on
/// a device without a magnetometer. Later silence only means that nothing moved.
Stream<double?> nullWhenSilent(
  Stream<double?> readings, {
  Duration patience = const Duration(seconds: 6),
}) {
  late final StreamController<double?> out;
  StreamSubscription<double?>? source;
  Timer? timer;
  out = StreamController<double?>(
    onListen: () {
      timer = Timer(patience, () => out.add(null));
      source = readings.listen(
        (r) {
          timer?.cancel();
          out.add(r);
        },
        onError: out.addError,
        onDone: out.close,
      );
    },
    onCancel: () {
      timer?.cancel();
      return source?.cancel();
    },
  );
  return out.stream;
}

/// Whether an iOS [heading] stands for "true north unknown". Core Location
/// reports -1, and flutter_compass then adds the turn of the screen to it.
bool isUnknownNorth(double heading) =>
    const [-1.0, -91.0, 89.0, 179.0].contains(heading);
