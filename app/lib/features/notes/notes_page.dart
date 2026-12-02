import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  bool _showMistakes = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (_showMistakes) {
        ref.read(mistakeSearchProvider.notifier).state = value.trim();
      } else {
        ref.read(noteSearchProvider.notifier).state = value.trim();
      }
    });
  }

  int _todayIndex() {
    final today = ref.read(todayControllerProvider).valueOrNull?.data;
    return today?.dayIndex ?? 1;
  }

  // ---------------- 笔记 ----------------

  Future<void> _openEditor({Note? note}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _NoteEditorSheet(note: note, initialDay: _todayIndex()),
    );
    if (saved == true && mounted) {
      ref.invalidate(notesProvider);
      showToast(context, note == null ? '记下了' : '已更新');
    }
  }

  Future<void> _deleteNote(Note note) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除这条笔记？'),
        content: const Text('删掉就找不回来了。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(repositoryProvider).deleteNote(note.id);
      ref.invalidate(notesProvider);
      if (mounted) showToast(context, '已删除');
    } catch (e) {
      if (mounted) showToast(context, e.toString().replaceFirst('ApiException: ', ''));
    }
  }

  // ---------------- 错题本 ----------------

  Future<void> _openMistakeEditor({Mistake? mistake}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MistakeEditorSheet(mistake: mistake, initialDay: mistake?.dayIndex ?? _todayIndex()),
    );
    if (saved == true && mounted) {
      ref.invalidate(mistakesProvider);
      ref.invalidate(statsProvider);
      showToast(context, mistake == null ? '记下了，回头看一遍' : '已更新');
    }
  }

  Future<void> _toggleMastered(Mistake m) async {
    try {
      await ref.read(repositoryProvider).updateMistake(m.id, mastered: !m.mastered);
      ref.invalidate(mistakesProvider);
    } catch (e) {
      if (mounted) showToast(context, e.toString().replaceFirst('ApiException: ', ''));
    }
  }

  Future<void> _deleteMistake(Mistake m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除这条错题？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(repositoryProvider).deleteMistake(m.id);
      ref.invalidate(mistakesProvider);
      ref.invalidate(statsProvider);
      if (mounted) showToast(context, '已删除');
    } catch (e) {
      if (mounted) showToast(context, e.toString().replaceFirst('ApiException: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showMistakes ? _openMistakeEditor() : _openEditor(),
        backgroundColor: AppColors.pine,
        foregroundColor: Colors.white,
        icon: Icon(_showMistakes ? Icons.error_outline_rounded : Icons.edit_note_rounded),
        label: Text(_showMistakes ? '记错题' : '写笔记'),
      ),
      body: RefreshIndicator(
        color: AppColors.pine,
        onRefresh: () async {
          _showMistakes ? ref.invalidate(mistakesProvider) : ref.invalidate(notesProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
          children: [
            Row(
              children: [
                Text('记录', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(alpha: .05),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Row(
                      children: [
                        _SegTab(
                          text: '笔记',
                          active: !_showMistakes,
                          onTap: () {
                            setState(() => _showMistakes = false);
                            _searchCtrl.clear();
                            _onSearch('');
                          },
                        ),
                        _SegTab(
                          text: '错题本',
                          active: _showMistakes,
                          onTap: () {
                            setState(() => _showMistakes = true);
                            _searchCtrl.clear();
                            _onSearch('');
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchCtrl,
              onChanged: _onSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: _showMistakes ? '搜错题、原因' : '搜索卡点、关键词',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
              ),
            ),
            if (_showMistakes) ...[
              const SizedBox(height: 10),
              _OnlyOpenRow(),
            ],
            const SizedBox(height: 14),
            _showMistakes ? _MistakeList(onToggle: _toggleMastered, onEdit: (m) => _openMistakeEditor(mistake: m), onDelete: _deleteMistake) : _NoteList(
              onEdit: (n) => _openEditor(note: n),
              onDelete: _deleteNote,
              onCreate: () => _openEditor(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegTab extends StatelessWidget {
  const _SegTab({required this.text, required this.active, required this.onTap});
  final String text;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: active ? theme.colorScheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? AppColors.pine : (theme.brightness == Brightness.dark ? AppColors.darkSub : AppColors.lightSub),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnlyOpenRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onlyOpen = ref.watch(mistakesUnmasteredOnlyProvider);
    final sub = Theme.of(context).brightness == Brightness.dark ? AppColors.darkSub : AppColors.lightSub;
    return Row(
      children: [
        Expanded(
          child: Text('只看还没搞懂的', style: TextStyle(fontSize: 12.5, color: sub)),
        ),
        Transform.scale(
          scale: .8,
          child: Switch(
            value: onlyOpen,
            activeThumbColor: AppColors.pine,
            onChanged: (v) => ref.read(mistakesUnmasteredOnlyProvider.notifier).state = v,
          ),
        ),
      ],
    );
  }
}

class _NoteList extends ConsumerWidget {
  const _NoteList({required this.onEdit, required this.onDelete, required this.onCreate});

  final void Function(Note) onEdit;
  final void Function(Note) onDelete;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final async = ref.watch(notesProvider);
    final keyword = ref.watch(noteSearchProvider);
    final sub = theme.brightness == Brightness.dark ? AppColors.darkSub : AppColors.lightSub;

    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.only(top: 60),
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          text: e.toString(),
          action: FilledButton(onPressed: () => ref.invalidate(notesProvider), child: const Text('重试')),
        ),
      ),
      data: (notes) {
        if (notes.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 50),
            child: EmptyState(
              icon: keyword.isEmpty ? Icons.edit_note_rounded : Icons.search_off_rounded,
              text: keyword.isEmpty ? '还没有笔记。\n遇到卡点随手记一条，14 天后回看最有用。' : '没有找到包含「$keyword」的笔记',
              action: keyword.isEmpty ? FilledButton(onPressed: onCreate, child: const Text('写第一条')) : null,
            ),
          );
        }
        final groups = <int, List<Note>>{};
        for (final n in notes) {
          groups.putIfAbsent(n.dayIndex, () => []).add(n);
        }
        final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final day in days) ...[
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 8, left: 4),
                child: Row(
                  children: [
                    Container(
                      width: 3,
                      height: 12,
                      decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(2)),
                    ),
                    const SizedBox(width: 8),
                    Text('第 $day 天', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Text('${groups[day]!.length} 条', style: TextStyle(fontSize: 11, color: sub)),
                  ],
                ),
              ),
              for (final note in groups[day]!)
                _NoteCard(note: note, onTap: () => onEdit(note), onDelete: () => onDelete(note)),
            ],
          ],
        );
      },
    );
  }
}

class _MistakeList extends ConsumerWidget {
  const _MistakeList({required this.onToggle, required this.onEdit, required this.onDelete});

  final void Function(Mistake) onToggle;
  final void Function(Mistake) onEdit;
  final void Function(Mistake) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final async = ref.watch(mistakesProvider);
    final keyword = ref.watch(mistakeSearchProvider);
    final onlyOpen = ref.watch(mistakesUnmasteredOnlyProvider);
    final sub = theme.brightness == Brightness.dark ? AppColors.darkSub : AppColors.lightSub;

    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.only(top: 60),
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          text: e.toString(),
          action: FilledButton(onPressed: () => ref.invalidate(mistakesProvider), child: const Text('重试')),
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 50),
            child: EmptyState(
              icon: Icons.medication_outlined,
              text: keyword.isEmpty && !onlyOpen
                  ? '错题本还是空的。\n报错、想不通的地方记一条，比抄代码有用。'
                  : '没有符合条件的错题',
              action: keyword.isEmpty && !onlyOpen
                  ? FilledButton(onPressed: () {}, child: const Text('点右下角记一条'))
                  : null,
            ),
          );
        }
        final open = list.where((m) => !m.mastered).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Text(
                '共 ${list.length} 条，${open} 条还没搞懂',
                style: TextStyle(fontSize: 11.5, color: sub),
              ),
            ),
            for (final m in list)
              _MistakeCard(
                m: m,
                onToggle: () => onToggle(m),
                onTap: () => onEdit(m),
                onDelete: () => onDelete(m),
              ),
          ],
        );
      },
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note, required this.onTap, required this.onDelete});

  final Note note;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sub = theme.brightness == Brightness.dark ? AppColors.darkSub : AppColors.lightSub;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onDelete,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 12, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(note.content, style: const TextStyle(fontSize: 13.5, height: 1.65), maxLines: 6, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      '${note.updatedAt.month}/${note.updatedAt.day} '
                      '${note.updatedAt.hour.toString().padLeft(2, '0')}:${note.updatedAt.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(fontSize: 10.5, color: sub),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: onDelete,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(Icons.delete_outline_rounded, size: 16, color: sub.withValues(alpha: .7)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MistakeCard extends StatelessWidget {
  const _MistakeCard({required this.m, required this.onToggle, required this.onTap, required this.onDelete});

  final Mistake m;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sub = theme.brightness == Brightness.dark ? AppColors.darkSub : AppColors.lightSub;

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onDelete,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.pine.withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('第 ${m.dayIndex} 天', style: const TextStyle(fontSize: 10, color: AppColors.pine)),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: onToggle,
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          Icon(
                            m.mastered ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            size: 17,
                            color: m.mastered ? AppColors.green : sub.withValues(alpha: .6),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            m.mastered ? '已搞懂' : '待解决',
                            style: TextStyle(fontSize: 10.5, color: m.mastered ? AppColors.green : sub),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  m.question,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.6,
                    color: m.mastered ? sub : theme.colorScheme.onSurface,
                    decoration: m.mastered ? TextDecoration.lineThrough : null,
                    decorationColor: sub.withValues(alpha: .5),
                  ),
                ),
                if (m.reason.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(alpha: .035),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(m.reason, style: TextStyle(fontSize: 12, height: 1.6, color: sub)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteEditorSheet extends ConsumerStatefulWidget {
  const _NoteEditorSheet({this.note, required this.initialDay});
  final Note? note;
  final int initialDay;

  @override
  ConsumerState<_NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends ConsumerState<_NoteEditorSheet> {
  late final TextEditingController _ctrl = TextEditingController(text: widget.note?.content ?? '');
  late int _day = widget.note?.dayIndex ?? widget.initialDay;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) {
      setState(() => _error = '写点什么再保存');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(repositoryProvider);
      if (widget.note == null) {
        await repo.createNote(dayIndex: _day, content: text);
      } else {
        await repo.updateNote(widget.note!.id, dayIndex: _day, content: text);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.toString().replaceFirst('ApiException: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.note == null ? '新笔记' : '编辑笔记', style: theme.textTheme.titleMedium),
              const SizedBox(height: 14),
              _DayPicker(day: _day, enabled: !_saving, onChanged: (v) => setState(() => _day = v)),
              const SizedBox(height: 6),
              TextField(
                controller: _ctrl,
                autofocus: widget.note == null,
                minLines: 4,
                maxLines: 10,
                maxLength: 2000,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  hintText: '今天卡在哪了？比如：函数参数默认值的坑、for 循环边界…',
                  alignLabelWithHint: true,
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
                ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(backgroundColor: AppColors.pine),
                  child: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('保存'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MistakeEditorSheet extends ConsumerStatefulWidget {
  const _MistakeEditorSheet({this.mistake, required this.initialDay});
  final Mistake? mistake;
  final int initialDay;

  @override
  ConsumerState<_MistakeEditorSheet> createState() => _MistakeEditorSheetState();
}

class _MistakeEditorSheetState extends ConsumerState<_MistakeEditorSheet> {
  late final TextEditingController _q = TextEditingController(text: widget.mistake?.question ?? '');
  late final TextEditingController _r = TextEditingController(text: widget.mistake?.reason ?? '');
  late int _day = widget.mistake?.dayIndex ?? widget.initialDay;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _q.dispose();
    _r.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final q = _q.text.trim();
    if (q.isEmpty) {
      setState(() => _error = '写清楚卡在哪，别只写「报错」');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(repositoryProvider);
      if (widget.mistake == null) {
        await repo.createMistake(_day, q, _r.text.trim());
      } else {
        await repo.updateMistake(widget.mistake!.id, dayIndex: _day, question: q, reason: _r.text.trim());
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.toString().replaceFirst('ApiException: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.mistake == null ? '记一条错题' : '编辑错题', style: theme.textTheme.titleMedium),
              const SizedBox(height: 14),
              _DayPicker(day: _day, enabled: !_saving, onChanged: (v) => setState(() => _day = v)),
              const SizedBox(height: 8),
              TextField(
                controller: _q,
                autofocus: widget.mistake == null,
                minLines: 2,
                maxLines: 4,
                maxLength: 2000,
                decoration: const InputDecoration(
                  hintText: '卡在哪：报错信息、想不通的语法、跑不出结果的那段',
                  alignLabelWithHint: true,
                ),
              ),
              TextField(
                controller: _r,
                minLines: 2,
                maxLines: 5,
                maxLength: 2000,
                decoration: const InputDecoration(
                  hintText: '后来怎么想通的（可以先空着，搞懂了再回来补）',
                  alignLabelWithHint: true,
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
                ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(backgroundColor: AppColors.pine),
                  child: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('保存'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayPicker extends StatelessWidget {
  const _DayPicker({required this.day, required this.enabled, required this.onChanged});
  final int day;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('归属', style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
        const SizedBox(width: 12),
        DropdownButton<int>(
          value: day,
          underline: const SizedBox.shrink(),
          borderRadius: BorderRadius.circular(12),
          items: [
            for (var i = 1; i <= 14; i++) DropdownMenuItem(value: i, child: Text('第 $i 天')),
          ],
          onChanged: enabled ? (v) => onChanged(v ?? day) : null,
        ),
      ],
    );
  }
}
