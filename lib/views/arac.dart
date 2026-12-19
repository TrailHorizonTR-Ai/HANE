import 'package:flutter/material.dart';

import '../calc.dart';
import '../data.dart';
import '../forms.dart';
import '../util.dart';
import '../widgets.dart';
import 'common.dart';

/// Yakıt kayıtlarından ortalama tüketim (L/100 km); en az iki km'li dolum gerekir.
double? fuelUse(List<Item> fuel) {
  final xs = fuel.where((x) => d(x['km']) > 0 && d(x['litre']) > 0).toList()..sort((a, b) => d(a['km']).compareTo(d(b['km'])));
  if (xs.length < 2) return null;
  final dist = d(xs.last['km']) - d(xs.first['km']);
  if (dist <= 0) return null;
  // ilk dolumun yakıtı önceki yolu karşılar; sonrakiler bu mesafeyi
  final l = xs.skip(1).fold(0.0, (a, x) => a + d(x['litre']));
  return l / dist * 100;
}

Widget aracView(BuildContext c, Ctx x) {
  final st = x.st, r = x.r, p = Pal.of(c);
  final xs = expsR(st, r).where((e) => e['cat'] == 'arac').toList();
  final tot = sumAmt(xs), prev = sumAmt(expsR(st, x.prevR).where((e) => e['cat'] == 'arac'));
  final all = st.all('exp').where((e) => e['cat'] == 'arac').toList();
  final endM = ym(r.ed.isAfter(DateTime.now()) ? DateTime.now() : r.ed);
  final months = [for (var i = 5; i >= 0; i--) ymAdd(endM, -i)];

  // yakıt
  final fuelP = xs.where((e) => e['sub'] == 'yakit').toList();
  final litreP = fuelP.fold(0.0, (a, e) => a + d(e['litre']));
  final fuelAmtL = fuelP.where((e) => d(e['litre']) > 0).fold(0.0, (a, e) => a + d(e['amount']));
  final y12 = ymd(DateTime(DateTime.now().year - 1, DateTime.now().month, DateTime.now().day));
  final last12 = all.where((e) => (e['date'] as String).compareTo(y12) >= 0).toList();
  final use = fuelUse(last12.where((e) => e['sub'] == 'yakit').toList());
  final kms = all.where((e) => d(e['km']) > 0).toList()..sort((a, b) => d(b['km']).compareTo(d(a['km'])));
  final lastKm = kms.isEmpty ? null : d(kms.first['km']);
  final fixed = last12.where((e) => ['sigorta', 'vergi', 'muayene'].contains(e['sub'])).fold(0.0, (a, e) => a + d(e['amount']));
  final total12 = sumAmt(last12);

  // türlere göre kartlar
  final cards = <Widget>[];
  for (final f in aracSubs) {
    final vals = [
      for (final m in months) all.where((e) => (e['sub'] ?? 'diger') == f.k && (e['date'] as String).startsWith(m)).fold(0.0, (a, e) => a + d(e['amount']))
    ];
    if (!vals.any((v) => v > 0)) continue;
    final cur = xs.where((e) => (e['sub'] ?? 'diger') == f.k).fold(0.0, (a, e) => a + d(e['amount']));
    final nz = vals.where((v) => v > 0).toList();
    cards.add(CardBox(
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
        Small('Son 6 ayda ${nz.length} ay · aylık ortalama ${tl(nz.reduce((a, b) => a + b) / nz.length)}'),
      ]),
    ));
  }

  final by = <String, double>{};
  for (final e in xs) {
    final k = (e['sub'] ?? 'diger') as String;
    by[k] = (by[k] ?? 0) + d(e['amount']);
  }
  final ranked = aracSubs.where((s) => (by[s.k] ?? 0) > 0).toList()..sort((a, b) => by[b.k]!.compareTo(by[a.k]!));
  final mx = ranked.isEmpty ? 1.0 : by[ranked.first.k]!;

  return PageBody([
    Sec(hero: true, children: [
      Text('${x.label} araç giderleri', style: TextStyle(fontWeight: FontWeight.w600, color: p.mut)),
      Padding(padding: const EdgeInsets.fromLTRB(0, 4, 0, 6), child: Text(tl(tot), style: bigNum(c))),
      changeLine(c, tot, prev, prevName[x.mode]!, prevWord[x.mode]!),
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: SizedBox(width: double.infinity, child: Btn('Araç harcaması ekle', () => expForm(c, st, {'cat': 'arac', 'sub': 'yakit'}), primary: true)),
      ),
      if (all.isNotEmpty) ...[
        const SizedBox(height: 16),
        Kpis([
          Kpi('Yakıt', tl(fuelP.fold<double>(0.0, (a, e) => a + d(e['amount']))),
              litreP > 0 ? '${inNum(litreP)} L · ortalama ${tl(fuelAmtL / litreP)}/L' : '${fuelP.length} dolum'),
          Kpi('Ortalama tüketim', use != null ? '${use.toStringAsFixed(1).replaceAll('.', ',')} L/100 km' : '—',
              use != null ? 'son 12 ayın km girilmiş dolumlarından' : 'yakıt kayıtlarına litre ve km girersen hesaplanır'),
          Kpi('Son 12 ay toplam', tl(total12), 'aylık ortalama ${tl0(total12 / 12)}'),
          Kpi('Sigorta, MTV, muayene', tl(fixed), 'son 12 ay · yıllık sabit giderler'),
          if (lastKm != null) Kpi('Son kilometre', '${tl0(lastKm).substring(1)} km', fd(kms.first['date'] as String)),
        ]),
      ],
    ]),
    if (ranked.isNotEmpty)
      Sec(title: 'Bu dönem nereye gitti', children: [
        Metro([for (final s in ranked) (by[s.k]!, hex(s.c))]),
        const SizedBox(height: 12),
        for (final s in ranked) BarRow(s.n, hex(s.c), by[s.k]!, by[s.k]! / mx * 100, sub: Small('Araç giderlerinin ${pct(by[s.k]! / tot * 100)} kadarı')),
      ]),
    Sec(title: 'Türlere göre', children: [
      if (cards.isEmpty)
        const Empty('Henüz araç gideri yok. Yakıt, bakım, HGS, otopark, sigorta gibi giderlerini ekledikçe burada aylara göre karşılaştırılır.')
      else
        Grid(cards, minW: 260),
    ]),
    Sec(title: 'Araç harcamaları', note: '${xs.length} kayıt', children: [
      if (xs.isEmpty) const Empty('Bu dönemde araç harcaması yok.') else ...xs.map((e) => txRow(c, st, e)),
    ]),
  ]);
}
