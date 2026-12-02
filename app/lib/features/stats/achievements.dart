import '../../data/models/models.dart';

/// 一枚徽章。解锁条件写死在标题下面，用户一眼知道差什么。
class Achievement {
  const Achievement({required this.title, required this.hint, required this.unlocked, required this.icon});

  final String title;
  final String hint;
  final bool unlocked;
  final String icon;
}

/// 徽章全部由统计数据算出来，不额外存表。
List<Achievement> buildAchievements(Stats stats, {int mistakes = 0}) {
  return [
    Achievement(
      title: '开营',
      hint: '完成第 1 天任务',
      unlocked: stats.completed >= 1,
      icon: '🌱',
    ),
    Achievement(
      title: '连打三天',
      hint: '连续打卡 3 天',
      unlocked: stats.bestStreak >= 3,
      icon: '🔥',
    ),
    Achievement(
      title: '一周不断',
      hint: '连续打卡 7 天',
      unlocked: stats.bestStreak >= 7,
      icon: '🗓',
    ),
    Achievement(
      title: '走完一半',
      hint: '完成 7 天任务',
      unlocked: stats.completed >= 7,
      icon: '⛰',
    ),
    Achievement(
      title: '满勤毕业',
      hint: '14 天全部完成',
      unlocked: stats.completed >= stats.totalDays && stats.totalDays > 0,
      icon: '🎓',
    ),
    Achievement(
      title: '投入十小时',
      hint: '累计学习满 10 小时',
      unlocked: stats.totalMinutes >= 600,
      icon: '⏳',
    ),
    Achievement(
      title: '攒了五个坑',
      hint: '错题本记满 5 条',
      unlocked: mistakes >= 5,
      icon: '🕳',
    ),
  ];
}
