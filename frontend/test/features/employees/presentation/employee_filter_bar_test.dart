import 'package:employee_app/features/employees/domain/employee_filter.dart';
import 'package:employee_app/features/employees/presentation/widgets/employee_filter_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_app.dart';

final _search = find.byKey(const ValueKey('search-field'));

void main() {
  testWidgets('search is debounced: one query after typing stops (R-32)', (
    tester,
  ) async {
    final repo = await pumpApp(tester);
    expect(repo.fetches, hasLength(1));

    await tester.enterText(_search, 'a');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(_search, 'ar');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(_search, 'arj');
    await tester.pump(
      EmployeeFilterBar.searchDebounce - const Duration(milliseconds: 1),
    );
    expect(repo.fetches, hasLength(1), reason: 'no query while still typing');

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();

    expect(repo.fetches, hasLength(2));
    expect(repo.fetches.last.search, 'arj');
    expect(find.text('Arjun Kapoor'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsNothing);
    expect(find.text('Showing 1 of 4 · 0 highlighted'), findsOneWidget); // R-35
  });

  testWidgets('clear (×) resets the search immediately', (tester) async {
    final repo = await pumpApp(tester);
    await tester.enterText(_search, 'meera');
    await tester.pump(EmployeeFilterBar.searchDebounce);
    await tester.pumpAndSettle();
    expect(find.text('Aarav Sharma'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();

    expect(repo.fetches.last.search, '');
    expect(find.text('Aarav Sharma'), findsOneWidget);
    expect(find.text('4 employees · 1 highlighted'), findsOneWidget);
  });

  testWidgets('status chips filter immediately (R-33)', (tester) async {
    final repo = await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('status-inactive')));
    await tester.pumpAndSettle();

    expect(repo.fetches.last.status, StatusFilter.inactive);
    expect(find.text('Divya Menon'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsNothing);
    expect(find.text('Showing 1 of 4 · 0 highlighted'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('status-all')));
    await tester.pumpAndSettle();
    expect(find.text('4 employees · 1 highlighted'), findsOneWidget);
  });

  testWidgets('"5+ yrs only" shows only highlighted employees (R-30, R-33)', (
    tester,
  ) async {
    final repo = await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('highlighted-chip')));
    await tester.pumpAndSettle();

    expect(repo.fetches.last.highlightedOnly, isTrue);
    expect(find.text('Aarav Sharma'), findsOneWidget);
    expect(find.text('Arjun Kapoor'), findsNothing);
    expect(find.text('Showing 1 of 4 · 1 highlighted'), findsOneWidget);
  });

  testWidgets(
    'department chip opens a picker built from meta.departments (R-33)',
    (tester) async {
      final repo = await pumpApp(tester);

      await tester.tap(find.byKey(const ValueKey('department-chip')));
      await tester.pumpAndSettle();
      expect(find.text('All departments'), findsOneWidget);
      for (final d in ['Engineering', 'Product', 'Sales']) {
        expect(find.widgetWithText(ListTile, d), findsOneWidget);
      }

      await tester.tap(find.widgetWithText(ListTile, 'Sales'));
      await tester.pumpAndSettle();

      expect(repo.fetches.last.department, 'Sales');
      expect(find.text('Meera Pillai'), findsOneWidget);
      expect(find.text('Aarav Sharma'), findsNothing);
      // Chip now shows the chosen department.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('department-chip')),
          matching: find.text('Sales'),
        ),
        findsOneWidget,
      );

      // Back to all departments.
      await tester.tap(find.byKey(const ValueKey('department-chip')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All departments'));
      await tester.pumpAndSettle();
      expect(repo.fetches.last.department, isNull);
      expect(find.text('Aarav Sharma'), findsOneWidget);
    },
  );

  testWidgets(
    'no match shows empty state; Clear filters resets everything (R-35)',
    (tester) async {
      final repo = await pumpApp(tester);

      await tester.tap(find.byKey(const ValueKey('status-active')));
      await tester.pumpAndSettle();
      await tester.enterText(_search, 'nobody');
      await tester.pump(EmployeeFilterBar.searchDebounce);
      await tester.pumpAndSettle();

      expect(find.text('No employees match your search'), findsOneWidget);

      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();

      expect(repo.fetches.last, const EmployeeFilter());
      expect(find.text('4 employees · 1 highlighted'), findsOneWidget);
      // The search box was cleared too.
      expect(tester.widget<TextField>(_search).controller!.text, isEmpty);
    },
  );

  testWidgets('combined filters are sent together (AND)', (tester) async {
    final repo = await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('status-active')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('highlighted-chip')));
    await tester.pumpAndSettle();
    await tester.enterText(_search, 'eng');
    await tester.pump(EmployeeFilterBar.searchDebounce);
    await tester.pumpAndSettle();

    expect(
      repo.fetches.last,
      const EmployeeFilter(
        search: 'eng',
        status: StatusFilter.active,
        highlightedOnly: true,
      ),
    );
    expect(find.text('Aarav Sharma'), findsOneWidget);
    expect(find.text('Divya Menon'), findsNothing);
  });
}
