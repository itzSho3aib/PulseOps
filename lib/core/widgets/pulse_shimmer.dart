import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../constants/app_tokens.dart';

/// PulseShimmer: Unified clinical skeleton loader for cards, lists, and avatars.
/// Replaces jarring spinners with elegant shimmering silhouettes.
class PulseShimmer extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;

  const PulseShimmer({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = AppTokens.radiusMd,
    this.margin,
  });

  /// Factory for an appointment / doctor card skeleton
  static Widget card({
    double height = 110,
    EdgeInsetsGeometry margin = const EdgeInsets.only(bottom: 14),
    double borderRadius = AppTokens.radiusCard,
  }) {
    return _PulseCardSkeleton(
      height: height,
      margin: margin,
      borderRadius: borderRadius,
    );
  }

  /// Factory for a list of skeleton cards
  static Widget list({
    int count = 4,
    double itemHeight = 100,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return ListView.builder(
      padding: padding,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: count,
      itemBuilder: (context, index) => _PulseCardSkeleton(height: itemHeight),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? const Color(0xFF141414) : const Color(0xFFE2EEF8);
    final highlightColor = isDark ? const Color(0xFF262626) : const Color(0xFFF4FAFF);

    Widget shimmerBox = Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      period: const Duration(milliseconds: 1400),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );

    if (margin != null) {
      shimmerBox = Padding(padding: margin!, child: shimmerBox);
    }

    return shimmerBox;
  }
}

class _PulseCardSkeleton extends StatelessWidget {
  final double height;
  final EdgeInsetsGeometry margin;
  final double borderRadius;

  const _PulseCardSkeleton({
    this.height = 110,
    this.margin = const EdgeInsets.only(bottom: 14),
    this.borderRadius = AppTokens.radiusCard,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? const Color(0xFF141414) : const Color(0xFFE2EEF8);
    final highlightColor = isDark ? const Color(0xFF262626) : const Color(0xFFF4FAFF);

    return Padding(
      padding: margin,
      child: Shimmer.fromColors(
        baseColor: baseColor,
        highlightColor: highlightColor,
        period: const Duration(milliseconds: 1400),
        child: Container(
          height: height,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: isDark ? Colors.white10 : const Color(0xFFDCEAF7),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Avatar silhouette
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: baseColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 14),
              // Text lines silhouettes
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: double.infinity,
                      height: 14,
                      decoration: BoxDecoration(
                        color: baseColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 140,
                      height: 11,
                      decoration: BoxDecoration(
                        color: baseColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 80,
                      height: 9,
                      decoration: BoxDecoration(
                        color: baseColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
