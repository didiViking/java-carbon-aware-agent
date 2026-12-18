package org.greenjava;

import java.util.Map;

public record Report(
    long transactionCount,
    long totalRevenueCents,
    Map<String, Long> revenueByCategory
) {}
