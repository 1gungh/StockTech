import 'package:flutter_test/flutter_test.dart';
import 'package:stocktech/features/ai_analysis/data/datasources/ai_remote_data_source.dart';

void main() {
  group('AiChatReply', () {
    test('parses backend reply and quantitative output', () {
      final result = AiChatReply.fromJson({
        'reply': 'Analisis berbasis data.',
        'symbol': 'BBCA',
        'ai_narrative_available': false,
        'quantitative': {'direction': 'Bullish', 'score': 70},
        'timestamp': '2026-11-28T15:00:00+07:00',
        'source': 'yfinance',
      });

      expect(result.text, 'Analisis berbasis data.');
      expect(result.aiNarrativeAvailable, isFalse);
      expect(result.symbol, 'BBCA');
      expect(result.quantitative?['score'], 70);
      expect(result.source, 'yfinance');
    });

    test('rejects empty or missing reply instead of fabricating one', () {
      expect(() => AiChatReply.fromJson({}), throwsFormatException);
      expect(
        () => AiChatReply.fromJson({'reply': '   '}),
        throwsFormatException,
      );
    });
  });
}
