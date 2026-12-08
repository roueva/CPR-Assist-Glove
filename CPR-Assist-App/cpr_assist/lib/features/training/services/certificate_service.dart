import 'package:cpr_assist/core/core.dart';
import 'package:cpr_assist/features/training/screens/session_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// CertificateMilestone — earned milestone that can generate a PDF certificate.
// Computed entirely client-side from sessionSummariesProvider.
// ─────────────────────────────────────────────────────────────────────────────

class CertificateMilestone {
  final String    id;
  final String    title;
  final String    subtitle;
  final String    emoji;
  final bool      earned;
  final DateTime? earnedDate; // date of the session that completed this milestone
  /// 0–1 progress toward earning it (1 once earned).
  final double    progress;
  /// Short progress text for locked certificates, e.g. "3 of 10 sessions".
  final String    progressLabel;

  const CertificateMilestone({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.earned,
    this.earnedDate,
    this.progress = 0,
    this.progressLabel = '',
  });
}

class CertificateService {
  CertificateService._();

  /// Qualifying-session counts for the session-count certificates, in order.
  /// The achievements screen draws these as milestone lines.
  static const List<int> sessionMilestones = [5, 10, 20];

  static List<CertificateMilestone> compute(List<SessionSummary> sessions) {
    final training    = sessions.where((s) => s.isTraining).toList();
    final goodSessions = training
        .where((s) => s.totalGrade >= AppConstants.gradeQualifying)
        .toList()
      ..sort((a, b) => (a.sessionStart ?? DateTime(0))
          .compareTo(b.sessionStart ?? DateTime(0)));

    final bestGrade = training.isEmpty
        ? 0.0
        : training.map((s) => s.totalGrade).reduce((a, b) => a > b ? a : b);

    // Sessions at the excellence grade, sorted chronologically
    final excellentSessions = training
        .where((s) => s.totalGrade >= AppConstants.gradeExcellent)
        .toList()
      ..sort((a, b) => (a.sessionStart ?? DateTime(0))
          .compareTo(b.sessionStart ?? DateTime(0)));

    // All-scenario: need one good session in each of adult, pediatric, no-feedback
    final goodAdult = goodSessions.where((s) =>
    s.scenario == 'standard_adult' && !s.isNoFeedback).toList();
    final goodPediatric  = goodSessions.where((s) => s.scenario == 'pediatric').toList();
    final goodNoFeedback = goodSessions.where((s) => s.isNoFeedback).toList();

    final missing = [
      if (goodAdult.isEmpty) 'Adult',
      if (goodPediatric.isEmpty) 'Pediatric',
      if (goodNoFeedback.isEmpty) 'No-Feedback',
    ];
    final allRound = missing.isEmpty;
    final allRoundDates = allRound
        ? [
            goodAdult.first.sessionStart,
            goodPediatric.first.sessionStart,
            goodNoFeedback.first.sessionStart,
          ].whereType<DateTime>()
        : const <DateTime>[];

    // Date of the session that pushed good-count past a threshold
    DateTime? nthGoodDate(int n) => goodSessions.length >= n
        ? goodSessions[n - 1].sessionStart
        : null;

    CertificateMilestone bySessions(
        String id, String title, String emoji, int need) {
      final have = goodSessions.length;
      return CertificateMilestone(
        id:            id,
        title:         title,
        subtitle:      '$need training sessions with grade ≥ 75%',
        emoji:         emoji,
        earned:        have >= need,
        earnedDate:    nthGoodDate(need),
        progress:      (have / need).clamp(0.0, 1.0),
        progressLabel: '${have.clamp(0, need)} of $need qualifying sessions',
      );
    }

    return [
      bySessions('foundations', 'CPR Foundations', '📜', sessionMilestones[0]),
      bySessions('competency',  'CPR Competency',  '🎓', sessionMilestones[1]),
      bySessions('proficiency', 'CPR Proficiency', '🏅', sessionMilestones[2]),
      CertificateMilestone(
        id:         'excellence',
        title:      'CPR Excellence',
        subtitle:   'Score 90% or higher in a training session',
        emoji:      '⭐',
        earned:     bestGrade >= AppConstants.gradeExcellent,
        earnedDate: excellentSessions.isNotEmpty
            ? excellentSessions.first.sessionStart
            : null,
        progress:      (bestGrade / AppConstants.gradeExcellent).clamp(0.0, 1.0),
        progressLabel: 'Best so far ${bestGrade.round()}%',
      ),
      CertificateMilestone(
        id:         'all_round',
        title:      'All-Round Rescuer',
        subtitle:   'Pass Adult, Pediatric, and No-Feedback with ≥ 75%',
        emoji:      '🌟',
        earned:     allRound,
        // Earned when the last missing scenario was first passed, so the
        // date stays fixed as the user keeps training.
        earnedDate: allRoundDates.isEmpty
            ? null
            : allRoundDates.reduce((a, b) => a.isAfter(b) ? a : b),
        progress:      (3 - missing.length) / 3,
        progressLabel: 'Still to pass: ${missing.join(', ')}',
      ),
    ];
  }
}
