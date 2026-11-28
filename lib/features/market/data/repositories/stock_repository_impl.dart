import '../../domain/entities/stock.dart';
import '../../domain/repositories/stock_repository.dart';
import '../datasources/stock_remote_data_source.dart';

class StockRepositoryImpl implements StockRepository {
  final StockRemoteDataSource remoteDataSource;

  const StockRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<Stock>> getInstruments() async {
    final models = await remoteDataSource.getInstruments();

    return models.map((model) => model.toEntity()).toList(growable: false);
  }
}
