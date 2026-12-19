// Ortak görsel parçalar.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'util.dart';

const cRed = Color(0xFFE6261F);
const cBlue = Color(0xFF0A5CFF);
const cAmber = Color(0xFFFFB400);
const cGreen = Color(0xFF00A05A);
const cPurple = Color(0xFF7A4FD6);

class Pal {
  final Color bg, ink, mut, ln, card, top;
  const Pal(this.bg, this.ink, this.mut, this.ln, this.card, this.top);
  static const light = Pal(Color(0xFFFFFFFF), Color(0xFF111318), Color(0xFF5B6270), Color(0xFFE4E6EA), Color(0xFFF4F5F7), Color(0xFF111318));
  static const dark = Pal(Color(0xFF0E1116), Color(0xFFF1F2F4), Color(0xFF9AA2AF), Color(0xFF272C36), Color(0xFF171B23), Color(0xFF05070A));
  static Pal of(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? dark : light;
}

const tabular = [FontFeature.tabularFigures()];

TextStyle bigNum(BuildContext c) =>
    TextStyle(fontSize: MediaQuery.of(c).size.width < 600 ? 40 : 52, fontWeight: FontWeight.w800, height: 1.05, letterSpacing: -1, fontFeatures: tabular);

class Small extends StatelessWidget {
  final String t;
  final Color? color;
  final FontWeight? w;
  const Small(this.t, {super.key, this.color, this.w});
  @override
  Widget build(BuildContext c) => Text(t, style: TextStyle(fontSize: 13, color: color ?? Pal.of(c).mut, fontWeight: w));
}

/// Başlıklı bölüm (alt çizgili).
class Sec extends StatelessWidget {
  final String? title;
  final String? note;
  final Widget? trailing;
  final List<Widget> children;
  final bool hero;
  const Sec({super.key, this.title, this.note, this.trailing, required this.children, this.hero = false});
  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    return Container(
      padding: EdgeInsets.fromLTRB(0, hero ? 26 : 22, 0, 22),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.ln))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(title!, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.15)),
                if (note != null) Text(note!, style: TextStyle(fontSize: 14, color: p.mut)),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ...children,
      ]),
    );
  }
}

class Dot extends StatelessWidget {
  final Color color;
  final double size;
  const Dot(this.color, {super.key, this.size = 12});
  @override
  Widget build(BuildContext c) => Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

class Bar extends StatelessWidget {
  final double pct;
  final Color color;
  final double h;
  final Color? bg;
  const Bar(this.pct, this.color, {super.key, this.h = 10, this.bg});
  @override
  Widget build(BuildContext c) {
    final v = (pct.isFinite ? pct : 0).clamp(0, 100) / 100;
    return ClipRRect(
      borderRadius: BorderRadius.circular(h / 2),
      child: Container(
        height: h,
        color: bg ?? Pal.of(c).ln,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: v.toDouble(),
          child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(h / 2))),
        ),
      ),
    );
  }
}

/// İsim, tutar, çubuk ve alt not.
class BarRow extends StatelessWidget {
  final String name;
  final Color color;
  final double amt, pct;
  final Widget? sub;
  final String? amtText;
  final VoidCallback? onTap;
  const BarRow(this.name, this.color, this.amt, this.pct, {super.key, this.sub, this.amtText, this.onTap});
  @override
  Widget build(BuildContext c) {
    final w = Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Dot(color),
          const SizedBox(width: 8),
          Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 10),
          Text(amtText ?? tl(amt), style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular)),
        ]),
        const SizedBox(height: 6),
        Bar(pct, color),
        if (sub != null) Padding(padding: const EdgeInsets.only(top: 3), child: sub!),
      ]),
    );
    return onTap == null ? w : InkWell(onTap: onTap, borderRadius: BorderRadius.circular(8), child: w);
  }
}

/// Oranlara bölünmüş yatay şerit.
class Metro extends StatelessWidget {
  final List<(double, Color)> parts;
  final double h;
  const Metro(this.parts, {super.key, this.h = 22});
  @override
  Widget build(BuildContext c) {
    final ps = parts.where((p) => p.$1 > 0).toList();
    final tot = ps.fold(0.0, (a, p) => a + p.$1);
    return ClipRRect(
      borderRadius: BorderRadius.circular(h / 2),
      child: SizedBox(
        height: h,
        child: tot <= 0
            ? Container(color: Pal.of(c).ln)
            : Row(children: [
                for (var i = 0; i < ps.length; i++) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(flex: math.max(1, (ps[i].$1 / tot * 1000).round()), child: Container(color: ps[i].$2)),
                ]
              ]),
      ),
    );
  }
}

class Legend extends StatelessWidget {
  final List<(String, Color)> items;
  const Legend(this.items, {super.key});
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Wrap(spacing: 14, runSpacing: 6, children: [
          for (final i in items)
            Row(mainAxisSize: MainAxisSize.min, children: [Dot(i.$2, size: 10), const SizedBox(width: 6), Text(i.$1, style: const TextStyle(fontSize: 14))])
        ]),
      );
}

class Kpi {
  final String label, value;
  final String? sub;
  final Color? subColor;
  const Kpi(this.label, this.value, [this.sub, this.subColor]);
}

class Kpis extends StatelessWidget {
  final List<Kpi> items;
  final Color? bg;
  final double minW;
  const Kpis(this.items, {super.key, this.bg, this.minW = 170});
  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    return LayoutBuilder(builder: (c, cs) {
      final cols = math.max(1, math.min(items.length, (cs.maxWidth / minW).floor()));
      final w = (cs.maxWidth - (cols - 1) * 10) / cols;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final k in items)
          Container(
            width: w,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(color: bg ?? p.card, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Small(k.label),
              const SizedBox(height: 2),
              Text(k.value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.2, fontFeatures: tabular)),
              if (k.sub != null) Small(k.sub!, color: k.subColor),
            ]),
          )
      ]);
    });
  }
}

class Empty extends StatelessWidget {
  final String t;
  const Empty(this.t, {super.key});
  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(14)),
      child: Text(t, style: TextStyle(color: p.mut)),
    );
  }
}

/// Önceki döneme göre değişim satırı.
Widget changeLine(BuildContext c, double a, double b, String prevName, String prevWord) {
  final p = Pal.of(c);
  if (b <= 0) return Text('$prevName kayıt yok', style: TextStyle(color: p.mut, fontSize: 15));
  final v = (a - b) / b * 100;
  return Text.rich(TextSpan(style: TextStyle(color: p.mut, fontSize: 15), children: [
    TextSpan(text: '${v > 0 ? '▲' : '▼'} %${v.abs().toStringAsFixed(0)}', style: TextStyle(color: v > 0 ? cRed : cGreen, fontWeight: FontWeight.w700)),
    TextSpan(text: ' $prevWord göre (${tl(b)})'),
  ]));
}

ButtonStyle btnStyle(BuildContext c, {bool primary = false, bool danger = false, bool dark = false}) {
  final p = Pal.of(c);
  return ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 18)),
    shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    side: WidgetStatePropertyAll(BorderSide(color: primary ? cBlue : (dark ? p.ink : p.ln), width: 1.5)),
    backgroundColor: WidgetStatePropertyAll(primary ? cBlue : (dark ? p.ink : Colors.transparent)),
    foregroundColor: WidgetStatePropertyAll(primary
        ? Colors.white
        : danger
            ? cRed
            : (dark ? p.bg : p.ink)),
    textStyle: const WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
  );
}

class Btn extends StatelessWidget {
  final String t;
  final VoidCallback? onTap;
  final bool primary, danger, wide;
  const Btn(this.t, this.onTap, {super.key, this.primary = false, this.danger = false, this.wide = false});
  @override
  Widget build(BuildContext c) {
    final b = OutlinedButton(onPressed: onTap, style: btnStyle(c, primary: primary, danger: danger), child: Text(t));
    return wide ? Padding(padding: const EdgeInsets.only(top: 14), child: SizedBox(width: double.infinity, child: b)) : b;
  }
}

/// Liste satırı (hareket).
class TxRow extends StatelessWidget {
  final Color color;
  final String title, sub, amount;
  final VoidCallback? onTap;
  const TxRow({super.key, required this.color, required this.title, required this.sub, required this.amount, this.onTap});
  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.ln))),
        child: Row(children: [
          Dot(color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
              Small(sub),
            ]),
          ),
          const SizedBox(width: 10),
          Text(amount, style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular)),
        ]),
      ),
    );
  }
}

/// Küçük sütun grafiği (son aylar).
class Cols extends StatelessWidget {
  final List<double> vals;
  final List<String> labels;
  final Color color;
  final int? on;
  final double h;
  const Cols(this.vals, this.labels, this.color, {super.key, this.on, this.h = 70});
  @override
  Widget build(BuildContext c) {
    final mx = vals.fold(0.0, math.max);
    return SizedBox(
      height: h + 28,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < vals.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Tooltip(
              message: tl(vals[i]),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Container(
                  height: math.max(2, mx > 0 ? vals[i] / mx * h : 2),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: (on ?? vals.length - 1) == i ? 1 : 0.45),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ),
                const SizedBox(height: 4),
                Small(labels[i]),
              ]),
            ),
          ),
        ]
      ]),
    );
  }
}

/// Halka grafik.
class Donut extends StatelessWidget {
  final List<(double, Color)> parts;
  final double size;
  final Widget? center;
  const Donut(this.parts, {super.key, this.size = 200, this.center});
  @override
  Widget build(BuildContext c) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _DonutPainter(parts, Pal.of(c).ln),
          child: Center(child: center),
        ),
      );
}

class _DonutPainter extends CustomPainter {
  final List<(double, Color)> parts;
  final Color empty;
  _DonutPainter(this.parts, this.empty);
  @override
  void paint(Canvas canvas, Size s) {
    final stroke = s.width * 0.16;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, s.width - stroke, s.height - stroke);
    final tot = parts.fold(0.0, (a, p) => a + (p.$1 > 0 ? p.$1 : 0));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    if (tot <= 0) {
      canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = empty);
      return;
    }
    final gap = parts.where((p) => p.$1 > 0).length > 1 ? 0.025 : 0.0;
    var a = -math.pi / 2;
    for (final p in parts) {
      if (p.$1 <= 0) continue;
      final sw = p.$1 / tot * math.pi * 2;
      canvas.drawArc(rect, a + gap / 2, math.max(0.001, sw - gap), false, paint..color = p.$2);
      a += sw;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter o) => true;
}

/// Kart görünümlü kutu (sol renk şeritli).
class CardBox extends StatelessWidget {
  final Color color;
  final Widget child;
  final bool topBorder;
  const CardBox({super.key, required this.color, required this.child, this.topBorder = false});
  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: topBorder
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(height: 6, color: color),
              Padding(padding: const EdgeInsets.all(14), child: child),
            ])
          : Stack(children: [
              Padding(padding: const EdgeInsets.fromLTRB(24, 16, 16, 16), child: child),
              Positioned(left: 0, top: 0, bottom: 0, width: 8, child: Container(color: color)),
            ]),
    );
  }
}

/// Içerik genişliğini sınırlayan, kaydırılabilir sayfa.
class PageBody extends StatelessWidget {
  final List<Widget> children;
  const PageBody(this.children, {super.key});
  @override
  Widget build(BuildContext c) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(MediaQuery.of(c).size.width < 600 ? 14 : 24, 0, MediaQuery.of(c).size.width < 600 ? 14 : 24, 110),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      );
}

/// Grid: en az [minW] genişlikte sütunlar.
class Grid extends StatelessWidget {
  final List<Widget> children;
  final double minW, gap;
  const Grid(this.children, {super.key, this.minW = 260, this.gap = 12});
  @override
  Widget build(BuildContext c) => LayoutBuilder(builder: (c, cs) {
        final cols = math.max(1, (cs.maxWidth / minW).floor());
        final w = (cs.maxWidth - (cols - 1) * gap) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final ch in children) SizedBox(width: w, child: ch)]);
      });
}
