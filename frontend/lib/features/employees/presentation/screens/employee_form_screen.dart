import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/date_format.dart';
import '../../domain/employee.dart';
import '../employee_providers.dart';

/// Add (employee == null) or edit/delete an employee (SPEC §6.3, R-22 to R-26).
///
/// Field values and the "saving" flag are short-lived UI state, so they live in
/// this widget. Saving goes through [EmployeeActions], which also refreshes the list.
/// Pops with a confirmation message (e.g. "Employee added") after a successful
/// save or delete, or with `null` if the user just goes back.
class EmployeeFormScreen extends ConsumerStatefulWidget {
  const EmployeeFormScreen({super.key, this.employee});

  final Employee? employee;

  bool get isEdit => employee != null;

  @override
  ConsumerState<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends ConsumerState<EmployeeFormScreen> {
  /// Runs the client-side validators of every field at once.
  final _formKey = GlobalKey<FormState>();

  // One controller per text input, pre-filled in edit mode.
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _designation;
  late final TextEditingController _department;

  /// Shows the picked date as "YYYY-MM-DD" in the read-only date field.
  late final TextEditingController _joiningDateText;

  /// The picked joining date (null until the user picks one in add mode).
  DateTime? _joiningDate;

  late bool _isActive;

  /// True while a save/delete request is running: inputs and buttons are
  /// disabled, so the same request can't be sent twice.
  bool _busy = false;

  /// Field name -> message from a 422 response, shown under that field.
  Map<String, String> _serverErrors = const {};

  /// Light format check (something@domain.tld). The server validates properly.
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    final e = widget.employee;
    _name = TextEditingController(text: e?.name);
    _email = TextEditingController(text: e?.email);
    _designation = TextEditingController(text: e?.designation);
    _department = TextEditingController(text: e?.department);
    _joiningDate = e?.joiningDate;
    _joiningDateText = TextEditingController(
      text: e == null ? '' : formatIsoDate(e.joiningDate),
    );
    _isActive = e?.isActive ?? true;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _designation,
      _department,
      _joiningDateText,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ---- Actions ---------------------------------------------------------------

  /// Opens the date picker. Its range matches the server rule (not before
  /// 1950) and allows dates up to next year, for hires who start soon.
  Future<void> _pickJoiningDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _joiningDate ?? now,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: 'Joining date',
    );
    if (picked == null) return;
    setState(() {
      _joiningDate = picked;
      _joiningDateText.text = formatIsoDate(picked);
      _clearServerError('joining_date');
    });
  }

  /// Save button: validate locally, then create (add mode) or update (edit mode).
  Future<void> _save() async {
    if (_busy) return;
    // Drop old server errors so the client validators run again on every field.
    setState(() {
      _serverErrors = const {};
    });
    if (!_formKey.currentState!.validate()) return;

    // The validators above guarantee that _joiningDate is set.
    final input = EmployeeInput(
      name: _name.text,
      email: _email.text,
      designation: _designation.text,
      department: _department.text,
      joiningDate: _joiningDate!,
      isActive: _isActive,
    );

    await _run(() async {
      if (widget.isEdit) {
        await ref
            .read(employeeActionsProvider)
            .update(widget.employee!.id, input);
        return 'Employee updated';
      }
      await ref.read(employeeActionsProvider).create(input);
      return 'Employee added';
    });
  }

  /// Delete action (edit mode only): asks for confirmation first (R-25).
  Future<void> _delete() async {
    final employee = widget.employee!;
    // Resolves to true (Delete), false (Cancel) or null (tapped outside).
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${employee.name}?'),
        content: const Text('This permanently removes the employee.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _run(() async {
      await ref.read(employeeActionsProvider).delete(employee.id);
      return 'Employee deleted';
    });
  }

  /// Runs an API call with the busy state; on success closes the form with [action]'s message.
  Future<void> _run(Future<String> Function() action) async {
    setState(() {
      _busy = true;
    });
    try {
      final message = await action();
      if (mounted) Navigator.pop(context, message);
    } on ValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _serverErrors = e.fieldErrors;
      });
      _showSnack(e.message);
    } on ApiException catch (e) {
      if (mounted) _showSnack(e.message);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  /// Shows [message] at the bottom, replacing any snackbar already visible.
  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Removes the server error of [field] (call inside setState). Used once the
  /// user edits that field, so the stale message disappears.
  void _clearServerError(String field) {
    if (_serverErrors.containsKey(field)) {
      _serverErrors = Map.of(_serverErrors)..remove(field);
    }
  }

  // ---- Validation (client side, SPEC R-23) -------------------------------------
  // Catches obvious mistakes before any request is sent. The server repeats
  // every check (and checks uniqueness), so these validators are only a convenience.

  /// "<Label> is required" when [v] is empty or only spaces.
  static String? _required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  /// Required + basic format check.
  static String? _validateEmail(String? v) {
    final required = _required(v, 'Email');
    if (required != null) return required;
    return _emailPattern.hasMatch(v!.trim())
        ? null
        : 'Enter a valid email address';
  }

  // ---- UI ----------------------------------------------------------------------

  /// A labelled text input. [field] is the API field name ("email", ...). It is
  /// used for the test key and to look up server errors in [_serverErrors].
  Widget _textField({
    required String field,
    required String label,
    required TextEditingController controller,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.words,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        key: ValueKey('field-$field'),
        controller: controller,
        enabled: !_busy,
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
        // A server error (422) is shown in place of the client validator's message.
        forceErrorText: _serverErrors[field],
        validator: validator ?? (v) => _required(v, label),
        onChanged: (_) {
          if (_serverErrors.containsKey(field)) {
            setState(() {
              _clearServerError(field);
            });
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Edit employee' : 'Add employee'),
        actions: [
          if (widget.isEdit)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _delete,
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _textField(
                  field: 'name',
                  label: 'Name',
                  controller: _name,
                  icon: Icons.person_outline,
                ),
                _textField(
                  field: 'email',
                  label: 'Email',
                  controller: _email,
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  capitalization: TextCapitalization.none,
                  validator: _validateEmail,
                ),
                _textField(
                  field: 'designation',
                  label: 'Designation',
                  controller: _designation,
                  icon: Icons.badge_outlined,
                ),
                _textField(
                  field: 'department',
                  label: 'Department',
                  controller: _department,
                  icon: Icons.apartment_outlined,
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  // Read-only: tapping opens the date picker, so the date
                  // format can't be typed wrong.
                  child: TextFormField(
                    key: const ValueKey('field-joining_date'),
                    controller: _joiningDateText,
                    enabled: !_busy,
                    readOnly: true,
                    onTap: _pickJoiningDate,
                    decoration: const InputDecoration(
                      labelText: 'Joining date',
                      hintText: 'YYYY-MM-DD',
                      prefixIcon: Icon(Icons.event_outlined),
                      suffixIcon: Icon(Icons.arrow_drop_down),
                      border: OutlineInputBorder(),
                    ),
                    forceErrorText: _serverErrors['joining_date'],
                    validator: (_) => _joiningDate == null
                        ? 'Joining date is required'
                        : null,
                  ),
                ),
                // Active on/off. Its subtitle doubles as the place for a server error.
                SwitchListTile(
                  key: const ValueKey('field-is_active'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  subtitle: Text(
                    _serverErrors['is_active'] ??
                        (_isActive ? 'Currently employed' : 'No longer active'),
                  ),
                  value: _isActive,
                  onChanged: _busy
                      ? null
                      : (v) => setState(() {
                          _isActive = v;
                        }),
                ),
                const SizedBox(height: 24),
                // Save button; shows a small spinner while the request runs.
                FilledButton.icon(
                  key: const ValueKey('save-button'),
                  onPressed: _busy ? null : _save,
                  icon: _busy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(widget.isEdit ? 'Save changes' : 'Add employee'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
