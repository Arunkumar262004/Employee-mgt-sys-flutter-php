import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/employee.dart';
import '../domain/employee_filter.dart';
import '../domain/employee_page.dart';
import '../domain/employee_repository.dart';
import 'employee_json.dart';

/// [EmployeeRepository] backed by the Laravel REST API (SPEC §5).
class ApiEmployeeRepository implements EmployeeRepository {
  ApiEmployeeRepository(this._api);

  final ApiClient _api;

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

  @override
  Future<Employee> createEmployee(EmployeeInput input) async {
    final json = await _api.post('/employees', EmployeeJson.input(input));
    return _parse(
      () => EmployeeJson.employee(json['data'] as Map<String, dynamic>),
    );
  }

  @override
  Future<Employee> updateEmployee(int id, EmployeeInput input) async {
    final json = await _api.put('/employees/$id', EmployeeJson.input(input));
    return _parse(
      () => EmployeeJson.employee(json['data'] as Map<String, dynamic>),
    );
  }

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
