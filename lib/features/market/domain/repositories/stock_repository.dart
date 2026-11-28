import '../entities/stock.dart';

abstract interface class StockRepository {
  Future<List<Stock>> getInstruments();
}
