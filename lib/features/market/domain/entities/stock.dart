class Stock {
  final String symbol;
  final String name;
  final String? sector;
  final String? subsector;
  final String? board;
  final DateTime? listingDate;
  final int? sharesOutstanding;
  final List<String> indexes;
  final double? last;
  final double? changePct;
  final double? marketCap;

  const Stock({
    required this.symbol,
    required this.name,
    this.sector,
    this.subsector,
    this.board,
    this.listingDate,
    this.sharesOutstanding,
    this.indexes = const [],
    this.last,
    this.changePct,
    this.marketCap,
  });
}
