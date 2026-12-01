import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Indigo header with rounded bottom corners, used on every screen. Prototype style: a round back button on the
/// left (when [onBack] is given) and a left-aligned title with an optional smaller subtitle. [centered] is kept only so
/// older call sites still compile; it no longer changes the layout.
class AppHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool centered;
  final VoidCallback? onBack;
  final Widget? trailing;

  const AppHeader({super.key, required this.title, this.subtitle, this.centered = true, this.onBack, this.trailing});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, top + 18, 14, 22),
      child: Row(
        children: [
          if (onBack != null) ...[
            Tooltip(
              message: 'Back',
              child: Material(
                color: AppColors.primaryDark,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onBack,
                  child: const SizedBox(
                    width: 38,
                    height: 38,
                    child: Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, height: 1.2)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!, style: const TextStyle(color: Color(0xFFD5DBF7), fontSize: 13.5)),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Light bottom bar with Home / History; the selected tab gets a soft indigo pill.
class AppBottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const AppBottomBar({super.key, required this.index, required this.onTap});

  Widget _item(IconData icon, String label, int i) {
    final selected = index == i;
    final color = selected ? AppColors.primary : AppColors.muted;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => onTap(i),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                decoration: BoxDecoration(color: selected ? AppColors.primarySoft : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(color: color, fontSize: 12.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x143A4BB8), blurRadius: 18, offset: Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
          child: Row(children: [
            _item(Icons.home_rounded, 'Home', 0),
            _item(Icons.history_rounded, 'History', 1),
          ]),
        ),
      ),
    );
  }
}

/// Small coloured pill, e.g. "HIGH" or "1 abnormal marker".
class Pill extends StatelessWidget {
  final String text;
  final String level; // attention | watch | normal | neutral
  final IconData? icon;
  final bool bold;
  const Pill({super.key, required this.text, required this.level, this.icon, this.bold = true});

  @override
  Widget build(BuildContext context) {
    final s = styleFor(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: s.fill, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: s.text), const SizedBox(width: 4)],
        Flexible(child: Text(text, style: TextStyle(color: s.text, fontSize: 13.5, fontWeight: bold ? FontWeight.w700 : FontWeight.w500))),
      ]),
    );
  }
}

/// White card with a thin outline, used for most boxes.
class OutlineCard extends StatelessWidget {
  final Widget child;
  final Color? border;
  final Color? fill;
  final EdgeInsets padding;
  final double borderWidth;
  const OutlineCard({
    super.key,
    required this.child,
    this.border,
    this.fill,
    this.padding = const EdgeInsets.all(14),
    this.borderWidth = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: fill ?? Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border ?? AppColors.outline, width: borderWidth),
      ),
      child: child,
    );
  }
}

/// Main action button. [primary] = solid indigo (the two upload buttons); otherwise a quiet white button.
class BigButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  const BigButton({super.key, required this.icon, required this.label, required this.onPressed, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 26),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(color: Color(0x26FFFFFF), shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: 30),
              ),
              const SizedBox(height: 12),
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Wide upload card from the prototype: rounded-square icon tile on the left, title + hint, chevron on the right.
class UploadCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color color;
  final Color tileColor;
  const UploadCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.color = AppColors.primary,
    this.tileColor = AppColors.primaryDark,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: tileColor, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.3)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 26),
          ]),
        ),
      ),
    );
  }
}

/// Quiet single-line action (used for secondary entries such as "Food for me").
class QuietRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color iconColor;
  final Color iconBg;
  const QuietRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor = AppColors.skyDeep,
    this.iconBg = AppColors.skySoft,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.outline)),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 1),
                Text(subtitle, style: const TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.3)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ]),
        ),
      ),
    );
  }
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
