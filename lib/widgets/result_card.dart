import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../models/api_models.dart';
import 'common.dart';

/// One lab marker as a colour-coded card (Figure 3.10): red = abnormal, amber = keep an eye on, green = normal.
class ResultCard extends StatefulWidget {
  final ResultItem item;
  final String lang;
  final void Function(bool fasting)? onFasting; // answer to "were you fasting?"

  const ResultCard({super.key, required this.item, required this.lang, this.onFasting});

  @override
  State<ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends State<ResultCard> {
  bool _open = false;

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 2),
        child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.muted, letterSpacing: 0.3)),
      );

  Widget _body(String text, {Color color = AppColors.ink}) => Text(text, style: TextStyle(fontSize: 15, height: 1.35, color: color));

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final lang = widget.lang;
    final s = styleFor(it.level);
    final isNormal = it.level == 'normal';
    final hasDetails = it.whatItIs.isNotEmpty || it.nextStep.isNotEmpty || it.note.isNotEmpty || it.cpgNotes.isNotEmpty || (isNormal && it.whatItMeans.isNotEmpty);
    final askFasting = it.badgeKey == 'depends_fasting' && widget.onFasting != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isNormal ? AppColors.outline : s.border, width: isNormal ? 1.0 : 1.4),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: hasDetails ? () => setState(() => _open = !_open) : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(it.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.25)),
                  ),
                  const SizedBox(width: 8),
                  Pill(text: it.badge, level: it.level, bold: true),
                ],
              ),
              const SizedBox(height: 8),
              Text.rich(TextSpan(children: [
                TextSpan(text: '${S.t('value', lang)}: ', style: const TextStyle(color: AppColors.muted, fontSize: 15)),
                TextSpan(text: it.valueWithUnit, style: const TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w700)),
              ])),
              if (it.refText.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('${S.t('range', lang)}: ${it.refText}', style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
                ),
              if (it.needsVerify)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Pill(text: S.t('check_value', lang), level: 'watch', icon: Icons.help_outline_rounded, bold: false),
                ),
              if (!isNormal && it.whatItMeans.isNotEmpty) ...[
                const SizedBox(height: 8),
                _body(it.whatItMeans),
              ],
              if (askFasting) ...[
                const SizedBox(height: 10),
                Text(S.t('fasting_q', lang), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
                const SizedBox(height: 6),
                Row(children: [
                  OutlinedButton(onPressed: () => widget.onFasting!(true), child: Text(S.t('yes', lang))),
                  const SizedBox(width: 10),
                  OutlinedButton(onPressed: () => widget.onFasting!(false), child: Text(S.t('no', lang))),
                ]),
              ],
              if (_open) ...[
                if (isNormal && it.whatItMeans.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _body(it.whatItMeans),
                ],
                if (it.whatItIs.isNotEmpty) ...[_label(S.t('what_is', lang).toUpperCase()), _body(it.whatItIs)],
                if (it.nextStep.isNotEmpty) ...[
                  _label(S.t('next_step', lang).toUpperCase()),
                  _body(it.nextStep),
                  if (it.nextStepSource.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text('${S.t('food_source', lang)}: ${it.nextStepSource}',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted, fontStyle: FontStyle.italic)),
                  ],
                ],
                if (it.note.isNotEmpty) ...[const SizedBox(height: 8), _body(it.note, color: AppColors.muted)],
                for (final n in it.cpgNotes) ...[
                  _label(S.t('guideline', lang).toUpperCase()),
                  _body(n.text),
                  const SizedBox(height: 2),
                  Text(n.source, style: const TextStyle(fontSize: 12, color: AppColors.muted, fontStyle: FontStyle.italic)),
                ],
              ],
              if (hasDetails)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    if (!_open) Text(S.t('tap_details', lang), style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                    Icon(_open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: AppColors.muted, size: 22),
                  ]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
