import 'package:get/get.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/services/parent_api_service.dart';

/// One complaint (`GET /complaints/mine/:id`). Arguments: `{ id, item? }`; [item] (the list row) shows at once while the full record loads.
class ComplaintDetailController extends GetxController {
  final ParentApiService _api = Get.find<ParentApiService>();

  late final String id;
  final complaint = Rxn<Map<String, dynamic>>();
  final loading = false.obs;
  final RxnString error = RxnString();

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>? ?? {};
    id = args['id']?.toString() ?? '';
    final item = args['item'];
    if (item is Map) complaint.value = Map<String, dynamic>.from(item);
    fetch();
  }

  Future<void> fetch() async {
    if (id.isEmpty) {
      error.value = 'Complaint not found.';
      return;
    }
    loading.value = true;
    error.value = null;
    try {
      complaint.value = await _api.getMyComplaint(id);
    } on ApiException catch (e) {
      error.value = e.message;
    } finally {
      loading.value = false;
    }
  }
}
