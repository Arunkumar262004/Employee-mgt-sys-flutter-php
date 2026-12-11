/// Status filter values (SPEC R-28).
enum StatusFilter { all, active, inactive }

/// The current search and filters for the employee list (SPEC R-27 to R-30).
/// Immutable; compare by value.
class EmployeeFilter {
  const EmployeeFilter({
    this.search = '',
    this.status = StatusFilter.all,
    this.department,
    this.highlightedOnly = false,
  });

  final String search;
  final StatusFilter status;

  /// `null` = all departments.
  final String? department;
  final bool highlightedOnly;

  /// True when anything narrows the list.
  bool get isActive =>
      search.trim().isNotEmpty ||
      status != StatusFilter.all ||
      department != null ||
      highlightedOnly;

  EmployeeFilter copyWith({
    String? search,
    StatusFilter? status,
    String? Function()? department,
    bool? highlightedOnly,
  }) {
    return EmployeeFilter(
      search: search ?? this.search,
      status: status ?? this.status,
      department: department != null ? department() : this.department,
      highlightedOnly: highlightedOnly ?? this.highlightedOnly,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is EmployeeFilter &&
      other.search == search &&
      other.status == status &&
      other.department == department &&
      other.highlightedOnly == highlightedOnly;

  @override
  int get hashCode => Object.hash(search, status, department, highlightedOnly);

  @override
  String toString() =>
      'EmployeeFilter(search: "$search", status: ${status.name}, '
      'department: $department, highlightedOnly: $highlightedOnly)';
}
