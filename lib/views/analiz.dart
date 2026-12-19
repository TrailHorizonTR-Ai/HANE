import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../calc.dart';
import '../data.dart';
import '../forms.dart' show hintText;
import '../util.dart';
import '../widgets.dart';
import 'common.dart';

Widget analizView(BuildContext c, Ctx x) {
  final st = x.st, r = x.r, p = Pal.of(c);
  final xs = expsR(st, r), tot = sumAmt(xs);
  final by = byCat(xs), prevBy = byCat(expsR(st, x.prevR));
  final ranked = cats.where((k) => (by[k.k] ?? 0) > 0).toList()..sort((a, b) => by[b.k]!.compareTo(by[a.k]!));
  final endM = ym(r.ed.isAfter(DateTime.now()) ? DateTime.now() : r.ed);
  final rt = routines(st, endM);
  final load = monthLoad(st, endM);

  // ---- 1. özet ----
  Widget hero;
  if (ranked.isEmpty) {
    hero = Sec(hero: true, children: [
      Text('${x.label} harcama dağılımı', style: TextStyle(fontWeight: FontWeight.w600, color: p.mut)),
      const SizedBox(height: 10),
      const Empty('Bu dönemde harcama yok. Harcama ekledikçe paranın en çok nereye gittiği burada özetlenir.'),
    ]);
  } else {
    final top = ranked.first;
    final top3 = ranked.take(3).fold(0.0, (a, k) => a + by[k.k]!);
    final ms = mSubs(xs)..remove('yok');
    final msTop = ms.entries.isEmpty ? null : ms.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final biggest = xs.reduce((a, b) => d(a['amount']) >= d(b['amount']) ? a : b);
    final legend = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final k in ranked)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Dot(hex(k.c)),
            const SizedBox(width: 8),
            Expanded(child: Text(k.n, style: const TextStyle(fontWeight: FontWeight.w600))),
            SizedBox(width: 56, child: Text(pct(by[k.k]! / tot * 100), textAlign: TextAlign.right, style: TextStyle(color: p.mut))),
            SizedBox(
                width: 120, child: Text(tl(by[k.k]), textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular))),
          ]),
        ),
    ]);
    final donut = Donut(
      [for (final k in ranked) (by[k.k]!, hex(k.c))],
      size: 220,
      center: Column(mainAxisSize: MainAxisSize.min, children: [
        Small('Toplam'),
        Text(tl0(tot), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, fontFeatures: tabular)),
      ]),
    );
    hero = Sec(hero: true, children: [
      Text('${x.label} · paranın en çok gittiği yer', style: TextStyle(fontWeight: FontWeight.w600, color: p.mut)),
      const SizedBox(height: 4),
      Text.rich(TextSpan(style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1.15), children: [
        TextSpan(text: top.n, style: TextStyle(color: hex(top.c))),
        TextSpan(text: '  ${pct(by[top.k]! / tot * 100)}', style: TextStyle(color: p.ink)),
      ])),
      const SizedBox(height: 4),
      Text(
        ranked.length > 1
            ? 'İlk ${math.min(3, ranked.length)} kategori (${ranked.take(3).map((k) => k.n).join(', ')}) toplam harcamada ${pct(top3 / tot * 100)} pay alıyor.'
            : 'Bu dönemdeki harcamaların tamamı bu kategoride.',
        style: TextStyle(color: p.mut, fontSize: 15),
      ),
      const SizedBox(height: 22),
      LayoutBuilder(
        builder: (c, cs) => cs.maxWidth < 640
            ? Column(children: [donut, const SizedBox(height: 18), legend])
            : Row(crossAxisAlignment: CrossAxisAlignment.center, children: [donut, const SizedBox(width: 36), Expanded(child: legend)]),
      ),
      const SizedBox(height: 22),
      Kpis([
        Kpi('En büyük kategori', top.n, tl(by[top.k])),
        Kpi('En büyük tek harcama', tl(d(biggest['amount'])), '${fd(biggest['date'] as String)} · ${catOf(biggest['cat']).n}'),
        if (msTop != null) Kpi('Markette en çok', msMap[msTop.key]?.n ?? 'Diğer', tl(msTop.value)),
        Kpi('Kayıt sayısı', '${xs.length}', 'ortalama ${tl(tot / xs.length)}'),
      ]),
    ]);
  }

  // ---- 2. kategori sıralaması ----
  final mx = ranked.isEmpty ? 1.0 : by[ranked.first.k]!;
  final ranking = Sec(title: 'Kategori sıralaması', note: '${prevWord[x.mode]} göre değişimle', children: [
    if (ranked.isEmpty) const Empty('Kayıt yok.'),
    for (final k in ranked)
      () {
        final a = by[k.k]!, b = prevBy[k.k] ?? 0;
        final ch = b > 0 ? (a - b) / b * 100 : null;
        return BarRow(k.n, hex(k.c), a, a / mx * 100,
            sub: Text.rich(TextSpan(style: TextStyle(fontSize: 13, color: p.mut), children: [
              TextSpan(text: 'Payı ${pct(a / tot * 100)} · '),
              if (ch == null)
                const TextSpan(text: 'önceki dönemde yok')
              else
                TextSpan(
                    text: '${ch > 0 ? '▲' : '▼'} %${ch.abs().toStringAsFixed(0)} (${tl(b)})',
                    style: TextStyle(color: ch > 0 ? cRed : cGreen, fontWeight: FontWeight.w700)),
            ])));
      }(),
  ]);

  // ---- 3. rutin harcamalar ----
  final rMax = rt.items.isEmpty ? 1.0 : rt.items.first.avg;
  final mLabel = '${ymLabel(rt.months.first)} – ${ymLabel(rt.months.last)}';
  final routine = Sec(title: 'Rutin harcamalar', note: mLabel, children: [
    if (rt.dataMonths < 2)
      const Empty(
          'Rutin harcamaları bulmak için en az iki ayın kaydı gerekiyor. Aynı yere yaptığın harcamalara aynı açıklamayı (ya da market fişinde aynı mağaza adını) yazarsan daha iyi tanınır.')
    else ...[
      hintText(c,
          'Son 6 ayda en az ${rt.threshold} farklı ayda tekrar eden harcamalar. Mağaza adına, fatura türüne ya da açıklamaya göre gruplanır; tutarlar kaydı olan ${rt.dataMonths} ayın ortalamasıdır.'),
      Kpis([
        Kpi('Rutin harcamalar (aylık ort.)', tl(rt.routineAvg), rt.avgTotal > 0 ? 'Aylık harcamadaki payı ${pct(rt.routineAvg / rt.avgTotal * 100)}' : null),
        Kpi('Aylık ortalama harcama', tl(rt.avgTotal)),
        if (load.t > 0) Kpi('Sabit taksit yükü', tl(load.t), 'Kredi ${tl0(load.k)} · Kart ${tl0(load.c)}'),
      ]),
      const SizedBox(height: 14),
      if (rt.items.isEmpty) const Empty('Düzenli tekrar eden bir harcama bulunamadı.'),
      for (final it in rt.items)
        BarRow(it.name, hex(it.cat.c), it.avg, it.avg / rMax * 100,
            amtText: '${tl(it.avg)} / ay',
            sub: Small(
                '${it.cat.n} · ${it.months}/6 ayda · ayda ortalama ${(it.count / rt.dataMonths).toStringAsFixed(1).replaceAll('.', ',')} kez · ${rt.avgTotal > 0 ? 'payı ${pct(it.avg / rt.avgTotal * 100)}' : ''}${it.last > 0 ? ' · son ay ${tl(it.last)}' : ''}')),
    ],
  ]);

  // ---- 4. kategorilerin seyri ----
  final series = rt.catSeries.entries.where((e) => e.value.any((v) => v > 0)).toList()
    ..sort((a, b) => b.value.fold(0.0, (s, v) => s + v).compareTo(a.value.fold(0.0, (s, v) => s + v)));
  final trend = Sec(title: 'Kategorilerin 6 aylık seyri', children: [
    if (series.isEmpty)
      const Empty('Kayıt yok.')
    else
      Grid(minW: 260, [
        for (final e in series)
          () {
            final k = catOf(e.key);
            final nz = e.value.where((v) => v > 0).toList();
            final avg = nz.isEmpty ? 0.0 : nz.reduce((a, b) => a + b) / nz.length;
            final last = e.value.last;
            final dif = avg > 0 ? (last - avg) / avg * 100 : 0.0;
            return CardBox(
              color: hex(k.c),
              topBorder: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Text(k.n, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                  Small('${nz.length}/6 ay'),
                ]),
                Text(tl(last), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, fontFeatures: tabular)),
                const SizedBox(height: 6),
                Cols(e.value, [for (final m in rt.months) ayk[int.parse(m.substring(5)) - 1]], hex(k.c), h: 60),
                Text.rich(TextSpan(style: TextStyle(fontSize: 13, color: p.mut), children: [
                  TextSpan(text: 'Ortalama ${tl(avg)}'),
                  if (last > 0 && avg > 0)
                    TextSpan(
                        text: ' · son ay ${dif >= 0 ? '▲' : '▼'} %${dif.abs().toStringAsFixed(0)}',
                        style: TextStyle(color: dif > 0 ? cRed : cGreen, fontWeight: FontWeight.w700)),
                ])),
              ]),
            );
          }(),
      ]),
  ]);

  // ---- 5. en büyük harcamalar ----
  final big = [...xs]..sort((a, b) => d(b['amount']).compareTo(d(a['amount'])));
  final bigS = Sec(title: 'En büyük harcamalar', note: x.label, children: [
    if (big.isEmpty) const Empty('Kayıt yok.') else ...big.take(8).map((e) => txRow(c, st, e)),
  ]);

  return PageBody([hero, ranking, routine, trend, bigS]);
}
