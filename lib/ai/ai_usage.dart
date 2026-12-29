import 'package:firebase_ai/firebase_ai.dart' hide LatLng;

/// Token prices and monthly-cap math for Flight Intelligence.
class AiUsage {
  static const double monthlyCapUsd = 4.0;
  // Last in-flight turns may push recorded spend over the cap. Rules allow
  // that overage up to this ceiling, then refuse further ledger writes.
  static const double maxRecordedUsd = 8.0;
  static const double searchQueryUsd = 0.014;
  static const double missingUsageFloorUsd = 0.05;

  static String monthId([DateTime? now]) {
    final DateTime utc = (now ?? DateTime.now()).toUtc();
    final String month = utc.month.toString().padLeft(2, '0');
    return '${utc.year}-$month';
  }

  static AiPrices pricesFor([DateTime? now]) {
    final DateTime utc = (now ?? DateTime.now()).toUtc();
    if (utc.isBefore(DateTime.utc(2027, 1, 1))) {
      return const AiPrices(inputPerMillion: 0.75, cachedInputPerMillion: 0.075, outputPerMillion: 3.75);
    }
    return const AiPrices(inputPerMillion: 1.50, cachedInputPerMillion: 0.15, outputPerMillion: 7.50);
  }

  static AiUsageDelta fromResponse(
    GenerateContentResponse? response, {
    int searchQueries = 0,
    DateTime? now,
  }) {
    if (response == null || response.usageMetadata == null) {
      return AiUsageDelta(
        costUsd: missingUsageFloorUsd + (searchQueries * searchQueryUsd),
        searchQueries: searchQueries,
      );
    }
    final UsageMetadata usage = response.usageMetadata!;
    final int promptTokens = usage.promptTokenCount ?? 0;
    final int cachedTokens = (usage.cachedContentTokenCount ?? 0).clamp(0, promptTokens);
    final int outputTokens = (usage.candidatesTokenCount ?? 0) + (usage.thoughtsTokenCount ?? 0);
    return AiUsageDelta(
      inputTokens: promptTokens,
      outputTokens: outputTokens,
      searchQueries: searchQueries,
      costUsd: costUsd(
        promptTokens: promptTokens,
        cachedTokens: cachedTokens,
        outputTokens: outputTokens,
        searchQueries: searchQueries,
        now: now,
      ),
    );
  }

  static double costUsd({
    required int promptTokens,
    required int cachedTokens,
    required int outputTokens,
    int searchQueries = 0,
    DateTime? now,
  }) {
    final AiPrices prices = pricesFor(now);
    final int billedPrompt = (promptTokens - cachedTokens).clamp(0, promptTokens);
    return (billedPrompt * prices.inputPerMillion / 1000000) +
        (cachedTokens * prices.cachedInputPerMillion / 1000000) +
        (outputTokens * prices.outputPerMillion / 1000000) +
        (searchQueries * searchQueryUsd);
  }

  static bool hasBudget(double spentUsd) => spentUsd < monthlyCapUsd;

  static String capReachedMessage() {
    return 'Flight Intelligence monthly limit of \$${monthlyCapUsd.toStringAsFixed(0)} has been reached. It resets next month.';
  }

  static String remainingLabel(double spentUsd) {
    final double remaining = (monthlyCapUsd - spentUsd).clamp(0, monthlyCapUsd);
    return 'Monthly use: \$${spentUsd.toStringAsFixed(2)} of \$${monthlyCapUsd.toStringAsFixed(2)} (\$${remaining.toStringAsFixed(2)} left)';
  }
}

class AiPrices {
  const AiPrices({
    required this.inputPerMillion,
    required this.cachedInputPerMillion,
    required this.outputPerMillion,
  });

  final double inputPerMillion;
  final double cachedInputPerMillion;
  final double outputPerMillion;
}

class AiUsageDelta {
  const AiUsageDelta({
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.searchQueries = 0,
    this.costUsd = 0,
  });

  final int inputTokens;
  final int outputTokens;
  final int searchQueries;
  final double costUsd;

  AiUsageDelta operator +(AiUsageDelta other) {
    return AiUsageDelta(
      inputTokens: inputTokens + other.inputTokens,
      outputTokens: outputTokens + other.outputTokens,
      searchQueries: searchQueries + other.searchQueries,
      costUsd: costUsd + other.costUsd,
    );
  }
}

class AiUsageSnapshot {
  const AiUsageSnapshot({
    required this.month,
    required this.costUsd,
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.searchQueries = 0,
  });

  final String month;
  final double costUsd;
  final int inputTokens;
  final int outputTokens;
  final int searchQueries;

  bool get hasBudget => AiUsage.hasBudget(costUsd);
}
