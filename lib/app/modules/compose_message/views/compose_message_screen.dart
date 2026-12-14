import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../../core/design/design.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/form_widgets.dart';
import '../../../../core/widgets/option_sheet.dart';
import '../../../../core/widgets/shimmer_widgets.dart';
import '../../../routes/app_routes.dart';
import '../../messages/controllers/messages_controller.dart';
import '../controllers/compose_message_controller.dart';

/// "New message": pick the child (only when there is more than one), one of that child's teachers, then write the first message.
/// On success this screen is replaced by the conversation, so Back returns to the Messages list.
class ComposeMessageScreen extends GetView<ComposeMessageController> {
  const ComposeMessageScreen({super.key});

  Future<void> _send() async {
    final thread = await controller.send();
    if (thread == null) return;
    final teacher = controller.teachers.firstWhereOrNull((t) => t.id == controller.teacherId.value);
    final studentName = (thread['studentName'] ?? controller.students.selectedStudent?.fullName)?.toString();
    if (Get.isRegistered<MessagesController>()) Get.find<MessagesController>().fetch();
    await Get.offNamed(Routes.messageThread, arguments: {
      'threadId': thread['_id']?.toString() ?? '',
      'subject': thread['subject']?.toString() ?? controller.subjectCtrl.text.trim(),
      'staffName': thread['staffName']?.toString() ?? teacher?.name ?? 'Teacher',
      'studentName': studentName,
    });
    // Back from the conversation lands on the Messages list: refresh it again for the read state.
    if (Get.isRegistered<MessagesController>()) Get.find<MessagesController>().fetch();
  }

  Future<void> _pickChild(BuildContext context) async {
    final picked = await showOptionSheet<String>(
      context,
      title: 'Choose a child',
      selected: controller.studentId.value,
      options: [for (final s in controller.students.students) SheetOption(value: s.id, label: s.fullName, subtitle: s.gradeLabel)],
    );
    if (picked != null) await controller.selectStudent(picked);
  }

  @override
  Widget build(BuildContext context) {
    return EmScaffold(
      appBar: const EmAppBar(title: 'New message'),
      body: ListView(
        padding: EmSpacing.listPadding,
        children: [
          if (controller.hasManyChildren) ...[
            Text('Child', style: EmType.label.copyWith(color: EmColors.textSecondary)),
            const SizedBox(height: EmSpacing.s8),
            Obx(() {
              final s = controller.students.students.firstWhereOrNull((s) => s.id == controller.studentId.value);
              return EmSelectField(
                key: const Key('compose_child'),
                icon: Icons.child_care_rounded,
                title: s?.fullName,
                subtitle: s?.gradeLabel,
                placeholder: 'Choose a child',
                onTap: controller.sending.value ? null : () => _pickChild(context),
              );
            }),
            const SizedBox(height: EmSpacing.s16),
          ],
          Text('Teacher', style: EmType.label.copyWith(color: EmColors.textSecondary)),
          const SizedBox(height: EmSpacing.s8),
          const _TeacherPicker(),
          const SizedBox(height: EmSpacing.s16),
          Obx(() => EmTextField(
                key: const Key('compose_subject'),
                label: 'Subject',
                controller: controller.subjectCtrl,
                errorText: controller.subjectError.value,
                enabled: !controller.sending.value,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [LengthLimitingTextInputFormatter(ComposeMessageController.subjectMax)],
                onChanged: (_) => controller.subjectError.value = null,
              )),
          const SizedBox(height: EmSpacing.s12),
          Obx(() => EmTextField(
                key: const Key('compose_body'),
                label: 'Message',
                controller: controller.bodyCtrl,
                errorText: controller.bodyError.value,
                enabled: !controller.sending.value,
                maxLines: 6,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [LengthLimitingTextInputFormatter(ComposeMessageController.bodyMax)],
                onChanged: (_) => controller.bodyError.value = null,
              )),
          const SizedBox(height: EmSpacing.s24),
          Obx(() => EmPrimaryButton(
                key: const Key('compose_send'),
                label: controller.sending.value ? 'Sending' : 'Send message',
                icon: Icons.send_rounded,
                loading: controller.sending.value,
                onPressed: controller.sending.value ? null : _send,
              )),
        ],
      ),
    );
  }
}

class _TeacherPicker extends GetView<ComposeMessageController> {
  const _TeacherPicker();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.loadingTeachers.value) {
        return const AppShimmer(key: Key('compose_teachers_loading'), child: Column(children: [ShimmerListRowSkeleton(), ShimmerListRowSkeleton()]));
      }
      if (controller.teachersError.value != null) {
        return EmInfoBanner(
          key: const Key('compose_teachers_error'),
          text: controller.teachersError.value!,
          tone: EmTone.error,
          icon: Icons.error_outline_rounded,
          actionLabel: 'Retry',
          onAction: controller.loadTeachers,
        );
      }
      if (controller.teachers.isEmpty) {
        return const AppEmptyView(
          key: Key('compose_teachers_empty'),
          icon: Icons.person_search_rounded,
          title: 'No teachers are assigned to this class yet.',
        );
      }
      final selected = controller.teacherId.value;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final t in controller.teachers)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: EmSpacing.s8),
            child: EmCard(
              key: Key('teacher_${t.id}'),
              onTap: controller.sending.value ? null : () => controller.selectTeacher(t.id),
              padding: const EdgeInsetsDirectional.symmetric(horizontal: EmSpacing.s16, vertical: EmSpacing.s12),
              semanticLabel: [t.name, if (t.isClassTeacher) 'Class teacher', if (t.subjects.isNotEmpty) t.subjects.join(', '), if (selected == t.id) 'selected'].join(', '),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: EmType.body.copyWith(color: EmColors.ink, fontWeight: FontWeight.w600)),
                    if (t.subjects.isNotEmpty)
                      Text(t.subjects.join(', '), maxLines: 2, overflow: TextOverflow.ellipsis, style: EmType.caption.copyWith(color: EmColors.textSecondary)),
                    if (t.isClassTeacher) ...[
                      const SizedBox(height: EmSpacing.s4),
                      const EmChip.status(label: 'Class teacher', tone: EmTone.info),
                    ],
                  ]),
                ),
                const SizedBox(width: EmSpacing.s8),
                Icon(selected == t.id ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                    color: selected == t.id ? EmColors.primary : EmColors.textTertiary),
              ]),
            ),
          ),
        if (controller.teacherError.value != null) AppFieldError(controller.teacherError.value!),
      ]);
    });
  }
}
