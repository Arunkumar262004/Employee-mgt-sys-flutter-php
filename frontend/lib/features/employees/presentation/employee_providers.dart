import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../data/api_employee_repository.dart';
import '../domain/employee.dart';
import '../domain/employee_filter.dart';
import '../domain/employee_page.dart';
import '../domain/employee_repository.dart';

// ---- Dependencies (override in tests) ----------------------------------------

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(baseUrl: AppConfig.apiBaseUrl),
);

final employeeRepositoryProvider = Provider<EmployeeRepository>(
  (ref) => ApiEmployeeRepository(ref.watch(apiClientProvider)),
);

// ---- Filter state (SPEC R-27 to R-30, R-33) ----------------------------------

final employeeFilterProvider =
    NotifierProvider<EmployeeFilterNotifier, EmployeeFilter>(
      EmployeeFilterNotifier.new,
    );

class EmployeeFilterNotifier extends Notifier<EmployeeFilter> {
  @override
  EmployeeFilter build() => const EmployeeFilter();

  void setSearch(String search) => _set(state.copyWith(search: search));

  void setStatus(StatusFilter status) => _set(state.copyWith(status: status));

  void setDepartment(String? department) =>
      _set(state.copyWith(department: () => department));

  void toggleHighlightedOnly() =>
      _set(state.copyWith(highlightedOnly: !state.highlightedOnly));

  void clear() => _set(const EmployeeFilter());

  /// Only notify (and therefore re-query) when something actually changed.
  void _set(EmployeeFilter next) {
    if (next != state) state = next;
  }
}

// ---- The list (SPEC R-5 to R-7, R-34, R-36) ------------------------------------

/// The employees matching the current filter. Re-fetches automatically when the
/// filter changes. While re-fetching, Riverpod keeps the previous value, so the
/// UI can keep showing it (SPEC R-34). No automatic retry: the user has a
/// Retry button (SPEC R-14).
final employeesProvider = FutureProvider<EmployeePage>((ref) {
  final filter = ref.watch(employeeFilterProvider);
  return ref.watch(employeeRepositoryProvider).fetchEmployees(filter);
}, retry: (_, _) => null);

// ---- Commands (SPEC R-17 to R-19, R-26, R-36) -------------------------------------

final employeeActionsProvider = Provider<EmployeeActions>(EmployeeActions.new);

/// Create / update / delete. After each success the list is invalidated so it
/// reloads, with the current filters kept.
class EmployeeActions {
  EmployeeActions(this._ref);

  final Ref _ref;

  EmployeeRepository get _repository => _ref.read(employeeRepositoryProvider);

  Future<Employee> create(EmployeeInput input) async {
    final employee = await _repository.createEmployee(input);
    _ref.invalidate(employeesProvider);
    return employee;
  }

  Future<Employee> update(int id, EmployeeInput input) async {
    final employee = await _repository.updateEmployee(id, input);
    _ref.invalidate(employeesProvider);
    return employee;
  }

  Future<void> delete(int id) async {
    await _repository.deleteEmployee(id);
    _ref.invalidate(employeesProvider);
  }
}
