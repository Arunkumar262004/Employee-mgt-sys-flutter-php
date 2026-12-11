import '../../../core/utils/date_format.dart';
import '../domain/employee.dart';
import '../domain/employee_filter.dart';
import '../domain/employee_page.dart';

/// Translation between the API's JSON (SPEC §5) and domain objects.
/// This is the only place that knows the wire format.
///
/// The casts (`as int`, `as String`, ...) throw on a wrong shape. The repository
/// turns that into a readable MalformedResponseException.
abstract final class EmployeeJson {
  /// One employee object: `{ "id": 1, "name": ..., "joining_date": "2017-04-03", ... }`.
  static Employee employee(Map<String, dynamic> json) => Employee(
    id: json['id'] as int,
    name: json['name'] as String,
    email: json['email'] as String,
    designation: json['designation'] as String,
    department: json['department'] as String,
    joiningDate: DateTime.parse(json['joining_date'] as String),
    isActive: json['is_active'] as bool,
    yearsOfService: json['years_of_service'] as int,
    isLongServingActive: json['is_long_serving_active'] as bool,
  );

  /// The list response: `{ "data": [ ...employees ], "meta": { counts, departments } }`.
  static EmployeePage page(Map<String, dynamic> json) {
    final employees = (json['data'] as List<dynamic>)
        .map((e) => employee(e as Map<String, dynamic>))
        .toList(growable: false);
    // Each meta field has a fallback, so an older backend without some
    // fields (e.g. before v1.3 had no `matched`) still works.
    final meta = json['meta'] as Map<String, dynamic>? ?? const {};

    return EmployeePage(
      employees: employees,
      total: meta['total'] as int? ?? employees.length,
      matched: meta['matched'] as int? ?? employees.length,
      longServingActive:
          meta['long_serving_active'] as int? ??
          employees.where((e) => e.isLongServingActive).length,
      departments: (meta['departments'] as List<dynamic>? ?? const [])
          .cast<String>()
          .toList(growable: false),
      thresholdYears: meta['long_service_threshold_years'] as int? ?? 5,
    );
  }

  /// Request body for POST / PUT. Text is trimmed and the date sent as "YYYY-MM-DD".
  static Map<String, dynamic> input(EmployeeInput input) => {
    'name': input.name.trim(),
    'email': input.email.trim(),
    'designation': input.designation.trim(),
    'department': input.department.trim(),
    'joining_date': formatIsoDate(input.joiningDate),
    'is_active': input.isActive,
  };

  /// Query string for GET /employees; omits anything not narrowing (SPEC R-27 to R-30).
  static Map<String, String> query(EmployeeFilter filter) => {
    if (filter.search.trim().isNotEmpty) 'search': filter.search.trim(),
    if (filter.status != StatusFilter.all) 'status': filter.status.name,
    if (filter.department != null) 'department': filter.department!,
    if (filter.highlightedOnly) 'highlighted': '1',
  };
}
