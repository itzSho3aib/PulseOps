import 'package:flutter/material.dart';

import '../../features/dashboard/widgets/home_header_art.dart';

/// The one page title block used on every screen: big title, one-line
/// subtitle, and the line-heart art on the end side. No divider below it.
class PulsePageHeader extends StatelessWidget {
  const PulsePageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.leading,
    this.trailing,
    this.showArt = true,
    this.subtitleLines = 2,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;

  /// Replaces the art (e.g. a primary action button).
  final Widget? leading;
  final Widget? trailing;
  final bool showArt;
  final int subtitleLines;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = dark ? Colors.white : const Color(0xFF0B2848);
    final muted = dark ? Colors.white60 : const Color(0xFF5A7B9A);
    final end = trailing ?? (showArt ? HomeHeaderArt(isDark: dark, height: 56) : null);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (leading != null) ...[
          leading!,
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null)
                Text(eyebrow!,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: muted)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  title,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 28,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: text,
                  ),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(subtitle!,
                    maxLines: subtitleLines,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: muted)),
              ],
            ],
          ),
        ),
        if (end != null) ...[const SizedBox(width: 8), end],
      ],
    );
  }
}
