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
    if (st.all('card').isNotEmpty || st.all('loan').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 22), child: payBubble(c, ex, exLabel)),
    Sec(hero: true, children: [
      Text('${x.label} toplam harcama', style: TextStyle(fontWeight: FontWeight.w600, color: Pal.of(c).mut)),
      Padding(padding: const EdgeInsets.fromLTRB(0, 4, 0, 6), child: Text(tl(tot), style: bigNum(c))),
      changeLine(c, tot, prev, prevName[x.mode]!, prevWord[x.mode]!),
      if (salaryLine != null) salaryLine,
      const SizedBox(height: 18),
      Metro([for (final k in segs) (by[k.k]!, hex(k.c))]),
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

Widget payBubble(BuildContext c, Expected ex, String label) {
  final p = Pal.of(c);
  Widget box(String t, double v, String? sub, Color col) => Container(
        width: 230,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(14), border: Border(top: BorderSide(color: col, width: 5))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Small(t, w: FontWeight.w600),
          const SizedBox(height: 2),
          Text(tl(v), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.2, fontFeatures: tabular)),
          if (sub != null) Small(sub),
        ]),
      );
  final left = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
    Text('$label ödenmesi beklenen', style: TextStyle(fontWeight: FontWeight.w600, color: p.mut)),
    const SizedBox(height: 4),
    Text(tl(ex.total), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, height: 1.05, letterSpacing: -.5, fontFeatures: tabular)),
    const SizedBox(height: 4),
    Small('kart borçları ve kredi taksitleri'),
  ]);
  final boxes = Wrap(spacing: 10, runSpacing: 10, children: [
    if (ex.cardCount > 0)
      box('Kartlar', ex.cards, ex.cardDebt > 0 ? 'dönem borcu ${tl0(ex.cardDebt)} + taksitler ${tl0(ex.cardInst)}' : 'kart taksitleri', cRed),
    if (ex.loanCount > 0 || ex.loan > 0)
      box('Krediler', ex.loan, '${ex.loanCount} taksit${ex.loanPaidCount > 0 ? ' · ${ex.loanPaidCount} tanesi ödendi (${tl0(ex.loanPaid)})' : ''}', cPurple),
  ]);
  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22)),
    child: LayoutBuilder(
      builder: (c, cs) => cs.maxWidth < 700
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [left, const SizedBox(height: 16), boxes])
          : Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(child: left), const SizedBox(width: 16), boxes]),
    ),
  );
}
