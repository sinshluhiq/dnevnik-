import 'package:flutter/material.dart';

import '../glass.dart';
import '../models.dart';
import '../store.dart';

class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key});

  void _edit(BuildContext context, [Note? note]) {
    showGlassSheet(context, NoteForm(note: note));
  }

  @override
  Widget build(BuildContext context) {
    final notes = StoreScope.of(context).sortedNotes;
    return Column(children: [
      Expanded(
        child: notes.isEmpty
            ? const EmptyState(Icons.sticky_note_2_rounded, 'Заметок пока нет')
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 8),
                itemCount: notes.length,
                itemBuilder: (context, i) {
                  final note = notes[i];
                  final d = note.updated;
                  return Appear(
                    key: ValueKey(note.id),
                    index: i,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Pressable(
                        onTap: () => _edit(context, note),
                        child: Glass(
                          radius: 24,
                          blurred: false,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(children: [
                                Expanded(
                                  child: Text(
                                    note.title.isEmpty
                                        ? 'Без названия'
                                        : note.title,
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                                if (note.pinned)
                                  const Icon(Icons.push_pin_rounded, size: 18),
                              ]),
                              if (note.text.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(note.text,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis),
                                ),
                              const SizedBox(height: 8),
                              Text(
                                '${d.day.toString().padLeft(2, '0')}.'
                                '${d.month.toString().padLeft(2, '0')}.${d.year}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
      const SizedBox(height: 8),
      AccentButton(text: 'Новая заметка', onTap: () => _edit(context)),
    ]);
  }
}

class NoteForm extends StatefulWidget {
  const NoteForm({super.key, this.note});
  final Note? note;

  @override
  State<NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<NoteForm> {
  late final _title = TextEditingController(text: widget.note?.title);
  late final _text = TextEditingController(text: widget.note?.text);
  late bool _pinned = widget.note?.pinned ?? false;

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    final text = _text.text.trim();
    if (title.isNotEmpty || text.isNotEmpty) {
      StoreScope.of(context).saveNote(Note(
        id: widget.note?.id ?? newId(),
        title: title,
        text: text,
        pinned: _pinned,
        updated: DateTime.now(),
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          const Expanded(
            child: Text('Заметка',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          IconButton(
            tooltip: _pinned ? 'Открепить' : 'Закрепить',
            onPressed: () => setState(() => _pinned = !_pinned),
            icon: Icon(
                _pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined),
          ),
        ]),
        const SizedBox(height: 10),
        GlassField(_title, 'Заголовок'),
        GlassField(_text, 'Текст', lines: 5),
        AccentButton(text: 'Сохранить', onTap: _save),
        if (widget.note != null)
          TextButton(
            onPressed: () async {
              final store = StoreScope.of(context);
              final nav = Navigator.of(context);
              if (!await confirm(context, 'Удалить заметку?', 'Удалить')) return;
              store.deleteNote(widget.note!.id);
              nav.pop();
            },
            child: const Text('Удалить заметку'),
          ),
      ],
    );
  }
}
