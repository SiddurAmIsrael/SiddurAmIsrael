/// The rating of the app in the store. The device's system does the asking and
/// the sending; the app itself never goes online.
abstract interface class IStoreRating {
  /// Whether this device has a store where the app can be rated.
  bool get isOffered;

  /// Shows the system's own request. The system may choose not to.
  Future<void> ask();

  /// Opens the page of the app in the store, to write a review.
  Future<void> openStorePage();
}
