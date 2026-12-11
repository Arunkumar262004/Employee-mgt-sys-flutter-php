/// An employee as the app sees it (SPEC §3). Pure Dart: no JSON, no Flutter.
///
/// Instances are created by the data layer (`EmployeeJson.employee`) from API
/// responses; the UI only reads them.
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

  /// Database id; used in URLs such as `/employees/{id}`.
  final int id;

  final String name;

  /// Unique across employees (the server rejects duplicates).
  final String email;

  /// Job title, e.g. "Senior Engineer".
  final String designation;

  final String department;

  /// Date only (time is always midnight).
  final DateTime joiningDate;

  /// False once the employee has left.
  final bool isActive;

  /// Whole years completed since [joiningDate], computed by the server for today.
  final int yearsOfService;

  /// True when the row is shown in green: active AND more than 5 years of service.
  /// Decided by the backend (SPEC R-4); the client never re-derives it.
  final bool isLongServingActive;
}

/// The writable fields of an employee, used to create or update one (SPEC R-17, R-18).
///
/// It has no `id` and no derived fields: those belong to the server.
/// Values are sent as typed; the data layer trims whitespace before sending.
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
