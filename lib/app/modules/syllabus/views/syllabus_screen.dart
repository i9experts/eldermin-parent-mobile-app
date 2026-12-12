import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../../core/design/design.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/shimmer_widgets.dart';
import '../../../components/custom_text.dart';
import '../controllers/syllabus_controller.dart';

/// Status label and tag colour for a syllabus's `trackStatus`.
const _status = <String, (String, TagStyle)>{
  'completed': ('Completed', TagStyle.info),
  'on_track': ('On track', TagStyle.green),
  'behind': ('Behind', TagStyle.red),
  'not_started': ('Not started', TagStyle.neutral),
};

String _date(Object? iso) {
  final d = DateTime.tryParse(iso?.toString() ?? '');
  return d == null ? '' : DateFormat('d MMM yyyy').format(d.toLocal());
}

int _int(Object? v) => (v as num?)?.toInt() ?? 0;

/// Published syllabi for the selected child, subject by subject: how much the teacher has covered, whether the class
/// is on track, and every unit and topic with a tick and the date it was covered.
class SyllabusScreen extends GetView<SyllabusController> {
  const SyllabusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return EmScaffold(
      appBar: EmAppBar(title: 'Syllabus'),
      body: Obx(() {
        if (controller.loading.value && controller.syllabi.isEmpty) {
          return AppShimmer(
            child: ListView(
              padding: EmSpacing.listPadding,
              children: [
                const ShimmerScreenIntroSkeleton(withChip: false),
                const SizedBox(height: EmSpacing.s12),
                ...shimmerListRows(4),
              ],
            ),
          );
        }
        if (controller.error.value != null) {
          return AppErrorView(message: controller.error.value!, onRetry: controller.fetch);
        }
        final syllabi = controller.syllabi.map((s) => Map<String, dynamic>.from(s as Map)).toList();
        final covered = syllabi.fold<int>(0, (a, s) => a + _int(s['coveredTopics']));
        final total = syllabi.fold<int>(0, (a, s) => a + _int(s['totalTopics']));

        return RefreshIndicator(
          onRefresh: controller.fetch,
          child: ListView(
            padding: EmSpacing.listPadding,
            children: [
              const ScreenIntro(caption: 'What your child\'s class has covered so far'),
              const SizedBox(height: EmSpacing.s16),
              StatsRow(items: [
                ('${syllabi.length}', 'Subjects', null),
                ('$covered/$total', 'Topics covered', null),
              ]),
              const SizedBox(height: EmSpacing.s16),
              if (syllabi.isEmpty)
                const AppEmptyView(
                  icon: Icons.fact_check_outlined,
                  title: 'No syllabus yet',
                  subtitle: 'When the school publishes a syllabus for your child\'s class, it will appear here.',
                )
              else
                for (final s in syllabi) ...[
                  _SyllabusCard(syllabus: s),
                  const SizedBox(height: EmSpacing.s12),
                ],
            ],
          ),
        );
      }),
    );
  }
}

class _SyllabusCard extends StatelessWidget {
  final Map<String, dynamic> syllabus;
  const _SyllabusCard({required this.syllabus});

  @override
  Widget build(BuildContext context) {
    final pct = _int(syllabus['coveragePct']).clamp(0, 100);
    final (label, tag) = _status[syllabus['trackStatus']?.toString()] ?? _status['not_started']!;
    final last = _date(syllabus['lastCoveredAt']);
    final meta = [
      if ((syllabus['teacherName']?.toString() ?? '').isNotEmpty) syllabus['teacherName'].toString(),
      if ((syllabus['term']?.toString() ?? '').isNotEmpty) syllabus['term'].toString(),
    ].join(' · ');
    final units = ((syllabus['units'] as List<dynamic>?) ?? []).map((u) => Map<String, dynamic>.from(u as Map)).toList();
    final barColor = switch (syllabus['trackStatus']) {
      'behind' => EmColors.error,
      'completed' => EmColors.primary,
      _ => EmColors.success,
    };

    return AppCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey('syllabus_${syllabus['syllabusId']}'),
          tilePadding: EmSpacing.cardPad,
          childrenPadding: const EdgeInsetsDirectional.fromSTEB(EmSpacing.s16, 0, EmSpacing.s16, EmSpacing.s12),
          title: Row(
            children: [
              Expanded(
                child: CustomText(
                    text: syllabus['subjectName']?.toString() ?? 'Subject',
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: EmColors.primaryDark),
              ),
              AppTag(label, style: tag),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsetsDirectional.only(top: EmSpacing.s4 + EmSpacing.s2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (meta.isNotEmpty) CustomText(text: meta, color: EmColors.textSecondary, fontSize: 12),
                CustomText(
                    text: '${_int(syllabus['coveredTopics'])}/${_int(syllabus['totalTopics'])} topics covered'
                        '${last.isNotEmpty ? ' · last on $last' : ''}',
                    color: EmColors.textSecondary,
                    fontSize: 12),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: AppProgressBar(percent: pct, color: barColor)),
                  const SizedBox(width: 8),
                  CustomText(text: '$pct%', fontSize: 12, fontWeight: FontWeight.w800, color: EmColors.primaryDark),
                ]),
              ],
            ),
          ),
          children: [
            if (units.isEmpty)
              const Padding(
                padding: EdgeInsetsDirectional.symmetric(vertical: EmSpacing.s8),
                child: CustomText(text: 'Topics will appear here once the school adds them.', fontSize: 12, color: EmColors.textSecondary),
              ),
            for (final u in units) _UnitBlock(unit: u),
          ],
        ),
      ),
    );
  }
}

class _UnitBlock extends StatelessWidget {
  final Map<String, dynamic> unit;
  const _UnitBlock({required this.unit});

  @override
  Widget build(BuildContext context) {
    final topics = ((unit['topics'] as List<dynamic>?) ?? []).map((t) => Map<String, dynamic>.from(t as Map)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(top: EmSpacing.s8, bottom: EmSpacing.s4),
          child: CustomText(
              text: 'Unit ${unit['unitNo']}: ${unit['unitName'] ?? ''} · ${_int(unit['coveredTopics'])}/${_int(unit['totalTopics'])}',
              fontWeight: FontWeight.w800,
              fontSize: 12,
              color: EmColors.primary),
        ),
        for (final t in topics) _TopicRow(topic: t),
      ],
    );
  }
}

class _TopicRow extends StatelessWidget {
  final Map<String, dynamic> topic;
  const _TopicRow({required this.topic});

  String get _pages {
    final from = _int(topic['pageFrom']);
    final to = _int(topic['pageTo']);
    if (from <= 0) return '';
    return to > from ? 'p. $from-$to' : 'p. $from';
  }

  @override
  Widget build(BuildContext context) {
    final covered = topic['isCovered'] == true;
    final date = covered ? _date(topic['coveredDate']) : '';
    final subTopics = ((topic['subTopics'] as List<dynamic>?) ?? []).map((s) => Map<String, dynamic>.from(s as Map)).toList();
    final pages = _pages;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: EmSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TickLine(
            covered: covered,
            text: topic['topicName']?.toString() ?? '',
            trailing: date,
            bold: true,
            note: pages,
          ),
          for (final st in subTopics)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: EmSpacing.s24),
              child: _TickLine(
                covered: st['isCovered'] == true,
                text: st['subTopicName']?.toString() ?? '',
                trailing: st['isCovered'] == true ? _date(st['coveredDate']) : '',
              ),
            ),
        ],
      ),
    );
  }
}

/// One topic or sub-topic: a tick (covered) or an empty circle, the name, and the date it was covered.
class _TickLine extends StatelessWidget {
  final bool covered;
  final String text;
  final String trailing;
  final bool bold;
  final String note;
  const _TickLine({required this.covered, required this.text, this.trailing = '', this.bold = false, this.note = ''});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$text, ${covered ? 'covered${trailing.isNotEmpty ? ' on $trailing' : ''}' : 'not covered yet'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: EmSpacing.s2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(top: EmSpacing.s2),
              child: Icon(covered ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                  size: 18, color: covered ? EmColors.success : EmColors.border),
            ),
            const SizedBox(width: EmSpacing.s8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomText(
                      text: text,
                      fontSize: 12.5,
                      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                      color: covered ? EmColors.ink : EmColors.textSecondary),
                  if (note.isNotEmpty) CustomText(text: note, fontSize: 12, color: EmColors.textSecondary),
                ],
              ),
            ),
            if (trailing.isNotEmpty) ...[
              const SizedBox(width: EmSpacing.s8),
              CustomText(text: trailing, fontSize: 12, color: EmColors.textSecondary),
            ],
          ],
        ),
      ),
    );
  }
}
