import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../../core/design/design.dart';
import '../../../../core/widgets/option_sheet.dart';
import '../../../components/custom_app_snack_bar.dart';
import '../controllers/new_complaint_controller.dart';

/// New complaint / feedback. With no categories (none set up, or the list failed to load) only "General feedback" is offered.
class NewComplaintScreen extends GetView<NewComplaintController> {
  const NewComplaintScreen({super.key});

  static const _general = '';
  static const _noChild = '';

  Future<void> _pickCategory(BuildContext context) async {
    final options = <SheetOption<String>>[
      const SheetOption(value: _general, label: 'General feedback'),
      for (final e in controller.grouped.entries)
        for (final c in e.value) SheetOption(value: c.id, label: c.name, subtitle: c.description, group: e.key),
    ];
    final picked = await showOptionSheet<String>(context, title: 'Category', options: options, selected: controller.categoryId.value ?? _general);
    if (picked != null) controller.categoryId.value = picked == _general ? null : picked;
  }

  Future<void> _pickChild(BuildContext context) async {
    final picked = await showOptionSheet<String>(
      context,
      title: 'About which child?',
      selected: controller.studentId.value ?? _noChild,
      options: [
        const SheetOption(value: _noChild, label: 'Not about a specific child'),
        for (final s in controller.students.students) SheetOption(value: s.id, label: s.fullName, subtitle: s.gradeLabel),
      ],
    );
    if (picked != null) controller.studentId.value = picked == _noChild ? null : picked;
  }

  Future<void> _submit(BuildContext context) async {
    final ok = await controller.submit();
    if (!ok) return;
    // Navigator.pop, not Get.back(): Get.back() only closes an open GetX snackbar and would leave the screen up.
    if (context.mounted) Navigator.of(context).pop();
    CustomAppSnackbar.success('Thanks, your complaint has been submitted.');
  }

  @override
  Widget build(BuildContext context) {
    return EmScaffold(
      appBar: const EmAppBar(title: 'New complaint'),
      body: ListView(
        padding: EmSpacing.listPadding,
        children: [
          Text('Category', style: EmType.label.copyWith(color: EmColors.textSecondary)),
          const SizedBox(height: EmSpacing.s8),
          Obx(() => EmSelectField(
                key: const Key('complaint_category'),
                icon: Icons.category_outlined,
                title: controller.selectedCategory?.name ?? 'General feedback',
                subtitle: controller.selectedCategory?.group,
                onTap: controller.submitting.value || controller.loadingCategories.value ? null : () => _pickCategory(context),
              )),
          Obx(() => controller.categoriesFailed.value
              ? Padding(
                  padding: const EdgeInsetsDirectional.only(top: EmSpacing.s8),
                  child: EmInfoBanner(
                    key: const Key('categories_failed'),
                    text: "Categories couldn't be loaded. You can still send general feedback.",
                    tone: EmTone.warning,
                    actionLabel: 'Retry',
                    onAction: controller.loadCategories,
                  ),
                )
              : const SizedBox.shrink()),
          const SizedBox(height: EmSpacing.s16),
          Text('About which child?', style: EmType.label.copyWith(color: EmColors.textSecondary)),
          const SizedBox(height: EmSpacing.s8),
          Obx(() {
            final s = controller.students.students.firstWhereOrNull((s) => s.id == controller.studentId.value);
            return EmSelectField(
              key: const Key('complaint_child'),
              icon: Icons.child_care_rounded,
              title: s?.fullName ?? 'Not about a specific child',
              subtitle: s?.gradeLabel,
              onTap: controller.submitting.value ? null : () => _pickChild(context),
            );
          }),
          const SizedBox(height: EmSpacing.s16),
          Obx(() => EmTextField(
                key: const Key('complaint_title'),
                label: 'Title',
                controller: controller.titleCtrl,
                errorText: controller.titleError.value,
                enabled: !controller.submitting.value,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [LengthLimitingTextInputFormatter(NewComplaintController.titleMax)],
                onChanged: (_) => controller.titleError.value = null,
              )),
          const SizedBox(height: EmSpacing.s12),
          Obx(() => EmTextField(
                key: const Key('complaint_description'),
                label: 'Description',
                controller: controller.descriptionCtrl,
                errorText: controller.descriptionError.value,
                enabled: !controller.submitting.value,
                maxLines: 6,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [LengthLimitingTextInputFormatter(NewComplaintController.descriptionMax)],
                onChanged: (_) => controller.descriptionError.value = null,
              )),
          const SizedBox(height: EmSpacing.s24),
          Obx(() => EmPrimaryButton(
                key: const Key('complaint_submit'),
                label: controller.submitting.value ? 'Submitting' : 'Submit',
                loading: controller.submitting.value,
                onPressed: controller.submitting.value ? null : () => _submit(context),
              )),
        ],
      ),
    );
  }
}
