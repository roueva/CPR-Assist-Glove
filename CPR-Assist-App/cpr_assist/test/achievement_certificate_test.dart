// Milestone tests for AchievementService and CertificateService.
// Pure Dart — no device, no network, no BLE.
//
// Scope:
//   - achievements stay unlocked after a bad session (longest streak, not current)
//   - unlock dates are the session that crossed the threshold
//   - All-Round certificate date is when the last scenario was first passed,
//     and does not move when the user keeps training
//   - progress values for locked milestones

import 'package:flutter_test/flutter_test.dart';
import 'package:cpr_assist/features/training/screens/session_service.dart';
import 'package:cpr_assist/features/training/services/achievement_service.dart';
import 'package:cpr_assist/features/training/services/certificate_service.dart';

SessionSummary _s(
  int day,
  double grade, {
  String mode = 'training',
  String scenario = 'standard_adult',
  int compressions = 100,
}) =>
    SessionSummary(
      mode: mode,
      scenario: scenario,
      compressionCount: compressions,
      correctDepth: 0,
      correctFrequency: 0,
      timeToFirstCompression: 0,
      rateVariability: 0,
      consecutiveGoodPeak: 0,
      correctVentilations: 0,
      sessionDuration: 60,
      totalGrade: grade,
      sessionStart: DateTime(2026, 1, day),
    );

Achievement _a(List<SessionSummary> s, String id) =>
    AchievementService.compute(s).firstWhere((a) => a.id == id);

CertificateMilestone _c(List<SessionSummary> s, String id) =>
    CertificateService.compute(s).firstWhere((c) => c.id == id);

void main() {
  group('streak achievements', () {
    test('stay unlocked after a later bad session', () {
      final sessions = [
        _s(1, 80), _s(2, 80), _s(3, 80), _s(4, 40), // run of 3, then a miss
      ].reversed.toList(); // provider order is newest-first
      final hatTrick = _a(sessions, 'streak_3');
      expect(hatTrick.unlocked, isTrue);
      expect(hatTrick.unlockedAt, DateTime(2026, 1, 3));
    });

    test('progress reflects the best run so far', () {
      final onFire = _a([_s(1, 80), _s(2, 80), _s(3, 10)], 'streak_5');
      expect(onFire.unlocked, isFalse);
      expect(onFire.progress, closeTo(2 / 5, 1e-9));
      expect(onFire.progressLabel, '2 / 5');
    });
  });

  group('count achievements', () {
    test('unlock date is the session that crossed the threshold', () {
      final sessions = [for (var d = 1; d <= 6; d++) _s(d, 50)];
      final five = _a(sessions, 'five_sessions');
      expect(five.unlocked, isTrue);
      expect(five.unlockedAt, DateTime(2026, 1, 5));
    });

    test('emergency sessions do not count as training', () {
      final first = _a([_s(1, 0, mode: 'emergency')], 'first_session');
      expect(first.unlocked, isFalse);
      expect(first.unlockedAt, isNull);
    });
  });

  group('all-round', () {
    final base = [
      _s(1, 80),                                   // adult
      _s(5, 80, scenario: 'pediatric'),            // pediatric
      _s(9, 80, mode: 'training_no_feedback'),     // no-feedback (last one)
    ];

    test('certificate date is when the last scenario was first passed', () {
      final cert = _c(base, 'all_round');
      expect(cert.earned, isTrue);
      expect(cert.earnedDate, DateTime(2026, 1, 9));
    });

    test('certificate date does not move with later sessions', () {
      final later = [
        ...base,
        _s(20, 85),
        _s(21, 85, scenario: 'pediatric'),
        _s(22, 85, mode: 'training_no_feedback'),
      ];
      expect(_c(later, 'all_round').earnedDate, DateTime(2026, 1, 9));
    });

    test('a no-feedback adult session does not count as Adult', () {
      final sessions = [
        _s(1, 80, mode: 'training_no_feedback'),
        _s(2, 80, scenario: 'pediatric'),
      ];
      final ach = _a(sessions, 'all_scenarios');
      final cert = _c(sessions, 'all_round');
      expect(ach.unlocked, isFalse);
      expect(cert.earned, isFalse);
      expect(cert.progressLabel, 'Still to pass: Adult');
    });
  });

  test('session-count certificate progress', () {
    final sessions = [_s(1, 80), _s(2, 80), _s(3, 60)];
    final foundations = _c(sessions, 'foundations');
    expect(foundations.earned, isFalse);
    expect(foundations.progress, closeTo(2 / 5, 1e-9));
    expect(foundations.progressLabel, '2 of 5 qualifying sessions');
  });
}
