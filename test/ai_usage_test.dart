import 'package:avaremp/ai/ai_usage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('month id uses UTC year and month', () {
    expect(AiUsage.monthId(DateTime.utc(2026, 12, 29, 23)), '2026-12');
    expect(AiUsage.monthId(DateTime.utc(2027, 1, 1)), '2027-01');
  });

  test('January 2027 prices cost more than December 2026 prices', () {
    const int prompt = 1000000;
    const int output = 1000000;
    final double december = AiUsage.costUsd(
      promptTokens: prompt,
      cachedTokens: 0,
      outputTokens: output,
      now: DateTime.utc(2026, 12, 29),
    );
    final double january = AiUsage.costUsd(
      promptTokens: prompt,
      cachedTokens: 0,
      outputTokens: output,
      now: DateTime.utc(2027, 1, 1),
    );
    expect(december, closeTo(4.50, 0.0001));
    expect(january, closeTo(9.00, 0.0001));
  });

  test('search queries add list price to the monthly cost', () {
    final double cost = AiUsage.costUsd(
      promptTokens: 0,
      cachedTokens: 0,
      outputTokens: 0,
      searchQueries: 2,
      now: DateTime.utc(2027, 1, 1),
    );
    expect(cost, closeTo(0.028, 0.0001));
  });

  test('budget remains until spend reaches four dollars', () {
    expect(AiUsage.hasBudget(3.99), isTrue);
    expect(AiUsage.hasBudget(4.0), isFalse);
    expect(AiUsage.maxRecordedUsd, 8.0);
    expect(AiUsage.capReachedMessage(), contains('\$4'));
    expect(AiUsage.remainingLabel(1.25), contains('\$2.75 left'));
  });

  test('usage deltas add token counts and cost', () {
    const AiUsageDelta first = AiUsageDelta(inputTokens: 10, outputTokens: 4, costUsd: 0.01);
    const AiUsageDelta second = AiUsageDelta(inputTokens: 5, searchQueries: 1, costUsd: 0.02);
    final AiUsageDelta total = first + second;
    expect(total.inputTokens, 15);
    expect(total.outputTokens, 4);
    expect(total.searchQueries, 1);
    expect(total.costUsd, closeTo(0.03, 0.0001));
  });
}
