import 'package:flutter_test/flutter_test.dart';
import 'package:py14/data/models/models.dart';
import 'package:py14/features/stats/achievements.dart';

Stats _stats({int completed = 0, int best = 0, int minutes = 0}) => Stats.fromJson({
      'completed': completed,
      'total_days': 14,
      'completion_rate': completed * 100 ~/ 14,
      'streak_days': best,
      'best_streak': best,
      'active_days': completed,
      'total_minutes': minutes,
      'total_hours': minutes / 60,
      'this_week_minutes': 0,
      'last_week_minutes': 0,
      'daily': [
        {'date': '2026-12-02', 'minutes': 0}
      ],
      'recent': [],
    });

void main() {
  test('新手一枚徽章都没有', () {
    final badges = buildAchievements(_stats());
    expect(badges.length, 7);
    expect(badges.any((b) => b.unlocked), isFalse);
  });

  test('连打三天 + 三个坑解锁对应徽章', () {
    final badges = buildAchievements(_stats(completed: 3, best: 3, minutes: 240), mistakes: 5);
    final titles = badges.where((b) => b.unlocked).map((b) => b.title).toSet();
    expect(titles, containsAll(['开营', '连打三天', '攒了五个坑']));
    expect(titles, isNot(contains('满勤毕业')));
    expect(titles, isNot(contains('投入十小时')));
  });

  test('满勤 + 十小时全解锁', () {
    final badges = buildAchievements(_stats(completed: 14, best: 14, minutes: 900), mistakes: 5);
    expect(badges.every((b) => b.unlocked), isTrue);
  });

  test('错题本模型解析', () {
    final m = Mistake.fromJson({
      'id': 7,
      'day_index': 3,
      'question': '边遍历边删列表',
      'reason': '要遍历副本',
      'mastered': true,
      'created_at': '2026-12-02T05:05:04Z',
    });
    expect(m.dayIndex, 3);
    expect(m.mastered, isTrue);
    expect(m.createdAt.isUtc, isFalse);
  });
}
