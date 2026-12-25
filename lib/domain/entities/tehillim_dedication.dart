/// Why Tehillim is said for someone.
enum DedicationKind { refua, iluiNeshama }

/// A person Tehillim is said for. Kept on the device only.
class TehillimDedication {
  const TehillimDedication({required this.name, required this.kind});

  /// As the reader wrote it, e.g. "משה בן שרה".
  final String name;
  final DedicationKind kind;

  @override
  bool operator ==(Object other) =>
      other is TehillimDedication && other.name == name && other.kind == kind;

  @override
  int get hashCode => Object.hash(name, kind);
}
