/// What the installed app says about itself.
abstract interface class IAppInfo {
  /// The version and build, such as "1.1.0 (35)". Null when it is not known.
  Future<String?> version();
}
