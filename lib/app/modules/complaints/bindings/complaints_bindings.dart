import 'package:get/get.dart';
import '../controllers/complaint_detail_controller.dart';
import '../controllers/complaints_controller.dart';
import '../controllers/new_complaint_controller.dart';

class ComplaintsBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => ComplaintsController());
}

class ComplaintDetailBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => ComplaintDetailController());
}

class NewComplaintBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => NewComplaintController());
}
