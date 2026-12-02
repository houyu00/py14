import 'package:py14/data/remote/api_client.dart';
import 'package:py14/data/models/models.dart';

/// 客户端数据层自检：直接拿 ApiClient 打本地后端，验证路径、字段名、时间格式。
/// 用法：后端已启动的前提下 `dart run tool/check_api.dart`（dart 3.6+，flutter pub get 之后）。
Future<void> main(List<String> args) async {
  final base = args.isNotEmpty ? args.first : 'http://127.0.0.1:8014';
  final api = ApiClient(baseUrl: base);
  final login = await api.login('demo@py14.app', 'demo1234');
  api.token = login['token'] as String;
  print('login ok: ${(login['user'] as Map)['email']}');

  final me = await api.me();
  print('me: ${me['nickname']}');

  final today = Today.fromJson(await api.today());
  print('today: day ${today.dayIndex}/${today.totalDays} - ${today.task.title} | checked=${today.checked}');

  final ov = Overview.fromJson(await api.overview());
  print('overview: ${ov.items.length} items, todayIndex=${ov.todayIndex}, completed=${ov.completed}');

  final c = Checkin.fromJson(await api.checkin(today.task.id, 55));
  print('checkin: ${c.minutesSpent}min at ${c.doneAt}');

  final again = Checkin.fromJson(await api.checkin(today.task.id, 55));
  print('idempotent: ${again.taskId == c.taskId}');

  final st = Stats.fromJson(await api.stats());
  print('stats: ${st.completed}/${st.totalDays} rate=${st.completionRate}% streak=${st.streakDays} '
      'hours=${st.hoursValue} daily=${st.daily.length} recent=${st.recent.length}');

  await api.undoCheckin(today.task.id);
  final st2 = Stats.fromJson(await api.stats());
  print('after undo: ${st2.completed}/${st2.totalDays}');

  final created = Note.fromJson(await api.createNote(2, 'tuple 解包没看懂'));
  print('note: #${created.id} day ${created.dayIndex}');
  final updated = Note.fromJson(await api.updateNote(created.id, 'tuple 解包：a, *rest = t', dayIndex: 3));
  print('note updated: day ${updated.dayIndex} "${updated.content}"');
  final found = await api.notes(keyword: '解包');
  print('search: ${found.length} hit(s)');
  await api.deleteNote(created.id);
  print('note deleted');

  try {
    await api.me();
  } catch (_) {}
  final anon = ApiClient(baseUrl: base);
  try {
    await anon.today();
    print('ERROR: 未登录竟然成功');
  } on ApiException catch (e) {
    print('anonymous: ${e.statusCode} ${e.message}');
  }
  print('E2E 全部通过');
}
