/// Keeps the device's screen from turning off and locking.
abstract class IScreenAwake {
  Future<void> keepOn(bool isOn);
}
