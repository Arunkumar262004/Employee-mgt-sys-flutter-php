import 'package:flutter/material.dart';

import 'features/employees/presentation/screens/employee_list_screen.dart';

/// Root widget: app-wide theme and the first screen.
///
/// It doesn't create a ProviderScope itself. main.dart (and tests) wrap it in
/// one, so tests can replace providers (e.g. a fake repository).
class EmployeeApp extends StatelessWidget {
  const EmployeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zylu Employees',
      debugShowCheckedModeBanner: false,
      // Material 3 with a palette derived from one seed colour.
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: const EmployeeListScreen(),
    );
  }
}
