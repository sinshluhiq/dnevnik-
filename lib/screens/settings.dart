import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../glass.dart';
import '../models.dart';
import '../store.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    const themes = [ThemeMode.system, ThemeMode.light, ThemeMode.dark];
    const names = ['Авто', 'Светлая', 'Тёмная'];

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Section('Оформление', [
          LiquidSegments(
            count: 3,
            index: themes.indexOf(store.themeMode),
            height: 40,
            onChanged: (i) => store.updateSettings(themeMode: themes[i]),
            itemBuilder: (_, i, color) => Text(names[i],
                style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            for (var i = 0; i < accents.length; i++)
              Pressable(
                label: 'Цвет ${i + 1}',
                onTap: () => store.updateSettings(accent: i),
                child: AnimatedContainer(
                  duration: motion(context, 250),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accents[i],
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: store.accent == i ? 4 : 0,
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 14),
          const Text('Размытие стекла'),
          Slider(
            value: store.blur,
            max: 40,
            activeColor: store.accentColor,
            onChanged: (v) => store.updateSettings(blur: v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Анимации'),
            value: store.animations,
            activeTrackColor: store.accentColor,
            onChanged: (v) => store.updateSettings(animations: v),
          ),
        ]),
        _Section('Мои данные', [
          _Action(Icons.playlist_add_rounded, 'Импорт расписания текстом',
              () => showGlassSheet(context, const _TextImport())),
          _Action(Icons.copy_rounded, 'Скопировать резервную копию', () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(ClipboardData(text: store.exportJson()));
            messenger.showSnackBar(const SnackBar(
                content: Text('Копия в буфере. Сохраните её, например, '
                    'в «Избранном» мессенджера.')));
          }),
          _Action(Icons.restore_rounded, 'Восстановить из копии',
              () => showGlassSheet(context, const _Restore())),
          _Action(Icons.delete_outline_rounded, 'Удалить уроки и заметки',
              () async {
            if (await confirm(
                context, 'Удалить все уроки и заметки?', 'Удалить')) {
              store.clearAll();
            }
          }),
        ]),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Glass(
          radius: 26,
          blurred: false,
          padding: const EdgeInsets.all(16),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                ...children,
              ],
            ),
          ),
        ),
      );
}

class _Action extends StatelessWidget {
  const _Action(this.icon, this.text, this.onTap);
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(children: [
            Icon(icon, color: StoreScope.of(context).accentColor),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
            const Icon(Icons.chevron_right_rounded),
          ]),
        ),
      );
}

class _TextImport extends StatefulWidget {
  const _TextImport();

  @override
  State<_TextImport> createState() => _TextImportState();
}

class _TextImportState extends State<_TextImport> {
  final _text = TextEditingController();
  String? _message;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    final result = parseSchedule(_text.text);
    if (result.lessons.isEmpty) {
      setState(() => _message =
          'Уроки не найдены. Сначала напишите день недели, потом уроки.');
      return;
    }
    final store = StoreScope.of(context);
    final nav = Navigator.of(context);
    final days = (result.days.toList()..sort()).map((d) => dayShort[d]);
    final skipped = result.skipped.isEmpty
        ? ''
        : '\n\nНе распознаны строки:\n${result.skipped.take(5).join('\n')}';
    final ok = await confirm(
      context,
      'Найдено уроков: ${result.lessons.length}. Уроки за ${days.join(', ')} '
      'будут заменены.$skipped',
      'Импортировать',
    );
    if (!ok) return;
    store.applyImport(result);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Импорт расписания',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Text(
          'Понедельник\n'
          '08:30-09:15 Математика | 12 | Иванова\n'
          '09:25-10:10 Физика | 7\n'
          'Вторник\n'
          'История',
        ),
        const SizedBox(height: 12),
        GlassField(_text, 'Вставьте расписание сюда',
            lines: 6, keyboard: TextInputType.multiline),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_message!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        AccentButton(text: 'Проверить и импортировать', onTap: _import),
      ],
    );
  }
}

class _Restore extends StatefulWidget {
  const _Restore();

  @override
  State<_Restore> createState() => _RestoreState();
}

class _RestoreState extends State<_Restore> {
  final _text = TextEditingController();
  bool _failed = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    final store = StoreScope.of(context);
    final nav = Navigator.of(context);
    final ok = await confirm(
        context, 'Текущие данные будут заменены данными из копии.', 'Заменить');
    if (!ok || !mounted) return;
    if (store.importJson(_text.text.trim())) {
      nav.pop();
    } else {
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Восстановление',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        GlassField(_text, 'Вставьте резервную копию', lines: 5),
        if (_failed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Это не похоже на копию дневника.',
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        AccentButton(text: 'Восстановить', onTap: _restore),
      ],
    );
  }
}
