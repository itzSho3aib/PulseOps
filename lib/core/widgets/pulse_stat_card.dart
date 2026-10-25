import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'pulse_glass_container.dart';

class PulseStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;
  final LinearGradient? gradient;
  final String? trend;
  final bool? isPositiveTrend;
  final List<double>? sparklineData;
  final VoidCallback? onTap;

  const PulseStatCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    this.accentColor = AppColors.primaryLight,
    this.gradient,
    this.trend,
    this.isPositiveTrend,
    this.sparklineData,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveColor = gradient != null
        ? gradient!.colors.first
        : accentColor;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact =
            (constraints.hasBoundedHeight && constraints.maxHeight < 135) ||
            constraints.maxWidth < 200;
        final hPadding = isCompact ? 10.0 : 16.0;
        final vPadding = isCompact ? 8.0 : 14.0;
        final iconBoxSize = isCompact ? 28.0 : 36.0;
        final iconSize = isCompact ? 14.0 : 18.0;
        final valueFontSize = isCompact ? 18.0 : 24.0;
        final showSparkline =
            sparklineData != null &&
            sparklineData!.isNotEmpty &&
            constraints.maxHeight >= 125;

        return PulseGlassContainer(
          onTap: onTap,
          padding: EdgeInsets.symmetric(
            horizontal: hPadding,
            vertical: vPadding,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: constraints.maxWidth > 0
                  ? (constraints.maxWidth - (hPadding * 2)).clamp(40.0, 600.0)
                  : 160.0,
              height: constraints.hasBoundedHeight
                  ? (constraints.maxHeight - (vPadding * 2)).clamp(40.0, 500.0)
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Title and Icon Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: isCompact ? 12 : 13,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.textDarkSecondary
                                : AppColors.textLightSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: iconBoxSize,
                        height: iconBoxSize,
                        decoration: BoxDecoration(
                          gradient: gradient,
                          color: gradient == null
                              ? effectiveColor.withAlpha(
                                  isDark ? 34 : 20,
                                )
                              : null,
                          borderRadius: BorderRadius.circular(
                            isCompact ? 10 : 12,
                          ),
                          boxShadow: gradient != null
                              ? [
                                  BoxShadow(
                                    color: effectiveColor.withAlpha(50),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Icon(
                          icon,
                          color: gradient != null
                              ? Colors.white
                              : effectiveColor,
                          size: iconSize,
                        ),
                      ),
                    ],
                  ),

                  // Value and Trend
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: Text(
                          value,
                          style: TextStyle(
                            fontSize: valueFontSize,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? AppColors.textDarkPrimary
                                : AppColors.textLightPrimary,
                            letterSpacing: -0.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (trend != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (isPositiveTrend ?? true)
                                ? AppColors.emerald.withAlpha(30)
                                : AppColors.error.withAlpha(30),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            trend!,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: (isPositiveTrend ?? true)
                                  ? AppColors.emerald
                                  : AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Subtitle and Optional Sparkline
                  if (subtitle != null || showSparkline)
                    Row(
                      children: [
                        if (subtitle != null)
                          Expanded(
                            child: Text(
                              subtitle!,
                              style: TextStyle(
                                fontSize: isCompact ? 11 : 12,
                                color: effectiveColor,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        if (showSparkline)
                          SizedBox(
                            width: isCompact ? 50 : 65,
                            height: isCompact ? 18 : 22,
                            child: LineChart(
                              LineChartData(
                                gridData: const FlGridData(show: false),
                                titlesData: const FlTitlesData(show: false),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: sparklineData!
                                        .asMap()
                                        .entries
                                        .map(
                                          (e) =>
                                              FlSpot(e.key.toDouble(), e.value),
                                        )
                                        .toList(),
                                    isCurved: true,
                                    color: effectiveColor,
                                    barWidth: 1.8,
                                    dotData: const FlDotData(show: false),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: effectiveColor.withAlpha(30),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
