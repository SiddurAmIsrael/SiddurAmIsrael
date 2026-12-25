import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';

abstract class ITehillimRepository {
  Future<TehillimBook> load();
}
