import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/services/parent_api_service.dart';
import '../../../utils/toast_util.dart';
import '../../students/controllers/student_controller.dart';

/// A school-defined complaint category (`GET /complaints/mine/case-types`).
class ComplaintCategory {
  const ComplaintCategory({required this.id, required this.group, required this.name, this.description});
  final String id;
  final String group;
  final String name;
  final String? description;

  factory ComplaintCategory.fromJson(Map<String, dynamic> j) => ComplaintCategory(
        id: j['_id']?.toString() ?? '',
        group: j['caseGroup']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        description: j['description']?.toString(),
      );
}

/// File a complaint / feedback: category (or general feedback), optional child, title, description.
class NewComplaintController extends GetxController {
  static const titleMax = 200;
  static const descriptionMax = 5000;

  final ParentApiService _api = Get.find<ParentApiService>();
  final StudentController students = Get.find<StudentController>();

  final titleCtrl = TextEditingController();
  final descriptionCtrl = TextEditingController();

  final categories = <ComplaintCategory>[].obs;
  final loadingCategories = false.obs;
  final categoriesFailed = false.obs;

  /// Chosen category id; null = "General feedback" (no caseTypeId is sent).
  final RxnString categoryId = RxnString();

  /// Chosen child id; null = "Not about a specific child".
  final RxnString studentId = RxnString();

  final submitting = false.obs;
  final titleError = RxnString();
  final descriptionError = RxnString();

  /// Categories grouped by `caseGroup`, groups and names in the server's order.
  Map<String, List<ComplaintCategory>> get grouped {
    final out = <String, List<ComplaintCategory>>{};
    for (final c in categories) {
      out.putIfAbsent(c.group, () => []).add(c);
    }
    return out;
  }

  ComplaintCategory? get selectedCategory => categories.firstWhereOrNull((c) => c.id == categoryId.value);

  @override
  void onInit() {
    super.onInit();
    loadCategories();
  }

  @override
  void onClose() {
    titleCtrl.dispose();
    descriptionCtrl.dispose();
    super.onClose();
  }

  /// A failed or empty load leaves only "General feedback" on offer.
  Future<void> loadCategories() async {
    loadingCategories.value = true;
    categoriesFailed.value = false;
    try {
      final raw = await _api.getComplaintCaseTypes();
      categories.value =
          raw.map((e) => ComplaintCategory.fromJson(Map<String, dynamic>.from(e as Map))).where((c) => c.id.isNotEmpty && c.name.isNotEmpty).toList();
      if (selectedCategory == null) categoryId.value = null;
    } on ApiException {
      categories.clear();
      categoryId.value = null;
      categoriesFailed.value = true;
    } finally {
      loadingCategories.value = false;
    }
  }

  bool validate() {
    final title = titleCtrl.text.trim();
    final description = descriptionCtrl.text.trim();
    titleError.value = title.isEmpty
        ? 'Enter a title.'
        : title.length > titleMax
            ? 'Title can be at most $titleMax characters.'
            : null;
    descriptionError.value = description.isEmpty
        ? 'Describe the issue.'
        : description.length > descriptionMax
            ? 'Description can be at most $descriptionMax characters.'
            : null;
    return titleError.value == null && descriptionError.value == null;
  }

  /// True when filed. On a server error the message is toasted and the form is kept.
  Future<bool> submit() async {
    if (submitting.value) return false;
    if (!validate()) return false;
    submitting.value = true;
    try {
      await _api.submitComplaint(
        title: titleCtrl.text.trim(),
        description: descriptionCtrl.text.trim(),
        caseTypeId: selectedCategory?.id,
        studentId: studentId.value,
      );
      return true;
    } on ApiException catch (e) {
      ToastUtil.showToast(e.message);
      return false;
    } finally {
      submitting.value = false;
    }
  }
}
