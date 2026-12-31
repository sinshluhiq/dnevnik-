import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

const accents = [
  Color(0xFF5B8CFF),
  Color(0xFF9B6BFF),
  Color(0xFFFF6B9A),
  Color(0xFFFF8A3D),
  Color(0xFF22B8A7),
];

/// Всё состояние приложения и сохранение на телефоне.
class Store extends ChangeNotifier {
  Store(this._prefs) {
    _load();
  }

  static const _key = 'dnevnik_v1';
  final SharedPreferences _prefs;

  List<Lesson> lessons = [];
  List<Note> notes = [];
  ThemeMode themeMode = ThemeMode.system;
  int accent = 0;
  double blur = 24;
  bool animations = true;

  Color get accentColor => accents[accent];

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      _apply(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Не затираем повреждённые данные: откладываем копию.
      _prefs.setString('${_key}_broken', raw);
    }
  }

  /// Сначала разбирает всё, потом присваивает: при ошибке ничего не меняется.
  void _apply(Map<String, dynamic> j) {
    if (j['lessons'] is! List || j['notes'] is! List) {
      throw const FormatException('Это не копия дневника');
    }
    final newLessons = (j['lessons'] as List)
        .map((e) => Lesson.fromJson(e as Map<String, dynamic>))
        .toList();
    final newNotes = (j['notes'] as List)
        .map((e) => Note.fromJson(e as Map<String, dynamic>))
        .toList();
    final s = j['settings'] as Map<String, dynamic>? ?? {};
    final mode = (s['theme'] as num?)?.toInt() ?? 0;

    lessons = newLessons;
    notes = newNotes;
    themeMode = ThemeMode.values[mode.clamp(0, ThemeMode.values.length - 1)];
    accent = ((s['accent'] as num?)?.toInt() ?? 0).clamp(0, accents.length - 1);
    blur = ((s['blur'] as num?)?.toDouble() ?? 24).clamp(0, 40);
    animations = s['animations'] as bool? ?? true;
  }

  String exportJson() => jsonEncode({
        'lessons': lessons.map((l) => l.toJson()).toList(),
        'notes': notes.map((n) => n.toJson()).toList(),
        'settings': {
          'theme': themeMode.index,
          'accent': accent,
          'blur': blur,
          'animations': animations,
        },
      });

  bool importJson(String raw) {
    try {
      _apply(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return false;
    }
    _changed();
    return true;
  }

  void _changed() {
    notifyListeners();
    _prefs.setString(_key, exportJson());
  }

  List<Lesson> lessonsOf(int day) =>
      sortedByTime(lessons.where((l) => l.day == day));

  void saveLesson(Lesson lesson) {
    final i = lessons.indexWhere((l) => l.id == lesson.id);
    i < 0 ? lessons.add(lesson) : lessons[i] = lesson;
    _changed();
  }

  void deleteLesson(String id) {
    lessons.removeWhere((l) => l.id == id);
    _changed();
  }

  void toggleDone(Lesson lesson) {
    lesson.done = !lesson.done;
    _changed();
  }

  /// Заменяет уроки только в тех днях, которые есть в тексте.
  void applyImport(ImportResult result) {
    lessons.removeWhere((l) => result.days.contains(l.day));
    lessons.addAll(result.lessons);
    _changed();
  }

  List<Note> get sortedNotes => [...notes]..sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updated.compareTo(a.updated);
    });

  void saveNote(Note note) {
    final i = notes.indexWhere((n) => n.id == note.id);
    i < 0 ? notes.add(note) : notes[i] = note;
    _changed();
  }

  void deleteNote(String id) {
    notes.removeWhere((n) => n.id == id);
    _changed();
  }

  void updateSettings({
    ThemeMode? themeMode,
    int? accent,
    double? blur,
    bool? animations,
  }) {
    this.themeMode = themeMode ?? this.themeMode;
    this.accent = accent ?? this.accent;
    this.blur = blur ?? this.blur;
    this.animations = animations ?? this.animations;
    _changed();
  }

  void clearAll() {
    lessons.clear();
    notes.clear();
    _changed();
  }
}

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child})
      : super(notifier: store);

  static Store of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
