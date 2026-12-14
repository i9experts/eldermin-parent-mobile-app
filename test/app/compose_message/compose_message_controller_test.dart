import 'dart:async';
import 'package:eldermin_parent_app/app/modules/compose_message/controllers/compose_message_controller.dart';
import 'package:eldermin_parent_app/app/modules/students/controllers/student_controller.dart';
import 'package:eldermin_parent_app/core/models/student.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import '../../support/http_errors.dart';
import '../../support/route_harness.dart';

final _teachersA = [
  {'teacherId': 'tA1', 'teacherName': 'Mona Class', 'subjects': <String>[], 'isClassTeacher': true},
  {'teacherId': 'tA2', 'teacherName': 'Zara Khan', 'subjects': ['Maths'], 'isClassTeacher': false},
];
final _teachersB = [
  {'teacherId': 'tB1', 'teacherName': 'Bilal Raza', 'subjects': ['Urdu'], 'isClassTeacher': false},
];

void main() {
  tearDown(Get.reset);

  Student second() => Student(id: 's2', firstName: 'Omar', lastName: 'Khan', currentGrade: '2', currentSection: 'B');

  test('preselects the selected child and loads that child\'s teachers (class teacher first as sent by the server)', () async {
    final client = setUpRouteDeps((m, u) => u.endsWith('/students/s1/messageable-teachers') ? _teachersA : <dynamic>[]);
    final c = Get.put(ComposeMessageController());
    await pumpEventQueue();
    expect(c.studentId.value, 's1');
    expect(client.calls.where((c) => c.contains('messageable')).single, endsWith('/students/s1/messageable-teachers'));
    expect(c.teachers.map((t) => t.id), ['tA1', 'tA2']);
    expect(c.teachers.first.isClassTeacher, isTrue);
    expect(c.teachers.last.subjects, ['Maths']);
    expect(c.hasManyChildren, isFalse);
  });

  test('changing the child reloads the list and clears the teacher choice; a stale slow answer is ignored', () async {
    final slow = Completer<dynamic>();
    setUpRouteDeps((m, u) {
      if (u.contains('/students/s1/')) return slow.future; // child 1 answers late
      if (u.contains('/students/s2/')) return _teachersB;
      return <dynamic>[];
    });
    Get.find<StudentController>().students.add(second());
    final c = Get.put(ComposeMessageController());
    await pumpEventQueue();
    expect(c.hasManyChildren, isTrue);
    expect(c.loadingTeachers.value, isTrue);
    await c.selectStudent('s2');
    expect(c.teachers.map((t) => t.id), ['tB1']);
    c.selectTeacher('tB1');
    slow.complete(_teachersA); // arrives after the switch: must not overwrite child 2's list
    await pumpEventQueue();
    expect(c.teachers.map((t) => t.id), ['tB1']);
    expect(c.teacherId.value, 'tB1');
    // switching again clears the choice
    await c.selectStudent('s1');
    expect(c.teacherId.value, isNull);
  });

  test('an empty class gives an empty list; a failed load keeps the server message and can be retried', () async {
    var fail = true;
    setUpRouteDeps((m, u) {
      if (fail) throw httpError(u, 403, 'Access denied.');
      return <dynamic>[];
    });
    final c = Get.put(ComposeMessageController());
    await pumpEventQueue();
    expect(c.teachersError.value, 'Access denied.');
    expect(c.teachers, isEmpty);
    fail = false;
    await c.loadTeachers();
    expect(c.teachersError.value, isNull);
    expect(c.teachers, isEmpty);
    expect(c.loadingTeachers.value, isFalse);
  });

  group('validation', () {
    late ComposeMessageController c;
    late FakeClient client;
    setUp(() async {
      client = setUpRouteDeps((m, u) => m == 'GET' ? _teachersA : {'_id': 'th1', 'subject': 'Hi', 'staffName': 'Zara Khan', 'studentName': 'Ayesha Khan'});
      c = Get.put(ComposeMessageController());
      await pumpEventQueue();
    });

    test('nothing chosen / typed: every field reports and nothing is sent', () async {
      expect(await c.send(), isNull);
      expect(c.teacherError.value, isNotNull);
      expect(c.subjectError.value, isNotNull);
      expect(c.bodyError.value, isNotNull);
      expect(client.postedTo('/threads'), isEmpty);
    });

    test('whitespace-only text is empty; over-long subject (201) and message (5001) are rejected', () async {
      c.selectTeacher('tA2');
      c.subjectCtrl.text = '   ';
      c.bodyCtrl.text = '\n ';
      expect(c.validate(), isFalse);
      c.subjectCtrl.text = 'a' * 201;
      c.bodyCtrl.text = 'b' * 5001;
      expect(c.validate(), isFalse);
      expect(c.subjectError.value, contains('200'));
      expect(c.bodyError.value, contains('5000'));
      c.subjectCtrl.text = 'a' * 200;
      c.bodyCtrl.text = 'b' * 5000;
      expect(c.validate(), isTrue);
    });

    test('sends exactly studentId, staffId, subject, firstMessage (trimmed) and no client-side names', () async {
      c.selectTeacher('tA2');
      c.subjectCtrl.text = '  Homework ';
      c.bodyCtrl.text = ' Please help ';
      final thread = await c.send();
      expect(thread?['_id'], 'th1');
      expect(client.postedTo('/threads').single, {'studentId': 's1', 'staffId': 'tA2', 'subject': 'Homework', 'firstMessage': 'Please help'});
      expect(c.sending.value, isFalse);
    });
  });

  test('a 403 from the server returns null, keeps the form and re-enables sending', () async {
    setUpRouteDeps((m, u) {
      if (m == 'POST') throw httpError(u, 403, "You can only message your child's teachers.");
      return _teachersA;
    });
    final c = Get.put(ComposeMessageController());
    await pumpEventQueue();
    c.selectTeacher('tA1');
    c.subjectCtrl.text = 'Hi';
    c.bodyCtrl.text = 'Hello';
    expect(await c.send(), isNull);
    expect(c.sending.value, isFalse);
    expect(c.subjectCtrl.text, 'Hi');
    expect(c.bodyCtrl.text, 'Hello');
  });

  test('a second send while one is in flight is ignored', () async {
    final hold = Completer<dynamic>();
    final client = setUpRouteDeps((m, u) => m == 'POST' ? hold.future : _teachersA);
    final c = Get.put(ComposeMessageController());
    await pumpEventQueue();
    c.selectTeacher('tA1');
    c.subjectCtrl.text = 'Hi';
    c.bodyCtrl.text = 'Hello';
    final first = c.send();
    await pumpEventQueue();
    expect(c.sending.value, isTrue);
    expect(await c.send(), isNull);
    hold.complete({'_id': 'x'});
    await first;
    expect(client.postedTo('/threads'), hasLength(1));
  });
}
