import 'dart:convert';

class User {
  const User({required this.id, required this.email, required this.nickname});

  final int id;
  final String email;
  final String nickname;

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'] as int,
        email: j['email'] as String,
        nickname: (j['nickname'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'nickname': nickname};
}

class Task {
  const Task({
    required this.id,
    required this.dayIndex,
    required this.title,
    required this.chapter,
    required this.episodeRange,
    required this.durationMin,
    required this.skipNote,
    required this.videoKeyword,
    required this.videoUrl,
  });

  final int id;
  final int dayIndex;
  final String title;
  final String chapter;
  final String episodeRange;
  final int durationMin;
  final String skipNote;
  final String videoKeyword;
  final String videoUrl;

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'] as int,
        dayIndex: j['day_index'] as int,
        title: j['title'] as String,
        chapter: (j['chapter'] as String?) ?? '',
        episodeRange: (j['episode_range'] as String?) ?? '',
        durationMin: (j['duration_min'] as int?) ?? 0,
        skipNote: (j['skip_note'] as String?) ?? '',
        videoKeyword: (j['video_keyword'] as String?) ?? '',
        videoUrl: (j['video_url'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'day_index': dayIndex,
        'title': title,
        'chapter': chapter,
        'episode_range': episodeRange,
        'duration_min': durationMin,
        'skip_note': skipNote,
        'video_keyword': videoKeyword,
        'video_url': videoUrl,
      };
}

class Checkin {
  const Checkin({required this.taskId, required this.minutesSpent, required this.doneAt});

  final int taskId;
  final int minutesSpent;
  final DateTime doneAt;

  factory Checkin.fromJson(Map<String, dynamic> j) => Checkin(
        taskId: j['task_id'] as int,
        minutesSpent: (j['minutes_spent'] as int?) ?? 0,
        doneAt: DateTime.parse(j['done_at'] as String).toLocal(),
      );
}

class Today {
  const Today({
    required this.dayIndex,
    required this.totalDays,
    required this.startDate,
    required this.task,
    required this.checked,
    required this.checkin,
    required this.started,
    required this.finished,
  });

  final int dayIndex;
  final int totalDays;
  final DateTime startDate;
  final Task task;
  final bool checked;
  final Checkin? checkin;
  final bool started;
  final bool finished;

  factory Today.fromJson(Map<String, dynamic> j) => Today(
        dayIndex: j['day_index'] as int,
        totalDays: j['total_days'] as int,
        startDate: DateTime.parse(j['start_date'] as String),
        task: Task.fromJson(j['task'] as Map<String, dynamic>),
        checked: j['checked'] == true,
        checkin: j['checkin'] == null ? null : Checkin.fromJson(j['checkin'] as Map<String, dynamic>),
        started: j['started'] != false,
        finished: j['finished'] == true,
      );

  Map<String, dynamic> toJson() => {
        'day_index': dayIndex,
        'total_days': totalDays,
        'start_date': startDate.toIso8601String().substring(0, 10),
        'task': task.toJson(),
        'checked': checked,
        'checkin': checkin == null
            ? null
            : {
                'task_id': checkin!.taskId,
                'minutes_spent': checkin!.minutesSpent,
                'done_at': checkin!.doneAt.toUtc().toIso8601String(),
              },
        'started': started,
        'finished': finished,
      };

  Today copyWith({bool? checked, Checkin? checkin, bool clearCheckin = false}) => Today(
        dayIndex: dayIndex,
        totalDays: totalDays,
        startDate: startDate,
        task: task,
        checked: checked ?? this.checked,
        checkin: clearCheckin ? null : (checkin ?? this.checkin),
        started: started,
        finished: finished,
      );
}

class OverviewItem {
  const OverviewItem({
    required this.dayIndex,
    required this.task,
    required this.checked,
    required this.date,
  });

  final int dayIndex;
  final Task task;
  final bool checked;
  final DateTime date;

  factory OverviewItem.fromJson(Map<String, dynamic> j) => OverviewItem(
        dayIndex: j['day_index'] as int,
        task: Task.fromJson(j['task'] as Map<String, dynamic>),
        checked: j['checked'] == true,
        date: DateTime.parse(j['date'] as String),
      );

  Map<String, dynamic> toJson() => {
        'day_index': dayIndex,
        'task': task.toJson(),
        'checked': checked,
        'date': date.toIso8601String().substring(0, 10),
      };

  OverviewItem copyWith({bool? checked}) =>
      OverviewItem(dayIndex: dayIndex, task: task, checked: checked ?? this.checked, date: date);
}

class Overview {
  const Overview({
    required this.totalDays,
    required this.startDate,
    required this.todayIndex,
    required this.completed,
    required this.items,
  });

  final int totalDays;
  final DateTime startDate;
  final int todayIndex;
  final int completed;
  final List<OverviewItem> items;

  factory Overview.fromJson(Map<String, dynamic> j) => Overview(
        totalDays: j['total_days'] as int,
        startDate: DateTime.parse(j['start_date'] as String),
        todayIndex: j['today_index'] as int,
        completed: j['completed'] as int,
        items: (j['items'] as List).map((e) => OverviewItem.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Map<String, dynamic> toJson() => {
        'total_days': totalDays,
        'start_date': startDate.toIso8601String().substring(0, 10),
        'today_index': todayIndex,
        'completed': completed,
        'items': items.map((e) => e.toJson()).toList(),
      };
}

class Note {
  const Note({
    required this.id,
    required this.dayIndex,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int dayIndex;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: j['id'] as int,
        dayIndex: j['day_index'] as int,
        content: j['content'] as String,
        createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
        updatedAt: DateTime.parse(j['updated_at'] as String).toLocal(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'day_index': dayIndex,
        'content': content,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };
}

class DailyMinutes {
  const DailyMinutes({required this.date, required this.minutes});
  final DateTime date;
  final int minutes;

  factory DailyMinutes.fromJson(Map<String, dynamic> j) => DailyMinutes(
        date: DateTime.parse(j['date'] as String),
        minutes: j['minutes'] as int,
      );

  Map<String, dynamic> toJson() => {'date': date.toIso8601String().substring(0, 10), 'minutes': minutes};
}

class RecentCheckin {
  const RecentCheckin({
    required this.dayIndex,
    required this.title,
    required this.doneAt,
    required this.minutesSpent,
  });

  final int dayIndex;
  final String title;
  final DateTime doneAt;
  final int minutesSpent;

  factory RecentCheckin.fromJson(Map<String, dynamic> j) => RecentCheckin(
        dayIndex: j['day_index'] as int,
        title: j['title'] as String,
        doneAt: DateTime.parse(j['done_at'] as String).toLocal(),
        minutesSpent: j['minutes_spent'] as int,
      );

  Map<String, dynamic> toJson() => {
        'day_index': dayIndex,
        'title': title,
        'done_at': doneAt.toUtc().toIso8601String(),
        'minutes_spent': minutesSpent,
      };
}

class Stats {
  const Stats({
    required this.completed,
    required this.totalDays,
    required this.completionRate,
    required this.streakDays,
    required this.bestStreak,
    required this.activeDays,
    required this.thisWeekMinutes,
    required this.lastWeekMinutes,
    required this.totalMinutes,
    required this.totalHours,
    required this.daily,
    required this.recent,
  });

  final int completed;
  final int totalDays;
  final int completionRate;
  final int streakDays;
  final int bestStreak;
  final int activeDays;
  final int thisWeekMinutes;
  final int lastWeekMinutes;
  final int totalMinutes;
  final double totalHours;
  final List<DailyMinutes> daily;
  final List<RecentCheckin> recent;

  factory Stats.fromJson(Map<String, dynamic> j) => Stats(
        completed: j['completed'] as int,
        totalDays: j['total_days'] as int,
        completionRate: j['completion_rate'] as int,
        streakDays: j['streak_days'] as int,
        bestStreak: (j['best_streak'] as int?) ?? 0,
        activeDays: (j['active_days'] as int?) ?? 0,
        thisWeekMinutes: (j['this_week_minutes'] as int?) ?? 0,
        lastWeekMinutes: (j['last_week_minutes'] as int?) ?? 0,
        totalMinutes: j['total_minutes'] as int,
        totalHours: (j['total_hours'] as num).toDouble(),
        daily: (j['daily'] as List).map((e) => DailyMinutes.fromJson(e as Map<String, dynamic>)).toList(),
        recent: (j['recent'] as List).map((e) => RecentCheckin.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Map<String, dynamic> toJson() => {
        'completed': completed,
        'total_days': totalDays,
        'completion_rate': completionRate,
        'streak_days': streakDays,
        'best_streak': bestStreak,
        'active_days': activeDays,
        'this_week_minutes': thisWeekMinutes,
        'last_week_minutes': lastWeekMinutes,
        'total_minutes': totalMinutes,
        'total_hours': totalHours,
        'daily': daily.map((e) => e.toJson()).toList(),
        'recent': recent.map((e) => e.toJson()).toList(),
      };

  /// 只要数字，卡片自己拼单位
  String get hoursValue => totalHours == totalHours.roundToDouble()
      ? totalHours.toStringAsFixed(0)
      : totalHours.toStringAsFixed(1);

  String get hoursLabel => '$hoursValue 小时';
}

String prettyJson(Object o) => const JsonEncoder.withIndent(' ').convert(o);

T asType<T>(dynamic v) => v as T;

class Mistake {
  const Mistake({
    required this.id,
    required this.dayIndex,
    required this.question,
    required this.reason,
    required this.mastered,
    required this.createdAt,
  });

  final int id;
  final int dayIndex;
  final String question;
  final String reason;
  final bool mastered;
  final DateTime createdAt;

  factory Mistake.fromJson(Map<String, dynamic> j) => Mistake(
        id: j['id'] as int,
        dayIndex: j['day_index'] as int,
        question: j['question'] as String,
        reason: (j['reason'] as String?) ?? '',
        mastered: (j['mastered'] as bool?) ?? false,
        createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'day_index': dayIndex,
        'question': question,
        'reason': reason,
        'mastered': mastered,
        'created_at': createdAt.toUtc().toIso8601String(),
      };
}
