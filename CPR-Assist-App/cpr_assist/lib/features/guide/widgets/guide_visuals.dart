import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:cpr_assist/core/core.dart';

// ─────────────────────────────────────────────────────────────────────────────
// guide_visuals.dart
//
// Charts and diagrams for the guide detail screens. Each widget draws the
// figure only. The card, title, caption and source line around it live in
// guide_screen.dart (_Figure).
//
//   GuideSurvivalChart         ← survival vs minutes, no CPR vs bystander CPR
//   GuideCompressionWaveChart  ← chest depth over time at 110 /min, 5–6 cm band
//   GuideRateScale             ← 60–160 /min scale with target zone + tempo
//   GuideCycleStrip            ← 30 compressions : 2 breaths timeline
//   GuideDepthByAgeChart       ← compression depth, infant / child / adult
//   GuideFatigueChart          ← correct compressions per minute (fatigue)
//   GuidePadDiagram            ← AED pad positions, adult or child front/back
//   GuideDecisionFlow          ← check → call → CPR flowchart
//   GuideLegend                ← dot + label row for chart series
//
// Charts follow the session-results style (cpr_chart_helpers.dart): divider
// grid lines, caption-sized axis labels, no border, touch disabled.
// ─────────────────────────────────────────────────────────────────────────────

// ═══════════════════════════════════════════════════════════════════════════════
// Shared chart helpers
// ═══════════════════════════════════════════════════════════════════════════════

FlTitlesData _titles({required AxisTitles left, required AxisTitles bottom}) =>
    FlTitlesData(
      leftTitles: left,
      bottomTitles: bottom,
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    );

/// Axis with labels only on exact multiples of [interval], so the min/max
/// edge labels fl_chart adds by default never show odd values.
AxisTitles _axis({
  required double interval,
  required String Function(double) format,
  String? name,
  double reserved = AppSpacing.guideAxisReserved,
}) =>
    AxisTitles(
      axisNameWidget:
          name == null ? null : Text(name, style: AppTypography.caption()),
      axisNameSize: name == null ? 0 : AppSpacing.guideAxisNameSize,
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: reserved,
        interval: interval,
        getTitlesWidget: (value, meta) {
          final steps = value / interval;
          if ((steps - steps.round()).abs() > 0.01) {
            return const SizedBox.shrink();
          }
          return SideTitleWidget(
            meta: meta,
            child: Text(format(value), style: AppTypography.caption()),
          );
        },
      ),
    );

FlGridData _grid(double interval) => FlGridData(
      drawVerticalLine: false,
      horizontalInterval: interval,
      getDrawingHorizontalLine: (_) => const FlLine(
        color: AppColors.divider,
        strokeWidth: AppSpacing.dividerThickness,
      ),
    );

LineChartBarData _line(
  List<FlSpot> spots,
  Color color, {
  bool fill = false,
  bool curved = false,
  bool dots = false,
}) =>
    LineChartBarData(
      spots: spots,
      color: color,
      barWidth: AppSpacing.guideChartLineW,
      isCurved: curved,
      preventCurveOverShooting: true,
      isStrokeCapRound: true,
      dotData: FlDotData(
        show: dots,
        getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
          radius: AppSpacing.xs,
          color: color,
          strokeWidth: AppSpacing.xxs,
          strokeColor: AppColors.white,
        ),
      ),
      belowBarData:
          BarAreaData(show: fill, color: color.withValues(alpha: 0.08)),
    );

HorizontalLineLabel _hLabel(
  String text,
  Color color, {
  Alignment alignment = Alignment.topRight,
}) =>
    HorizontalLineLabel(
      show: true,
      alignment: alignment,
      padding: const EdgeInsets.only(
          right: AppSpacing.xs, bottom: AppSpacing.xxs, top: AppSpacing.xxs),
      style: AppTypography.label(size: 10, color: color),
      labelResolver: (_) => text,
    );

/// Depth axis — values are plotted negative so compressions go *down*,
/// labels show the positive depth in cm.
String _cm(double v) => v > 0 ? '' : '${(-v).toInt()}';

String _percent(double v) => '${v.toInt()}%';

// ═══════════════════════════════════════════════════════════════════════════════
// GuideLegend
// ═══════════════════════════════════════════════════════════════════════════════

class GuideLegendEntry {
  final Color color;
  final String label;

  const GuideLegendEntry(this.color, this.label);
}

class GuideLegend extends StatelessWidget {
  final List<GuideLegendEntry> entries;

  const GuideLegend({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        for (final e in entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppSpacing.sm,
                height: AppSpacing.sm,
                decoration: AppDecorations.dot(e.color),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(e.label,
                  style: AppTypography.caption(color: AppColors.textSecondary)),
            ],
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// GuideSurvivalChart — chance of survival vs minutes from collapse.
// Illustrative: survival falls ~7–10 % per minute without CPR and ~3–4 % per
// minute with bystander CPR (Larsen et al. 1993; ERC 2025). Lines use 10 % and
// 3.5 % per minute from a relative 100 % at collapse.
// ═══════════════════════════════════════════════════════════════════════════════

class GuideSurvivalChart extends StatelessWidget {
  const GuideSurvivalChart({super.key});

  static const double _minutes = 10;
  static const double _noCprPerMin = 10;
  static const double _cprPerMin = 3.5;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: AppSpacing.guideChartH,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: _minutes,
              minY: 0,
              maxY: 100,
              lineTouchData: const LineTouchData(enabled: false),
              gridData: _grid(25),
              borderData: FlBorderData(show: false),
              titlesData: _titles(
                left: _axis(
                  interval: 25,
                  format: _percent,
                  reserved: AppSpacing.guideAxisReserved + AppSpacing.sm,
                ),
                bottom: _axis(
                  interval: 2,
                  format: (v) => '${v.toInt()}',
                  name: 'minutes from collapse',
                ),
              ),
              lineBarsData: [
                _line(
                  [
                    const FlSpot(0, 100),
                    const FlSpot(_minutes, 100 - _minutes * _cprPerMin),
                  ],
                  AppColors.primary,
                  fill: true,
                ),
                _line(
                  [
                    const FlSpot(0, 100),
                    const FlSpot(100 / _noCprPerMin, 0),
                  ],
                  AppColors.emergency,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const GuideLegend(entries: [
          GuideLegendEntry(AppColors.primary, 'Bystander CPR  −3–4 % / min'),
          GuideLegendEntry(AppColors.emergency, 'No CPR  −7–10 % / min'),
        ]),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// GuideCompressionWaveChart — what good compressions look like over time.
// 110 /min (≈0.55 s each), 5.5 cm deep, full recoil to 0 between pushes.
// ═══════════════════════════════════════════════════════════════════════════════

class GuideCompressionWaveChart extends StatelessWidget {
  const GuideCompressionWaveChart({super.key});

  static const double _ratePerMin = 110;
  static const double _peakCm = 5.5;
  static const double _spanS = 2.2;
  static const int _samples = 220;

  /// Push phase is the first half of each cycle (half-sine down and up),
  /// release phase rests at 0 — full recoil.
  static List<FlSpot> _wave() {
    const period = 60 / _ratePerMin;
    return [
      for (var i = 0; i <= _samples; i++)
        () {
          final t = _spanS * i / _samples;
          final phase = (t % period) / period;
          final depth =
              phase < 0.5 ? _peakCm * math.sin(math.pi * phase / 0.5) : 0.0;
          return FlSpot(t, -depth);
        }(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.guideChartH,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: _spanS,
          minY: -8,
          maxY: 1.5,
          lineTouchData: const LineTouchData(enabled: false),
          gridData: _grid(2),
          borderData: FlBorderData(show: false),
          rangeAnnotations: RangeAnnotations(
            horizontalRangeAnnotations: [
              HorizontalRangeAnnotation(
                y1: -6,
                y2: -5,
                color: AppColors.success.withValues(alpha: 0.15),
              ),
            ],
          ),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              HorizontalLine(
                y: 0,
                color: AppColors.textDisabled,
                strokeWidth: AppSpacing.dividerThickness,
                dashArray: const [4, 4],
                label: _hLabel('Full recoil', AppColors.textSecondary),
              ),
              HorizontalLine(
                y: -6,
                color: AppColors.transparent,
                strokeWidth: AppSpacing.dividerThickness,
                label: _hLabel('Target 5–6 cm', AppColors.success,
                    alignment: Alignment.bottomRight),
              ),
            ],
          ),
          titlesData: _titles(
            left: _axis(interval: 2, format: _cm, name: 'depth (cm)'),
            bottom: _axis(
              interval: 0.5,
              format: (v) => v == v.roundToDouble()
                  ? '${v.toInt()} s'
                  : '${v.toStringAsFixed(1)} s',
            ),
          ),
          lineBarsData: [_line(_wave(), AppColors.primary)],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// GuideRateScale — 60–160 /min with the 100–120 target and a tempo reference.
// ═══════════════════════════════════════════════════════════════════════════════

class GuideRateScale extends StatelessWidget {
  const GuideRateScale({super.key});

  static const double _min = 60;
  static const double _max = 160;
  static const double _targetMin = 100;
  static const double _targetMax = 120;
  static const double _tempo = 103; // "Stayin' Alive" BPM

  /// Places a child so its matching fraction sits at [v] on the scale.
  static Alignment _at(double v) =>
      Alignment(-1 + 2 * (v - _min) / (_max - _min), 0);

  Widget _zone(String label, Color color) => ColoredBox(
        color: color,
        child: Center(
          child: Text(label,
              style: AppTypography.badge(size: 9, color: AppColors.textOnDark)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: _at(_tempo),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('"Stayin\' Alive" · ${_tempo.toInt()}',
                  style: AppTypography.label(size: 10, color: AppColors.primary)),
              const Icon(Icons.arrow_drop_down_rounded,
                  size: AppSpacing.iconSm, color: AppColors.primary),
            ],
          ),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.chipRadius),
          child: SizedBox(
            height: AppSpacing.lg,
            child: Row(
              children: [
                Expanded(
                  flex: (_targetMin - _min).toInt(),
                  child: _zone(
                      'TOO SLOW', AppColors.warning.withValues(alpha: 0.75)),
                ),
                Expanded(
                  flex: (_targetMax - _targetMin).toInt(),
                  child: _zone(
                      'TARGET', AppColors.success.withValues(alpha: 0.9)),
                ),
                Expanded(
                  flex: (_max - _targetMax).toInt(),
                  child: _zone(
                      'TOO FAST', AppColors.warning.withValues(alpha: 0.75)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: AppSpacing.guideAxisNameSize,
          child: Stack(
            children: [
              for (final v in [_min, _targetMin, _targetMax, _max])
                Align(
                  alignment: _at(v),
                  child: Text(
                    '${v.toInt()}',
                    style: v == _targetMin || v == _targetMax
                        ? AppTypography.label(size: 11, color: AppColors.success)
                        : AppTypography.caption(),
                  ),
                ),
            ],
          ),
        ),
        Text('compressions per minute',
            style: AppTypography.caption(), textAlign: TextAlign.center),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// GuideCycleStrip — one 30 : 2 cycle drawn to time scale.
// 30 compressions at ~110 /min ≈ 16 s; two breaths must take under 10 s.
// ═══════════════════════════════════════════════════════════════════════════════

class GuideCycleStrip extends StatelessWidget {
  const GuideCycleStrip({super.key});

  static const int _compressions = 30;
  static const int _breaths = 2;
  static const int _compressionSecs = 16;
  static const int _breathSecs = 9;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: AppSpacing.guideCycleStripH,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: _compressionSecs,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < _compressions; i++)
                      const Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.guideCycleTickW / 2),
                          child: ColoredBox(color: AppColors.primary),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: _breathSecs,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < _breaths; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xxs),
                          child: DecoratedBox(
                            decoration: AppDecorations.pill(
                                bg: AppColors.primaryAlt
                                    .withValues(alpha: 0.85)),
                            child: const Icon(Icons.air_rounded,
                                size: AppSpacing.iconSm,
                                color: AppColors.textOnDark),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: _compressionSecs,
              child: Text('$_compressions compressions · ~$_compressionSecs s',
                  style: AppTypography.label(size: 11, color: AppColors.primary)),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: _breathSecs,
              child: Text('$_breaths breaths · <10 s',
                  style: AppTypography.label(
                      size: 11, color: AppColors.primaryAlt)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            const Icon(Icons.repeat_rounded,
                size: AppSpacing.iconXs, color: AppColors.textSecondary),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Repeat without stopping. About 5 cycles = 2 minutes.',
                style: AppTypography.caption(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// GuideDepthByAgeChart — compression depth by age group (ERC 2025).
// Infant and child: at least one third of chest depth (≈4 cm / ≈5 cm).
// Adult: 5–6 cm. Bars hang down from 0 like a compressed chest.
// ═══════════════════════════════════════════════════════════════════════════════

class GuideDepthByAgeChart extends StatelessWidget {
  const GuideDepthByAgeChart({super.key});

  static const _groups = [
    (name: 'Infant', hands: '2 fingers', depth: 4.0, label: '≈4 cm',
        color: AppColors.pediatric),
    (name: 'Child', hands: '1–2 hands', depth: 5.0, label: '≈5 cm',
        color: AppColors.pediatric),
    (name: 'Adult', hands: '2 hands', depth: 6.0, label: '5–6 cm',
        color: AppColors.primary),
  ];

  static const double _adultMinCm = 5;

  BarChartRodData _rod(int i) {
    final g = _groups[i];
    final isAdult = i == _groups.length - 1;
    return BarChartRodData(
      toY: -g.depth,
      width: AppSpacing.guideBarW,
      color: g.color,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadiusSm),
      rodStackItems: isAdult
          ? [
              BarChartRodStackItem(
                  0, -_adultMinCm, g.color.withValues(alpha: 0.35)),
              BarChartRodStackItem(-_adultMinCm, -g.depth, g.color),
            ]
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.guideChartH,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          minY: -8,
          maxY: 0.5,
          gridData: _grid(2),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            enabled: false,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.transparent,
              tooltipPadding: EdgeInsets.zero,
              tooltipMargin: AppSpacing.xs,
              getTooltipItem: (group, _, __, ___) => BarTooltipItem(
                _groups[group.x].label,
                AppTypography.label(size: 11, color: _groups[group.x].color),
              ),
            ),
          ),
          titlesData: _titles(
            left: _axis(interval: 2, format: _cm, name: 'depth (cm)'),
            bottom: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: AppSpacing.xl + AppSpacing.xs,
                getTitlesWidget: (v, meta) {
                  final g = _groups[v.toInt()];
                  return SideTitleWidget(
                    meta: meta,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(g.name,
                            style: AppTypography.label(
                                size: 11, color: AppColors.textPrimary)),
                        Text(g.hands, style: AppTypography.caption()),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < _groups.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [_rod(i)],
                showingTooltipIndicators: const [0],
              ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// GuideFatigueChart — share of correct compressions per minute of CPR.
// Illustrative, after Ochoa et al. 1998: 93 %, 67 %, 39 %, 31 %, 18 %.
// ═══════════════════════════════════════════════════════════════════════════════

class GuideFatigueChart extends StatelessWidget {
  const GuideFatigueChart({super.key});

  static const List<double> _correctPct = [92.9, 67.1, 39.2, 31.4, 18.0];
  static const double _swapMinute = 2;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.guideChartH,
      child: LineChart(
        LineChartData(
          minX: 1,
          maxX: _correctPct.length.toDouble(),
          minY: 0,
          maxY: 100,
          lineTouchData: const LineTouchData(enabled: false),
          gridData: _grid(25),
          borderData: FlBorderData(show: false),
          extraLinesData: ExtraLinesData(
            verticalLines: [
              VerticalLine(
                x: _swapMinute,
                color: AppColors.success,
                strokeWidth: AppSpacing.dividerThickness + 0.5,
                dashArray: const [4, 4],
                label: VerticalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.only(left: AppSpacing.xs),
                  style: AppTypography.label(size: 10, color: AppColors.success),
                  labelResolver: (_) => 'Swap rescuer',
                ),
              ),
            ],
          ),
          titlesData: _titles(
            left: _axis(
              interval: 25,
              format: _percent,
              reserved: AppSpacing.guideAxisReserved + AppSpacing.sm,
            ),
            bottom: _axis(
              interval: 1,
              format: (v) => '${v.toInt()}',
              name: 'minute of CPR',
            ),
          ),
          lineBarsData: [
            _line(
              [
                for (var i = 0; i < _correctPct.length; i++)
                  FlSpot(i + 1.0, _correctPct[i]),
              ],
              AppColors.warning,
              fill: true,
              curved: true,
              dots: true,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// GuidePadDiagram — AED pad positions, drawn facing the patient
// (the patient's right is on the viewer's left).
//
//   adult  ← pad 1 below the right collarbone, pad 2 left side below armpit
//   child  ← front/back: pad 1 centre of chest, pad 2 between shoulder blades
// ═══════════════════════════════════════════════════════════════════════════════

enum GuidePadLayout { adult, child }

class GuidePadDiagram extends StatelessWidget {
  final GuidePadLayout layout;

  const GuidePadDiagram({super.key, this.layout = GuidePadLayout.adult});

  Widget _figure(_TorsoView view, double width, String? label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: width,
          height: AppSpacing.guideSchematicH,
          child: CustomPaint(painter: _TorsoPainter(view)),
        ),
        if (label != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(label,
              style:
                  AppTypography.label(size: 11, color: AppColors.textSecondary)),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (layout == GuidePadLayout.adult) {
      return Center(
        child: _figure(_TorsoView.adultFront, AppSpacing.guideAdultFigureW, null),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _figure(_TorsoView.childFront, AppSpacing.guideChildFigureW, 'Front'),
        _figure(_TorsoView.childBack, AppSpacing.guideChildFigureW, 'Back'),
      ],
    );
  }
}

enum _TorsoView { adultFront, childFront, childBack }

class _TorsoPainter extends CustomPainter {
  final _TorsoView view;

  const _TorsoPainter(this.view);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    final fill = Paint()
      ..color = AppColors.primaryLight
      ..style = PaintingStyle.fill;
    final outline = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final detail = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    // Arms first so the torso overlaps them and the armpits read clearly.
    for (final side in [-1.0, 1.0]) {
      final arm = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          side < 0 ? cx - w * 0.48 : cx + w * 0.38,
          h * 0.30,
          side < 0 ? cx - w * 0.38 : cx + w * 0.48,
          h * 0.80,
        ),
        Radius.circular(w * 0.05),
      );
      canvas.drawRRect(arm, fill);
      canvas.drawRRect(arm, outline);
    }

    final torso = Path()
      ..moveTo(cx - w * 0.08, h * 0.24)
      ..lineTo(cx - w * 0.28, h * 0.27)
      ..quadraticBezierTo(cx - w * 0.37, h * 0.29, cx - w * 0.35, h * 0.38)
      ..lineTo(cx - w * 0.28, h * 0.96)
      ..lineTo(cx + w * 0.28, h * 0.96)
      ..lineTo(cx + w * 0.35, h * 0.38)
      ..quadraticBezierTo(cx + w * 0.37, h * 0.29, cx + w * 0.28, h * 0.27)
      ..lineTo(cx + w * 0.08, h * 0.24)
      ..close();
    canvas.drawPath(torso, fill);
    canvas.drawPath(torso, outline);

    final neck = Rect.fromLTRB(cx - w * 0.06, h * 0.17, cx + w * 0.06, h * 0.25);
    canvas.drawRect(neck, fill);
    final head = Offset(cx, h * 0.10);
    canvas.drawCircle(head, w * 0.10, fill);
    canvas.drawCircle(head, w * 0.10, outline);

    if (view == _TorsoView.childBack) {
      // Spine
      _dashed(canvas, Offset(cx, h * 0.27), Offset(cx, h * 0.92), detail);
    } else {
      // Collarbones + sternum
      canvas.drawLine(Offset(cx - w * 0.04, h * 0.28),
          Offset(cx - w * 0.26, h * 0.30), detail);
      canvas.drawLine(Offset(cx + w * 0.04, h * 0.28),
          Offset(cx + w * 0.26, h * 0.30), detail);
      canvas.drawLine(
          Offset(cx, h * 0.31), Offset(cx, h * 0.56), detail);
    }

    switch (view) {
      case _TorsoView.adultFront:
        // Patient's right = viewer's left.
        final p1 = Offset(cx - w * 0.16, h * 0.37);
        final p2 = Offset(cx + w * 0.25, h * 0.62);
        final link = Paint()
          ..color = AppColors.warning.withValues(alpha: 0.5)
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round;
        _dashed(canvas, p1, p2, link);
        _pad(canvas, p1, w * 0.20, h * 0.11, '1', 0);
        _pad(canvas, p2, w * 0.13, h * 0.15, '2', -0.15);
        _text(canvas, 'R', Offset(cx - w * 0.43, h * 0.86));
        _text(canvas, 'L', Offset(cx + w * 0.43, h * 0.86));
      case _TorsoView.childFront:
        _pad(canvas, Offset(cx, h * 0.46), w * 0.24, h * 0.13, '1', 0);
      case _TorsoView.childBack:
        _pad(canvas, Offset(cx, h * 0.42), w * 0.24, h * 0.13, '2', 0);
    }
  }

  void _pad(Canvas canvas, Offset center, double pw, double ph, String label,
      double angle) {
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: pw, height: ph),
        const Radius.circular(AppSpacing.xs),
      ),
      Paint()..color = AppColors.warning.withValues(alpha: 0.9),
    );
    canvas.restore();
    _text(canvas, label, center,
        style: AppTypography.badge(
            size: AppSpacing.guideSchematicLabelSize,
            color: AppColors.textOnDark));
  }

  void _text(Canvas canvas, String text, Offset center, {TextStyle? style}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: style ??
            AppTypography.label(size: 11, color: AppColors.textSecondary),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  void _dashed(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const dash = 6.0;
    const gap = 4.0;
    final d = p2 - p1;
    final dist = d.distance;
    final n = d / dist;
    for (double t = 0; t < dist; t += dash + gap) {
      canvas.drawLine(p1 + n * t, p1 + n * math.min(t + dash, dist), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TorsoPainter old) => old.view != view;
}

// ═══════════════════════════════════════════════════════════════════════════════
// GuideDecisionFlow — what to do, as a flowchart.
// Main path runs down the left; the "breathing normally" branch sits right.
// ═══════════════════════════════════════════════════════════════════════════════

class GuideDecisionFlow extends StatelessWidget {
  const GuideDecisionFlow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FlowNode(
          icon: Icons.health_and_safety_outlined,
          title: 'Is it safe to approach?',
          note: 'Traffic, electricity, fire, water',
          color: AppColors.textSecondary,
          question: true,
        ),
        _FlowArrow(label: 'Yes'),
        _FlowNode(
          icon: Icons.record_voice_over_rounded,
          title: 'Do they respond?',
          note: 'Tap both shoulders and shout',
          color: AppColors.warning,
          question: true,
        ),
        _FlowArrow(label: 'No'),
        _FlowNode(
          icon: Icons.air_rounded,
          title: 'Breathing normally?',
          note: 'Open the airway. Look and listen for up to 10 s',
          color: AppColors.warning,
          question: true,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _FlowArrow(label: 'No'),
                  _FlowNode(
                    icon: Icons.phone_in_talk_rounded,
                    title: 'Call 112',
                    note: 'Speaker on. Send someone for an AED',
                    color: AppColors.emergency,
                  ),
                  _FlowArrow(),
                  _FlowNode(
                    icon: Icons.favorite_rounded,
                    title: '30 compressions',
                    note: '5–6 cm · 100–120 /min',
                    color: AppColors.primary,
                  ),
                  _FlowArrow(),
                  _FlowNode(
                    icon: Icons.air_rounded,
                    title: '2 rescue breaths',
                    note: 'Head tilt, chin lift',
                    color: AppColors.primaryAlt,
                  ),
                  _FlowArrow(),
                  _FlowNode(
                    icon: Icons.bolt_rounded,
                    title: 'AED as soon as it arrives',
                    note: 'Keep CPR going until it is ready',
                    color: AppColors.warning,
                  ),
                  SizedBox(height: AppSpacing.sm),
                  _FlowLoop(text: 'Repeat 30 : 2 until help takes over'),
                ],
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _FlowArrow(label: 'Yes'),
                  _FlowNode(
                    icon: Icons.airline_seat_flat_rounded,
                    title: 'Recovery position',
                    color: AppColors.success,
                  ),
                  _FlowArrow(),
                  _FlowNode(
                    icon: Icons.phone_in_talk_rounded,
                    title: 'Call 112',
                    color: AppColors.emergency,
                  ),
                  _FlowArrow(),
                  _FlowNode(
                    icon: Icons.visibility_rounded,
                    title: 'Keep checking breathing',
                    note: 'Stops? Start CPR',
                    color: AppColors.success,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FlowNode extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? note;
  final Color color;
  final bool question;

  const _FlowNode({
    required this.icon,
    required this.title,
    this.note,
    required this.color,
    this.question = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + AppSpacing.xxs),
      decoration: AppDecorations.guideFlowNode(color: color, question: question),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppSpacing.iconSm, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.bodyMedium(size: 13)),
                if (note != null)
                  Text(note!,
                      style: AppTypography.body(
                          size: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowArrow extends StatelessWidget {
  final String? label;

  const _FlowArrow({this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.guideFlowArrowH + (label == null ? 0 : AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.arrow_downward_rounded,
              size: AppSpacing.iconXs, color: AppColors.textDisabled),
          if (label != null) ...[
            const SizedBox(width: AppSpacing.xxs),
            Text(label!,
                style: AppTypography.label(
                    size: 11, color: AppColors.textSecondary)),
          ],
        ],
      ),
    );
  }
}

class _FlowLoop extends StatelessWidget {
  final String text;

  const _FlowLoop({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.repeat_rounded,
            size: AppSpacing.iconXs, color: AppColors.primary),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(text,
              style: AppTypography.label(size: 11, color: AppColors.primary)),
        ),
      ],
    );
  }
}
