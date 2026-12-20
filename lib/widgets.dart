// Ortak görsel parçalar.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'util.dart';

const cRed = Color(0xFFE5484D);
const cBlue = Color(0xFF2F6FED);
const cAmber = Color(0xFFF5A524);
const cGreen = Color(0xFF12A150);
const cPurple = Color(0xFF7C5CFC);

/// Hane marka renkleri (logodaki yeşil ve hardal).
const cBrand = Color(0xFF0E6A4C);
const cBrandDeep = Color(0xFF073A2B);
const cBrandSoft = Color(0xFF1C8A66);
const cMustard = Color(0xFFF4A51C);

/// Üst bölüm ve öne çıkan kartlar için degrade.
const brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF062F23), Color(0xFF0B5540), Color(0xFF128060)],
  stops: [0, .55, 1],
);

class Pal {
  /// bg: sayfa zemini · surf: bölüm kartları · card: kart içindeki ikincil kutular.
  final Color bg, ink, mut, ln, card, top, surf, shadow;
  const Pal(this.bg, this.ink, this.mut, this.ln, this.card, this.top, this.surf, this.shadow);
  static const light =
      Pal(Color(0xFFF2F4F7), Color(0xFF0F1A16), Color(0xFF667085), Color(0xFFE6E9EE), Color(0xFFF5F7F9), cBrandDeep, Color(0xFFFFFFFF), Color(0x14101828));
  static const dark = Pal(
      Color(0xFF0A0E12), Color(0xFFF1F3F5), Color(0xFF98A2B3), Color(0xFF242C36), Color(0xFF1B222B), Color(0xFF052A1F), Color(0xFF131920), Color(0x66000000));
  static Pal of(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? dark : light;

  List<BoxShadow> get soft => [
        BoxShadow(color: shadow, blurRadius: 24, offset: const Offset(0, 8), spreadRadius: -6),
        BoxShadow(color: shadow.withValues(alpha: shadow.a * .6), blurRadius: 3, offset: const Offset(0, 1)),
      ];
}

const tabular = [FontFeature.tabularFigures()];

bool isPhone(BuildContext c) => MediaQuery.of(c).size.width < 600;

TextStyle bigNum(BuildContext c) =>
    TextStyle(fontSize: isPhone(c) ? 36 : 48, fontWeight: FontWeight.w800, height: 1.05, letterSpacing: -1.2, fontFeatures: tabular);

class Small extends StatelessWidget {
  final String t;
  final Color? color;
  final FontWeight? w;
  const Small(this.t, {super.key, this.color, this.w});
  @override
  Widget build(BuildContext c) => Text(t, style: TextStyle(fontSize: 13, height: 1.35, color: color ?? Pal.of(c).mut, fontWeight: w ?? FontWeight.w500));
}

/// Başlıklı bölüm: gölgeli, yuvarlak köşeli beyaz kart.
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
    final ph = isPhone(c);
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: EdgeInsets.fromLTRB(ph ? 16 : 22, hero ? 20 : 18, ph ? 16 : 22, hero ? 20 : 18),
      decoration: BoxDecoration(color: p.surf, borderRadius: BorderRadius.circular(22), boxShadow: p.soft),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(title!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.2, letterSpacing: -.3)),
                if (note != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(20)),
                    child: Text(note!, style: TextStyle(fontSize: 12.5, color: p.mut, fontWeight: FontWeight.w600)),
                  ),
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
  Widget build(BuildContext c) =>
      Container(width: size, height: size, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * .32)));
}

class Bar extends StatelessWidget {
  final double pct;
  final Color color;
  final double h;
  final Color? bg;
  const Bar(this.pct, this.color, {super.key, this.h = 8, this.bg});
  @override
  Widget build(BuildContext c) {
    final v = (pct.isFinite ? pct : 0).clamp(0, 100) / 100;
    return ClipRRect(
      borderRadius: BorderRadius.circular(h / 2),
      child: Container(
        height: h,
        color: bg ?? Pal.of(c).card,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: v.toDouble(),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [color.withValues(alpha: .75), color]),
              borderRadius: BorderRadius.circular(h / 2),
            ),
          ),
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
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Dot(color, size: 10),
          const SizedBox(width: 10),
          Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5), overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 10),
          Text(amtText ?? tl(amt), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, fontFeatures: tabular)),
        ]),
        const SizedBox(height: 8),
        Bar(pct, color),
        if (sub != null) Padding(padding: const EdgeInsets.only(top: 4), child: sub!),
      ]),
    );
    return onTap == null ? w : InkWell(onTap: onTap, borderRadius: BorderRadius.circular(10), child: w);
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
    final min = isPhone(c) ? math.min(minW, 140.0) : minW;
    return LayoutBuilder(builder: (c, cs) {
      final cols = math.max(1, math.min(items.length, (cs.maxWidth / min).floor()));
      final w = (cs.maxWidth - (cols - 1) * 10) / cols;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final k in items)
          Container(
            width: w,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
            decoration: BoxDecoration(color: bg ?? p.card, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Small(k.label, w: FontWeight.w600),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(k.value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.2, letterSpacing: -.4, fontFeatures: tabular)),
              ),
              if (k.sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Small(k.sub!, color: k.subColor)),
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
      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.inbox_outlined, color: p.mut, size: 22),
        const SizedBox(width: 12),
        Expanded(child: Text(t, style: TextStyle(color: p.mut, height: 1.4))),
      ]),
    );
  }
}

/// Önceki döneme göre değişim satırı.
Widget changeLine(BuildContext c, double a, double b, String prevName, String prevWord, {bool onDark = false}) {
  final p = Pal.of(c);
  final mut = onDark ? Colors.white.withValues(alpha: .72) : p.mut;
  if (b <= 0) return Text('$prevName kayıt yok', style: TextStyle(color: mut, fontSize: 14));
  final v = (a - b) / b * 100;
  final up = v > 0;
  final col = onDark ? (up ? const Color(0xFFFFB4A8) : const Color(0xFF9BF2C4)) : (up ? cRed : cGreen);
  return Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
    Container(
      padding: const EdgeInsets.fromLTRB(6, 3, 9, 3),
      decoration: BoxDecoration(color: col.withValues(alpha: onDark ? .16 : .12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 15, color: col),
        const SizedBox(width: 2),
        Text('%${v.abs().toStringAsFixed(0)}', style: TextStyle(color: col, fontWeight: FontWeight.w800, fontSize: 13)),
      ]),
    ),
    Text('$prevWord göre (${tl(b)})', style: TextStyle(color: mut, fontSize: 14)),
  ]);
}

ButtonStyle btnStyle(BuildContext c, {bool primary = false, bool danger = false, bool dark = false}) {
  final p = Pal.of(c);
  final bg = primary
      ? cBrand
      : dark
          ? p.ink
          : danger
              ? cRed.withValues(alpha: .08)
              : p.card;
  return ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 18)),
    shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    side: WidgetStatePropertyAll(BorderSide(color: primary ? cBrand : (dark ? p.ink : (danger ? cRed.withValues(alpha: .25) : p.ln)), width: 1)),
    backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? p.card : bg),
    foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled)
        ? p.mut
        : primary
            ? Colors.white
            : danger
                ? cRed
                : (dark ? p.surf : p.ink)),
    overlayColor: WidgetStatePropertyAll((primary || dark ? Colors.white : cBrand).withValues(alpha: .08)),
    textStyle: const WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w700, fontSize: 15, fontFamily: 'Manrope')),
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

/// Simgeli yuvarlak rozet (hareket satırlarının solunda).
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const IconBadge(this.icon, this.color, {super.key, this.size = 42});
  @override
  Widget build(BuildContext c) {
    final dark = Theme.of(c).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: dark ? .2 : .12), borderRadius: BorderRadius.circular(size * .34)),
      child: Icon(icon, color: color, size: size * .5),
    );
  }
}

/// Liste satırı (hareket).
class TxRow extends StatelessWidget {
  final Color color;
  final String title, sub, amount;
  final IconData? icon;
  final VoidCallback? onTap;
  const TxRow({super.key, required this.color, required this.title, required this.sub, required this.amount, this.icon, this.onTap});
  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(children: [
          IconBadge(icon ?? Icons.receipt_long_rounded, color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15), overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(sub, style: TextStyle(fontSize: 12.5, color: p.mut, fontWeight: FontWeight.w500), maxLines: 2, overflow: TextOverflow.ellipsis),
            ]),
          ),
          const SizedBox(width: 10),
          Text(amount, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: -.2, fontFeatures: tabular)),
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

/// Kart görünümlü kutu (renkli şeritli).
class CardBox extends StatelessWidget {
  final Color color;
  final Widget child;
  final bool topBorder;
  const CardBox({super.key, required this.color, required this.child, this.topBorder = false});
  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.ln.withValues(alpha: .6))),
      clipBehavior: Clip.antiAlias,
      child: topBorder
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(height: 5, decoration: BoxDecoration(gradient: LinearGradient(colors: [color, color.withValues(alpha: .55)]))),
              Padding(padding: const EdgeInsets.all(14), child: child),
            ])
          : Stack(children: [
              Padding(padding: const EdgeInsets.fromLTRB(20, 16, 16, 16), child: child),
              Positioned(
                left: 0,
                top: 14,
                bottom: 14,
                width: 5,
                child: Container(decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)))),
              ),
            ]),
    );
  }
}

/// İçerik genişliğini sınırlayan, kaydırılabilir sayfa.
class PageBody extends StatelessWidget {
  final List<Widget> children;
  const PageBody(this.children, {super.key});
  @override
  Widget build(BuildContext c) {
    final h = isPhone(c) ? 12.0 : 24.0;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(h, 4, h, 120),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    );
  }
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

/// Banka kartı görünümlü başlık (kart adı, banka, toplam borç).
class PlasticCard extends StatelessWidget {
  final Color color;
  final String name, bank, label, amount;
  final String? footLeft, footRight;
  final Widget? trailing;
  const PlasticCard(
      {super.key,
      required this.color,
      required this.name,
      required this.bank,
      required this.label,
      required this.amount,
      this.footLeft,
      this.footRight,
      this.trailing});
  @override
  Widget build(BuildContext c) {
    final a = Color.lerp(color, Colors.black, .45)!, b = Color.lerp(color, Colors.black, .12)!;
    final w = Colors.white.withValues(alpha: .72);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [a, b]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: a.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 8), spreadRadius: -4)],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned(
          right: -40,
          top: -50,
          child: Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: .08), width: 24)),
          ),
        ),
        Positioned(
          left: -30,
          bottom: -70,
          child: Container(width: 150, height: 150, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .05))),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -.2),
                      overflow: TextOverflow.ellipsis),
                  if (bank.isNotEmpty) Text(bank, style: TextStyle(color: w, fontSize: 12.5, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                ]),
              ),
              if (trailing != null) trailing!,
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Container(
                width: 34,
                height: 25,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFF7D37A), Color(0xFFD9A441)]),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: CustomPaint(painter: _ChipLines()),
              ),
              const SizedBox(width: 10),
              Icon(Icons.contactless_rounded, color: Colors.white.withValues(alpha: .6), size: 22),
            ]),
            const SizedBox(height: 14),
            Text(label, style: TextStyle(color: w, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .3)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(amount,
                  style:
                      const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -.8, height: 1.15, fontFeatures: tabular)),
            ),
            if (footLeft != null || footRight != null) ...[
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: Text(footLeft ?? '', style: TextStyle(color: w, fontSize: 12.5, fontWeight: FontWeight.w600))),
                if (footRight != null) Text(footRight!, style: TextStyle(color: w, fontSize: 12.5, fontWeight: FontWeight.w700)),
              ]),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _ChipLines extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final pt = Paint()
      ..color = const Color(0x66855A10)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(s.width * .35, 0), Offset(s.width * .35, s.height), pt);
    canvas.drawLine(Offset(s.width * .65, 0), Offset(s.width * .65, s.height), pt);
    canvas.drawLine(Offset(0, s.height / 2), Offset(s.width, s.height / 2), pt);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s.width * .35, s.height * .25, s.width * .3, s.height * .5), const Radius.circular(2)), pt);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}
