import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/employee.dart';
import '../../domain/employee_page.dart';
import '../employee_providers.dart';
import '../widgets/employee_filter_bar.dart';
import '../widgets/employee_summary_header.dart';
import '../widgets/employee_tile.dart';
import 'employee_form_screen.dart';

/// Lists employees with search/filters and highlights long-serving active ones
/// (SPEC §6.1, §6.2). All data comes from [employeesProvider].
///
/// Structure:
///   AppBar (title + refresh)
///   ├─ EmployeeFilterBar   search box + chips; stays put while results reload
///   └─ _Results            loading / error / empty / list
///   FAB "Add employee"
class EmployeeListScreen extends ConsumerWidget {
  const EmployeeListScreen({super.key});

  /// Opens the add form (no [employee]) or the edit form, then shows the
  /// confirmation it returns ("Employee added", ...) as a snackbar.
  /// The list itself is refreshed by `EmployeeActions`, not here.
  static Future<void> openForm(
    BuildContext context, [
    Employee? employee,
  ]) async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => EmployeeFormScreen(employee: employee)),
    );
    if (message == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Employees'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            // Invalidating makes Riverpod fetch again with the same filters.
            onPressed: () => ref.invalidate(employeesProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(context),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add employee'),
        tooltip: 'Add employee',
      ),
      body: Center(
        // Keeps rows readable on wide screens (web / desktop).
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: const Column(
            children: [
              EmployeeFilterBar(),
              Expanded(child: _Results()),
            ],
          ),
        ),
      ),
    );
  }
}

/// Loading / error / empty / list, driven by [employeesProvider] (SPEC R-14, R-34, R-35).
class _Results extends ConsumerWidget {
  const _Results();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(employeesProvider);

    // Order matters: an error wins once loading has finished; with no data yet,
    // show a spinner; otherwise show the data, even while it reloads.
    if (async.hasError && !async.isLoading) {
      return _ErrorView(
        message: '${async.error}',
        onRetry: () => ref.invalidate(employeesProvider),
      );
    }
    if (!async.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }

    // Has data; may be reloading (filter change / refresh): keep showing it (R-34).
    return Column(
      children: [
        // Fixed height, so the list doesn't jump when the bar appears or disappears.
        SizedBox(
          height: 3,
          child: async.isLoading
              ? const LinearProgressIndicator(key: ValueKey('reloading'))
              : null,
        ),
        Expanded(
          // Pull-to-refresh (R-15). Errors are ignored here: the provider
          // already holds the error and _ErrorView shows it.
          child: RefreshIndicator(
            onRefresh: () => ref
                .refresh(employeesProvider.future)
                .then((_) {}, onError: (_) {}),
            child: _EmployeeListView(page: async.requireValue),
          ),
        ),
      ],
    );
  }
}

/// The scrollable list: summary header followed by one [EmployeeTile] per
/// employee, or an empty state when nothing is returned.
class _EmployeeListView extends ConsumerWidget {
  const _EmployeeListView({required this.page});

  final EmployeePage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(employeeFilterProvider);

    if (page.employees.isEmpty) {
      // Two different empty states: the database is empty, or the filters
      // exclude everyone (then offer "Clear filters").
      final noData = page.total == 0;
      // A ListView (not a Column), so pull-to-refresh still works when empty.
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 96),
          Icon(noData ? Icons.people_outline : Icons.search_off, size: 48),
          const SizedBox(height: 12),
          Center(
            child: Text(
              noData ? 'No employees found' : 'No employees match your search',
            ),
          ),
          if (!noData && filter.isActive) ...[
            const SizedBox(height: 12),
            Center(
              child: OutlinedButton.icon(
                onPressed: () =>
                    ref.read(employeeFilterProvider.notifier).clear(),
                icon: const Icon(Icons.filter_alt_off),
                label: const Text('Clear filters'),
              ),
            ),
          ],
        ],
      );
    }

    // builder = rows are built lazily as they scroll into view.
    // Item 0 is the summary header; items 1..n are employees.
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      // Bottom padding keeps the last row clear of the floating "Add employee" button.
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: page.employees.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return EmployeeSummaryHeader(page: page, filtered: filter.isActive);
        }
        final employee = page.employees[index - 1];
        return EmployeeTile(
          employee: employee,
          thresholdYears: page.thresholdYears,
          onTap: () => EmployeeListScreen.openForm(context, employee),
        );
      },
    );
  }
}

/// Full-screen error with the API's message and a Retry button (R-14).
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.cloud_off,
            size: 48,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
