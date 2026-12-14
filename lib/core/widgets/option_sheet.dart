import 'package:flutter/material.dart';
import '../../app/components/custom_bottom_sheet.dart';
import '../design/design.dart';

/// One choice in [showOptionSheet].
class SheetOption<T> {
  const SheetOption({required this.value, required this.label, this.subtitle, this.group});
  final T value;
  final String label;
  final String? subtitle;

  /// Options sharing a [group] are listed under one heading (consecutive options only).
  final String? group;
}

/// A kit bottom sheet listing [options]; resolves to the tapped value (null when dismissed). Rows are 48dp+ and mark [selected].
Future<T?> showOptionSheet<T>(BuildContext context, {required String title, required List<SheetOption<T>> options, T? selected}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => CustomBottomSheet(
      title: title,
      widget: Column(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < options.length; i++) ...[
          if (options[i].group != null && (i == 0 || options[i - 1].group != options[i].group))
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(top: EmSpacing.s12, bottom: EmSpacing.s4, start: EmSpacing.s4),
                child: Text(options[i].group!, style: EmType.caption.copyWith(color: EmColors.textSecondary, fontWeight: FontWeight.w700)),
              ),
            ),
          _row(ctx, options[i], selected),
        ],
      ]),
    ),
  );
}

Widget _row<T>(BuildContext ctx, SheetOption<T> o, T? selected) {
  return InkWell(
    key: Key('option_${o.value}'),
    onTap: () => Navigator.of(ctx).pop(o.value),
    borderRadius: EmRadius.mdAll,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: EmSpacing.minTouch),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: EmSpacing.s4, vertical: EmSpacing.s8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(o.label, style: EmType.body.copyWith(color: EmColors.ink, fontWeight: o.value == selected ? FontWeight.w700 : FontWeight.w500)),
              if (o.subtitle != null) Text(o.subtitle!, style: EmType.caption.copyWith(color: EmColors.textSecondary)),
            ]),
          ),
          if (o.value == selected) const Icon(Icons.check_rounded, color: EmColors.primary),
        ]),
      ),
    ),
  );
}
