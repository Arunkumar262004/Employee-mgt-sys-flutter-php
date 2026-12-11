import 'employee.dart';

/// One result of listing employees: the (filtered) rows plus summary counts (SPEC R-7).
class EmployeePage {
  const EmployeePage({
    required this.employees,
    required this.total,
    required this.matched,
    required this.longServingActive,
    required this.departments,
    required this.thresholdYears,
  });

  final List<Employee> employees;

  /// All employees, ignoring filters.
  final int total;

  /// Employees returned after filters.
  final int matched;

  /// Highlighted employees among the returned ones.
  final int longServingActive;

  /// Distinct departments across all employees (for the department filter).
  final List<String> departments;

  final int thresholdYears;
}
