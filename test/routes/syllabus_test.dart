import 'dart:async';
import 'package:eldermin_parent_app/app/routes/app_routes.dart';
import 'package:eldermin_parent_app/core/widgets/app_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import '../support/auth_harness.dart';
import '../support/p4_fixtures.dart';
import '../support/route_harness.dart';

/// Syllabus: the published syllabi for the selected child, with what the class has covered.
Future<void> _open(WidgetTester t, {double w = 390, double h = 844, double scale = 1}) async {
  await pumpApp(t, width: w, height: h, textScale: scale);
  unawaited(Get.toNamed(Routes.syllabus));
  await settle(t);
}

void main() {
  setUpAll(loadAuthFonts);
  tearDown(Get.reset);

  testWidgets('asks for the selected child\'s syllabus and shows each subject with its coverage and status', (t) async {
    final calls = <String>[];
    final api = p4Api();
    setUpRouteDeps((m, url) {
      calls.add('$m $url');
      return api(m, url);
    });
    await _open(t);
    expect(calls.where((c) => c.startsWith('GET ') && c.endsWith('/syllabus')), hasLength(1));
    expect(calls.firstWhere((c) => c.endsWith('/syllabus')), contains('/parent-portal/students/'));

    expect(find.text('Syllabus'), findsWidgets); // app bar
    expect(find.text('2/11'), findsOneWidget); // topics covered across subjects
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('Urdu'), findsOneWidget);
    expect(find.text('On track'), findsOneWidget);
    expect(find.text('Behind'), findsOneWidget);
    expect(find.text('Ms Sara Ahmed · Term 2'), findsOneWidget);
    expect(find.text('2/5 topics covered · last on 10 Dec 2026'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('0/6 topics covered'), findsOneWidget);
    // topics stay folded until the subject is opened
    expect(find.text('Counting 1-10'), findsNothing);
    await disposeApp(t);
  });

  testWidgets('opening a subject lists units and topics with ticks, page numbers, sub-topics and covered dates', (t) async {
    setUpRouteDeps(p4Api());
    await _open(t);
    await t.tap(find.text('Mathematics'));
    await settle(t);

    expect(find.text('Unit 1: Numbers · 2/4'), findsOneWidget);
    expect(find.text('Unit 2: Shapes · 0/1'), findsOneWidget);
    expect(find.text('Counting 1-10'), findsOneWidget);
    expect(find.text('p. 4-9'), findsOneWidget);
    expect(find.text('3 Nov 2026'), findsOneWidget);
    expect(find.text('Numbers 11-20'), findsOneWidget);
    expect(find.text('10 Dec 2026'), findsOneWidget); // the covered sub-topic's date
    expect(find.text('Numbers 21-50'), findsOneWidget);
    expect(find.text('Circle and square'), findsOneWidget);

    // covered and not-yet-covered rows read differently to a screen reader (AppCard merges the card into one announcement)
    final semantics = t.ensureSemantics();
    await t.pump();
    expect(find.bySemanticsLabel(RegExp(r'Counting 1-10, covered on 3 Nov 2026')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'Before and after, not covered yet')), findsOneWidget);
    semantics.dispose();
    expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));
    expect(t.takeException(), isNull);
    await disposeApp(t);
  });

  testWidgets('a subject with no topics yet says so instead of opening empty', (t) async {
    setUpRouteDeps(p4Api());
    await _open(t);
    await t.tap(find.text('Urdu'));
    await settle(t);
    expect(find.text('Topics will appear here once the school adds them.'), findsOneWidget);
    await disposeApp(t);
  });

  testWidgets('nothing published: the empty state explains where it will come from', (t) async {
    setUpRouteDeps(p4Api(empty: true));
    await _open(t);
    expect(find.byType(AppEmptyView), findsOneWidget);
    expect(find.text('No syllabus yet'), findsOneWidget);
    expect(find.text('0/0'), findsOneWidget);
    await disposeApp(t);
  });

  testWidgets('a failed load shows the error view and retry loads it again', (t) async {
    var fail = true;
    final api = p4Api();
    setUpRouteDeps((m, url) {
      if (url.endsWith('/syllabus') && fail) throw networkError(url);
      return api(m, url);
    });
    await _open(t);
    expect(find.byType(AppErrorView), findsOneWidget);
    fail = false;
    await t.tap(find.descendant(of: find.byType(AppErrorView), matching: find.byType(GestureDetector)).first);
    await settle(t);
    expect(find.text('Mathematics'), findsOneWidget);
    await disposeApp(t);
  });

  testWidgets('long names and a large text scale fit at 320 dp without overflow', (t) async {
    setUpRouteDeps(p4Api());
    await _open(t, w: 320, h: 640, scale: 1.3);
    await t.tap(find.text('Mathematics'));
    await settle(t);
    expect(t.takeException(), isNull);
    await disposeApp(t);
  });
}
