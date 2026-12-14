import 'dart:convert';

import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../models/feature_access_result.dart';
import '../network/api_exception.dart';
import '../network/base_client.dart';
import '../network/dio_exception_handler.dart';

/// Every method here maps 1:1 to a real, already-built backend endpoint
/// under /parent-portal - nothing here is a placeholder or mock. See
/// eldermin-backend/src/parent-portal for the server-side implementation.
class ParentApiService {
  final BaseClient _client;
  ParentApiService(this._client);

  Future<dynamic> _get(String url, {Map<String, dynamic>? query, bool requiresAuth = true}) async {
    try {
      final res = await _client.get(url, queryParameters: query, requiresAuth: requiresAuth);
      return res.data;
    } on DioException catch (e) {
      throw DioExceptionHandler.handle(e);
    }
  }

  Future<dynamic> _post(String url, {dynamic data, bool requiresAuth = true}) async {
    try {
      final res = await _client.post(url, data: data, requiresAuth: requiresAuth);
      return res.data;
    } on DioException catch (e) {
      throw DioExceptionHandler.handle(e);
    }
  }

  /// Some responses arrive as an already-decoded [Map] and some (e.g. a
  /// body dio didn't auto-parse) arrive as a raw JSON [String]; normalize
  /// either into a Map instead of letting `Map.from` throw a TypeError.
  Map<String, dynamic> _asMap(dynamic x) {
    if (x is Map) return Map<String, dynamic>.from(x);
    if (x is String) {
      try {
        return Map<String, dynamic>.from(jsonDecode(x) as Map);
      } on FormatException {
        throw ApiException('Unexpected response format from server.');
      }
    }
    throw ApiException('Unexpected response format from server.');
  }

  /// A handful of parent-facing endpoints can return a suspended-feature
  /// placeholder (`{ suspended: true, feature, reason }`, HTTP 200) instead
  /// of their normal list/map payload when the school admin has paused that
  /// feature for this parent + child - see [FeatureAccessResult].
  Future<FeatureAccessResult<List<dynamic>>> _getListOrLocked(String url, {Map<String, dynamic>? query}) async =>
      FeatureAccessResult.fromRaw(await _get(url, query: query), (raw) => raw as List<dynamic>);

  Future<FeatureAccessResult<Map<String, dynamic>>> _getMapOrLocked(String url) async =>
      FeatureAccessResult.fromRaw(await _get(url), (raw) => _asMap(raw));

  Future<FeatureAccessResult<Map<String, dynamic>>> _postMapOrLocked(String url, {dynamic data}) async =>
      FeatureAccessResult.fromRaw(await _post(url, data: data), (raw) => _asMap(raw));

  // ── Auth ────────────────────────────────────────────────────
  Future<Map<String, dynamic>> requestOtp(String phone) async => _asMap(
      await _post(ApiConstants.requestOtp, data: {'phone': phone}, requiresAuth: false));

  Future<Map<String, dynamic>> verifyOtp(String phone, String code) async => _asMap(
      await _post(ApiConstants.verifyOtp, data: {'phone': phone, 'code': code}, requiresAuth: false));

  // ── My Students ─────────────────────────────────────────────
  Future<List<dynamic>> getMyStudents() async => await _get(ApiConstants.myStudents) as List<dynamic>;

  // ── Device activation ping ──────────────────────────────────
  // Fire-and-forget: a failed ping (offline, server hiccup) should never
  // block login or app startup, so callers don't await/surface errors
  // from this - see DeviceActivationService.
  Future<void> pingDevice({required String deviceId, required String platform, String? appVersion}) =>
      _post(ApiConstants.devicePing, data: {
        'deviceId': deviceId, 'platform': platform, if (appVersion != null) 'appVersion': appVersion,
      });

  // ── Per-student ─────────────────────────────────────────────
  // ── Early Years (read-only) ─────────────────────────────────
  // Raw maps on purpose, like the rest of this class: parsing (and ignoring
  // every field the app does not show) lives in core/models/early_years_models.dart.
  Future<Map<String, dynamic>> getEarlyYearsSummary(String studentId) async =>
      _asMap(await _get(ApiConstants.earlyYearsSummary(studentId)));

  Future<Map<String, dynamic>> getEarlyYearsPortfolio(String studentId, {int page = 1, int limit = 20}) async =>
      _asMap(await _get(ApiConstants.earlyYearsPortfolio(studentId), query: {'page': page, 'limit': limit}));

  Future<Map<String, dynamic>> getEarlyYearsEntry(String studentId, String entryId) async =>
      _asMap(await _get(ApiConstants.earlyYearsPortfolioEntry(studentId, entryId)));

  Future<Map<String, dynamic>> getEarlyYearsObservations(String studentId, {int page = 1, int limit = 20}) async =>
      _asMap(await _get(ApiConstants.earlyYearsObservations(studentId), query: {'page': page, 'limit': limit}));

  Future<Map<String, dynamic>> getStudentProfile(String studentId) async =>
      _asMap(await _get(ApiConstants.studentProfile(studentId)));

  Future<Map<String, dynamic>> getMedical(String studentId) async =>
      _asMap(await _get(ApiConstants.medical(studentId)));

  Future<List<dynamic>> getAcademicDocuments(String studentId) async =>
      await _get(ApiConstants.academicDocuments(studentId)) as List<dynamic>;

  Future<List<dynamic>> getAttendance(String studentId, {String? from, String? to}) async => await _get(
        ApiConstants.attendance(studentId),
        query: {if (from != null) 'from': from, if (to != null) 'to': to},
      ) as List<dynamic>;

  Future<List<dynamic>> getHomework(String studentId) async =>
      await _get(ApiConstants.homework(studentId)) as List<dynamic>;

  Future<void> submitHomework(String studentId, String assignmentId, {required String textResponse}) =>
      _post(ApiConstants.submitHomework(studentId, assignmentId), data: {'textResponse': textResponse});

  // ── Syllabus coverage (published syllabi + what's been covered) ──
  Future<List<dynamic>> getSyllabus(String studentId) async =>
      await _get(ApiConstants.syllabus(studentId)) as List<dynamic>;

  // ── LMS: courses + quizzes ──────────────────────────────────
  Future<List<dynamic>> getCourses(String studentId) async =>
      await _get(ApiConstants.courses(studentId)) as List<dynamic>;

  Future<void> markLessonProgress(String studentId, {
    required String syllabusId, required int unitNo, required int topicNo, required int lessonNo, required String status,
  }) => _post(ApiConstants.lessonProgress(studentId), data: {
        'syllabusId': syllabusId, 'unitNo': unitNo, 'topicNo': topicNo, 'lessonNo': lessonNo, 'status': status,
      });

  Future<FeatureAccessResult<List<dynamic>>> getQuizzes(String studentId) async =>
      _getListOrLocked(ApiConstants.quizzes(studentId));

  Future<FeatureAccessResult<Map<String, dynamic>>> startQuiz(String studentId,
          {required String assessmentId, required String subject}) async =>
      _postMapOrLocked(ApiConstants.startQuiz(studentId), data: {'assessmentId': assessmentId, 'subject': subject});

  Future<FeatureAccessResult<Map<String, dynamic>>> submitQuiz(
          String studentId, String attemptId, List<Map<String, dynamic>> answers) async =>
      _postMapOrLocked(ApiConstants.submitQuiz(studentId, attemptId), data: {'answers': answers});

  Future<FeatureAccessResult<List<dynamic>>> getClassDiary(String studentId) async =>
      _getListOrLocked(ApiConstants.classDiary(studentId));

  Future<List<int>> downloadClassDiaryPdf(String studentId, String diaryId) async {
    try {
      final res = await _client.getBytes(ApiConstants.classDiaryPdf(studentId, diaryId));
      return res.data ?? const <int>[];
    } on DioException catch (e) {
      throw DioExceptionHandler.handle(e);
    }
  }

  Future<List<dynamic>> getLearningResources(String studentId) async =>
      await _get(ApiConstants.learningResources(studentId)) as List<dynamic>;

  Future<FeatureAccessResult<List<dynamic>>> getResults(String studentId) async =>
      _getListOrLocked(ApiConstants.results(studentId));

  /// One published assessment result as a PDF. A suspended feature answers
  /// with JSON (HTTP 200) instead of PDF bytes - callers must check for the
  /// `%PDF` magic before treating the bytes as a document.
  Future<List<int>> downloadResultPdf(String studentId, String reportCardId) async {
    try {
      final res = await _client.getBytes(ApiConstants.resultPdf(studentId, reportCardId));
      return res.data ?? const <int>[];
    } on DioException catch (e) {
      throw DioExceptionHandler.handle(e);
    }
  }

  /// Qaida & Tajweed progress report. `{ recorded: false }` means no Qaida record exists for the child yet.
  Future<FeatureAccessResult<Map<String, dynamic>>> getQaidaReport(String studentId) async =>
      _getMapOrLocked(ApiConstants.qaida(studentId));

  /// Nazra (Qur'an reading) progress. `{ recorded: false }` means the child has not reached Nazra yet.
  Future<FeatureAccessResult<Map<String, dynamic>>> getNazraReport(String studentId) async =>
      _getMapOrLocked(ApiConstants.nazra(studentId));

  /// The same PDF the school's web Qaida tracker downloads. A suspended feature answers with JSON (HTTP 200), so callers check the
  /// `%PDF` magic before treating the bytes as a document.
  Future<List<int>> downloadQaidaPdf(String studentId) async {
    try {
      final res = await _client.getBytes(ApiConstants.qaidaPdf(studentId));
      return res.data ?? const <int>[];
    } on DioException catch (e) {
      throw DioExceptionHandler.handle(e);
    }
  }

  Future<FeatureAccessResult<List<dynamic>>> getTermReportCards(String studentId) async =>
      _getListOrLocked(ApiConstants.termReportCards(studentId));

  Future<List<dynamic>> getDues(String studentId) async =>
      await _get(ApiConstants.dues(studentId)) as List<dynamic>;

  Future<FeatureAccessResult<Map<String, dynamic>>> getBehaviourAndTarbiyah(String studentId) async =>
      _getMapOrLocked(ApiConstants.behaviourAndTarbiyah(studentId));

  Future<Map<String, dynamic>?> getTimetable(String studentId) async {
    final data = await _get(ApiConstants.timetable(studentId));
    if (data == null || (data is String && data.trim().isEmpty)) return null;
    return _asMap(data);
  }

  Future<List<dynamic>> getDatesheet(String studentId) async =>
      await _get(ApiConstants.datesheet(studentId)) as List<dynamic>;

  Future<List<dynamic>> getLibrary(String studentId) async =>
      await _get(ApiConstants.library(studentId)) as List<dynamic>;

  Future<List<dynamic>> getConsentRequests(String studentId) async =>
      await _get(ApiConstants.consentRequests(studentId)) as List<dynamic>;

  /// Returns the saved response document (the backend answers with it), or null if the body was not a map.
  Future<Map<String, dynamic>?> respondToConsent(String studentId, String consentRequestId, String decision, {String? notes}) async {
    final res = await _post(ApiConstants.respondToConsent(studentId, consentRequestId),
        data: {'decision': decision, if (notes != null) 'notes': notes});
    return res is Map ? Map<String, dynamic>.from(res) : null;
  }

  Future<List<dynamic>> getStudentLeaves(String studentId) async =>
      await _get(ApiConstants.studentLeaves(studentId)) as List<dynamic>;

  Future<void> createStudentLeave(String studentId,
          {required String fromDate, required String toDate, required String reason, String leaveType = 'other'}) =>
      _post(ApiConstants.studentLeaves(studentId),
          data: {'fromDate': fromDate, 'toDate': toDate, 'reason': reason, 'leaveType': leaveType});

  // ── Home Tasks (Tarbiyah-at-home) ───────────────────────────
  Future<FeatureAccessResult<List<dynamic>>> getHomeTasks(String studentId) async =>
      _getListOrLocked(ApiConstants.homeTasks(studentId));

  /// Returns a [FeatureAccessResult] rather than `void` so a caller can tell
  /// "the admin just paused this feature mid-session" apart from a normal
  /// network/API error.
  Future<FeatureAccessResult<bool>> completeHomeTask(String studentId, String taskId, {String? parentNotes}) async {
    final raw = await _post(ApiConstants.completeHomeTask(studentId, taskId),
        data: {if (parentNotes != null) 'parentNotes': parentNotes});
    if (FeatureAccessResult.isSuspendedShape(raw)) {
      return FeatureAccessResult.suspended(reason: (raw as Map)['reason']?.toString());
    }
    return const FeatureAccessResult.data(true);
  }

  // ── School-wide ─────────────────────────────────────────────
  Future<List<dynamic>> getCirculars() async => await _get(ApiConstants.circulars) as List<dynamic>;

  Future<List<dynamic>> getEvents({String? from, String? to}) async => await _get(
        ApiConstants.events,
        query: {if (from != null) 'from': from, if (to != null) 'to': to},
      ) as List<dynamic>;

  // ── Notifications / Inbox ──────────────────────────────────
  Future<List<dynamic>> getNotifications({bool unreadOnly = false}) async => await _get(
        ApiConstants.notifications,
        query: {if (unreadOnly) 'unreadOnly': 'true'},
      ) as List<dynamic>;

  Future<void> markNotificationRead(String id) => _post(ApiConstants.markNotificationRead(id));
  Future<void> markAllNotificationsRead() => _post(ApiConstants.markAllNotificationsRead);

  // ── Parent-Teacher Meetings ─────────────────────────────────
  Future<List<dynamic>> getPTMHistory(String studentId) async =>
      await _get(ApiConstants.ptmHistory(studentId)) as List<dynamic>;

  Future<List<dynamic>> getPTMTeachers(String studentId) async =>
      await _get(ApiConstants.ptmTeachers(studentId)) as List<dynamic>;

  Future<void> requestPTM(String studentId,
          {required String teacherId, required String scheduledDate, String? startTime, String? reason}) =>
      _post(ApiConstants.ptmHistory(studentId), data: {
        'teacherId': teacherId, 'scheduledDate': scheduledDate,
        if (startTime != null) 'startTime': startTime,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      });

  Future<void> cancelPTM(String studentId, String meetingId) =>
      _post(ApiConstants.ptmCancel(studentId, meetingId));

  Future<void> acknowledgeCircular(String id) => _post(ApiConstants.acknowledgeCircular(id));

  // ── Messages ────────────────────────────────────────────────
  Future<List<dynamic>> getThreads() async => await _get(ApiConstants.threads) as List<dynamic>;

  /// Teachers the parent may message about this child (class teacher first). The server derives the staff and student names.
  Future<List<dynamic>> getMessageableTeachers(String studentId) async =>
      await _get(ApiConstants.messageableTeachers(studentId)) as List<dynamic>;

  Future<Map<String, dynamic>> createThread({
    required String studentId,
    required String staffId,
    required String subject,
    required String firstMessage,
  }) async =>
      _asMap(await _post(ApiConstants.threads, data: {
        'studentId': studentId,
        'staffId': staffId,
        'subject': subject,
        'firstMessage': firstMessage,
      }));

  Future<List<dynamic>> getThreadMessages(String threadId) async =>
      await _get(ApiConstants.threadMessages(threadId)) as List<dynamic>;

  Future<void> sendMessage(String threadId, String body) =>
      _post(ApiConstants.threadMessages(threadId), data: {'body': body});

  // ── Complaints & feedback ───────────────────────────────────
  /// `{ items, page, limit, total, hasMore }`.
  Future<Map<String, dynamic>> getMyComplaints({int page = 1, int limit = 20}) async =>
      _asMap(await _get(ApiConstants.myComplaints, query: {'page': page, 'limit': limit}));

  Future<Map<String, dynamic>> getMyComplaint(String id) async => _asMap(await _get(ApiConstants.myComplaint(id)));

  /// This school's active categories: `[{ _id, caseGroup, name, description }]`.
  Future<List<dynamic>> getComplaintCaseTypes() async => await _get(ApiConstants.complaintCaseTypes) as List<dynamic>;

  /// Files a complaint. With a [caseTypeId] the server takes group, type and SLA from the category; without one it is general
  /// feedback with a 168 h SLA. Requester identity and priority are derived server-side and never sent.
  Future<Map<String, dynamic>> submitComplaint({
    required String title,
    required String description,
    String? caseTypeId,
    String? studentId,
  }) async =>
      _asMap(await _post(ApiConstants.complaints, data: {
        'title': title,
        'description': description,
        if (caseTypeId != null) 'caseTypeId': caseTypeId else 'slaHours': 168,
        if (studentId != null) 'studentId': studentId,
      }));
}
