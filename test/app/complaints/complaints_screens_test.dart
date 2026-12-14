import 'dart:async';
import 'package:eldermin_parent_app/app/modules/complaints/controllers/complaints_controller.dart';
import 'package:eldermin_parent_app/app/routes/app_routes.dart';
import 'package:eldermin_parent_app/core/design/design.dart';
import 'package:eldermin_parent_app/core/widgets/app_widgets.dart';
import 'package:eldermin_parent_app/core/widgets/shimmer_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import '../../support/auth_harness.dart';
import '../../support/http_errors.dart';
import '../../support/p4_fixtures.dart';
import '../../support/route_harness.dart';

Finder _field(String key) => find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

void main() {
  setUpAll(loadAuthFonts);
  tearDown(Get.reset);

  group('My complaints list: every state', () {
    testWidgets('loading: skeleton rows', (t) async {
      setUpRouteDeps((m, u) => Completer<dynamic>().future);
      await pumpRoute(t, Routes.complaints);
      expect(find.byKey(const Key('screen_loading')), findsOneWidget);
      expect(find.byType(AppShimmer), findsWidgets);
      await disposeApp(t);
    });

    testWidgets('empty: message, and the FAB is still there', (t) async {
      setUpRouteDeps((m, u) => {'items': <dynamic>[], 'page': 1, 'limit': 20, 'total': 0, 'hasMore': false});
      await pumpRoute(t, Routes.complaints);
      expect(find.text('No complaints yet'), findsOneWidget);
      expect(find.byKey(const Key('new_complaint_fab')), findsOneWidget);
      await disposeApp(t);
    });

    testWidgets('error: server message with retry; retry loads the list', (t) async {
      var fail = true;
      setUpRouteDeps((m, u) {
        if (fail) throw httpError(u, 500, 'Server said no');
        return complaintsPage();
      });
      await pumpRoute(t, Routes.complaints);
      expect(find.byKey(const Key('screen_error')), findsOneWidget);
      expect(find.text('Server said no'), findsWidgets);
      fail = false;
      Get.find<ComplaintsController>().fetch();
      await settle(t);
      expect(find.byKey(const Key('screen_error')), findsNothing);
      expect(find.text('Bus arrives late'), findsOneWidget);
      await disposeApp(t);
    });

    testWidgets('data: case number, title, category, child and a status chip per row (open / overdue / closed)', (t) async {
      setUpRouteDeps((m, u) => complaintsPage());
      await pumpRoute(t, Routes.complaints);
      expect(find.text('CASE-2026-0001'), findsOneWidget);
      expect(find.text('Bus arrives late'), findsOneWidget);
      expect(find.text('Bus delay · Ayesha Khan'), findsOneWidget);
      expect(find.text('Canteen'), findsOneWidget); // category only, no child
      // pinned "now" is 26 Oct 2026: c1 due 30 Oct (open), c2 in_process due 15 Oct (overdue), c3 closed
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);
      await disposeApp(t);
    });

    testWidgets('scrolling to the end loads the next page', (t) async {
      final pagesSeen = <int>[];
      FutureOr<dynamic> api(String m, String u) {
        if (u.endsWith('/complaints/mine')) {
          pagesSeen.add(pagesSeen.length + 1);
          final first = pagesSeen.length == 1;
          return {
            'items': [
              for (var i = 0; i < 8; i++) {'id': '${first ? 'a' : 'b'}$i', 'caseNumber': 'CASE-${first ? 'A' : 'B'}$i', 'title': '${first ? 'First' : 'Second'} $i', 'status': 'open', 'caseType': 'X', 'createdAt': '2026-10-01T00:00:00Z', 'dueBy': '2099-01-01T00:00:00Z'}
            ],
            'page': pagesSeen.length, 'limit': 8, 'total': 16, 'hasMore': first,
          };
        }
        return <dynamic>[];
      }
      setUpRouteDeps(api);
      await pumpRoute(t, Routes.complaints);
      expect(pagesSeen, [1]);
      await t.drag(find.byType(ListView).first, const Offset(0, -2000));
      await settle(t);
      expect(pagesSeen, [1, 2]);
      await t.drag(find.byType(ListView).first, const Offset(0, -2000));
      await settle(t);
      expect(find.text('Second 7'), findsOneWidget);
      expect(pagesSeen, [1, 2], reason: 'hasMore is false after page 2');
      await disposeApp(t);
    });

    testWidgets('a row opens the detail; the FAB opens New complaint', (t) async {
      setUpRouteDeps((m, u) => p4Api()(m, u));
      await pumpRoute(t, Routes.complaints);
      await t.tap(find.byKey(const Key('complaint_c1')));
      await settle(t);
      expect(Get.currentRoute, Routes.complaintDetail);
      Get.back();
      await settle(t);
      await t.tap(find.byKey(const Key('new_complaint_fab')));
      await settle(t);
      expect(Get.currentRoute, Routes.newComplaint);
      await disposeApp(t);
    });
  });

  group('Complaint detail', () {
    testWidgets('open case: description, category, child, due date; no resolution block', (t) async {
      setUpRouteDeps((m, u) => p4Api()(m, u));
      await pumpRoute(t, Routes.complaintDetail, arguments: {'id': 'c1', 'item': complaintItems()[0]});
      expect(find.text('Bus arrives late'), findsOneWidget);
      expect(find.text('Every Monday.'), findsOneWidget);
      expect(find.text('Transport · Bus delay'), findsOneWidget);
      expect(find.text('Ayesha Khan'), findsOneWidget);
      expect(find.byKey(const Key('detail_resolution')), findsNothing);
      await disposeApp(t);
    });

    testWidgets('closed case: resolution notes and closed date are shown', (t) async {
      setUpRouteDeps((m, u) => complaintItems()[2]);
      await pumpRoute(t, Routes.complaintDetail, arguments: {'id': 'c3'});
      expect(find.byKey(const Key('detail_resolution')), findsOneWidget);
      expect(find.text('Voucher corrected.'), findsOneWidget);
      expect(find.text('Closed on'), findsOneWidget);
      expect(find.text('Response due by'), findsNothing);
      await disposeApp(t);
    });

    testWidgets('a failed refresh keeps the row that was already on screen', (t) async {
      setUpRouteDeps((m, u) => throw httpError(u, 500, 'down'));
      await pumpRoute(t, Routes.complaintDetail, arguments: {'id': 'c1', 'item': complaintItems()[0]});
      expect(find.text('Bus arrives late'), findsOneWidget);
      expect(find.byType(AppErrorView), findsNothing);
      await disposeApp(t);
    });

    testWidgets('a missing case shows the server error with retry', (t) async {
      setUpRouteDeps((m, u) => throw httpError(u, 404, 'Case not found'));
      await pumpRoute(t, Routes.complaintDetail, arguments: {'id': 'zzz'});
      expect(find.text('Case not found'), findsWidgets);
      expect(find.byType(AppErrorView), findsOneWidget);
      await disposeApp(t);
    });
  });

  group('New complaint form', () {
    testWidgets('category sheet groups by caseGroup and General feedback is first', (t) async {
      setUpRouteDeps((m, u) => p4Api()(m, u));
      await pumpRoute(t, Routes.newComplaint);
      expect(find.text('General feedback'), findsOneWidget);
      await t.tap(find.byKey(const Key('complaint_category')));
      await settle(t);
      expect(find.text('Facilities'), findsOneWidget);
      expect(find.text('Transport'), findsOneWidget);
      expect(find.text('Canteen'), findsOneWidget);
      await t.tap(find.byKey(const Key('option_k2')));
      await settle(t);
      expect(find.text('Bus delay'), findsOneWidget);
      await disposeApp(t);
    });

    testWidgets('categories failing to load: warning, only General feedback offered, submit sends no caseTypeId', (t) async {
      final client = setUpRouteDeps((m, u) {
        if (m == 'GET') throw httpError(u, 500, 'down');
        return <String, dynamic>{};
      });
      await pumpRoute(t, Routes.newComplaint);
      expect(find.byKey(const Key('categories_failed')), findsOneWidget);
      await t.tap(find.byKey(const Key('complaint_category')));
      await settle(t);
      expect(find.byType(InkWell).evaluate().where((e) => (e.widget.key as ValueKey?)?.value.toString().startsWith('option_') ?? false), hasLength(1));
      await t.tap(find.byKey(const Key('option_')));
      await settle(t);
      await t.enterText(_field('complaint_title'), 'Feedback');
      await t.enterText(_field('complaint_description'), 'Nice');
      await t.ensureVisible(find.byKey(const Key('complaint_submit')));
      await t.tap(find.byKey(const Key('complaint_submit')));
      await settle(t);
      expect(client.postedTo('/complaints').single, {'title': 'Feedback', 'description': 'Nice', 'slaHours': 168});
      await t.pump(const Duration(seconds: 5));
      await disposeApp(t);
    });

    testWidgets('success: pops, shows the success message; the list refreshes', (t) async {
      var listCalls = 0;
      final client = setUpRouteDeps((m, u) {
        if (m == 'POST') return <String, dynamic>{'caseNumber': 'CASE-9'};
        if (u.endsWith('/complaints/mine')) {
          listCalls++;
          return complaintsPage();
        }
        return p4Api()(m, u);
      });
      await pumpRoute(t, Routes.complaints);
      expect(listCalls, 1);
      await t.tap(find.byKey(const Key('new_complaint_fab')));
      await settle(t);
      await t.enterText(_field('complaint_title'), 'Late bus');
      await t.enterText(_field('complaint_description'), 'Every day');
      await t.ensureVisible(find.byKey(const Key('complaint_submit')));
      await t.tap(find.byKey(const Key('complaint_submit')));
      await settle(t);
      expect(client.postedTo('/complaints'), hasLength(1));
      expect(Get.currentRoute, Routes.complaints);
      expect(find.text('Thanks, your complaint has been submitted.'), findsOneWidget);
      expect(listCalls, 2, reason: 'the list refreshed after filing');
      await t.pump(const Duration(seconds: 5));
      await disposeApp(t);
    });

    testWidgets('empty form: field errors, nothing posted; submit is disabled with a spinner while sending', (t) async {
      final hold = Completer<dynamic>();
      final client = setUpRouteDeps((m, u) => m == 'POST' ? hold.future : p4Api()(m, u));
      await pumpRoute(t, Routes.newComplaint);
      await t.ensureVisible(find.byKey(const Key('complaint_submit')));
      await t.tap(find.byKey(const Key('complaint_submit')));
      await settle(t);
      expect(find.text('Enter a title.'), findsOneWidget);
      expect(find.text('Describe the issue.'), findsOneWidget);
      expect(client.postedTo('/complaints'), isEmpty);
      await t.enterText(_field('complaint_title'), 'T');
      await t.enterText(_field('complaint_description'), 'D');
      await t.tap(find.byKey(const Key('complaint_submit')));
      await t.pump(const Duration(milliseconds: 50));
      final b = t.widget<EmPrimaryButton>(find.byKey(const Key('complaint_submit')));
      expect(b.onPressed, isNull);
      expect(b.loading, isTrue);
      hold.complete(<String, dynamic>{});
      await settle(t);
      await t.pump(const Duration(seconds: 5));
      await disposeApp(t);
    });
  });
}
