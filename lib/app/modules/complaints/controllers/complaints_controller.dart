import 'package:get/get.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/services/parent_api_service.dart';
import '../../../utils/toast_util.dart';

/// "My complaints": the caller's own cases, newest first, paged (`GET /complaints/mine?page&limit`).
class ComplaintsController extends GetxController {
  static const pageSize = 20;

  final ParentApiService _api = Get.find<ParentApiService>();

  final items = <Map<String, dynamic>>[].obs;
  final loading = false.obs; // first page / refresh
  final loadingMore = false.obs;
  final hasMore = false.obs;
  final RxnString error = RxnString();
  int _page = 0;
  int _seq = 0; // a refresh invalidates an in-flight page

  @override
  void onInit() {
    super.onInit();
    fetch();
  }

  /// Loads page 1 (first open, pull to refresh, after filing a complaint).
  Future<void> fetch() async {
    final seq = ++_seq;
    loading.value = true;
    loadingMore.value = false;
    error.value = null;
    try {
      final res = await _api.getMyComplaints(page: 1, limit: pageSize);
      if (seq != _seq) return;
      items.value = _rows(res);
      _page = 1;
      hasMore.value = res['hasMore'] == true;
    } on ApiException catch (e) {
      if (seq != _seq) return;
      error.value = e.message;
    } finally {
      if (seq == _seq) loading.value = false;
    }
  }

  /// Appends the next page; ignored while a load is running or when there are no more. A failure keeps the rows and toasts.
  Future<void> loadMore() async {
    if (loading.value || loadingMore.value || !hasMore.value || error.value != null) return;
    final seq = _seq;
    loadingMore.value = true;
    try {
      final res = await _api.getMyComplaints(page: _page + 1, limit: pageSize);
      if (seq != _seq) return;
      final known = items.map((e) => e['id']).toSet();
      items.addAll(_rows(res).where((e) => !known.contains(e['id'])));
      _page += 1;
      hasMore.value = res['hasMore'] == true;
    } on ApiException catch (e) {
      ToastUtil.showToast(e.message);
    } finally {
      if (seq == _seq) loadingMore.value = false;
    }
  }

  static List<Map<String, dynamic>> _rows(Map<String, dynamic> res) =>
      ((res['items'] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
}
