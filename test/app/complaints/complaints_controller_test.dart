import 'dart:async';
import 'package:dio/dio.dart';
import 'package:eldermin_parent_app/app/modules/complaints/controllers/complaint_status.dart';
import 'package:eldermin_parent_app/app/modules/complaints/controllers/complaints_controller.dart';
import 'package:eldermin_parent_app/app/modules/complaints/controllers/new_complaint_controller.dart';
import 'package:eldermin_parent_app/core/network/base_client.dart';
import 'package:eldermin_parent_app/core/services/parent_api_service.dart';
import 'package:eldermin_parent_app/app/modules/students/controllers/student_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import '../../support/http_errors.dart';
import '../../support/route_harness.dart';

/// A client that honours `?page=`, to exercise paging.
class _PagedClient extends BaseClient {
  _PagedClient(this.pages, {this.failPage});
  final Map<int, Map<String, dynamic>> pages;
  int? failPage;
  final requestedPages = <int>[];
  Completer<void>? gate;

  @override
  Future<Response> get(String url, {Map<String, dynamic>? queryParameters, bool requiresAuth = true}) async {
    if (url.endsWith('/complaints/mine')) {
      final p = queryParameters!['page'] as int;
      requestedPages.add(p);
      if (gate != null) await gate!.future;
      if (p == failPage) throw httpError(url, 500, 'Server hiccup');
      return Response(requestOptions: RequestOptions(path: url), data: pages[p], statusCode: 200);
    }
    return Response(requestOptions: RequestOptions(path: url), data: <dynamic>[], statusCode: 200);
  }
}

Map<String, dynamic> _row(int i, {String status = 'open', String? due}) =>
    {'id': 'c$i', 'caseNumber': 'CASE-$i', 'title': 'T$i', 'status': status, 'dueBy': due ?? '2099-01-01T00:00:00Z', 'createdAt': '2026-10-01T00:00:00Z'};

Map<String, dynamic> _page(int p, List<Map<String, dynamic>> rows, bool more) => {'items': rows, 'page': p, 'limit': 20, 'total': 99, 'hasMore': more};

void _deps(BaseClient client) {
  Get.reset();
  Get.testMode = true;
  final api = ParentApiService(client);
  Get.put<ParentApiService>(api, permanent: true);
  Get.put<StudentController>(StudentController(api)..students.value = [testStudent], permanent: true);
}

void main() {
  tearDown(Get.reset);

  group('status mapping', () {
    final now = DateTime(2026, 10, 26);
    test('open / in_process / overdue / closed', () {
      expect(complaintStatusOf({'status': 'open', 'dueBy': '2026-11-01T00:00:00Z'}, now), ComplaintStatus.open);
      expect(complaintStatusOf({'status': 'in_process', 'dueBy': '2026-11-01T00:00:00Z'}, now), ComplaintStatus.inProgress);
      expect(complaintStatusOf({'status': 'open', 'dueBy': '2026-10-01T00:00:00Z'}, now), ComplaintStatus.overdue);
      expect(complaintStatusOf({'status': 'in_process', 'dueBy': '2026-10-01T00:00:00Z'}, now), ComplaintStatus.overdue);
      expect(complaintStatusOf({'status': 'closed', 'dueBy': '2026-10-01T00:00:00Z'}, now), ComplaintStatus.closed, reason: 'a closed case is never overdue');
      expect(complaintStatusOf({'status': 'open'}, now), ComplaintStatus.open, reason: 'no due date');
    });
  });

  group('ComplaintsController paging', () {
    test('loads page 1, then appends page 2 on loadMore, and stops when hasMore is false', () async {
      final client = _PagedClient({
        1: _page(1, [_row(1), _row(2)], true),
        2: _page(2, [_row(3)], false),
      });
      _deps(client);
      final c = Get.put(ComplaintsController());
      await pumpEventQueue();
      expect(c.items.map((e) => e['id']), ['c1', 'c2']);
      expect(c.hasMore.value, isTrue);
      await c.loadMore();
      expect(c.items.map((e) => e['id']), ['c1', 'c2', 'c3']);
      expect(c.hasMore.value, isFalse);
      await c.loadMore();
      expect(client.requestedPages, [1, 2], reason: 'no third request');
    });

    test('concurrent loadMore calls fetch the page once; duplicate rows are not appended twice', () async {
      final client = _PagedClient({1: _page(1, [_row(1)], true), 2: _page(2, [_row(1), _row(2)], false)});
      _deps(client);
      final c = Get.put(ComplaintsController());
      await pumpEventQueue();
      client.gate = Completer<void>();
      final a = c.loadMore();
      final b = c.loadMore();
      client.gate!.complete();
      await Future.wait([a, b]);
      expect(client.requestedPages.where((p) => p == 2), hasLength(1));
      expect(c.items.map((e) => e['id']), ['c1', 'c2']);
    });

    test('a failed first page sets the error; a retry (fetch) recovers', () async {
      final client = _PagedClient({1: _page(1, [_row(1)], false)}, failPage: 1);
      _deps(client);
      final c = Get.put(ComplaintsController());
      await pumpEventQueue();
      expect(c.error.value, 'Server hiccup');
      expect(c.items, isEmpty);
      client.failPage = null;
      await c.fetch();
      expect(c.error.value, isNull);
      expect(c.items, hasLength(1));
    });

    test('a failed next page keeps the rows already shown and allows another try', () async {
      final client = _PagedClient({1: _page(1, [_row(1)], true), 2: _page(2, [_row(2)], false)}, failPage: 2);
      _deps(client);
      final c = Get.put(ComplaintsController());
      await pumpEventQueue();
      await c.loadMore();
      expect(c.items.map((e) => e['id']), ['c1']);
      expect(c.error.value, isNull, reason: 'the list stays usable');
      expect(c.hasMore.value, isTrue);
      expect(c.loadingMore.value, isFalse);
      client.failPage = null;
      await c.loadMore();
      expect(c.items.map((e) => e['id']), ['c1', 'c2']);
    });

    test('refresh restarts at page 1 and replaces the rows', () async {
      final client = _PagedClient({1: _page(1, [_row(1)], true), 2: _page(2, [_row(2)], false)});
      _deps(client);
      final c = Get.put(ComplaintsController());
      await pumpEventQueue();
      await c.loadMore();
      expect(c.items, hasLength(2));
      client.pages[1] = _page(1, [_row(9)], false);
      await c.fetch();
      expect(c.items.map((e) => e['id']), ['c9']);
      expect(c.hasMore.value, isFalse);
    });
  });

  group('NewComplaintController', () {
    final cats = [
      {'_id': 'k1', 'caseGroup': 'Facilities', 'name': 'Canteen', 'description': 'Food'},
      {'_id': 'k2', 'caseGroup': 'Transport', 'name': 'Bus delay'},
      {'_id': 'k3', 'caseGroup': 'Facilities', 'name': 'Toilets'},
    ];

    test('categories are grouped by caseGroup', () async {
      setUpRouteDeps((m, u) => u.endsWith('/mine/case-types') ? cats : <dynamic>[]);
      final c = Get.put(NewComplaintController());
      await pumpEventQueue();
      expect(c.grouped.keys, ['Facilities', 'Transport']);
      expect(c.grouped['Facilities']!.map((e) => e.name), ['Canteen', 'Toilets']);
    });

    test('with a category and a child: sends caseTypeId + studentId + trimmed text, and no priority / raisedBy / caseGroup / caseType / slaHours', () async {
      final client = setUpRouteDeps((m, u) => m == 'GET' ? cats : {'caseNumber': 'CASE-1'});
      final c = Get.put(NewComplaintController());
      await pumpEventQueue();
      c.categoryId.value = 'k2';
      c.studentId.value = 's1';
      c.titleCtrl.text = ' Late bus ';
      c.descriptionCtrl.text = ' Every day ';
      expect(await c.submit(), isTrue);
      expect(client.postedTo('/complaints').single, {'title': 'Late bus', 'description': 'Every day', 'caseTypeId': 'k2', 'studentId': 's1'});
    });

    test('general feedback (no category, no child): no caseTypeId, no studentId, slaHours 168', () async {
      final client = setUpRouteDeps((m, u) => m == 'GET' ? <dynamic>[] : {});
      final c = Get.put(NewComplaintController());
      await pumpEventQueue();
      c.titleCtrl.text = 'Great app';
      c.descriptionCtrl.text = 'Thanks';
      expect(await c.submit(), isTrue);
      expect(client.postedTo('/complaints').single, {'title': 'Great app', 'description': 'Thanks', 'slaHours': 168});
    });

    test('a failed category load offers only general feedback (flag set, nothing selected) and can be retried', () async {
      var fail = true;
      setUpRouteDeps((m, u) {
        if (m == 'GET' && fail) throw httpError(u, 500, 'down');
        return m == 'GET' ? cats : {};
      });
      final c = Get.put(NewComplaintController());
      await pumpEventQueue();
      expect(c.categoriesFailed.value, isTrue);
      expect(c.categories, isEmpty);
      expect(c.categoryId.value, isNull);
      fail = false;
      await c.loadCategories();
      expect(c.categoriesFailed.value, isFalse);
      expect(c.categories, hasLength(3));
    });

    test('validation: blank / over-long title (201) and description (5001) are rejected without a request', () async {
      final client = setUpRouteDeps((m, u) => <dynamic>[]);
      final c = Get.put(NewComplaintController());
      await pumpEventQueue();
      expect(await c.submit(), isFalse);
      expect(c.titleError.value, isNotNull);
      expect(c.descriptionError.value, isNotNull);
      c.titleCtrl.text = 'a' * 201;
      c.descriptionCtrl.text = 'b' * 5001;
      expect(c.validate(), isFalse);
      expect(c.titleError.value, contains('200'));
      expect(c.descriptionError.value, contains('5000'));
      expect(client.postedTo('/complaints'), isEmpty);
    });

    test('a 400 (category no longer available) returns false, keeps the text and re-enables submit', () async {
      setUpRouteDeps((m, u) {
        if (m == 'POST') throw httpError(u, 400, 'That complaint category is not available.');
        return cats;
      });
      final c = Get.put(NewComplaintController());
      await pumpEventQueue();
      c.categoryId.value = 'k1';
      c.titleCtrl.text = 'T';
      c.descriptionCtrl.text = 'D';
      expect(await c.submit(), isFalse);
      expect(c.submitting.value, isFalse);
      expect(c.titleCtrl.text, 'T');
    });
  });
}
