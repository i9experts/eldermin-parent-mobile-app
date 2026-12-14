import 'package:get/get.dart';
import '../controllers/compose_message_controller.dart';

class ComposeMessageBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ComposeMessageController());
  }
}
