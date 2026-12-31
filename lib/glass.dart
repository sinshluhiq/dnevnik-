/// Общие «стеклянные» элементы интерфейса.
library;

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'store.dart';

/// Длительность анимации с учётом настроек приложения и системы.
Duration motion(BuildContext context, [int ms = 380]) {
  final off = !StoreScope.of(context).animations ||
      MediaQuery.of(context).disableAnimations;
  return off ? Duration.zero : Duration(milliseconds: ms);
}

const spring = Cubic(0.2, 0.9, 0.25, 1.08);
const smooth = Cubic(0.22, 1, 0.36, 1);

bool isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Размытый фон + полупрозрачная заливка + блик по краю.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding = EdgeInsets.zero,
    this.blurred = true,
    this.tint,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// Для карточек внутри окна размытие не нужно: окно уже размыто,
  /// а лишние BackdropFilter тормозят слабые телефоны.
  final bool blurred;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final sigma = StoreScope.of(context).blur;
    final base = tint ?? Colors.white;
    final shape = BorderRadius.circular(radius);

    Widget body = CustomPaint(
      foregroundPainter: _RimPainter(radius, dark),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              base.withValues(alpha: dark ? 0.13 : 0.62),
              base.withValues(alpha: dark ? 0.05 : 0.34),
            ],
          ),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );

    if (blurred && sigma > 0) {
      body = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: body,
      );
    }
    return ClipRRect(borderRadius: shape, child: body);
  }
}

class _RimPainter extends CustomPainter {
  _RimPainter(this.radius, this.dark);
  final double radius;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final strong = Colors.white.withValues(alpha: dark ? 0.42 : 0.95);
    final weak = Colors.white.withValues(alpha: dark ? 0.05 : 0.25);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.6), Radius.circular(radius)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [strong, weak, weak, strong.withValues(alpha: 0.3)],
          stops: const [0, 0.35, 0.65, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.radius != radius || old.dark != dark;
}

/// Элемент слегка «проминается» под пальцем.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.label,
  });

  final Widget child;
  final VoidCallback onTap;
  final String? label;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _down ? 0.95 : 1,
          duration: motion(context, 160),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Переключатель с «перетекающей» каплей. Используется для вкладок и дней.
class LiquidSegments extends StatelessWidget {
  const LiquidSegments({
    super.key,
    required this.count,
    required this.index,
    required this.onChanged,
    required this.itemBuilder,
    this.height = 48,
  });

  final int count;
  final int index;
  final ValueChanged<int> onChanged;
  final Widget Function(BuildContext context, int i, Color color) itemBuilder;
  final double height;

  @override
  Widget build(BuildContext context) {
    final accent = StoreScope.of(context).accentColor;
    final idle = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65);
    return Glass(
      radius: height,
      blurred: false,
      padding: const EdgeInsets.all(4),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth / count;
          return Stack(children: [
            AnimatedPositioned(
              duration: motion(context, 460),
              curve: spring,
              left: w * index,
              width: w,
              top: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(height),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color.lerp(accent, Colors.white, 0.25)!, accent],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.45),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
            Row(children: [
              for (var i = 0; i < count; i++)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    child: Pressable(
                      onTap: () => onChanged(i),
                      child: Center(
                        child: itemBuilder(
                            context, i, i == index ? Colors.white : idle),
                      ),
                    ),
                  ),
                ),
            ]),
          ]);
        }),
      ),
    );
  }
}

/// Плавное появление со сдвигом снизу.
class Appear extends StatelessWidget {
  const Appear({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    final delay = index.clamp(0, 8) * 45;
    final total = motion(context, 420 + delay);
    if (total == Duration.zero) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(delay / (420 + delay), 1, curve: smooth),
      child: child,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - v)),
          child: child,
        ),
      ),
    );
  }
}

class AccentButton extends StatelessWidget {
  const AccentButton({super.key, required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: StoreScope.of(context).accentColor,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class GlassField extends StatelessWidget {
  const GlassField(
    this.controller,
    this.label, {
    super.key,
    this.lines = 1,
    this.keyboard,
  });

  final TextEditingController controller;
  final String label;
  final int lines;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 5,
        keyboardType: keyboard,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: true,
          filled: true,
          fillColor: Colors.white.withValues(alpha: isDark(context) ? 0.07 : 0.5),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

/// Стеклянная шторка снизу для форм.
Future<T?> showGlassSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.25),
    sheetAnimationStyle: AnimationStyle(
      duration: motion(context, 450),
      reverseDuration: motion(context, 260),
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(
          10, 10, 10, 10 + MediaQuery.of(context).viewInsets.bottom),
      child: Glass(
        radius: 34,
        tint: isDark(context) ? const Color(0xFF8E96B8) : Colors.white,
        child: Material(
          type: MaterialType.transparency,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ),
      ),
    ),
  );
}

Future<bool> confirm(BuildContext context, String question, String yes) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      content: Text(question, style: const TextStyle(fontSize: 16)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return ok ?? false;
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.text, {super.key});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 48, color: color),
          const SizedBox(height: 12),
          Text(text,
              textAlign: TextAlign.center, style: TextStyle(color: color)),
        ]),
      ),
    );
  }
}
