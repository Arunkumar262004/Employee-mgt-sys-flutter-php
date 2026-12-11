import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/employee.dart';
import '../domain/employee_filter.dart';
import '../domain/employee_page.dart';
import '../domain/employee_repository.dart';
import 'employee_json.dart';

/// [EmployeeRepository] backed by the Laravel REST API (SPEC §5).
///
/// Responsibilities are split:
///  - [ApiClient] handles HTTP, timeouts and error mapping;
///  - [EmployeeJson] handles the JSON <-> domain conversion;
///  - this class only maps each repository method to an endpoint.
class ApiEmployeeRepository implements EmployeeRepository {
  ApiEmployeeRepository(this._api);

  final ApiClient _api;

  /// GET /employees, with the filter turned into query parameters.
  @override
  Future<EmployeePage> fetchEmployees([
    EmployeeFilter filter = const EmployeeFilter(),
  ]) async {
    final json = await _api.get(
      '/employees',
      query: EmployeeJson.query(filter),
    );
    return _parse(() => EmployeeJson.page(json));
  }

  /// POST /employees. The server answers 201 with the new employee, including
  /// its id and derived fields.
  @override
  Future<Employee> createEmployee(EmployeeInput input) async {
    final json = await _api.post('/employees', EmployeeJson.input(input));
    return _parse(
      () => EmployeeJson.employee(json['data'] as Map<String, dynamic>),
    );
  }

  /// PUT /employees/{id}: a full update, so every field is sent.
  @override
  Future<Employee> updateEmployee(int id, EmployeeInput input) async {
    final json = await _api.put('/employees/$id', EmployeeJson.input(input));
    return _parse(
      () => EmployeeJson.employee(json['data'] as Map<String, dynamic>),
    );
  }

  /// DELETE /employees/{id}. The server answers 204, or 404 if it was already deleted.
  @override
  Future<void> deleteEmployee(int id) => _api.delete('/employees/$id');

  /// A response with the wrong shape becomes a readable error, not a crash.
  static T _parse<T>(T Function() parse) {
    try {
      return parse();
    } on Object {
      throw const MalformedResponseException();
    }
  }
}
