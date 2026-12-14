import 'package:get/get.dart';
import '../modules/about/views/about_screen.dart';
import '../modules/attendance/bindings/attendance_binding.dart';
import '../modules/attendance/views/attendance_screen.dart';
import '../modules/auth/bindings/otp_verify_binding.dart';
import '../modules/auth/views/otp_verify_screen.dart';
import '../modules/circulars/bindings/circulars_binding.dart';
import '../modules/circulars/views/circulars_screen.dart';
import '../modules/consent/bindings/consent_binding.dart';
import '../modules/consent/views/consent_screen.dart';
import '../modules/datesheet/bindings/datesheet_binding.dart';
import '../modules/datesheet/views/datesheet_screen.dart';
import '../modules/documents/bindings/documents_binding.dart';
import '../modules/documents/views/documents_screen.dart';
import '../modules/dues/bindings/dues_binding.dart';
import '../modules/dues/views/dues_screen.dart';
import '../modules/complaints/bindings/complaints_bindings.dart';
import '../modules/complaints/views/complaint_detail_screen.dart';
import '../modules/complaints/views/complaints_screen.dart';
import '../modules/complaints/views/new_complaint_screen.dart';
import '../modules/compose_message/bindings/compose_message_binding.dart';
import '../modules/compose_message/views/compose_message_screen.dart';
import '../modules/home_tasks/bindings/home_tasks_binding.dart';
import '../modules/home_tasks/views/home_tasks_screen.dart';
import '../modules/help/views/help_screen.dart';
import '../modules/homework/bindings/homework_binding.dart';
import '../modules/homework/views/homework_screen.dart';
import '../modules/leaves/bindings/leaves_binding.dart';
import '../modules/leaves/views/leaves_screen.dart';
import '../modules/syllabus/bindings/syllabus_binding.dart';
import '../modules/syllabus/views/syllabus_screen.dart';
import '../modules/courses/bindings/courses_binding.dart';
import '../modules/courses/views/courses_screen.dart';
import '../modules/quizzes/bindings/quizzes_binding.dart';
import '../modules/quizzes/views/quiz_attempt_screen.dart';
import '../modules/quizzes/views/quizzes_screen.dart';
import '../modules/diary/bindings/diary_binding.dart';
import '../modules/diary/views/diary_screen.dart';
import '../modules/learning_resources/bindings/learning_resources_binding.dart';
import '../modules/learning_resources/views/learning_resources_screen.dart';
import '../modules/library/bindings/library_binding.dart';
import '../modules/library/views/library_screen.dart';
import '../modules/medical/bindings/medical_binding.dart';
import '../modules/medical/views/medical_screen.dart';
import '../modules/messages/bindings/message_thread_binding.dart';
import '../modules/messages/views/message_thread_screen.dart';
import '../modules/notifications/bindings/notifications_binding.dart';
import '../modules/notifications/views/notifications_screen.dart';
import '../modules/profile/bindings/profile_binding.dart';
import '../modules/profile/views/profile_screen.dart';
import '../modules/privacy/views/privacy_screen.dart';
import '../modules/ptm/bindings/ptm_binding.dart';
import '../modules/ptm/views/ptm_screen.dart';
import '../modules/students/views/student_selector_screen.dart';
import '../modules/quran_progress/bindings/quran_progress_binding.dart';
import '../modules/quran_progress/views/quran_progress_screen.dart';
import '../modules/tarbiyah/bindings/tarbiyah_binding.dart';
import '../modules/tarbiyah/views/tarbiyah_screen.dart';
import '../modules/early_years/bindings/early_years_binding.dart';
import '../modules/early_years/views/early_years_screen.dart';
import '../modules/early_years/views/early_years_detail_screens.dart';
import '../modules/timetable/bindings/timetable_binding.dart';
import '../modules/timetable/views/timetable_screen.dart';
import '../modules/term_report_card/bindings/term_report_card_binding.dart';
import '../modules/term_report_card/views/term_report_card_screen.dart';
import 'app_routes.dart';

/// Every screen the app can push on top of the auth-gated root (login or
/// home shell). The root screens themselves aren't routed here - AuthGate
/// swaps between them directly, matching the original app's navigation.
class AppPages {
  AppPages._();

  static final pages = <GetPage>[
    GetPage(
        name: Routes.otpVerify,
        page: () => const OtpVerifyScreen(),
        binding: OtpVerifyBinding()),
    GetPage(
        name: Routes.studentSelector,
        page: () => const StudentSelectorScreen()),
    GetPage(
        name: Routes.notifications,
        page: () => const NotificationsScreen(),
        binding: NotificationsBinding()),
    GetPage(
        name: Routes.dues,
        page: () => const DuesScreen(),
        binding: DuesBinding()),
    GetPage(
        name: Routes.attendance,
        page: () => const AttendanceScreen(),
        binding: AttendanceBinding()),
    GetPage(
        name: Routes.homework,
        page: () => const HomeworkScreen(),
        binding: HomeworkBinding()),
    GetPage(
        name: Routes.timetable,
        page: () => const TimetableScreen(),
        binding: TimetableBinding()),
    GetPage(
        name: Routes.tarbiyah,
        page: () => const TarbiyahScreen(),
        binding: TarbiyahBinding()),
    GetPage(
        name: Routes.quranProgress,
        page: () => const QuranProgressScreen(),
        binding: QuranProgressBinding()),
    GetPage(
        name: Routes.earlyYears,
        page: () => const EarlyYearsScreen(),
        binding: EarlyYearsBinding()),
    GetPage(
        name: Routes.earlyYearsEntry,
        page: () => const EarlyYearsEntryScreen(),
        binding: EarlyYearsBinding()),
    GetPage(
        name: Routes.earlyYearsObservation,
        page: () => const EarlyYearsObservationScreen(),
        binding: EarlyYearsBinding()),
    GetPage(
        name: Routes.library,
        page: () => const LibraryScreen(),
        binding: LibraryBinding()),
    GetPage(
        name: Routes.leaves,
        page: () => const LeavesScreen(),
        binding: LeavesBinding()),
    GetPage(
        name: Routes.homeTasks,
        page: () => const HomeTasksScreen(),
        binding: HomeTasksBinding()),
    GetPage(
        name: Routes.circulars,
        page: () => const CircularsScreen(),
        binding: CircularsBinding()),
    GetPage(
        name: Routes.consent,
        page: () => const ConsentScreen(),
        binding: ConsentBinding()),
    GetPage(
        name: Routes.profile,
        page: () => const ProfileScreen(),
        binding: ProfileBinding()),
    GetPage(
        name: Routes.medical,
        page: () => const MedicalScreen(),
        binding: MedicalBinding()),
    GetPage(
        name: Routes.documents,
        page: () => const DocumentsScreen(),
        binding: DocumentsBinding()),
    GetPage(
        name: Routes.syllabus,
        page: () => const SyllabusScreen(),
        binding: SyllabusBinding()),
    GetPage(
        name: Routes.courses,
        page: () => const CoursesScreen(),
        binding: CoursesBinding()),
    GetPage(
        name: Routes.quizzes,
        page: () => const QuizzesScreen(),
        binding: QuizzesBinding()),
    GetPage(
        name: Routes.quizAttempt,
        page: () => const QuizAttemptScreen(),
        binding: QuizAttemptBinding()),
    GetPage(
        name: Routes.diary,
        page: () => const DiaryScreen(),
        binding: DiaryBinding()),
    GetPage(
        name: Routes.learningResources,
        page: () => const LearningResourcesScreen(),
        binding: LearningResourcesBinding()),
    GetPage(
        name: Routes.datesheet,
        page: () => const DatesheetScreen(),
        binding: DatesheetBinding()),
    GetPage(
        name: Routes.termReportCard,
        page: () => const TermReportCardScreen(),
        binding: TermReportCardBinding()),
    GetPage(
        name: Routes.ptm, page: () => const PtmScreen(), binding: PtmBinding()),
    GetPage(
        name: Routes.complaints,
        page: () => const ComplaintsScreen(),
        binding: ComplaintsBinding()),
    GetPage(
        name: Routes.complaintDetail,
        page: () => const ComplaintDetailScreen(),
        binding: ComplaintDetailBinding()),
    GetPage(
        name: Routes.newComplaint,
        page: () => const NewComplaintScreen(),
        binding: NewComplaintBinding()),
    GetPage(
        name: Routes.composeMessage,
        page: () => const ComposeMessageScreen(),
        binding: ComposeMessageBinding()),
    GetPage(
        name: Routes.messageThread,
        page: () => const MessageThreadScreen(),
        binding: MessageThreadBinding()),
    GetPage(name: Routes.aboutUs, page: () => const AboutScreen()),
    GetPage(name: Routes.help, page: () => const HelpScreen()),
    GetPage(
        name: Routes.privacyPolicy, page: () => const PrivacyPolicyScreen()),
  ];
}
