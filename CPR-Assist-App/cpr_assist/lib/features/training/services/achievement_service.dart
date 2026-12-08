import 'package:cpr_assist/features/training/screens/session_service.dart';

import 'package:cpr_assist/core/core.dart';
import 'package:flutter/material.dart';
// ─────────────────────────────────────────────────────────────────────────────
// Achievement model + service
// Computed entirely client-side from sessionSummariesProvider.
// No backend table needed.
// ─────────────────────────────────────────────────────────────────────────────

class Achievement {
  final String    id;
  final String    title;
  final String    description;
  final String    emoji;
  final bool      unlocked;
  /// Date of the session that unlocked it; null while locked.
  final DateTime? unlockedAt;
  /// 0–1 progress toward unlocking (1 once unlocked).
  final double    progress;
  /// Short progress text for locked achievements, e.g. "3 / 5".
  final String    progressLabel;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.unlocked,
    this.unlockedAt,
    this.progress = 0,
    this.progressLabel = '',
  });
}

class AchievementService {
  AchievementService._();

  static List<Achievement> compute(List<SessionSummary> sessions) {
    // Oldest first, so the n-th matching session is the one that unlocked a
    // count-based achievement.
    final chrono = [...sessions]
      ..sort((a, b) => (a.sessionStart ?? DateTime(0))
          .compareTo(b.sessionStart ?? DateTime(0)));
    final training = chrono.where((s) => s.isTraining).toList();
    final good = training
        .where((s) => s.totalGrade >= AppConstants.gradeQualifying)
        .toList();

    DateTime? nth(List<SessionSummary> list, int n) =>
        list.length >= n ? list[n - 1].sessionStart : null;
    DateTime? first(bool Function(SessionSummary) test) =>
        training.where(test).firstOrNull?.sessionStart;

    // Longest run of consecutive qualifying sessions ever, and when the run
    // first reached 3 and 5. Achievements stay unlocked after a bad session.
    int run = 0, bestRun = 0;
    DateTime? streak3At, streak5At;
    for (final s in training) {
      run = s.totalGrade >= AppConstants.gradeQualifying ? run + 1 : 0;
      if (run > bestRun) bestRun = run;
      if (run == 3) streak3At ??= s.sessionStart;
      if (run == 5) streak5At ??= s.sessionStart;
    }

    // Compressions count every session (emergency included), as before.
    int total = 0;
    DateTime? comp500At, comp2000At;
    for (final s in chrono) {
      total += s.compressionCount;
      if (total >= 500) comp500At ??= s.sessionStart;
      if (total >= 2000) comp2000At ??= s.sessionStart;
    }

    final bestGrade = training.isEmpty
        ? 0.0
        : training.map((s) => s.totalGrade).reduce((a, b) => a > b ? a : b);

    // Same definitions as the All-Round certificate.
    bool isAdult(SessionSummary s) =>
        s.scenario == 'standard_adult' && !s.isNoFeedback;
    bool isPediatric(SessionSummary s) => s.scenario == 'pediatric';
    bool isNoFeedback(SessionSummary s) => s.isNoFeedback;

    final scenarioFirsts = [
      first(isAdult),
      first(isPediatric),
      first(isNoFeedback),
    ];
    final scenariosDone = scenarioFirsts.whereType<DateTime>().length;
    final allScenariosAt = scenariosDone == 3
        ? scenarioFirsts.whereType<DateTime>().reduce((a, b) => a.isAfter(b) ? a : b)
        : null;

    Achievement count(String id, String title, String description,
        String emoji, int have, int need, DateTime? at) {
      final done = have >= need;
      return Achievement(
        id:            id,
        title:         title,
        description:   description,
        emoji:         emoji,
        unlocked:      done,
        unlockedAt:    done ? at : null,
        progress:      need == 0 ? 1 : (have / need).clamp(0.0, 1.0),
        progressLabel: '${have.clamp(0, need)} / $need',
      );
    }

    Achievement once(String id, String title, String description,
        String emoji, DateTime? at, {required bool done}) {
      return Achievement(
        id:            id,
        title:         title,
        description:   description,
        emoji:         emoji,
        unlocked:      done,
        unlockedAt:    at,
        progress:      done ? 1 : 0,
        progressLabel: done ? '' : 'Not yet',
      );
    }

    final perfect = bestGrade >= AppConstants.gradeExcellent;

    return [
      count('first_session', 'First Response',
          'Complete your first training session', '🏁',
          training.length, 1, nth(training, 1)),
      count('first_good', 'Good Technique',
          'Score 75% or higher in a training session', '✅',
          good.length, 1, nth(good, 1)),
      count('five_sessions', 'Regular Rescuer',
          'Complete 5 training sessions', '💪',
          training.length, 5, nth(training, 5)),
      count('ten_sessions', 'Dedicated Trainer',
          'Complete 10 training sessions', '🎯',
          training.length, 10, nth(training, 10)),
      Achievement(
        id:            'perfect_score',
        title:         'Perfect Technique',
        description:   'Score 90% or higher in a training session',
        emoji:         '⭐',
        unlocked:      perfect,
        unlockedAt:    perfect
            ? first((s) => s.totalGrade >= AppConstants.gradeExcellent)
            : null,
        progress:      (bestGrade / AppConstants.gradeExcellent).clamp(0.0, 1.0),
        progressLabel: 'Best ${bestGrade.round()}%',
      ),
      count('streak_3', 'Hat Trick',
          '3 consecutive sessions with grade ≥ 75%', '🔥',
          bestRun, 3, streak3At),
      count('streak_5', 'On Fire',
          '5 consecutive sessions with grade ≥ 75%', '🔥🔥',
          bestRun, 5, streak5At),
      count('compressions_500', 'Chest Press Beginner',
          'Perform 500 total compressions', '🫀',
          total, 500, comp500At),
      count('compressions_2000', 'Chest Press Pro',
          'Perform 2,000 total compressions', '💗',
          total, 2000, comp2000At),
      once('pediatric_trained', 'Child Saver',
          'Complete a Pediatric scenario session', '👶',
          first(isPediatric), done: training.any(isPediatric)),
      once('nofeedback_trained', 'Blind Trust',
          'Complete a No-Feedback training session', '🙈',
          first(isNoFeedback), done: training.any(isNoFeedback)),
      count('all_scenarios', 'All-Round Rescuer',
          'Train in Adult, Pediatric, and No-Feedback modes', '🌟',
          scenariosDone, 3, allScenariosAt),
    ];
  }
// ── Level helpers ─────────────────────────────────────────────────────────

  static String gradeLevel(double avg) {
    if (avg >= 95) return 'Expert';
    if (avg >= 85) return 'Advanced';
    if (avg >= 75) return 'Proficient';
    if (avg >= 65) return 'Competent';
    if (avg >= 50) return 'Developing';
    return 'Beginner';
  }

  static String? nextLevelName(double avg) {
    if (avg >= 95) return null;
    if (avg >= 85) return 'Expert';
    if (avg >= 75) return 'Advanced';
    if (avg >= 65) return 'Proficient';
    if (avg >= 50) return 'Competent';
    return 'Developing';
  }

  static double nextLevelThreshold(double avg) {
    if (avg >= 95) return 100;
    if (avg >= 85) return 95;
    if (avg >= 75) return 85;
    if (avg >= 65) return 75;
    if (avg >= 50) return 65;
    return 50;
  }

  static Color gradeLevelColor(double avg) {
    if (avg >= 95) return AppColors.pbGoldDark;
    if (avg >= 85) return AppColors.success;
    if (avg >= 75) return AppColors.primaryAlt;
    if (avg >= 65) return AppColors.pediatric;
    if (avg >= 50) return AppColors.warning;
    return AppColors.error;
  }

  static Color gradeLevelColorDark(double avg) {
    if (avg >= 95) return AppColors.pbGoldLight;
    if (avg >= 85) return AppColors.feedbackGood;
    if (avg >= 75) return AppColors.feedbackInfo;
    if (avg >= 65) return AppColors.feedbackTeal;
    if (avg >= 50) return AppColors.feedbackWarn;
    return AppColors.feedbackBad;
  }
}