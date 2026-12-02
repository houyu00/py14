import 'package:flutter_test/flutter_test.dart';
import 'package:py14/data/models/models.dart';

void main() {
  test('Today 解析后端返回（含打卡与视频链接）', () {
    final today = Today.fromJson({
      'day_index': 3,
      'total_days': 14,
      'start_date': '2026-12-01',
      'task': {
        'id': 42,
        'day_index': 3,
        'title': 'while 与 for 循环',
        'chapter': '基础语法',
        'episode_range': '41—60 集',
        'duration_min': 80,
        'skip_note': '',
        'video_keyword': '黑马程序员 Python 循环',
        'video_url': 'https://search.bilibili.com/all?keyword=x',
      },
      'checked': true,
      'checkin': {'task_id': 42, 'minutes_spent': 75, 'done_at': '2026-12-03T12:00:00'},
      'started': true,
      'finished': false,
    });

    expect(today.dayIndex, 3);
    expect(today.task.episodeRange, '41—60 集');
    expect(today.checked, isTrue);
    expect(today.checkin!.minutesSpent, 75);
    expect(today.finished, isFalse);
  });

  test('Today.copyWith 可以清空打卡', () {
    final base = Today.fromJson({
      'day_index': 1,
      'total_days': 14,
      'start_date': '2026-12-01',
      'task': {
        'id': 1,
        'day_index': 1,
        'title': '环境安装',
        'chapter': '',
        'episode_range': '',
        'duration_min': 90,
        'skip_note': '',
        'video_keyword': '',
        'video_url': '',
      },
      'checked': true,
      'checkin': {'task_id': 1, 'minutes_spent': 30, 'done_at': '2026-12-02T12:00:00'},
      'started': true,
      'finished': false,
    });

    final undone = base.copyWith(checked: false, clearCheckin: true);
    expect(undone.checked, isFalse);
    expect(undone.checkin, isNull);
    expect(undone.task.id, 1);
  });

  test('Stats 时长格式化', () {
    final stats = Stats.fromJson({
      'completed': 3,
      'total_days': 14,
      'completion_rate': 21,
      'streak_days': 2,
      'total_minutes': 250,
      'total_hours': 4.2,
      'daily': [
        {'day_index': 1, 'minutes': 90},
        {'day_index': 2, 'minutes': 0},
      ],
      'recent': [
        {
          'day_index': 2,
          'title': '字符串格式化',
          'minutes_spent': 60,
          'done_at': '2026-12-02T21:10:00',
        }
      ],
    });

    expect(stats.completed, 3);
    expect(stats.daily.length, 2);
    expect(stats.recent.single.minutesSpent, 60);
    expect(stats.hoursLabel, '4.2 小时');
    expect(stats.hoursValue, '4.2');
  });
}
