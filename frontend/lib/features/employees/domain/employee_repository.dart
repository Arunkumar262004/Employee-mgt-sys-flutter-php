import 'employee.dart';
import 'employee_filter.dart';
import 'employee_page.dart';

/// What the UI needs from "somewhere that stores employees".
///
/// The presentation layer depends only on this interface. The real
/// implementation talks to the Laravel API; tests use an in-memory fake.
/// Implementations throw `ApiException` subclasses on failure.
abstract interface class EmployeeRepository {
  Future<EmployeePage> fetchEmployees([
    EmployeeFilter filter = const EmployeeFilter(),
  ]);

  Future<Employee> createEmployee(EmployeeInput input);

  Future<Employee> updateEmployee(int id, EmployeeInput input);

  Future<void> deleteEmployee(int id);
}
