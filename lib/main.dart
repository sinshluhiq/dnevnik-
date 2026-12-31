import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'glass.dart';
import 'screens/notes.dart';
import 'screens/schedule.dart';
import 'screens/settings.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final store = Store(await SharedPreferences.getInstance());
  runApp(StoreScope(store: store, child: const DiaryApp()));
}

class DiaryApp extends StatelessWidget {
  const DiaryApp({super.key});

  ThemeData _theme(Brightness b, Color seed) => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: b),
      );

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return MaterialApp(
      title: 'Дневник',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: _theme(Brightness.light, store.accentColor),
      darkTheme: _theme(Brightness.dark, store.accentColor),
      themeMode: store.themeMode,
      home: const Home(),
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _tab = 0;

  static const _titles = ['Расписание', 'Заметки', 'Настройки'];
  static const _icons = [
    Icons.calendar_month_rounded,
    Icons.sticky_note_2_rounded,
    Icons.tune_rounded,
  ];
  static const _pages = [ScheduleScreen(), NotesScreen(), SettingsScreen()];

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Stack(children: [
          const Positioned.fill(child: AuroraBackground()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  // Само «плавающее окно».
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(40),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: dark ? 0.45 : 0.16),
                          blurRadius: 40,
                          spreadRadius: -6,
                          offset: const Offset(0, 20),
                          // Тень только снаружи, чтобы не мутить стекло.
                          blurStyle: BlurStyle.outer,
                        ),
                      ],
                    ),
                    child: Glass(
                      radius: 40,
                      padding: const EdgeInsets.all(14),
                      child: Column(children: [
                        _Header(title: _titles[_tab]),
                        const SizedBox(height: 12),
                        Expanded(child: _page(context)),
                        const SizedBox(height: 10),
                        LiquidSegments(
                          count: 3,
                          index: _tab,
                          height: 56,
                          onChanged: (i) => setState(() => _tab = i),
                          itemBuilder: (_, i, color) => Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_icons[i], color: color, size: 22),
                              FittedBox(
                                child: Text(_titles[i],
                                    style: TextStyle(
                                        color: color,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _page(BuildContext context) => AnimatedSwitcher(
        duration: motion(context),
        switchInCurve: smooth,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
                .animate(a),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(_tab), child: _pages[_tab]),
      );
}

class _Header extends StatelessWidget {
  const _Header({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date = MaterialLocalizations.of(context).formatMediumDate(now);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(children: [
        Expanded(
          child: AnimatedSwitcher(
            duration: motion(context, 250),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.centerLeft,
              children: [...previous, if (current != null) current],
            ),
            child: Text(title,
                key: ValueKey(title),
                maxLines: 1,
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w800)),
          ),
        ),
        Text(date, style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
}

/// Медленно плывущие цветные пятна: без них стеклу нечего размывать.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key});

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motion(context) == Duration.zero) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _AuroraPainter(
          _controller,
          StoreScope.of(context).accentColor,
          isDark(context),
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.time, this.accent, this.dark) : super(repaint: time);
  final Animation<double> time;
  final Color accent;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(
        dark ? const Color(0xFF0C0E18) : const Color(0xFFEEF0F8),
        BlendMode.src);
    final hue = HSLColor.fromColor(accent);
    final t = time.value * 2 * pi;
    const spots = [
      (0.15, 0.12, 0.75, 0.0),
      (0.95, 0.40, 0.65, 70.0),
      (0.20, 0.90, 0.80, -60.0),
    ];
    for (var i = 0; i < spots.length; i++) {
      final (x, y, r, shift) = spots[i];
      final center = Offset(
        size.width * x + cos(t + i * 2) * 40,
        size.height * y + sin(t + i * 2) * 60,
      );
      final radius = size.width * r;
      final color = hue.withHue((hue.hue + shift) % 360).toColor();
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [
            color.withValues(alpha: dark ? 0.55 : 0.65),
            color.withValues(alpha: 0),
          ]).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.accent != accent || old.dark != dark;
}
