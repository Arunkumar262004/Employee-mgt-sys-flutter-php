import 'dart:convert';

import 'package:employee_app/core/network/api_client.dart';
import 'package:employee_app/core/network/api_exception.dart';
import 'package:employee_app/features/employees/data/api_employee_repository.dart';
import 'package:employee_app/features/employees/domain/employee.dart';
import 'package:employee_app/features/employees/domain/employee_filter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A list response that follows SPEC §5.1.
final _listJson = jsonEncode({
  'data': [
    {
      'id': 1,
      'name': 'Aarav Sharma',
      'email': 'aarav.sharma@zylu.example',
      'designation': 'Engineering Manager',
      'department': 'Engineering',
      'joining_date': '2017-04-03',
      'is_active': true,
      'years_of_service': 9,
      'is_long_serving_active': true,
    },
    {
      'id': 3,
      'name': 'Divya Menon',
      'email': 'divya.menon@zylu.example',
      'designation': 'Senior Engineer',
      'department': 'Engineering',
      'joining_date': '2016-09-01',
      'is_active': false,
      'years_of_service': 10,
      'is_long_serving_active': false,
    },
  ],
  'meta': {
    'total': 15,
    'matched': 2,
    'long_serving_active': 1,
    'departments': ['Engineering', 'Sales'],
    'long_service_threshold_years': 5,
    'as_of': '2026-12-10',
  },
});

final _input = EmployeeInput(
  name: '  Riya Sen ',
  email: 'riya@zylu.example ',
  designation: 'QA',
  department: 'Engineering',
  joiningDate: DateTime(2020, 1, 5),
  isActive: false,
);

void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request) respond;

  ApiEmployeeRepository repository() {
    requests = [];
    return ApiEmployeeRepository(
      ApiClient(
        baseUrl: 'http://api.test/api',
        httpClient: MockClient((r) async {
          requests.add(r);
          return respond(r);
        }),
      ),
    );
  }

  setUp(() => respond = (_) => http.Response(_listJson, 200));

  test('fetchEmployees parses rows and meta (SPEC §5.1, R-4)', () async {
    final page = await repository().fetchEmployees();

    expect(requests.single.url.toString(), 'http://api.test/api/employees');
    expect(page.total, 15);
    expect(page.matched, 2);
    expect(page.longServingActive, 1);
    expect(page.departments, ['Engineering', 'Sales']);
    expect(page.thresholdYears, 5);

    final aarav = page.employees.first;
    expect(aarav.id, 1);
    expect(aarav.joiningDate, DateTime(2017, 4, 3));
    expect(aarav.yearsOfService, 9);
    expect(aarav.isLongServingActive, isTrue);
    // The backend flag is trusted, never recomputed (R-4).
    expect(page.employees.last.isLongServingActive, isFalse);
  });

  test(
    'filters become query parameters; defaults are omitted (R-27 to R-30)',
    () async {
      final repo = repository();

      await repo.fetchEmployees(const EmployeeFilter(search: '  '));
      expect(requests.last.url.queryParameters, isEmpty);

      await repo.fetchEmployees(
        const EmployeeFilter(
          search: ' eng ',
          status: StatusFilter.inactive,
          department: 'Sales',
          highlightedOnly: true,
        ),
      );
      expect(requests.last.url.queryParameters, {
        'search': 'eng',
        'status': 'inactive',
        'department': 'Sales',
        'highlighted': '1',
      });
    },
  );

  test('older responses without matched/departments still parse', () async {
    respond = (_) => http.Response(
      jsonEncode({
        'data': [],
        'meta': {'total': 0},
      }),
      200,
    );
    final page = await repository().fetchEmployees();
    expect(page.matched, 0);
    expect(page.departments, isEmpty);
  });

  test(
    'create / update / delete send the right method, URL and trimmed body',
    () async {
      final one = (jsonDecode(_listJson)['data'] as List).first;
      respond = (r) => switch (r.method) {
        'POST' => http.Response(jsonEncode({'data': one}), 201),
        'PUT' => http.Response(jsonEncode({'data': one}), 200),
        _ => http.Response('', 204),
      };
      final repo = repository();

      final created = await repo.createEmployee(_input);
      await repo.updateEmployee(7, _input);
      await repo.deleteEmployee(7);

      expect(created.name, 'Aarav Sharma');
      expect(requests.map((r) => '${r.method} ${r.url.path}'), [
        'POST /api/employees',
        'PUT /api/employees/7',
        'DELETE /api/employees/7',
      ]);
      expect(jsonDecode(requests.first.body), {
        'name': 'Riya Sen',
        'email': 'riya@zylu.example',
        'designation': 'QA',
        'department': 'Engineering',
        'joining_date': '2020-01-05',
        'is_active': false,
      });
    },
  );

  test('a response with the wrong shape -> MalformedResponseException', () {
    respond = (_) => http.Response('{"data": "nope"}', 200);
    expect(
      repository().fetchEmployees(),
      throwsA(isA<MalformedResponseException>()),
    );
  });
}
