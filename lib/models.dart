/// Данные дневника. Здесь нет Flutter — только чистый Dart.
library;

const dayShort = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб'];
const dayFull = [
  'Понедельник',
  'Вторник',
  'Среда',
  'Четверг',
  'Пятница',
  'Суббота',
];

int _lastId = 0;

String newId() {
  var id = DateTime.now().microsecondsSinceEpoch;
  if (id <= _lastId) id = _lastId + 1;
  _lastId = id;
  return '$id';
}

class Lesson {
  Lesson({
    required this.id,
    required this.day,
    required this.title,
    this.start = '',
    this.end = '',
    this.room = '',
    this.teacher = '',
    this.homework = '',
    this.done = false,
  });

  final String id;
  int day; // 0 = понедельник
  String title;
  String start; // "08:30" или пусто
  String end;
  String room;
  String teacher;
  String homework;
  bool done;

  Map<String, dynamic> toJson() => {
        'id': id,
        'day': day,
        'title': title,
        'start': start,
        'end': end,
        'room': room,
        'teacher': teacher,
        'homework': homework,
        'done': done,
      };

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        id: j['id'] as String? ?? newId(),
        day: ((j['day'] as num?)?.toInt() ?? 0).clamp(0, 5),
        title: j['title'] as String? ?? '',
        start: j['start'] as String? ?? '',
        end: j['end'] as String? ?? '',
        room: j['room'] as String? ?? '',
        teacher: j['teacher'] as String? ?? '',
        homework: j['homework'] as String? ?? '',
        done: j['done'] as bool? ?? false,
      );
}

class Note {
  Note({
    required this.id,
    required this.title,
    required this.text,
    required this.updated,
    this.pinned = false,
  });

  final String id;
  String title;
  String text;
  DateTime updated;
  bool pinned;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'text': text,
        'updated': updated.toIso8601String(),
        'pinned': pinned,
      };

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: j['id'] as String? ?? newId(),
        title: j['title'] as String? ?? '',
        text: j['text'] as String? ?? '',
        updated:
            DateTime.tryParse(j['updated'] as String? ?? '') ?? DateTime.now(),
        pinned: j['pinned'] as bool? ?? false,
      );
}

/// Сортировка по времени; уроки без времени идут в конце в порядке добавления.
List<Lesson> sortedByTime(Iterable<Lesson> source) {
  final list = source.toList();
  int key(Lesson l) {
    final parts = l.start.split(':');
    if (parts.length != 2) return 24 * 60;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    return h == null || m == null ? 24 * 60 : h * 60 + m;
  }

  list.sort((a, b) {
    final c = key(a).compareTo(key(b));
    return c != 0 ? c : a.id.compareTo(b.id);
  });
  return list;
}

class ImportResult {
  ImportResult(this.lessons, this.skipped);
  final List<Lesson> lessons;
  final List<String> skipped;
  Set<int> get days => lessons.map((l) => l.day).toSet();
}

/// Разбирает расписание, вставленное обычным текстом:
///
/// Понедельник
/// 08:30-09:15 Математика | 12 | Иванова А. П.
/// 2. Физика
ImportResult parseSchedule(String text) {
  final lessons = <Lesson>[];
  final skipped = <String>[];
  int? day;
  final time = RegExp(
    r'^([01]?\d|2[0-3])[:.]([0-5]\d)(?:\s*[-–—]\s*([01]?\d|2[0-3])[:.]([0-5]\d))?\s+',
  );
  final number = RegExp(r'^\d{1,2}[.)](?!\d)\s*');
  String clock(String h, String m) => '${h.padLeft(2, '0')}:$m';

  for (final raw in text.split('\n')) {
    var line = raw.trim();
    if (line.isEmpty) continue;

    final word = line.toLowerCase().replaceAll(RegExp(r'[:.]$'), '');
    var header = -1;
    for (var i = 0; i < dayFull.length; i++) {
      if (word == dayFull[i].toLowerCase() || word == dayShort[i].toLowerCase()) {
        header = i;
      }
    }
    if (header >= 0) {
      day = header;
      continue;
    }
    if (word == 'воскресенье' || word == 'вс') {
      day = null;
      continue;
    }
    if (day == null) {
      skipped.add(line);
      continue;
    }

    var start = '';
    var end = '';
    line = line.replaceFirst(number, '');
    final t = time.firstMatch(line);
    if (t != null) {
      start = clock(t[1]!, t[2]!);
      if (t[3] != null) end = clock(t[3]!, t[4]!);
      line = line.substring(t.end);
    }
    final parts = line.split('|').map((p) => p.trim()).toList();
    if (parts.first.isEmpty) {
      skipped.add(raw.trim());
      continue;
    }
    lessons.add(Lesson(
      id: newId(),
      day: day,
      title: parts.first,
      start: start,
      end: end,
      room: parts.length > 1 ? parts[1] : '',
      teacher: parts.length > 2 ? parts[2] : '',
    ));
  }
  return ImportResult(lessons, skipped);
}
