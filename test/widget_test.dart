import 'package:dnevnik/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('расписание читается из обычного текста', () {
    final r = parseSchedule(
        'Понедельник:\n8.30-9.15 Математика | 12\n2) Физика\nвт\n09:25 Химия');
    expect(r.lessons.length, 3);
    expect(r.lessons.first.start, '08:30');
    expect(r.lessons.first.end, '09:15');
    expect(r.lessons.first.title, 'Математика');
    expect(r.lessons[1].title, 'Физика');
    expect(r.days, {0, 1});
  });
}
