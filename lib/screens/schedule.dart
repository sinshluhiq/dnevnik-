import 'package:flutter/material.dart';

import '../glass.dart';
import '../models.dart';
import '../store.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  // В воскресенье показываем понедельник.
  int _day = DateTime.now().weekday == DateTime.sunday
      ? 0
      : DateTime.now().weekday - 1;

  void _edit([Lesson? lesson]) {
    showGlassSheet(context, LessonForm(day: _day, lesson: lesson));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final lessons = store.lessonsOf(_day);

    return Column(children: [
      LiquidSegments(
        count: dayShort.length,
        index: _day,
        height: 40,
        onChanged: (i) => setState(() => _day = i),
        itemBuilder: (_, i, color) => Text(
          dayShort[i],
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: AnimatedSwitcher(
          duration: motion(context, 300),
          switchInCurve: smooth,
          child: lessons.isEmpty
              ? EmptyState(
                  Icons.event_note_rounded,
                  '${dayFull[_day]}: уроков пока нет.\n'
                  'Добавьте урок или вставьте всё расписание\n'
                  'текстом в настройках.',
                  key: ValueKey('empty$_day'),
                )
              : ListView.builder(
                  key: ValueKey(_day),
                  padding: const EdgeInsets.only(bottom: 8),
                  itemCount: lessons.length,
                  itemBuilder: (context, i) => Appear(
                    key: ValueKey(lessons[i].id),
                    index: i,
                    child: _LessonCard(
                      lesson: lessons[i],
                      number: i + 1,
                      onTap: () => _edit(lessons[i]),
                    ),
                  ),
                ),
        ),
      ),
      const SizedBox(height: 8),
      AccentButton(text: 'Добавить урок', onTap: _edit),
    ]);
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.lesson,
    required this.number,
    required this.onTap,
  });

  final Lesson lesson;
  final int number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);
    final info = [
      if (lesson.start.isNotEmpty)
        lesson.end.isEmpty ? lesson.start : '${lesson.start} – ${lesson.end}',
      if (lesson.room.isNotEmpty) 'каб. ${lesson.room}',
      if (lesson.teacher.isNotEmpty) lesson.teacher,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Pressable(
        onTap: onTap,
        child: Glass(
          radius: 24,
          blurred: false,
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: store.accentColor.withValues(alpha: 0.18),
              child: Text('$number',
                  style: TextStyle(
                      color: store.accentColor, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lesson.title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  if (info.isNotEmpty)
                    Text(info, style: TextStyle(color: muted, fontSize: 13)),
                  if (lesson.homework.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: AnimatedDefaultTextStyle(
                        duration: motion(context, 250),
                        style: DefaultTextStyle.of(context).style.copyWith(
                              color: lesson.done ? muted : null,
                              decoration: lesson.done
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                        child: Text('ДЗ: ${lesson.homework}'),
                      ),
                    ),
                ],
              ),
            ),
            if (lesson.homework.isNotEmpty)
              IconButton(
                tooltip: lesson.done ? 'Не сделано' : 'Сделано',
                onPressed: () => store.toggleDone(lesson),
                icon: AnimatedSwitcher(
                  duration: motion(context, 250),
                  transitionBuilder: (child, a) =>
                      ScaleTransition(scale: a, child: child),
                  child: Icon(
                    lesson.done
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    key: ValueKey(lesson.done),
                    color: lesson.done ? store.accentColor : muted,
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class LessonForm extends StatefulWidget {
  const LessonForm({super.key, required this.day, this.lesson});
  final int day;
  final Lesson? lesson;

  @override
  State<LessonForm> createState() => _LessonFormState();
}

class _LessonFormState extends State<LessonForm> {
  late final _title = TextEditingController(text: widget.lesson?.title);
  late final _room = TextEditingController(text: widget.lesson?.room);
  late final _teacher = TextEditingController(text: widget.lesson?.teacher);
  late final _homework = TextEditingController(text: widget.lesson?.homework);
  late String _start = widget.lesson?.start ?? '';
  late String _end = widget.lesson?.end ?? '';
  String? _error;

  @override
  void dispose() {
    for (final c in [_title, _room, _teacher, _homework]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(bool isStart) async {
    final parts = (isStart ? _start : _end).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: parts.length == 2
          ? TimeOfDay(
              hour: int.tryParse(parts[0]) ?? 8,
              minute: int.tryParse(parts[1]) ?? 30)
          : const TimeOfDay(hour: 8, minute: 30),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final text = '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';
    setState(() => isStart ? _start = text : _end = text);
  }

  void _save() {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Введите название урока');
      return;
    }
    final old = widget.lesson;
    final homework = _homework.text.trim();
    StoreScope.of(context).saveLesson(Lesson(
      id: old?.id ?? newId(),
      day: widget.day,
      title: _title.text.trim(),
      start: _start,
      end: _end,
      room: _room.text.trim(),
      teacher: _teacher.text.trim(),
      homework: homework,
      // Новое задание снова считается несделанным.
      done: old != null && old.homework == homework && old.done,
    ));
    Navigator.pop(context);
  }

  Widget _timeButton(String label, String value, bool isStart) => Expanded(
        child: OutlinedButton(
          onPressed: () => _pick(isStart),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          child: Text(value.isEmpty ? label : '$label $value'),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${widget.lesson == null ? 'Новый урок' : 'Урок'} · ${dayFull[widget.day]}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        GlassField(_title, 'Предмет'),
        Row(children: [
          _timeButton('Начало', _start, true),
          const SizedBox(width: 10),
          _timeButton('Конец', _end, false),
        ]),
        const SizedBox(height: 10),
        GlassField(_room, 'Кабинет'),
        GlassField(_teacher, 'Учитель'),
        GlassField(_homework, 'Домашнее задание', lines: 2),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        AccentButton(text: 'Сохранить', onTap: _save),
        if (widget.lesson != null)
          TextButton(
            onPressed: () async {
              final store = StoreScope.of(context);
              final nav = Navigator.of(context);
              if (!await confirm(context, 'Удалить урок?', 'Удалить')) return;
              store.deleteLesson(widget.lesson!.id);
              nav.pop();
            },
            child: const Text('Удалить урок'),
          ),
      ],
    );
  }
}
