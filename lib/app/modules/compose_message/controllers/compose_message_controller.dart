import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/services/parent_api_service.dart';
import '../../../utils/toast_util.dart';
import '../../students/controllers/student_controller.dart';

/// A teacher the parent may message about the selected child (`GET /parent-portal/students/:id/messageable-teachers`).
class MessageableTeacher {
  const MessageableTeacher({required this.id, required this.name, required this.subjects, required this.isClassTeacher});

  final String id;
  final String name;
  final List<String> subjects;
  final bool isClassTeacher;

  factory MessageableTeacher.fromJson(Map<String, dynamic> j) => MessageableTeacher(
        id: j['teacherId']?.toString() ?? '',
        name: j['teacherName']?.toString() ?? '',
        subjects: (j['subjects'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        isClassTeacher: j['isClassTeacher'] == true,
      );
}

/// Start a conversation with one of the selected child's teachers.
class ComposeMessageController extends GetxController {
  static const subjectMax = 200;
  static const bodyMax = 5000;

  final ParentApiService _api = Get.find<ParentApiService>();
  final StudentController students = Get.find<StudentController>();

  final subjectCtrl = TextEditingController();
  final bodyCtrl = TextEditingController();

  final RxnString studentId = RxnString();
  final teachers = <MessageableTeacher>[].obs;
  final loadingTeachers = false.obs;
  final RxnString teachersError = RxnString();
  final RxnString teacherId = RxnString();
  final sending = false.obs;

  /// Field errors, shown once the parent has tried to send.
  final subjectError = RxnString();
  final bodyError = RxnString();
  final teacherError = RxnString();

  int _loadSeq = 0; // a slow answer for a previously selected child must not overwrite the current child's list

  bool get hasManyChildren => students.students.length > 1;

  @override
  void onInit() {
    super.onInit();
    studentId.value = students.selectedStudent?.id;
    loadTeachers();
  }

  @override
  void onClose() {
    subjectCtrl.dispose();
    bodyCtrl.dispose();
    super.onClose();
  }

  Future<void> loadTeachers() async {
    final id = studentId.value;
    final seq = ++_loadSeq;
    teachers.clear();
    teacherId.value = null;
    teachersError.value = null;
    if (id == null) return;
    loadingTeachers.value = true;
    try {
      final raw = await _api.getMessageableTeachers(id);
      if (seq != _loadSeq) return;
      teachers.value = raw.map((e) => MessageableTeacher.fromJson(Map<String, dynamic>.from(e as Map))).where((t) => t.id.isNotEmpty).toList();
    } on ApiException catch (e) {
      if (seq != _loadSeq) return;
      teachersError.value = e.message;
    } finally {
      if (seq == _loadSeq) loadingTeachers.value = false;
    }
  }

  /// Changing the child reloads the teachers (a different class has different teachers) and clears the teacher choice.
  Future<void> selectStudent(String id) async {
    if (id == studentId.value) return;
    studentId.value = id;
    teacherError.value = null;
    await loadTeachers();
  }

  void selectTeacher(String id) {
    teacherId.value = id;
    teacherError.value = null;
  }

  /// Sets the field errors; true when the form may be sent.
  bool validate() {
    final subject = subjectCtrl.text.trim();
    final body = bodyCtrl.text.trim();
    teacherError.value = teacherId.value == null ? 'Choose a teacher.' : null;
    subjectError.value = subject.isEmpty
        ? 'Enter a subject.'
        : subject.length > subjectMax
            ? 'Subject can be at most $subjectMax characters.'
            : null;
    bodyError.value = body.isEmpty
        ? 'Write a message.'
        : body.length > bodyMax
            ? 'Message can be at most $bodyMax characters.'
            : null;
    return studentId.value != null && teacherError.value == null && subjectError.value == null && bodyError.value == null;
  }

  /// Sends the first message. Returns the created thread (`_id`, `subject`, `staffName`, `studentName` ...) or null on a
  /// validation / server error (the server's message is toasted and the form is kept).
  Future<Map<String, dynamic>?> send() async {
    if (sending.value) return null;
    if (!validate()) return null;
    sending.value = true;
    try {
      return await _api.createThread(
        studentId: studentId.value!,
        staffId: teacherId.value!,
        subject: subjectCtrl.text.trim(),
        firstMessage: bodyCtrl.text.trim(),
      );
    } on ApiException catch (e) {
      ToastUtil.showToast(e.message);
      return null;
    } finally {
      sending.value = false;
    }
  }
}
