import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/employee_filter.dart';
import '../employee_providers.dart';

/// Search box + filter chips (SPEC R-32, R-33). Lives outside the results area,
/// so it keeps focus and its text while results reload (SPEC R-34).
///
/// The bar holds no filter state of its own. It reads `employeeFilterProvider`
/// and calls its notifier, and `employeesProvider` re-queries the API whenever
/// the filter changes. The only local state is the text box and its debounce timer.
class EmployeeFilterBar extends ConsumerStatefulWidget {
  const EmployeeFilterBar({super.key});

  /// Wait this long after the last keystroke before querying (SPEC R-32).
  static const Duration searchDebounce = Duration(milliseconds: 300);

  @override
  ConsumerState<EmployeeFilterBar> createState() => _EmployeeFilterBarState();
}

class _EmployeeFilterBarState extends ConsumerState<EmployeeFilterBar> {
  /// Text currently in the search box (may be ahead of the applied filter while typing).
  late final TextEditingController _search;

  /// Pending "apply search" call; restarted on every keystroke.
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: ref.read(employeeFilterProvider).search,
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// Debounce: typing "arj" quickly sends one request for "arj", not three
  /// requests for "a", "ar" and "arj".
  void _onSearchChanged(String text) {
    setState(() {}); // show / hide the clear button
    _debounce?.cancel();
    _debounce = Timer(EmployeeFilterBar.searchDebounce, () {
      ref.read(employeeFilterProvider.notifier).setSearch(text);
    });
  }

  /// The × button: clears the box and applies immediately (no debounce).
  void _clearSearch() {
    _debounce?.cancel();
    _search.clear();
    setState(() {});
    ref.read(employeeFilterProvider.notifier).setSearch('');
  }

  /// Bottom sheet listing "All departments" + every department, with a check
  /// mark on the [current] choice.
  Future<void> _pickDepartment(
    List<String> departments,
    String? current,
  ) async {
    final notifier = ref.read(employeeFilterProvider.notifier);
    // Wrapper record so "All departments" (null) can be told apart from "dismissed".
    final picked = await showModalBottomSheet<({String? value})>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final option in <String?>[null, ...departments])
              ListTile(
                title: Text(option ?? 'All departments'),
                trailing: option == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, (value: option)),
              ),
          ],
        ),
      ),
    );
    if (picked != null) notifier.setDepartment(picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(employeeFilterProvider);
    final notifier = ref.read(employeeFilterProvider.notifier);
    // Departments come from the last loaded page; kept while reloading.
    final departments =
        ref.watch(employeesProvider).value?.departments ?? const <String>[];

    // Keep the text box in sync when filters are cleared elsewhere ("Clear filters").
    ref.listen(employeeFilterProvider, (previous, next) {
      if (next.search.isEmpty &&
          _search.text.isNotEmpty &&
          !(_debounce?.isActive ?? false)) {
        _search.clear();
        setState(() {});
      }
    });

    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('search-field'),
              controller: _search,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search name, email, role, department',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: _clearSearch,
                      ),
                filled: true,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Wrap (not a horizontal scroller) so every filter stays visible on narrow phones.
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                // Status: single choice (All / Active / Inactive).
                for (final status in StatusFilter.values)
                  ChoiceChip(
                    key: ValueKey('status-${status.name}'),
                    label: Text(_statusLabel(status)),
                    selected: filter.status == status,
                    onSelected: (_) => notifier.setStatus(status),
                  ),
                // On/off: only green (long-serving active) employees.
                FilterChip(
                  key: const ValueKey('highlighted-chip'),
                  avatar: const Icon(Icons.workspace_premium, size: 18),
                  label: const Text('5+ yrs only'),
                  selected: filter.highlightedOnly,
                  onSelected: (_) => notifier.toggleHighlightedOnly(),
                ),
                // Shows the chosen department; tapping opens the picker.
                // Disabled until the first page has loaded the list of departments.
                FilterChip(
                  key: const ValueKey('department-chip'),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(filter.department ?? 'Department'),
                      const Icon(Icons.arrow_drop_down, size: 18),
                    ],
                  ),
                  selected: filter.department != null,
                  onSelected: departments.isEmpty && filter.department == null
                      ? null
                      : (_) => _pickDepartment(departments, filter.department),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _statusLabel(StatusFilter status) => switch (status) {
    StatusFilter.all => 'All',
    StatusFilter.active => 'Active',
    StatusFilter.inactive => 'Inactive',
  };
}
