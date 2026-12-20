import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../calc.dart';
import '../data.dart';
import '../forms.dart';
import '../util.dart';
import '../widgets.dart';
import 'common.dart';

Widget ozetView(BuildContext c, Ctx x) {
  final st = x.st, r = x.r;
  final xs = expsR(st, r), tot = sumAmt(xs), prev = sumAmt(expsR(st, x.prevR));
  final by = byCat(xs);
  final budgets = (st.settings['budgets'] as Map?) ?? {};
  final segs = cats.where((k) => (by[k.k] ?? 0) > 0).toList();
  final mx = math.max(1.0, by.values.fold(0.0, math.max));
  final rowsCats = cats.where((k) => (by[k.k] ?? 0) > 0 || d(budgets[k.k]) > 0).toList()..sort((a, b) => (by[b.k] ?? 0).compareTo(by[a.k] ?? 0));
  final rows = [
    for (final k in rowsCats)
      () {
        final a = by[k.k] ?? 0;
        if (d(budgets[k.k]) > 0) {
          final l = limFor(d(budgets[k.k]), x.mode);
          final p = a / l * 100;
          return BarRow(k.n, a > l ? cRed : hex(k.c), a, p,
              sub: a > l
                  ? Small('Limit ${tl(l)} · ${tl(a - l)} aşıldı', color: cRed, w: FontWeight.w600)
                  : Small('Limit ${tl(l)} · ${tl(l - a)} kaldı (${pct(p)})'));
        }
        return BarRow(k.n, hex(k.c), a, a / mx * 100, sub: Small('Payı ${pct(tot > 0 ? a / tot * 100 : 0)}'));
      }()
  ];

  // maaşa göre
  Widget? salaryLine;
  if (x.mode == 'ay' && hasSalary(st)) {
    final inc = monthIncome(st, ym(r.sd));
    if (inc != null && inc > 0) {
      final load = monthLoad(st, ym(r.sd)).t;
      final left = inc - tot - load;
      salaryLine = Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text.rich(TextSpan(style: TextStyle(color: Pal.of(c).mut, fontSize: 15), children: [
          TextSpan(text: '${bordroFor(st, ym(r.sd)) != null ? 'Eline geçen' : 'Net maaş'} ${tl(inc)} · harcamalar '),
          TextSpan(text: pct(tot / inc * 100), style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: '${load > 0 ? ', taksitlerle birlikte ${pct((tot + load) / inc * 100)}' : ''} · '),
          TextSpan(
              text: left >= 0 ? '${tl(left)} kaldı' : '${tl(-left)} açık', style: TextStyle(fontWeight: FontWeight.w700, color: left >= 0 ? cGreen : cRed)),
        ])),
      );
    }
  }

  // yıl görünümü: aylara göre
  Widget? year;
  if (x.mode == 'yil') {
    final y = r.sd.year;
    final ms = [for (var i = 1; i <= 12; i++) sumAmt(expsMonth(st, '$y-${pad(i)}'))];
    final m2 = math.max(1.0, ms.fold(0.0, math.max));
    final nz = ms.where((v) => v > 0).toList();
    year = Sec(title: 'Aylara göre', note: 'Ortalama ${tl(nz.isEmpty ? 0 : nz.reduce((a, b) => a + b) / nz.length)}', children: [
      for (var i = 0; i < 12; i++) BarRow(ay[i], cBlue, ms[i], ms[i] / m2 * 100),
    ]);
  }

  // borçlar
  final cur = ym(DateTime.now()), l0 = monthLoad(st, cur, withLinked: true), cards = st.all('card');
  final debt = cards.fold(0.0, (a, k) => a + d(k['debt']));
  final fut = [for (var i = 0; i < 6; i++) (ymAdd(cur, i), monthLoad(st, ymAdd(cur, i), withLinked: true))];
  final fm = math.max(1.0, fut.fold(0.0, (a, f) => math.max(a, f.$2.t)));
  final hasDebt = cards.isNotEmpty || st.all('loan').isNotEmpty;

  // ödeme özeti baloncuğu
  final months = x.mode == 'yil' ? [for (var i = 1; i <= 12; i++) '${r.sd.year}-${pad(i)}'] : [ym(x.mode == 'hafta' ? x.ref : r.sd)];
  final ex = expectedFor(st, months);
  final exLabel = x.mode == 'yil' ? '${r.sd.year} yılında' : '${ymLabel(months.first)} ayında';

  return PageBody([
    if (st.all('card').isNotEmpty || st.all('loan').isNotEmpty) payBubble(c, ex, exLabel),
    Sec(hero: true, children: [
      Text('${x.label} toplam harcama', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: Pal.of(c).mut)),
      Padding(padding: const EdgeInsets.fromLTRB(0, 4, 0, 6), child: Text(tl(tot), style: bigNum(c))),
      changeLine(c, tot, prev, prevName[x.mode]!, prevWord[x.mode]!),
      if (salaryLine != null) salaryLine,
      const SizedBox(height: 18),
      Metro([for (final k in segs) (by[k.k]!, hex(k.c))], h: 14),
      Legend([for (final k in segs) ('${k.n} ${pct(by[k.k]! / tot * 100)}', hex(k.c))]),
      if (tot > 0)
        () {
          final ps = paySplit(xs);
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('Nakit ${tl(ps.$1)} · Kredi kartı ${tl(ps.$2)}${ps.$3 > 0 ? ' · ödeme şekli belirtilmemiş ${tl(ps.$3)}' : ''}',
                style: TextStyle(color: Pal.of(c).mut, fontSize: 14)),
          );
        }(),
    ]),
    Sec(title: 'Kategoriler', children: [
      if (rows.isEmpty) const Empty('Bu dönemde harcama yok. Sağ alttaki + ile ekleyebilir ya da Market bölümünden fiş girebilirsin.') else ...rows,
      Btn('Aylık bütçe limitlerini ayarla', () => budgetForm(c, st), wide: true),
    ]),
    if (year != null) year,
    if (hasDebt)
      Sec(title: 'Borç ödemeleri', note: ay[DateTime.now().month - 1], children: [
        Kpis([Kpi('Kredi taksitleri', tl(l0.k)), Kpi('Kart taksitleri', tl(l0.c)), Kpi('Kart dönem borçları', tl(debt))]),
        const Padding(
          padding: EdgeInsets.fromLTRB(0, 20, 0, 6),
          child: Text('Önümüzdeki 6 ay taksit yükü', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ),
        for (final f in fut) BarRow(ymLabel(f.$1), cPurple, f.$2.t, f.$2.t / fm * 100, sub: Small('Kredi ${tl(f.$2.k)} · Kart ${tl(f.$2.c)}')),
      ]),
    Sec(title: 'Hareketler', note: '${xs.length} kayıt', children: [
      if (xs.isEmpty) const Empty('Kayıt yok.') else ...xs.take(60).map((e) => txRow(c, st, e)),
    ]),
  ]);
}

/// Banka kartı görünümlü ödeme özeti.
Widget payBubble(BuildContext c, Expected ex, String label) {
  final ph = isPhone(c);
  Widget box(IconData i, String t, double v, String? sub, Color col) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: .12)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(9)),
              child: Icon(i, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 8),
            Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
          ]),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(tl(v),
                style:
                    const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -.4, fontFeatures: tabular)),
          ),
          if (sub != null) ...[
            const SizedBox(height: 3),
            Text(sub, style: TextStyle(color: Colors.white.withValues(alpha: .7), fontSize: 12, height: 1.35, fontWeight: FontWeight.w600)),
          ],
        ]),
      );
  final items = [
    if (ex.cardCount > 0)
      box(Icons.credit_card_rounded, 'Kartlar', ex.cards,
          ex.cardDebt > 0 ? 'Dönem borcu ${tl0(ex.cardDebt)} + taksitler ${tl0(ex.cardInst)}' : 'Kart taksitleri', cRed),
    if (ex.loanCount > 0 || ex.loan > 0)
      box(Icons.account_balance_rounded, 'Krediler', ex.loan,
          '${ex.loanCount} taksit${ex.loanPaidCount > 0 ? ' · ${ex.loanPaidCount} tanesi ödendi (${tl0(ex.loanPaid)})' : ''}', cPurple),
  ];
  final left = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
    Row(children: [
      Expanded(
        child: Text('${label[0].toUpperCase()}${label.substring(1)} ödenmesi beklenen',
            style: TextStyle(color: Colors.white.withValues(alpha: .75), fontWeight: FontWeight.w700, fontSize: 13.5)),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: cMustard, borderRadius: BorderRadius.circular(20)),
        child: const Text('Ödemeler', style: TextStyle(color: Color(0xFF2A1A00), fontWeight: FontWeight.w800, fontSize: 11.5)),
      ),
    ]),
    const SizedBox(height: 8),
    FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(tl(ex.total),
          style: TextStyle(color: Colors.white, fontSize: ph ? 36 : 44, fontWeight: FontWeight.w800, height: 1.05, letterSpacing: -1.2, fontFeatures: tabular)),
    ),
    const SizedBox(height: 6),
    Text('Kart borçları ve kredi taksitleri', style: TextStyle(color: Colors.white.withValues(alpha: .6), fontSize: 13, fontWeight: FontWeight.w600)),
  ]);
  return Container(
    margin: const EdgeInsets.only(top: 14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0F2C24), Color(0xFF16493A), Color(0xFF1F6A52)]),
      borderRadius: BorderRadius.circular(26),
      boxShadow: const [BoxShadow(color: Color(0x40062F23), blurRadius: 28, offset: Offset(0, 12), spreadRadius: -6)],
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(children: [
      Positioned(
        right: -50,
        top: -70,
        child: Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: .07), width: 28)),
        ),
      ),
      Positioned(
        right: 40,
        bottom: -90,
        child: Container(width: 160, height: 160, decoration: BoxDecoration(shape: BoxShape.circle, color: cMustard.withValues(alpha: .08))),
      ),
      Padding(
        padding: EdgeInsets.all(ph ? 18 : 24),
        child: LayoutBuilder(builder: (c, cs) {
          final row = items.isEmpty
              ? const SizedBox.shrink()
              : cs.maxWidth < 330 && items.length > 1
                  ? Column(children: [items[0], const SizedBox(height: 10), items[1]])
                  : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (var i = 0; i < items.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: items[i])],
                    ]);
          return cs.maxWidth < 700
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [left, const SizedBox(height: 18), row])
              : Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Expanded(child: left),
                  const SizedBox(width: 20),
                  SizedBox(width: items.length > 1 ? 470 : 240, child: row),
                ]);
        }),
      ),
    ]),
  );
}
