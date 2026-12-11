import 'package:employee_app/features/employees/domain/employee.dart';
import 'package:employee_app/features/employees/domain/employee_filter.dart';
import 'package:employee_app/features/employees/domain/employee_page.dart';
import 'package:employee_app/features/employees/domain/employee_repository.dart';

/// Sample data: one of each case from SPEC §4.
final sampleEmployees = <Employee>[
  Employee(
    id: 1,
    name: 'Aarav Sharma',
    email: 'aarav.sharma@zylu.example',
    designation: 'Engineering Manager',
    department: 'Engineering',
    joiningDate: DateTime(2017, 4, 3),
    isActive: true,
    yearsOfService: 9,
    isLongServingActive: true, // active, > 5 years
  ),
  Employee(
    id: 2,
    name: 'Arjun Kapoor',
    email: 'arjun.kapoor@zylu.example',
    designation: 'Product Manager',
    department: 'Product',
    joiningDate: DateTime(2021, 12, 10),
    isActive: true,
    yearsOfService: 5,
    isLongServingActive: false, // exactly 5 years
  ),
  Employee(
    id: 3,
    name: 'Divya Menon',
    email: 'divya.menon@zylu.example',
    designation: 'Senior Engineer',
    department: 'Engineering',
    joiningDate: DateTime(2016, 9, 1),
    isActive: false,
    yearsOfService: 10,
    isLongServingActive: false, // inactive
  ),
  Employee(
    id: 4,
    name: 'Meera Pillai',
    email: 'meera.pillai@zylu.example',
    designation: 'Account Executive',
    department: 'Sales',
    joiningDate: DateTime(2023, 8, 1),
    isActive: true,
    yearsOfService: 3,
    isLongServingActive: false, // < 5 years
  ),
];

/// In-memory [EmployeeRepository] that behaves like the API (filters, counts)
/// and records every call, for widget tests.
class FakeEmployeeRepository implements EmployeeRepository {
  FakeEmployeeRepository([List<Employee>? employees])
    : _employees = [...(employees ?? sampleEmployees)];

  final List<Employee> _employees;
  int _nextId = 100;

  /// Every filter passed to [fetchEmployees], in order.
  final List<EmployeeFilter> fetches = [];

  /// Write calls, e.g. `create`, `update:1`, `delete:3`.
  final List<String> writes = [];
  EmployeeInput? lastInput;

  /// Errors for the next fetches, in order (`null` = succeed).
  final List<Object?> fetchErrors = [];

  /// When set, every write throws it.
  Object? writeError;

  @override
  Future<EmployeePage> fetchEmployees([
    EmployeeFilter filter = const EmployeeFilter(),
  ]) async {
    fetches.add(filter);
    if (fetchErrors.isNotEmpty) {
      final error = fetchErrors.removeAt(0);
      if (error != null) throw error;
    }

    final q = filter.search.trim().toLowerCase();
    final matched = _employees.where((e) {
      final text = [e.name, e.email, e.designation, e.department];
      return (q.isEmpty || text.any((s) => s.toLowerCase().contains(q))) &&
          switch (filter.status) {
            StatusFilter.all => true,
            StatusFilter.active => e.isActive,
            StatusFilter.inactive => !e.isActive,
          } &&
          (filter.department == null ||
              e.department.toLowerCase() == filter.department!.toLowerCase()) &&
          (!filter.highlightedOnly || e.isLongServingActive);
    }).toList()..sort((a, b) => a.name.compareTo(b.name));

    return EmployeePage(
      employees: matched,
      total: _employees.length,
      matched: matched.length,
      longServingActive: matched.where((e) => e.isLongServingActive).length,
      departments: {for (final e in _employees) e.department}.toList()..sort(),
      thresholdYears: 5,
    );
  }

  @override
  Future<Employee> createEmployee(EmployeeInput input) async {
    writes.add('create');
    lastInput = input;
    if (writeError != null) throw writeError!;
    final employee = _fromInput(_nextId++, input);
    _employees.add(employee);
    return employee;
  }

  @override
  Future<Employee> updateEmployee(int id, EmployeeInput input) async {
    writes.add('update:$id');
    lastInput = input;
    if (writeError != null) throw writeError!;
    final employee = _fromInput(id, input);
    _employees[_employees.indexWhere((e) => e.id == id)] = employee;
    return employee;
  }

  @override
  Future<void> deleteEmployee(int id) async {
    writes.add('delete:$id');
    if (writeError != null) throw writeError!;
    _employees.removeWhere((e) => e.id == id);
  }

  static Employee _fromInput(int id, EmployeeInput input) => Employee(
    id: id,
    name: input.name.trim(),
    email: input.email.trim(),
    designation: input.designation.trim(),
    department: input.department.trim(),
    joiningDate: input.joiningDate,
    isActive: input.isActive,
    yearsOfService: 0,
    isLongServingActive: false,
  );
}
