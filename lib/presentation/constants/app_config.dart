/// App-wide configuration constants.
abstract final class AppConfig {
  /// Where comments, corrections and suggestions are sent.
  static const contactEmail = 'admin@sidduramisrael.com';

  /// Opens a new message to [contactEmail] with a [subject].
  static Uri contactUri(String subject) => Uri(
        scheme: 'mailto',
        path: contactEmail,
        query: 'subject=${Uri.encodeComponent(subject)}',
      );
}
