import 'package:flutter/material.dart';

import '../../domain/employee_page.dart';
import 'employee_tile.dart';

/// First item of the list: totals (SPEC R-13, R-35) and colour legend (SPEC R-12).
///
///   No filter:   "15 employees · 6 highlighted"
///   Filtered:    "Showing 3 of 15 · 1 highlighted"
///   Legend:      [green square] Active employees with more than 5 years of service
class EmployeeSummaryHeader extends StatelessWidget {
  const EmployeeSummaryHeader({
    super.key,
    required this.page,
    required this.filtered,
  });

  final EmployeePage page;

  /// True when any search/filter is active.
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = filtered
        ? 'Showing ${page.matched} of ${page.total} · ${page.longServingActive} highlighted'
        : '${page.total} employees · ${page.longServingActive} highlighted';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            summary,
            key: const ValueKey('summary'),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: HighlightColors.background,
                  border: Border.all(color: HighlightColors.accent, width: 2),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Active employees with more than ${page.thresholdYears} years of service',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
