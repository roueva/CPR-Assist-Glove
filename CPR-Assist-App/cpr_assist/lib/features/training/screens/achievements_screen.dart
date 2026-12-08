import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:cpr_assist/core/core.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/session_provider.dart';
import '../services/export_service.dart';
import '../services/achievement_service.dart';
import '../services/certificate_service.dart';
import 'session_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// achievements_screen.dart
//
//   AchievementsScreen     ← hero · certificate path chart · badges · certs
//   _HeroProgressCard      ← ring (x of y) · headline · streak · latest unlock
//   _CertificatePathCard   ← step chart: qualifying sessions vs session number,
//                             dashed lines at the certificate milestones
//   _BadgeGrid / _Badge    ← 3-column achievement badges, progress ring on
//                             locked ones, tap for details
//   _CertificateCard       ← certificate with progress bar or PDF download
// ─────────────────────────────────────────────────────────────────────────────

/// Standard luminance weights — renders a locked badge's emoji in grey.
const ColorFilter _greyscale = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0,      0,      0,      1, 0,
]);

String _fmtDate(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final l = d.toLocal();
  return '${l.day} ${months[l.month - 1]} ${l.year}';
}

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final achievements = ref.watch(achievementsProvider);
    final certificates = ref.watch(certificatesProvider);
    final streak       = ref.watch(currentStreakProvider);
    final authState    = ref.watch(authStateProvider);
    final username     = authState.username ?? 'Participant';
    final unlocked     = achievements.where((a) => a.unlocked).length;
    final earnedCerts  = certificates.where((c) => c.earned).length;

    final training = [
      ...?ref.watch(sessionSummariesProvider).valueOrNull
          ?.where((s) => s.isTraining),
    ]..sort((a, b) => (a.sessionStart ?? DateTime(0))
        .compareTo(b.sessionStart ?? DateTime(0)));

    // Most recently unlocked achievement, by the date it was unlocked.
    final dated = achievements
        .where((a) => a.unlocked && a.unlockedAt != null)
        .toList()
      ..sort((a, b) => b.unlockedAt!.compareTo(a.unlockedAt!));
    final latest = dated.firstOrNull;

    final blocks = <Widget>[
      _HeroProgressCard(
        unlocked: unlocked,
        total:    achievements.length,
        streak:   streak,
        latest:   latest,
      ),
      _CertificatePathCard(training: training),
      _SectionHeader(
        title:  'Achievements',
        detail: '$unlocked of ${achievements.length} unlocked',
      ),
      _BadgeGrid(achievements: achievements),
      _SectionHeader(
        title:  'Certificates',
        detail: '$earnedCerts of ${certificates.length} earned',
        icon:   Icons.workspace_premium_rounded,
      ),
      for (final c in certificates)
        _CertificateCard(cert: c, username: username),
    ];

    return Scaffold(
      backgroundColor: AppColors.screenBgGrey,
      appBar: AppBar(
        backgroundColor:        AppColors.white,
        elevation:              0,
        scrolledUnderElevation: 0,
        toolbarHeight:          AppSpacing.headerHeight,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.primary),
          onPressed: () => context.pop(),
        ),
        title: Text('Achievements', style: AppTypography.heading(size: 18)),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm + AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.md + context.safeBottom,
        ),
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
            blocks[i],
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section header
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.detail, this.icon});

  final String    title;
  final String    detail;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppSpacing.iconSm, color: AppColors.warning),
            const SizedBox(width: AppSpacing.xs),
          ],
          Expanded(
            child: Text(title, style: AppTypography.heading(size: 16)),
          ),
          Text(detail,
              style: AppTypography.caption(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Hero progress card
// ─────────────────────────────────────────────────────────────────────────────

class _HeroProgressCard extends StatelessWidget {
  const _HeroProgressCard({
    required this.unlocked,
    required this.total,
    required this.streak,
    required this.latest,
  });

  final int          unlocked;
  final int          total;
  final int          streak;
  final Achievement? latest;

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : unlocked / total;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.card(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width:  AppSpacing.avatarLg,
            height: AppSpacing.avatarLg,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size.square(AppSpacing.avatarLg),
                  painter: _RingPainter(
                      fraction: pct, color: AppColors.primary),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$unlocked',
                        style: AppTypography.numericDisplay(
                            size: 18, color: AppColors.textPrimary)),
                    Text('of $total',
                        style: AppTypography.caption(
                            color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_headline(pct),
                    style: AppTypography.subheading(size: 14)),
                const SizedBox(height: AppSpacing.xxs),
                Text(_subtitle(unlocked, total),
                    style:
                        AppTypography.caption(color: AppColors.textSecondary)),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(
                      streak > 0
                          ? Icons.local_fire_department_rounded
                          : Icons.local_fire_department_outlined,
                      size: AppSpacing.iconXs,
                      color: streak > 0
                          ? AppColors.warning
                          : AppColors.textDisabled,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Text(
                      streak > 0
                          ? 'Current streak: $streak'
                          : 'No current streak',
                      style: AppTypography.label(
                          size: 11,
                          color: streak > 0
                              ? AppColors.warning
                              : AppColors.textDisabled),
                    ),
                  ],
                ),
                if (latest != null) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Latest: ${latest!.emoji} ${latest!.title} · '
                    '${_fmtDate(latest!.unlockedAt!)}',
                    style: AppTypography.label(
                        size: 11, color: AppColors.success),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _headline(double pct) {
    if (pct == 0) return 'Just getting started';
    if (pct < 0.3) return 'Building momentum';
    if (pct < 0.6) return 'Making good progress';
    if (pct < 1.0) return 'Almost there!';
    return 'All achievements unlocked!';
  }

  String _subtitle(int u, int t) {
    if (u == 0) return 'Complete your first training session to begin';
    if (u == t) return 'You\'ve unlocked every achievement — impressive!';
    return '$u achievements unlocked — keep training consistently';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Progress ring painter — hero ring and badge rings
// ─────────────────────────────────────────────────────────────────────────────

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.fraction, required this.color});
  final double fraction;
  final Color  color;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeW = AppSpacing.achievementRingStroke;
    final center  = Offset(size.width / 2, size.height / 2);
    final radius  = (size.width - strokeW) / 2;

    canvas.drawCircle(
      center, radius,
      Paint()
        ..style       = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..color       = AppColors.divider,
    );

    if (fraction <= 0) return;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * fraction,
      false,
      Paint()
        ..style       = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap   = StrokeCap.round
        ..color       = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.color != color;
}

// ─────────────────────────────────────────────────────────────────────────────
// Certificate path — cumulative qualifying sessions per training session,
// drawn as steps, with the session-count certificates as dashed lines.
// ─────────────────────────────────────────────────────────────────────────────

class _CertificatePathCard extends StatelessWidget {
  const _CertificatePathCard({required this.training});

  /// Training sessions, oldest first.
  final List<SessionSummary> training;

  static const _milestoneNames = ['Foundations', 'Competency', 'Proficiency'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your path to certificates',
              style: AppTypography.subheading(size: 15)),
          const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
          if (training.isEmpty)
            Text('Complete a training session to start your path.',
                style:
                    AppTypography.body(size: 13, color: AppColors.textSecondary))
          else ...[
            SizedBox(height: AppSpacing.achievementChartH, child: _chart()),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Each step up is a session graded 75% or higher. Reach a '
              'dashed line to earn that certificate.',
              style: AppTypography.body(size: 13, color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chart() {
    final qualified = [
      for (final s in training) s.totalGrade >= AppConstants.gradeQualifying,
    ];
    var count = 0;
    final spots = <FlSpot>[const FlSpot(0, 0)];
    for (var i = 0; i < qualified.length; i++) {
      if (qualified[i]) count++;
      spots.add(FlSpot(i + 1.0, count.toDouble()));
    }

    const milestones = CertificateService.sessionMilestones;
    final next = milestones.firstWhere((m) => m > count,
        orElse: () => milestones.last);
    final maxY = (math.max(count, next) + 2).toDouble();
    final n = training.length.toDouble();
    final yInterval = maxY <= 12 ? 2.0 : 5.0;
    final xInterval = n <= 10 ? 1.0 : n <= 30 ? 5.0 : 10.0;

    Widget tick(double v, TitleMeta meta, double interval) {
      final steps = v / interval;
      if ((steps - steps.round()).abs() > 0.01) return const SizedBox.shrink();
      return SideTitleWidget(
        meta: meta,
        child: Text('${v.toInt()}', style: AppTypography.caption()),
      );
    }

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: math.max(n, 1),
        minY: 0,
        maxY: maxY,
        lineTouchData: const LineTouchData(enabled: false),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: yInterval,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: AppColors.divider,
            strokeWidth: AppSpacing.dividerThickness,
          ),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            for (var i = 0; i < milestones.length; i++)
              if (milestones[i] <= maxY)
                HorizontalLine(
                  y: milestones[i].toDouble(),
                  color: AppColors.warning.withValues(alpha: 0.7),
                  strokeWidth: AppSpacing.dividerThickness,
                  dashArray: const [4, 4],
                  label: HorizontalLineLabel(
                    show: true,
                    alignment: Alignment.topLeft,
                    padding: const EdgeInsets.only(
                        left: AppSpacing.xs, bottom: AppSpacing.xxs),
                    style: AppTypography.label(
                        size: 10,
                        color: count >= milestones[i]
                            ? AppColors.success
                            : AppColors.warning),
                    labelResolver: (_) =>
                        '${count >= milestones[i] ? '✓ ' : ''}'
                        '${_milestoneNames[i]} · ${milestones[i]}',
                  ),
                ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: AppSpacing.guideAxisReserved,
              interval: yInterval,
              getTitlesWidget: (v, meta) => tick(v, meta, yInterval),
            ),
          ),
          bottomTitles: AxisTitles(
            axisNameWidget:
                Text('training session', style: AppTypography.caption()),
            axisNameSize: AppSpacing.guideAxisNameSize,
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: AppSpacing.guideAxisReserved,
              interval: xInterval,
              getTitlesWidget: (v, meta) =>
                  v == 0 ? const SizedBox.shrink() : tick(v, meta, xInterval),
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isStepLineChart: true,
            color: AppColors.primary,
            barWidth: AppSpacing.guideChartLineW,
            belowBarData: BarAreaData(
                show: true, color: AppColors.primary.withValues(alpha: 0.08)),
            dotData: FlDotData(
              show: training.length <= 30,
              checkToShowDot: (spot, _) => spot.x > 0,
              getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
                radius: AppSpacing.xxxs,
                color: qualified[spot.x.toInt() - 1]
                    ? AppColors.success
                    : AppColors.textDisabled,
                strokeWidth: AppSpacing.dividerThickness,
                strokeColor: AppColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Badge grid — achievements, 3 per row
// ─────────────────────────────────────────────────────────────────────────────

class _BadgeGrid extends StatelessWidget {
  const _BadgeGrid({required this.achievements});
  final List<Achievement> achievements;

  static const int _perRow = 3;

  @override
  Widget build(BuildContext context) {
    final rows = (achievements.length / _perRow).ceil();
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.md),
      decoration: AppDecorations.card(),
      child: Column(
        children: [
          for (var r = 0; r < rows; r++) ...[
            if (r > 0) const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var c = 0; c < _perRow; c++)
                  Expanded(
                    child: r * _perRow + c < achievements.length
                        ? _Badge(achievement: achievements[r * _perRow + c])
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.achievement});
  final Achievement achievement;

  void _showDetails(BuildContext context) {
    final a = achievement;
    AppDialogs.showAlert(
      context,
      title:     '${a.emoji}  ${a.title}',
      message:   a.unlocked
          ? '${a.description}.\n\nUnlocked'
              '${a.unlockedAt != null ? ' ${_fmtDate(a.unlockedAt!)}' : ''}.'
          : '${a.description}.\n\nProgress: ${a.progressLabel}',
      icon:      a.unlocked
          ? Icons.emoji_events_rounded
          : Icons.lock_outline_rounded,
      iconColor: a.unlocked ? AppColors.success : AppColors.textDisabled,
      iconBg:    a.unlocked ? AppColors.successBg : AppColors.screenBgGrey,
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = achievement;
    final emoji = Text(a.emoji,
        style: AppTypography.body(
            size: a.emoji.characters.length > 1 ? 15 : 22));

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showDetails(context),
      child: Column(
        children: [
          SizedBox.square(
            dimension: AppSpacing.achievementBadge,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size.square(AppSpacing.achievementBadge),
                  painter: _RingPainter(
                    fraction: a.progress,
                    color: a.unlocked ? AppColors.success : AppColors.primary,
                  ),
                ),
                Container(
                  width:  AppSpacing.achievementBadge - AppSpacing.md,
                  height: AppSpacing.achievementBadge - AppSpacing.md,
                  alignment: Alignment.center,
                  decoration: AppDecorations.iconCircle(
                      bg: a.unlocked
                          ? AppColors.successBg
                          : AppColors.screenBgGrey),
                  child: a.unlocked
                      ? emoji
                      : Opacity(
                          opacity: 0.45,
                          child: ColorFiltered(
                              colorFilter: _greyscale, child: emoji),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            child: Text(
              a.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label(
                  size: 11,
                  color: a.unlocked
                      ? AppColors.textPrimary
                      : AppColors.textSecondary),
            ),
          ),
          Text(
            a.unlocked
                ? (a.unlockedAt != null ? _fmtDate(a.unlockedAt!) : 'Unlocked')
                : a.progressLabel,
            textAlign: TextAlign.center,
            style: AppTypography.caption(
                color: a.unlocked ? AppColors.success : AppColors.textDisabled),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Certificate card
// ─────────────────────────────────────────────────────────────────────────────

class _CertificateCard extends StatelessWidget {
  const _CertificateCard({required this.cert, required this.username});

  final CertificateMilestone cert;
  final String               username;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecorations.certificateCardV2(earned: cert.earned),
      child: Column(
        children: [
          // Header row
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width:  AppSpacing.iconXl,
                  height: AppSpacing.iconXl,
                  alignment: Alignment.center,
                  decoration: AppDecorations.iconRounded(
                    bg: cert.earned
                        ? AppColors.warningBg
                        : AppColors.screenBgGrey,
                    radius: AppSpacing.cardRadiusMd,
                  ),
                  child: cert.earned
                      ? Text(cert.emoji, style: AppTypography.body(size: 24))
                      : Opacity(
                          opacity: 0.45,
                          child: ColorFiltered(
                            colorFilter: _greyscale,
                            child: Text(cert.emoji,
                                style: AppTypography.body(size: 22)),
                          ),
                        ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cert.title,
                        style: AppTypography.subheading(
                          size:  14,
                          color: cert.earned
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        cert.subtitle,
                        style: AppTypography.caption(
                            color: AppColors.textSecondary),
                      ),
                      if (cert.earned && cert.earnedDate != null) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Earned ${_fmtDate(cert.earnedDate!)}',
                          style: AppTypography.caption(
                              color: AppColors.warning),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Footer — progress while locked, download once earned
          Container(
            decoration: cert.earned
                ? AppDecorations.certFooterEarned()
                : AppDecorations.certFooterLocked(),
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            child: cert.earned ? _download(context) : _progress(),
          ),
        ],
      ),
    );
  }

  Widget _progress() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.chipRadius),
          child: LinearProgressIndicator(
            value: cert.progress,
            minHeight: AppSpacing.achievementProgressH,
            backgroundColor: AppColors.divider,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(cert.progressLabel,
            style: AppTypography.caption(color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _download(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text('Certificate ready to download',
              style: AppTypography.caption(color: AppColors.warning)),
        ),
        GestureDetector(
          onTap: () async {
            final ok = await ExportService.exportCertificate(
              username:  username,
              milestone: cert,
            );
            if (!ok && context.mounted) {
              UIHelper.showError(context, 'Could not generate certificate.');
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical:   AppSpacing.xs,
            ),
            decoration: AppDecorations.chip(
              color: AppColors.warning,
              bg:    AppColors.warning.withValues(alpha: 0.12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.download_rounded,
                    size: AppSpacing.iconXxs, color: AppColors.warning),
                const SizedBox(width: AppSpacing.xxs),
                Text('Download PDF',
                    style: AppTypography.badge(
                        size: 11, color: AppColors.warning)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
