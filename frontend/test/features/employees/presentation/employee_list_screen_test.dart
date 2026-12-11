import 'package:employee_app/core/network/api_exception.dart';
import 'package:employee_app/features/employees/presentation/widgets/employee_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_employee_repository.dart';
import '../../../helpers/pump_app.dart';

BoxDecoration _decorationOf(WidgetTester tester, int id) {
  final container = tester.widget<Container>(
    find.byKey(ValueKey('employee-tile-$id')),
  );
  return container.decoration! as BoxDecoration;
}

void main() {
  testWidgets('shows every employee (R-10)', (tester) async {
    await pumpApp(tester);

    for (final name in [
      'Aarav Sharma',
      'Arjun Kapoor',
      'Divya Menon',
      'Meera Pillai',
    ]) {
      expect(find.text(name), findsOneWidget);
    }
    // Status inside the row (the filter bar also has an "Inactive" chip).
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('employee-tile-3')),
        matching: find.text('Inactive'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Joined 3 Apr 2017 · 9 yrs'), findsOneWidget);
  });

  testWidgets(
    'only long-serving active employees are green with a badge (R-11, R-12)',
    (tester) async {
      await pumpApp(tester);

      expect(_decorationOf(tester, 1).color, HighlightColors.background);
      expect(
        (_decorationOf(tester, 1).border! as Border).left.color,
        HighlightColors.accent,
      );

      for (final id in [2, 3, 4]) {
        expect(
          _decorationOf(tester, id).color,
          isNot(HighlightColors.background),
        );
        expect(
          (_decorationOf(tester, id).border! as Border).left.color,
          Colors.transparent,
        );
      }

      expect(find.byKey(const ValueKey('long-service-badge')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('employee-tile-1')),
          matching: find.text('5+ yrs'),
        ),
        findsOneWidget,
      );
      expect(
        find.text('Active employees with more than 5 years of service'),
        findsOneWidget,
      );
    },
  );

  testWidgets('summary header shows totals (R-13)', (tester) async {
    await pumpApp(tester);
    expect(find.text('4 employees · 1 highlighted'), findsOneWidget);
  });

  testWidgets('error state shows a message and Retry recovers (R-14)', (
    tester,
  ) async {
    final repo = FakeEmployeeRepository()
      ..fetchErrors.add(
        const ApiException('The server responded with an error (HTTP 503).'),
      );
    await pumpApp(tester, repository: repo);

    expect(find.textContaining('HTTP 503'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(repo.fetches, hasLength(2));
    expect(find.text('Aarav Sharma'), findsOneWidget);
  });

  testWidgets('no employees at all shows an empty state (R-14)', (
    tester,
  ) async {
    await pumpApp(tester, repository: FakeEmployeeRepository([]));
    expect(find.text('No employees found'), findsOneWidget);
    expect(find.text('Clear filters'), findsNothing);
  });

  testWidgets('refresh action reloads data (R-15)', (tester) async {
    final repo = await pumpApp(tester);

    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();

    expect(repo.fetches, hasLength(2));
    expect(find.text('Aarav Sharma'), findsOneWidget);
  });
}
