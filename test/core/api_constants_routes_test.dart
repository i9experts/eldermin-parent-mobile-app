import 'dart:io';
import 'package:eldermin_parent_app/core/constants/api_constants.dart';
import 'package:flutter_test/flutter_test.dart';

/// The routes the messaging + complaints features call, as the backend declares them (`eldermin-backend`
/// `parent-portal.controller.ts` and `complaints.controller.ts`). The table is the contract; when the sibling backend checkout is
/// present the test also verifies the table against the controllers' decorators, so a renamed route fails here.
const _prefix = '/api/v1';

/// (method, ApiConstants value with ids replaced by `:p`)
final _calls = <(String, String)>[
  ('GET', ApiConstants.messageableTeachers('S1')),
  ('GET', ApiConstants.threads),
  ('POST', ApiConstants.threads),
  ('GET', ApiConstants.threadMessages('T1')),
  ('POST', ApiConstants.threadMessages('T1')),
  ('GET', ApiConstants.myComplaints),
  ('GET', ApiConstants.complaintCaseTypes),
  ('GET', ApiConstants.myComplaint('C1')),
  ('POST', ApiConstants.complaints),
];

/// "/api/v1/parent-portal/students/S1/messageable-teachers" -> "parent-portal/students/:p/messageable-teachers"
String _norm(String url, Set<String> ids) {
  var path = Uri.parse(url).path;
  path = path.startsWith(_prefix) ? path.substring(_prefix.length) : path;
  return path.split('/').where((s) => s.isNotEmpty).map((s) => ids.contains(s) ? ':p' : s).join('/');
}

/// `METHOD controller/path` with every `:param` as `:p`, scanned from a NestJS controller source.
Set<String> _scan(File f) {
  final src = f.readAsStringSync();
  final prefix = RegExp(r"@Controller\('([^']*)'\)").firstMatch(src)!.group(1)!;
  final out = <String>{};
  for (final m in RegExp(r"@(Get|Post|Patch|Put|Delete)\(([^)]*)\)").allMatches(src)) {
    final arg = RegExp(r"'([^']*)'").firstMatch(m.group(2)!)?.group(1) ?? '';
    final full = [prefix, arg].where((s) => s.isNotEmpty).join('/');
    out.add('${m.group(1)!.toUpperCase()} ${full.split('/').map((s) => s.startsWith(':') ? ':p' : s).join('/')}');
  }
  return out;
}

void main() {
  const ids = {'S1', 'T1', 'C1'};
  final backend = Directory('../eldermin-backend/src');

  test('the app calls exactly the documented paths', () {
    expect({for (final c in _calls) '${c.$1} ${_norm(c.$2, ids)}'}, {
      'GET parent-portal/students/:p/messageable-teachers',
      'GET parent-portal/threads',
      'POST parent-portal/threads',
      'GET parent-portal/threads/:p/messages',
      'POST parent-portal/threads/:p/messages',
      'GET complaints/mine',
      'GET complaints/mine/case-types',
      'GET complaints/mine/:p',
      'POST complaints',
    });
  });

  test('every path exists on the backend controllers', () {
    final routes = {
      ..._scan(File('${backend.path}/parent-portal/parent-portal.controller.ts')),
      ..._scan(File('${backend.path}/complaints/complaints.controller.ts')),
    };
    for (final c in _calls) {
      expect(routes, contains('${c.$1} ${_norm(c.$2, ids)}'), reason: '${c.$1} ${c.$2} is not a backend route');
    }
  }, skip: backend.existsSync() ? null : 'sibling eldermin-backend checkout not found');

  test('"mine/case-types" is declared before "mine/:id" in the backend (otherwise it is read as a case id)', () {
    final src = File('${backend.path}/complaints/complaints.controller.ts').readAsStringSync();
    expect(src.indexOf("@Get('mine/case-types')"), greaterThan(0));
    expect(src.indexOf("@Get('mine/case-types')"), lessThan(src.indexOf("@Get('mine/:id')")));
    expect(src.indexOf("@Get('mine/case-types')"), lessThan(src.indexOf("@Get(':id')")));
  }, skip: backend.existsSync() ? null : 'sibling eldermin-backend checkout not found');
}
