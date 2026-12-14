import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/design/design.dart';
import '../../../../core/utils/greeting.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/shimmer_widgets.dart';
import '../../../routes/app_routes.dart';
import '../controllers/complaint_status.dart';
import '../controllers/complaints_controller.dart';

/// My complaints: the parent's own cases (case number, title, category, child, status), paged on scroll, with pull to refresh.
class ComplaintsScreen extends StatefulWidget {
  const ComplaintsScreen({super.key});

  @override
  State<ComplaintsScreen> createState() => _ComplaintsScreenState();
}

class _ComplaintsScreenState extends State<ComplaintsScreen> {
  final _scroll = ScrollController();
  late final ComplaintsController controller = Get.find<ComplaintsController>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients && _scroll.position.extentAfter < 240) controller.loadMore();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _new() async {
    await Get.toNamed(Routes.newComplaint);
    controller.fetch();
  }

  @override
  Widget build(BuildContext context) {
    return EmScaffold(
      appBar: const EmAppBar(title: 'Complaints & feedback'),
      floatingActionButton: EmDiamondFab(key: const Key('new_complaint_fab'), icon: Icons.add_rounded, semanticLabel: 'New complaint', onPressed: _new),
      body: Obx(() {
        final Widget body;
        if (controller.loading.value && controller.items.isEmpty) {
          body = AppShimmer(key: const Key('screen_loading'), child: Column(children: shimmerListRows(5)));
        } else if (controller.error.value != null && controller.items.isEmpty) {
          body = AppErrorView(key: const Key('screen_error'), message: controller.error.value!, onRetry: controller.fetch);
        } else if (controller.items.isEmpty) {
          body = const AppEmptyView(
            key: Key('screen_empty'),
            icon: Icons.forum_outlined,
            title: 'No complaints yet',
            subtitle: 'Tap + to share a complaint or feedback with the school.',
          );
        } else {
          body = Column(children: [
            for (final c in controller.items) _ComplaintRow(c),
            if (controller.loadingMore.value)
              const Padding(
                padding: EdgeInsets.all(EmSpacing.s16),
                child: Center(child: SizedBox(key: Key('loading_more'), width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))),
              ),
          ]);
        }
        return RefreshIndicator(
          onRefresh: controller.fetch,
          child: ListView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EmSpacing.listPadding,
            children: [body],
          ),
        );
      }),
    );
  }
}

class _ComplaintRow extends StatelessWidget {
  const _ComplaintRow(this.c);
  final Map<String, dynamic> c;

  @override
  Widget build(BuildContext context) {
    final status = complaintStatusOf(c, uiNow());
    final category = (c['caseType'] ?? c['caseGroup'] ?? '').toString();
    final child = (c['studentName'] ?? '').toString();
    final title = (c['title'] ?? '').toString();
    final number = (c['caseNumber'] ?? '').toString();
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: EmSpacing.row),
      child: EmCard(
        key: Key('complaint_${c['id']}'),
        onTap: () => Get.toNamed(Routes.complaintDetail, arguments: {'id': c['id']?.toString() ?? '', 'item': c}),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: EmSpacing.s16, vertical: EmSpacing.s12),
        semanticLabel: [number, title, category, if (child.isNotEmpty) child, status.label].where((e) => e.isNotEmpty).join(', '),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(number, maxLines: 1, overflow: TextOverflow.ellipsis, style: EmType.caption.copyWith(color: EmColors.textSecondary, fontWeight: FontWeight.w600))),
            const SizedBox(width: EmSpacing.s8),
            EmChip.status(label: status.label, tone: status.tone),
          ]),
          const SizedBox(height: EmSpacing.s4),
          Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: EmType.body.copyWith(color: EmColors.ink, fontWeight: FontWeight.w600)),
          const SizedBox(height: EmSpacing.s4),
          Text(
            [category, if (child.isNotEmpty) child].where((e) => e.isNotEmpty).join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: EmType.caption.copyWith(color: EmColors.textSecondary),
          ),
        ]),
      ),
    );
  }
}
