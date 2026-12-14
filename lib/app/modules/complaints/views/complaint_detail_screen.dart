import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/design/design.dart';
import '../../../../core/utils/greeting.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/shimmer_widgets.dart';
import '../controllers/complaint_detail_controller.dart';
import '../controllers/complaint_status.dart';

/// One complaint with everything the server shows a parent; the resolution appears once the case is closed.
class ComplaintDetailScreen extends GetView<ComplaintDetailController> {
  const ComplaintDetailScreen({super.key});

  static String _date(dynamic v) {
    final d = DateTime.tryParse(v?.toString() ?? '')?.toLocal();
    if (d == null) return '';
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day} ${m[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return EmScaffold(
      appBar: const EmAppBar(title: 'Complaint'),
      body: Obx(() {
        final c = controller.complaint.value;
        if (c == null) {
          if (controller.error.value != null) return AppErrorView(message: controller.error.value!, onRetry: controller.fetch);
          return AppShimmer(child: ListView(padding: EmSpacing.listPadding, children: shimmerListRows(4)));
        }
        final status = complaintStatusOf(c, uiNow());
        final closed = status == ComplaintStatus.closed;
        final notes = (c['resolutionNotes'] ?? c['resolution'])?.toString();
        final child = (c['studentName'] ?? '').toString();
        final category = [c['caseGroup'], c['caseType']].where((e) => e != null && e.toString().isNotEmpty).map((e) => e.toString()).toList();
        return RefreshIndicator(
          onRefresh: controller.fetch,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EmSpacing.listPadding,
            children: [
              Row(children: [
                Expanded(child: Text((c['caseNumber'] ?? '').toString(), style: EmType.label.copyWith(color: EmColors.textSecondary))),
                EmChip.status(label: status.label, tone: status.tone),
              ]),
              const SizedBox(height: EmSpacing.s8),
              Text((c['title'] ?? '').toString(), key: const Key('detail_title'), style: EmType.heading.copyWith(color: EmColors.ink)),
              const SizedBox(height: EmSpacing.s16),
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _Field('Description', (c['description'] ?? '').toString()),
                  if (category.isNotEmpty) _Field('Category', category.join(' · ')),
                  if (child.isNotEmpty) _Field('About', child),
                  _Field('Submitted', _date(c['createdAt'])),
                  if (!closed && _date(c['dueBy']).isNotEmpty) _Field('Response due by', _date(c['dueBy'])),
                  if (closed && _date(c['closedAt']).isNotEmpty) _Field('Closed on', _date(c['closedAt'])),
                ]),
              ),
              if (closed) ...[
                const SizedBox(height: EmSpacing.s12),
                AppCard(
                  key: const Key('detail_resolution'),
                  child: _Field('Resolution', (notes == null || notes.isEmpty) ? 'The school closed this case without adding a note.' : notes),
                ),
              ],
            ],
          ),
        );
      }),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: EmSpacing.s12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: EmType.caption.copyWith(color: EmColors.textSecondary, fontWeight: FontWeight.w700)),
        const SizedBox(height: EmSpacing.s4),
        Text(value, style: EmType.body.copyWith(color: EmColors.ink, fontWeight: FontWeight.w400)),
      ]),
    );
  }
}
