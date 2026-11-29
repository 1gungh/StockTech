import 'package:dio/dio.dart';

class AiChatReply {
  final String text;
  final String? symbol;
  final Map<String, dynamic>? quantitative;
  final List<Map<String, dynamic>> candidates;
  final String? timestamp;
  final String? source;
  final bool aiNarrativeAvailable;

  const AiChatReply({
    required this.text,
    required this.aiNarrativeAvailable,
    this.symbol,
    this.quantitative,
    this.candidates = const [],
    this.timestamp,
    this.source,
  });

  factory AiChatReply.fromJson(Map<String, dynamic> json) {
    final reply = json['reply'];
    if (reply is! String || reply.trim().isEmpty) {
      throw const FormatException('Respons AI tidak memiliki teks jawaban.');
    }

    final rawQuantitative = json['quantitative'];
    final rawCandidates = json['candidates'];

    return AiChatReply(
      text: reply.trim(),
      aiNarrativeAvailable: json['ai_narrative_available'] == true,
      symbol: json['symbol'] is String ? json['symbol'] as String : null,
      quantitative: rawQuantitative is Map
          ? Map<String, dynamic>.from(rawQuantitative)
          : null,
      candidates: rawCandidates is List
          ? rawCandidates
                .whereType<Map>()
                .map(Map<String, dynamic>.from)
                .toList(growable: false)
          : const [],
      timestamp: json['timestamp'] is String
          ? json['timestamp'] as String
          : null,
      source: json['source'] is String ? json['source'] as String : null,
    );
  }
}

class AiRemoteDataSource {
  final Dio dio;

  const AiRemoteDataSource({required this.dio});

  Future<AiChatReply> sendMessage(String message) async {
    final response = await dio.post<Map<String, dynamic>>(
      '/ai/chat',
      data: {'message': message},
    );

    final payload = response.data;
    if (payload == null) {
      throw const FormatException('Respons AI kosong.');
    }

    return AiChatReply.fromJson(payload);
  }
}
