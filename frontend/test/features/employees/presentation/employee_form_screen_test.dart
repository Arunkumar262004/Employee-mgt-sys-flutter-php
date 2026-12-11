import 'package:employee_app/core/network/api_exception.dart';
import 'package:employee_app/core/utils/date_format.dart';
import 'package:employee_app/features/employees/domain/employee_filter.dart';
import 'package:employee_app/features/employees/presentation/widgets/employee_filter_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_employee_repository.dart';
import '../../../helpers/pump_app.dart';

Future<void> _enter(WidgetTester tester, String field, String text) async {
  final finder = find.byKey(ValueKey('field-$field'));
  await tester.ensureVisible(finder);
  await tester.enterText(finder, text);
}

Future<void> _tapSave(WidgetTester tester) async {
  final save = find.byKey(const ValueKey('save-button'));
  await tester.ensureVisible(save);
  await tester.tap(save);
  await tester.pumpAndSettle();
}

String? _errorTextOf(WidgetTester tester, String field) => tester
    .widget<TextField>(
      find.descendant(
        of: find.byKey(ValueKey('field-$field')),
        matching: find.byType(TextField),
      ),
    )
    .decoration
    ?.errorText;

void main() {
  testWidgets(
    'add: FAB opens form, creates, closes and reloads (R-22, R-24, R-26)',
    (tester) async {
      final repo = await pumpApp(tester);

      await tester.tap(find.byTooltip('Add employee'));
      await tester.pumpAndSettle();
      expect(find.text('Add employee'), findsWidgets);

      await _enter(tester, 'name', 'Riya Sen');
      await _enter(tester, 'email', 'riya.sen@zylu.example');
      await _enter(tester, 'designation', 'QA Engineer');
      await _enter(tester, 'department', 'Engineering');

      // Joining date: the picker opens on today; confirm with OK.
      final dateField = find.byKey(const ValueKey('field-joining_date'));
      await tester.ensureVisible(dateField);
      await tester.tap(dateField);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      final today = DateTime.now();
      expect(find.text(formatIsoDate(today)), findsOneWidget);

      // Switch "Active" off.
      await tester.ensureVisible(find.byKey(const ValueKey('field-is_active')));
      await tester.tap(find.byKey(const ValueKey('field-is_active')));
      await tester.pumpAndSettle();

      await _tapSave(tester);

      expect(repo.writes, ['create']);
      final input = repo.lastInput!;
      expect(input.name, 'Riya Sen');
      expect(input.email, 'riya.sen@zylu.example');
      expect(input.designation, 'QA Engineer');
      expect(input.department, 'Engineering');
      expect(formatIsoDate(input.joiningDate), formatIsoDate(today));
      expect(input.isActive, isFalse);

      // Back on the list: reloaded, new employee visible, confirmation shown.
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(repo.fetches, hasLength(2));
      expect(find.text('Riya Sen'), findsOneWidget);
      expect(find.text('Employee added'), findsOneWidget);
    },
  );

  testWidgets('client validation blocks an empty or invalid form (R-23)', (
    tester,
  ) async {
    final repo = await pumpApp(tester);
    await tester.tap(find.byTooltip('Add employee'));
    await tester.pumpAndSettle();

    await _tapSave(tester);

    for (final message in [
      'Name is required',
      'Email is required',
      'Designation is required',
      'Department is required',
      'Joining date is required',
    ]) {
      expect(find.text(message), findsOneWidget);
    }

    await _enter(tester, 'email', 'not-an-email');
    await _tapSave(tester);
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(repo.writes, isEmpty);
  });

  testWidgets('server 422 errors appear under the matching field (R-24)', (
    tester,
  ) async {
    final repo = FakeEmployeeRepository()
      ..writeError = const ValidationException(
        'The email has already been taken.',
        {'email': 'The email has already been taken.'},
      );
    await pumpApp(tester, repository: repo);

    await tester.tap(find.text('Aarav Sharma'));
    await tester.pumpAndSettle();
    await _tapSave(tester);

    expect(find.text('Edit employee'), findsOneWidget); // still open
    expect(_errorTextOf(tester, 'email'), 'The email has already been taken.');

    // Typing clears that field's server error.
    await _enter(tester, 'email', 'new.address@zylu.example');
    await tester.pump();
    expect(_errorTextOf(tester, 'email'), isNull);
  });

  testWidgets(
    'edit: tapping a row pre-fills the form and updates (R-22, R-26)',
    (tester) async {
      final repo = await pumpApp(tester);

      await tester.tap(find.text('Aarav Sharma'));
      await tester.pumpAndSettle();

      expect(find.text('Edit employee'), findsOneWidget);
      expect(find.text('aarav.sharma@zylu.example'), findsOneWidget);
      expect(find.text('2017-04-03'), findsOneWidget);

      await _enter(tester, 'designation', 'Director of Engineering');
      await _tapSave(tester);

      expect(repo.writes, ['update:1']);
      expect(repo.lastInput!.designation, 'Director of Engineering');
      expect(repo.lastInput!.email, 'aarav.sharma@zylu.example');
      expect(find.text('Employee updated'), findsOneWidget);
      expect(repo.fetches, hasLength(2));
    },
  );

  testWidgets('delete asks for confirmation; Cancel does nothing (R-25)', (
    tester,
  ) async {
    final repo = await pumpApp(tester);

    await tester.tap(find.text('Divya Menon'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Divya Menon?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.writes, isEmpty);
    expect(find.text('Edit employee'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(repo.writes, ['delete:3']);
    expect(find.text('Employee deleted'), findsOneWidget);
    expect(find.text('Divya Menon'), findsNothing);
  });

  testWidgets('a failed save keeps the form open with the input (R-24)', (
    tester,
  ) async {
    final repo = FakeEmployeeRepository()
      ..writeError = const ApiException(
        'The server responded with an error (HTTP 500).',
      );
    await pumpApp(tester, repository: repo);

    await tester.tap(find.text('Arjun Kapoor'));
    await tester.pumpAndSettle();
    await _enter(tester, 'name', 'Arjun K.');
    await _tapSave(tester);

    expect(find.text('Edit employee'), findsOneWidget);
    expect(find.text('Arjun K.'), findsOneWidget);
    expect(find.textContaining('HTTP 500'), findsOneWidget);
  });

  testWidgets(
    'after a save, the list reloads with the current filters kept (R-36)',
    (tester) async {
      final repo = await pumpApp(tester);

      await tester.enterText(find.byKey(const ValueKey('search-field')), 'eng');
      await tester.pump(EmployeeFilterBar.searchDebounce);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('status-active')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Aarav Sharma'));
      await tester.pumpAndSettle();
      await _enter(tester, 'designation', 'VP Engineering');
      await _tapSave(tester);

      expect(
        repo.fetches.last,
        const EmployeeFilter(search: 'eng', status: StatusFilter.active),
      );
      expect(find.text('Showing 1 of 4 · 0 highlighted'), findsOneWidget);
    },
  );
}
