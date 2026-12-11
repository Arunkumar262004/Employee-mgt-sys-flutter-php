/// An employee as the app sees it (SPEC §3). Pure Dart: no JSON, no Flutter.
class Employee {
  const Employee({
    required this.id,
    required this.name,
    required this.email,
    required this.designation,
    required this.department,
    required this.joiningDate,
    required this.isActive,
    required this.yearsOfService,
    required this.isLongServingActive,
  });

  final int id;
  final String name;
  final String email;
  final String designation;
  final String department;
  final DateTime joiningDate;
  final bool isActive;
  final int yearsOfService;

  /// Decided by the backend (SPEC R-4); the client never re-derives it.
  final bool isLongServingActive;
}

/// The writable fields of an employee, used to create or update one (SPEC R-17, R-18).
class EmployeeInput {
  const EmployeeInput({
    required this.name,
    required this.email,
    required this.designation,
    required this.department,
    required this.joiningDate,
    required this.isActive,
  });

  final String name;
  final String email;
  final String designation;
  final String department;
  final DateTime joiningDate;
  final bool isActive;
}
