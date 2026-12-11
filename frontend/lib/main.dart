import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  // ProviderScope holds all app state; tests override providers here.
  runApp(const ProviderScope(child: EmployeeApp()));
}
