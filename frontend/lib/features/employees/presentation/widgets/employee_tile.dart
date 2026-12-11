import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/employee.dart';

/// Colours used to highlight long-serving active employees (SPEC R-11).
class HighlightColors {
  const HighlightColors._();

  static const Color background = Color(0xFFD7F5DC); // light green
  static const Color accent = Color(0xFF2E7D32); // green 800
}

/// One row in the employee list.
///
/// Layout:  [initials]  Name                         Active / Inactive
///                      Designation · Department     [5+ yrs badge]
///                      Joined 3 Apr 2017 · 9 yrs
///
/// Long-serving active employees ([Employee.isLongServingActive]) get a green
/// background, a green left border and a badge (SPEC R-11, R-12).
class EmployeeTile extends StatelessWidget {
  const EmployeeTile({
    super.key,
    required this.employee,
    required this.thresholdYears,
    this.onTap,
  });

  final Employee employee;

  /// The "5" in "more than 5 years", shown on the badge (from the API's meta).
  final int thresholdYears;

  /// Opens the edit form (SPEC R-22).
  final VoidCallback? onTap;

  /// e.g. "3 Apr 2017".
  static final DateFormat _dateFormat = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlighted = employee.isLongServingActive;

    // Screen readers announce why a row is highlighted, because colour alone
    // carries no meaning for them.
    return Semantics(
      label: highlighted
          ? '${employee.name}, active, more than $thresholdYears years of service'
          : null,
      child: Container(
        // Tests find rows by this key to check the highlight colours.
        key: ValueKey('employee-tile-${employee.id}'),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: highlighted
              ? HighlightColors.background
              : theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          // Normal rows keep a transparent border of the same width, so text
          // lines up whether or not a row is highlighted.
          border: Border(
            left: BorderSide(
              color: highlighted ? HighlightColors.accent : Colors.transparent,
              width: 6,
            ),
          ),
        ),
        // Own (transparent) Material so the tap ripple paints above the green background.
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            onTap: onTap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 6,
            ),
            leading: CircleAvatar(
              backgroundColor: highlighted
                  ? HighlightColors.accent
                  : theme.colorScheme.primaryContainer,
              foregroundColor: highlighted
                  ? Colors.white
                  : theme.colorScheme.onPrimaryContainer,
              child: Text(_initials(employee.name)),
            ),
            title: Text(
              employee.name,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              '${employee.designation} · ${employee.department}\n'
              'Joined ${_dateFormat.format(employee.joiningDate)} · '
              '${employee.yearsOfService} ${employee.yearsOfService == 1 ? 'yr' : 'yrs'}',
            ),
            isThreeLine: true,
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatusChip(isActive: employee.isActive),
                if (highlighted) ...[
                  const SizedBox(height: 6),
                  _LongServiceBadge(thresholdYears: thresholdYears),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "Aarav Sharma" -> "AS"; "Madonna" -> "M". Used in the avatar.
  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}

/// "Active" (grey) or "Inactive" (red) label at the right of a row.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? Colors.blueGrey.shade700 : Colors.red.shade700;
    return Text(
      isActive ? 'Active' : 'Inactive',
      style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
    );
  }
}

/// Green "5+ yrs" pill with an award icon. It shows the highlight without
/// relying on colour, which helps colour-blind users (SPEC R-12).
class _LongServiceBadge extends StatelessWidget {
  const _LongServiceBadge({required this.thresholdYears});

  final int thresholdYears;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('long-service-badge'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: HighlightColors.accent,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.workspace_premium, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            '$thresholdYears+ yrs',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
