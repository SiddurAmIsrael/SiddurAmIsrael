import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';

import 'package:siddur_am_israel_chai/domain/services/i_store_rating.dart';

class StoreRating implements IStoreRating {
  const StoreRating();

  static const _appStoreId = '6776970833';

  /// Only in the App Store so far.
  @override
  bool get isOffered => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<void> ask() async {
    try {
      final review = InAppReview.instance;
      if (await review.isAvailable()) await review.requestReview();
    } on PlatformException {
      // Nothing is lost: it is only a request.
    }
  }

  @override
  Future<void> openStorePage() async {
    try {
      await InAppReview.instance.openStoreListing(appStoreId: _appStoreId);
    } on PlatformException {
      // The store did not open; the user is still in the settings.
    }
  }
}
