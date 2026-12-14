import 'dart:async';
import 'package:eldermin_parent_app/app/modules/messages/views/messages_screen.dart';
import 'package:eldermin_parent_app/app/modules/students/controllers/student_controller.dart';
import 'package:eldermin_parent_app/app/routes/app_routes.dart';
import 'package:eldermin_parent_app/core/design/design.dart';
import 'package:eldermin_parent_app/core/models/student.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import '../../support/auth_harness.dart';
import '../../support/http_errors.dart';
import '../../support/route_harness.dart';

final _teachers = [
  {'teacherId': 'tA1', 'teacherName': 'Mona Class', 'subjects': <String>[], 'isClassTeacher': true},
  {'teacherId': 'tA2', 'teacherName': 'Zara Khan', 'subjects': ['Maths', 'Science'], 'isClassTeacher': false},
];

Finder _field(String key) => find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

Future<void> _fill(WidgetTester t) async {
  await t.tap(find.byKey(const Key('teacher_tA2')));
  await t.pump();
  await t.enterText(_field('compose_subject'), 'Maths homework');
  await t.enterText(_field('compose_body'), 'Could you explain question 4?');
  await t.pump();
}

void main() {
  setUpAll(loadAuthFonts);
  tearDown(Get.reset);

  testWidgets('teachers show name, subjects and the Class teacher chip; the child picker is hidden for one child', (t) async {
    setUpRouteDeps((m, u) => u.endsWith('/messageable-teachers') ? _teachers : <dynamic>[]);
    await pumpRoute(t, Routes.composeMessage);
    expect(find.text('Mona Class'), findsOneWidget);
    expect(find.text('Class teacher'), findsOneWidget);
    expect(find.text('Zara Khan'), findsOneWidget);
    expect(find.text('Maths, Science'), findsOneWidget);
    expect(find.byKey(const Key('compose_child')), findsNothing);
    await disposeApp(t);
  });

  testWidgets('a class with no teachers shows the empty state', (t) async {
    setUpRouteDeps((m, u) => <dynamic>[]);
    await pumpRoute(t, Routes.composeMessage);
    expect(find.text('No teachers are assigned to this class yet.'), findsOneWidget);
    await disposeApp(t);
  });

  testWidgets('a parent with two children gets a child picker; picking the other child reloads the teachers', (t) async {
    final client = setUpRouteDeps((m, u) {
      if (u.contains('/students/s2/')) {
        return [
          {'teacherId': 'tB1', 'teacherName': 'Bilal Raza', 'subjects': ['Urdu'], 'isClassTeacher': false}
        ];
      }
      return u.endsWith('/messageable-teachers') ? _teachers : <dynamic>[];
    });
    Get.find<StudentController>().students.add(Student(id: 's2', firstName: 'Omar', lastName: 'Khan', currentGrade: '2', currentSection: 'B'));
    await pumpRoute(t, Routes.composeMessage);
    expect(find.byKey(const Key('compose_child')), findsOneWidget);
    expect(find.text('Ayesha Khan'), findsOneWidget);
    await t.tap(find.byKey(const Key('compose_child')));
    await settle(t);
    await t.tap(find.byKey(const Key('option_s2')));
    await settle(t);
    expect(find.text('Bilal Raza'), findsOneWidget);
    expect(find.text('Mona Class'), findsNothing);
    expect(client.calls.where((c) => c.contains('/students/s2/messageable-teachers')), hasLength(1));
    await disposeApp(t);
  });

  testWidgets('send with nothing filled in shows field errors and posts nothing', (t) async {
    final client = setUpRouteDeps((m, u) => u.endsWith('/messageable-teachers') ? _teachers : <dynamic>[]);
    await pumpRoute(t, Routes.composeMessage);
    await t.ensureVisible(find.byKey(const Key('compose_send')));
    await t.tap(find.byKey(const Key('compose_send')));
    await settle(t);
    expect(find.text('Choose a teacher.'), findsOneWidget);
    expect(find.text('Enter a subject.'), findsOneWidget);
    expect(find.text('Write a message.'), findsOneWidget);
    expect(client.postedTo('/threads'), isEmpty);
    await disposeApp(t);
  });

  testWidgets('while sending the button is disabled with a spinner (a second tap posts nothing); success replaces the screen with the thread', (t) async {
    final hold = Completer<dynamic>();
    final client = setUpRouteDeps((m, u) {
      if (m == 'POST' && u.endsWith('/threads')) return hold.future;
      if (u.endsWith('/messageable-teachers')) return _teachers;
      return <dynamic>[];
    });
    await pumpRoute(t, Routes.composeMessage);
    await _fill(t);
    await t.ensureVisible(find.byKey(const Key('compose_send')));
    await t.tap(find.byKey(const Key('compose_send')));
    await t.pump(const Duration(milliseconds: 50));

    final button = t.widget<EmPrimaryButton>(find.byKey(const Key('compose_send')));
    expect(button.onPressed, isNull, reason: 'disabled while sending');
    expect(button.loading, isTrue);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    await t.tap(find.byKey(const Key('compose_send')), warnIfMissed: false);
    await t.pump();
    expect(client.postedTo('/threads'), hasLength(1));
    expect(client.postedTo('/threads').single, {'studentId': 's1', 'staffId': 'tA2', 'subject': 'Maths homework', 'firstMessage': 'Could you explain question 4?'});

    hold.complete({'_id': 'th9', 'subject': 'Maths homework', 'staffName': 'Zara Khan', 'studentName': 'Ayesha Khan'});
    await settle(t);
    expect(Get.currentRoute, Routes.messageThread);
    expect(find.text('Zara Khan'), findsWidgets);
    // Back leaves the compose screen behind (it was replaced, not stacked)
    Get.back();
    await settle(t);
    expect(Get.currentRoute, isNot(Routes.composeMessage));
    expect(find.byKey(const Key('compose_send')), findsNothing);
    await disposeApp(t);
  });

  testWidgets('a 403 keeps the form (text intact), re-enables the button and stays on the screen', (t) async {
    final client = setUpRouteDeps((m, u) {
      if (m == 'POST') throw httpError(u, 403, "You can only message your child's teachers.");
      return u.endsWith('/messageable-teachers') ? _teachers : <dynamic>[];
    });
    await pumpRoute(t, Routes.composeMessage);
    await _fill(t);
    await t.ensureVisible(find.byKey(const Key('compose_send')));
    await t.tap(find.byKey(const Key('compose_send')));
    await settle(t);
    expect(client.postedTo('/threads'), hasLength(1));
    expect(Get.currentRoute, Routes.composeMessage);
    expect(t.widget<EmPrimaryButton>(find.byKey(const Key('compose_send'))).onPressed, isNotNull);
    expect(find.text('Maths homework'), findsOneWidget);
    await disposeApp(t);
  });

  group('Messages tab: "New message" is there in the empty state and the list state', () {
    for (final empty in [true, false]) {
      testWidgets(empty ? 'empty' : 'list', (t) async {
        setUpRouteDeps((m, u) {
          if (u.endsWith('/threads')) {
            return empty
                ? <dynamic>[]
                : [
                    {'_id': 't1', 'staffName': 'Ms Sara', 'subject': 'Hi', 'studentName': 'Ayesha Khan', 'lastMessagePreview': 'Hello', 'guardianHasUnread': false}
                  ];
          }
          return <dynamic>[];
        });
        await pumpApp(t, home: const Scaffold(body: MessagesScreen()));
        await settle(t);
        expect(find.byKey(const Key('new_message')), findsOneWidget);
        expect(find.text('New message'), findsOneWidget);
        if (empty) expect(find.text('No conversations yet'), findsOneWidget);
        await t.tap(find.byKey(const Key('new_message')));
        await settle(t);
        expect(Get.currentRoute, Routes.composeMessage);
        await disposeApp(t);
      });
    }
  });
}
