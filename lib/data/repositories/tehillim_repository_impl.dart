import 'package:siddur_am_israel_chai/data/datasources/local/tehillim_datasource.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/domain/repositories/i_tehillim_repository.dart';

class TehillimRepositoryImpl implements ITehillimRepository {
  const TehillimRepositoryImpl(this._datasource);

  final TehillimDatasource _datasource;

  @override
  Future<TehillimBook> load() => _datasource.load();
}
