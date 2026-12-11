import 'package:employee_app/app.dart';
import 'package:employee_app/features/employees/presentation/employee_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_employee_repository.dart';

/// Pumps the whole app with the repository swapped for an in-memory fake.
Future<FakeEmployeeRepository> pumpApp(
  WidgetTester tester, {
  FakeEmployeeRepository? repository,
}) async {
  final repo = repository ?? FakeEmployeeRepository();
  // A tall, phone-like viewport so every sample row is built (lists are lazy).
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [employeeRepositoryProvider.overrideWithValue(repo)],
      child: const EmployeeApp(),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}
