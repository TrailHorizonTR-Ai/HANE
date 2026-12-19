import 'package:flutter/material.dart';

import '../calc.dart';
import '../data.dart';
import '../forms.dart';
import '../util.dart';
import '../widgets.dart';
import 'common.dart';

Widget hobiView(BuildContext c, Ctx x) {
  final st = x.st, r = x.r, p = Pal.of(c);
  String subK(Item e) => hobiMap.containsKey(e['sub']) ? e['sub'] as String : 'diger';
  final xs = expsR(st, r).where((e) => e['cat'] == 'hobi').toList();
  final tot = sumAmt(xs), prev = sumAmt(expsR(st, x.prevR).where((e) => e['cat'] == 'hobi'));
  final all = st.all('exp').where((e) => e['cat'] == 'hobi').toList();
  final endM = ym(r.ed.isAfter(DateTime.now()) ? DateTime.now() : r.ed);
  final months = [for (var i = 5; i >= 0; i--) ymAdd(endM, -i)];
  final year = r.ed.year;
  final yearXs = all.where((e) => (e['date'] as String).startsWith('$year-')).toList();

  final by = <String, double>{};
  for (final e in xs) {
    by[subK(e)] = (by[subK(e)] ?? 0) + d(e['amount']);
  }
  final ranked = hobiSubs.where((s) => (by[s.k] ?? 0) > 0).toList()..sort((a, b) => by[b.k]!.compareTo(by[a.k]!));
  final mx = ranked.isEmpty ? 1.0 : by[ranked.first.k]!;

  Widget card(Cat f) {
    final vals = [for (final m in months) all.where((e) => subK(e) == f.k && (e['date'] as String).startsWith(m)).fold(0.0, (a, e) => a + d(e['amount']))];
    final cur = xs.where((e) => subK(e) == f.k).fold(0.0, (a, e) => a + d(e['amount']));
    final yx = yearXs.where((e) => subK(e) == f.k).toList();
    return CardBox(
      color: hex(f.c),
      topBorder: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(f.n, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          Small(x.label),
        ]),
        Text(tl(cur), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, fontFeatures: tabular)),
        const SizedBox(height: 8),
        Cols(vals, [for (final m in months) ayk[int.parse(m.substring(5)) - 1]], hex(f.c)),
        Small('$year: ${yx.length} kayıt · ${tl(sumAmt(yx))}'),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => expForm(c, st, {'cat': 'hobi', 'sub': f.k}),
            icon: const Icon(Icons.add, size: 18),
            label: Text(f.k == 'spor' ? 'Yarış kaydı ekle' : 'Ekle'),
          ),
        ),
      ]),
    );
  }

  final races = yearXs.where((e) => subK(e) == 'spor').toList()..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));

  return PageBody([
    Sec(hero: true, children: [
      Text('${x.label} hobi harcamaları', style: TextStyle(fontWeight: FontWeight.w600, color: p.mut)),
      Padding(padding: const EdgeInsets.fromLTRB(0, 4, 0, 6), child: Text(tl(tot), style: bigNum(c))),
      changeLine(c, tot, prev, prevName[x.mode]!, prevWord[x.mode]!),
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: SizedBox(width: double.infinity, child: Btn('Hobi harcaması ekle', () => expForm(c, st, {'cat': 'hobi', 'sub': 'spor'}), primary: true)),
      ),
      if (yearXs.isNotEmpty) ...[
        const SizedBox(height: 16),
        Kpis([
          Kpi('$year toplamı', tl(sumAmt(yearXs)), 'aylık ortalama ${tl0(sumAmt(yearXs) / (year == DateTime.now().year ? DateTime.now().month : 12))}'),
          Kpi('Yarış kayıtları', '${races.length}',
              races.isEmpty ? '$year içinde yok' : '${tl0(sumAmt(races))} · kayıt başı ${tl0(sumAmt(races) / races.length)}'),
          Kpi('Terzilik', tl(sumAmt(yearXs.where((e) => subK(e) == 'terzilik'))), '$year'),
          Kpi('Diğer hobiler', tl(sumAmt(yearXs.where((e) => subK(e) == 'diger'))), '$year'),
        ]),
      ],
    ]),
    if (ranked.isNotEmpty)
      Sec(title: 'Bu dönem nereye gitti', children: [
        Metro([for (final s in ranked) (by[s.k]!, hex(s.c))]),
        const SizedBox(height: 12),
        for (final s in ranked) BarRow(s.n, hex(s.c), by[s.k]!, by[s.k]! / mx * 100, sub: Small('Hobi harcamalarının ${pct(by[s.k]! / tot * 100)} kadarı')),
      ]),
    Sec(title: 'Gruplar', children: [
      Grid([for (final f in hobiSubs) card(f)], minW: 260)
    ]),
    if (races.isNotEmpty) Sec(title: '$year yarış kayıtları', note: '${races.length} yarış', children: [for (final e in races.reversed) txRow(c, st, e)]),
    Sec(title: 'Hobi harcamaları', note: '${xs.length} kayıt', children: [
      if (xs.isEmpty)
        const Empty('Bu dönemde hobi harcaması yok. Yarış kayıt ücretlerini, terzilik ve diğer hobi giderlerini ekledikçe burada gruplanır.')
      else
        ...xs.map((e) => txRow(c, st, e)),
    ]),
  ]);
}
