/// In which Adar of a leap year one who died in Adar of an ordinary year is
/// remembered.
enum AdarCustom { first, second, both }

/// The day a person died, by the Hebrew calendar. Kept on the device only.
class Yahrzeit {
  const Yahrzeit({
    required this.name,
    required this.year,
    required this.month,
    required this.day,
    this.adar,
  });

  /// As the user wrote it, e.g. "משה בן שרה".
  final String name;

  /// The Hebrew date, with the months numbered as in `HebrewDate`.
  final int year;
  final int month;
  final int day;

  /// Null follows the custom of the nusach.
  final AdarCustom? adar;

  @override
  bool operator ==(Object other) =>
      other is Yahrzeit &&
      other.name == name &&
      other.year == year &&
      other.month == month &&
      other.day == day &&
      other.adar == adar;

  @override
  int get hashCode => Object.hash(name, year, month, day, adar);
}
