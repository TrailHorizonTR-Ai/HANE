import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../calc.dart';
import '../data.dart';
import '../forms.dart';
import '../util.dart';
import '../widgets.dart';
import 'common.dart';

// ---------------- market ----------------
Widget kdvSec(BuildContext c, List<Item> xs) {
  final w = xs.where((x) => kdvSum(x) > 0).toList();
  if (w.isEmpty) return const SizedBox.shrink();
  final by = {for (final k in kdvRates) k: w.fold(0.0, (a, x) => a + d((x['kdv'] as Map)[k]))};
  final t = by.values.fold(0.0, (a, b) => a + b), base = sumAmt(w);
  return Sec(title: 'Ödenen KDV', note: '${w.length}/${xs.length} fişte KDV girilmiş', children: [
    Kpis([
      Kpi('Toplam KDV', tl(t), 'KDV girilen fişlere oranı ${pct(t / base * 100, 1)}'),
      for (final k in kdvRates)
        if (by[k]! > 0) Kpi('%$k KDV', tl(by[k])),
    ]),
  ]);
}

Widget marketView(BuildContext c, Ctx x) {
  final st = x.st;
  final xs = expsR(st, x.r).where((e) => e['cat'] == 'market').toList();
  final tot = sumAmt(xs), prev = sumAmt(expsR(st, x.prevR).where((e) => e['cat'] == 'market'));
  final o = mSubs(xs);
  final list = [...msubs, const Cat('yok', 'Ayrıntısız', '#c3c7ce')].where((k) => (o[k.k] ?? 0) > 0).toList()..sort((a, b) => o[b.k]!.compareTo(o[a.k]!));
  final mx = math.max(1.0, list.fold(0.0, (a, k) => math.max(a, o[k.k]!)));
  return PageBody([
    Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(gradient: brandGradient, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Market fişini gir', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -.4)),
        const SizedBox(height: 8),
        const Text(
            'Fişin fotoğrafını ya da e-arşiv PDF’ini tarat; mağaza, tarih, ürünler, KDV ve kart kendiliğinden doldurulsun. Market harcaman ürün kategorilerine göre ayrılır.',
            style: TextStyle(color: Color(0xD9FFFFFF), height: 1.45)),
        const SizedBox(height: 16),
        Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: cMustard,
              foregroundColor: const Color(0xFF2A1A00),
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'Manrope'),
            ),
            onPressed: () => scanReceipt(c, st),
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text('Fiş tara (fotoğraf / PDF)'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: .18),
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 54),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'Manrope'),
            ),
            onPressed: () => receiptForm(c, st, {}),
            child: const Text('Elle gir'),
          ),
        ]),
      ]),
    ),
    Sec(title: 'Market · ${x.label}', children: [
      Text(tl(tot), style: bigNum(c)),
      const SizedBox(height: 6),
      changeLine(c, tot, prev, prevName[x.mode]!, prevWord[x.mode]!),
      if (list.isNotEmpty) ...[
        const SizedBox(height: 18),
        Metro([for (final k in list) (o[k.k]!, hex(k.c))]),
        const SizedBox(height: 14),
        for (final k in list) BarRow(k.n, hex(k.c), o[k.k]!, o[k.k]! / mx * 100, sub: Small('Market içindeki payı ${pct(o[k.k]! / tot * 100)}')),
      ],
    ]),
    kdvSec(c, xs),
    Sec(title: 'Fişler', note: '${xs.length} fiş', children: [
      if (xs.isEmpty) const Empty('Bu dönemde market kaydı yok.') else ...xs.map((e) => txRow(c, st, e)),
    ]),
  ]);
}

// ---------------- faturalar ----------------
Widget faturaView(BuildContext c, Ctx x) {
  final st = x.st, r = x.r;
  final xs = expsR(st, r).where((e) => e['cat'] == 'fatura').toList();
  final tot = sumAmt(xs), prev = sumAmt(expsR(st, x.prevR).where((e) => e['cat'] == 'fatura'));
  final endM = ym(r.ed.isAfter(DateTime.now()) ? DateTime.now() : r.ed);
  final months = [for (var i = 5; i >= 0; i--) ymAdd(endM, -i)];
  final allB = st.all('exp').where((e) => e['cat'] == 'fatura').toList();
  final cards = <Widget>[];
  for (final f in fats) {
    final vals = [for (final m in months) allB.where((e) => e['sub'] == f.k && (e['date'] as String).startsWith(m)).fold(0.0, (a, e) => a + d(e['amount']))];
    if (!vals.any((v) => v > 0)) continue;
    final nz = vals.where((v) => v > 0).toList();
    final avg = nz.reduce((a, b) => a + b) / nz.length;
    final cur = xs.where((e) => e['sub'] == f.k).fold(0.0, (a, e) => a + d(e['amount']));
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
        Small('Son 6 ayın ortalaması ${tl(avg)}'),
      ]),
    ));
  }
  return PageBody([
    Sec(hero: true, children: [
      Text('${x.label} faturalar', style: TextStyle(fontWeight: FontWeight.w600, color: Pal.of(c).mut)),
      Padding(padding: const EdgeInsets.fromLTRB(0, 4, 0, 6), child: Text(tl(tot), style: bigNum(c))),
      changeLine(c, tot, prev, prevName[x.mode]!, prevWord[x.mode]!),
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: SizedBox(width: double.infinity, child: Btn('Fatura ekle', () => expForm(c, st, {'cat': 'fatura', 'sub': 'elektrik'}), primary: true)),
      ),
    ]),
    Sec(title: 'Türlere göre', children: [
      if (cards.isEmpty)
        const Empty('Henüz fatura yok. Elektrik, su, doğalgaz, internet gibi faturalarını ekledikçe burada aylara göre karşılaştırılır.')
      else
        Grid(cards, minW: 260),
    ]),
    Sec(title: 'Ödenen faturalar', note: '${xs.length} kayıt', children: [
      if (xs.isEmpty) const Empty('Bu dönemde fatura yok.') else ...xs.map((e) => txRow(c, st, e)),
    ]),
  ]);
}

// ---------------- kartlar ----------------
const cardColors = [cRed, cBlue, cAmber, cGreen, cPurple, Color(0xFF00A3B4)];

class CardSum {
  final double debt, monthInst, remInst;
  const CardSum(this.debt, this.monthInst, this.remInst);
  double get thisMonth => debt + monthInst; // bu ay ödenecek: dönem borcu + bu ayki taksitler
  double get total => debt + remInst; // o bankaya toplam borç
}

CardSum cardSum(Item cd, [String? cur]) {
  cur ??= ym(DateTime.now());
  var mon = 0.0, rem = 0.0;
  for (final i in (cd['inst'] as List? ?? const []).cast<Map>()) {
    final f = instInfo(i, cur);
    if (f.due) mon += d(i['monthly']);
    rem += f.remAmt;
  }
  return CardSum(d(cd['debt']), mon, rem);
}

Widget kartView(BuildContext c, Ctx x) {
  final st = x.st;
  final p = Pal.of(c);
  final cards = st.all('card')..sort((a, b) => ((a['ts'] ?? 0) as num).compareTo((b['ts'] ?? 0) as num));
  final sums = [for (final cd in cards) cardSum(cd)];
  final debt = sums.fold(0.0, (a, s) => a + s.debt);
  final mon = sums.fold(0.0, (a, s) => a + s.monthInst);
  final remInst = sums.fold(0.0, (a, s) => a + s.remInst);
  final cardTotal = debt + remInst;
  final loanRem = st.all('loan').fold(0.0, (a, l) => a + loanInfo(l).remAmt);
  return PageBody([
    Sec(hero: true, children: [
      Text('Bankalara toplam borcun', style: TextStyle(fontWeight: FontWeight.w600, color: p.mut)),
      Padding(padding: const EdgeInsets.fromLTRB(0, 4, 0, 6), child: Text(tl(cardTotal + loanRem), style: bigNum(c))),
      Text('kart dönem borçları + kalan kart taksitleri + kalan kredi borcu', style: TextStyle(color: p.mut)),
      const SizedBox(height: 16),
      Kpis([
        Kpi('Bu ay ödenecek kart borcu', tl(debt + mon), 'dönem borcu ${tl0(debt)} + bu ayki taksitler ${tl0(mon)}'),
        Kpi('Kartlara toplam borç', tl(cardTotal), 'dönem borcu + kalan taksitler · ${cards.length} kart'),
        Kpi('Kredilere kalan borç', tl(loanRem), 'Krediler sayfasından'),
      ]),
    ]),
    Sec(children: [
      if (cards.isEmpty)
        const Empty('Henüz kart eklemedin. Kartını ekleyip önceki aydan kalan dönem borcunu ve taksitlerini gir; kalan taksitler her ay kendiliğinden azalır.')
      else ...[
        Padding(padding: const EdgeInsets.only(bottom: 10), child: Small('Ayrıntıları görmek için kartın üstüne tıkla.')),
        for (var i = 0; i < cards.length; i++) _CardTile(st, cards[i], sums[i], cardColors[i % cardColors.length], key: ValueKey(cards[i]['id'])),
      ],
      Btn('Kart ekle', () => cardForm(c, st, {}), primary: true, wide: true),
    ]),
  ]);
}

class _CardTile extends StatefulWidget {
  final Store st;
  final Item cd;
  final CardSum s;
  final Color col;
  const _CardTile(this.st, this.cd, this.s, this.col, {super.key});
  @override
  State<_CardTile> createState() => _CardTileState();
}

class _CardTileState extends State<_CardTile> {
  bool open = false;

  @override
  Widget build(BuildContext c) {
    final st = widget.st, cd = widget.cd, s = widget.s, col = widget.col;
    final p = Pal.of(c);
    final cur = ym(DateTime.now());
    final lim = d(cd['limit']);
    final day = cd['day'] is num ? (cd['day'] as num).toInt() : 0;
    final ins = [for (final i in (cd['inst'] as List? ?? const []).cast<Map>()) (i, instInfo(i, cur))]..sort((a, b) {
        final x0 = (a.$2.done ? 1 : 0) - (b.$2.done ? 1 : 0);
        return x0 != 0 ? x0 : b.$2.rem.compareTo(a.$2.rem);
      });
    final active = ins.where((i) => !i.$2.done).length;
    final used = s.total;

    return CardBox(
      color: col,
      topBorder: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        GestureDetector(
          onTap: () => setState(() => open = !open),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: PlasticCard(
              color: col,
              name: (cd['name'] ?? '') as String,
              bank: [cd['bank'] ?? '', '$active aktif taksit'].where((x) => (x as String).isNotEmpty).join(' · '),
              label: 'TOPLAM BORÇ',
              amount: tl(s.total),
              footLeft: day > 0 ? 'Son ödeme ${fd(ymd(nextDue(day)))} · ${dueTxt(nextDue(day))}' : 'Son ödeme günü girilmemiş',
              footRight: lim > 0 ? 'Limit ${tl0(lim)}' : null,
              trailing: Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 28, color: Colors.white),
            ),
          ),
        ),
        Kpis(bg: p.surf, minW: 150, [
          Kpi('Önceki aydan kalan dönem borcu', tl(s.debt)),
          Kpi('Son ödeme', day > 0 ? fd(ymd(nextDue(day))) : '—', day > 0 ? dueTxt(nextDue(day)) : 'gün girilmemiş'),
          Kpi('Bu ayki taksitler', tl(s.monthInst)),
          Kpi('Kalan taksit borcu', tl(s.remInst)),
          Kpi('Dönem borcu + taksitler', tl(s.total), 'bu karta toplam borcun', col),
        ]),
        if (open) ...[
          if (lim > 0) ...[
            const SizedBox(height: 12),
            Bar(used / lim * 100, col, h: 12, bg: p.surf),
            const SizedBox(height: 4),
            Small('Limit kullanımı ${pct(used / lim * 100)} · Kullanılabilir yaklaşık ${tl(math.max(0, lim - used))}'),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
            child: Row(children: [
              const Expanded(child: Text('Devam eden taksitler', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
              Wrap(spacing: 8, children: [
                Btn('Geçmiş ayrıntılar', () => cardHistory(c, st, cd['id'] as String, col)),
                Btn('Kartı düzenle', () => cardForm(c, st, cd)),
              ]),
            ]),
          ),
          if (ins.where((i) => !i.$2.done).isEmpty) Small('Devam eden taksit yok.'),
          for (final it in ins.where((i) => !i.$2.done)) instTile(c, st, cd, it.$1, it.$2, col),
          if (ins.any((i) => i.$2.done))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Small('${ins.where((i) => i.$2.done).length} biten taksit gizlendi · “Geçmiş ayrıntılar”da görebilirsin.'),
            ),
          Btn('+ Taksit ekle', () => instForm(c, st, cd), wide: true),
        ],
      ]),
    );
  }
}

/// Kart taksit satırı (kart kutusunda ve geçmiş penceresinde).
Widget instTile(BuildContext c, Store st, Item cd, Map i, InstInfo f, Color col) {
  final p = Pal.of(c);
  final total = (i['total'] as num).toInt();
  final start = pd('${i['start']}-01');
  final end = DateTime(start.year, start.month + total - 1, 1);
  return Opacity(
    opacity: f.done ? .6 : 1,
    child: InkWell(
      onTap: () {
        final ex = i['exp'] != null ? st.items[i['exp']] : null;
        if (ex != null) {
          ex['cat'] == 'market' ? receiptForm(c, st, ex) : expForm(c, st, ex);
        } else {
          instForm(c, st, cd, i);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.ln))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
                child: Text(((i['desc'] ?? '') as String).isEmpty ? 'Taksitli harcama' : i['desc'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
            Text(f.done ? tl(total * d(i['monthly'])) : tl(f.remAmt), style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular)),
          ]),
          Small((i['exp'] != null ? (total == 1 ? 'Tek çekim harcama · ' : 'Harcamadan gelen taksit · ') : '') +
              (f.done
                  ? '${total == 1 ? '' : '$total × ${tl(d(i['monthly']))} · '}${ayk[start.month - 1]} ${start.year}${total > 1 ? ' – ${ayk[end.month - 1]} ${end.year}' : ''} · tamamlandı'
                  : f.idx < 0
                      ? '${-f.idx} ay sonra başlıyor · $total × ${tl(d(i['monthly']))}'
                      : 'Bu ay ${f.idx + 1}/$total. taksit · aylık ${tl(d(i['monthly']))} · ${f.rem} taksit kaldı (bu ay dahil)')),
          if (!f.done) ...[
            const SizedBox(height: 6),
            Bar(math.max(0, math.min(total.toDouble(), f.idx + 1.0)) / total * 100, col),
          ],
        ]),
      ),
    ),
  );
}

/// Karta özel geçmiş penceresi: tüm taksitler ve bu kartla yapılan harcamalar.
Future<void> cardHistory(BuildContext context, Store st, String cardId, Color col) {
  final name = (st.items[cardId]?['name'] ?? 'Kart') as String;
  return openSheet(
    context,
    '$name · geçmiş',
    (c) => ListenableBuilder(
      listenable: st,
      builder: (c, _) {
        final cd = st.items[cardId];
        if (cd == null) return const Empty('Kart silinmiş.');
        final p = Pal.of(c);
        final cur = ym(DateTime.now());
        final ins = [for (final i in (cd['inst'] as List? ?? const []).cast<Map>()) (i, instInfo(i, cur))];
        final active = ins.where((e) => !e.$2.done).toList()..sort((a, b) => b.$2.rem.compareTo(a.$2.rem));
        final done = ins.where((e) => e.$2.done).toList()..sort((a, b) => (b.$1['start'] as String).compareTo(a.$1['start'] as String));
        final doneSum = done.fold(0.0, (a, e) => a + (e.$1['total'] as num) * d(e.$1['monthly']));
        final s = cardSum(cd);
        // bu kartla yapılan harcamalar, aylara göre
        final xs = st.all('exp').where((e) => e['pay'] == 'kart' && e['card'] == cardId).toList()
          ..sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
        final byM = <String, List<Item>>{};
        for (final e in xs) {
          byM.putIfAbsent((e['date'] as String).substring(0, 7), () => []).add(e);
        }
        Widget head(String t, [String? n]) => Padding(
              padding: const EdgeInsets.fromLTRB(0, 18, 0, 6),
              child: Row(children: [
                Expanded(child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                if (n != null) Small(n),
              ]),
            );
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Kpis(minW: 150, [
            Kpi('Dönem borcu', tl(s.debt)),
            Kpi('Bu ayki taksitler', tl(s.monthInst)),
            Kpi('Kalan taksit borcu', tl(s.remInst)),
            Kpi('Toplam borç', tl(s.total), null, col),
          ]),
          head('Devam eden taksitler', '${active.length} adet · ${tl0(s.remInst)}'),
          if (active.isEmpty) Small('Yok.'),
          for (final e in active) instTile(c, st, cd, e.$1, e.$2, col),
          head('Biten taksitler', done.isEmpty ? null : '${done.length} adet · ${tl0(doneSum)}'),
          if (done.isEmpty) Small('Henüz biten taksit yok.'),
          for (final e in done) instTile(c, st, cd, e.$1, e.$2, col),
          head('Bu kartla yapılan harcamalar', xs.isEmpty ? null : '${xs.length} kayıt · ${tl0(sumAmt(xs))}'),
          if (xs.isEmpty) Small('Ödeme şekli bu kart seçilerek girilmiş harcama yok.'),
          for (final m in byM.keys)
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(8)),
                child: Row(children: [
                  Expanded(child: Text(ymLabel(m), style: const TextStyle(fontWeight: FontWeight.w700))),
                  Text('${byM[m]!.length} harcama · ${tl(sumAmt(byM[m]!))}', style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: tabular)),
                ]),
              ),
              for (final e in byM[m]!) txRow(c, st, e),
            ]),
        ]);
      },
    ),
  );
}

// ---------------- krediler ----------------
String _dt(DateTime x) => '${x.day} ${ayk[x.month - 1]} ${x.year}';

Widget krediView(BuildContext c, Ctx x) {
  final st = x.st;
  final p = Pal.of(c);
  final ls = st.all('loan')..sort((a, b) => ((a['ts'] ?? 0) as num).compareTo((b['ts'] ?? 0) as num));
  final infos = [for (final l in ls) (l, loanInfo(l))];
  final mon = monthLoad(st, ym(DateTime.now())).k;
  final tot = infos.fold(0.0, (a, e) => a + e.$2.totalAmt);
  final paid = infos.fold(0.0, (a, e) => a + e.$2.paidAmt);
  final rem = infos.fold(0.0, (a, e) => a + e.$2.remAmt);
  final overdue = infos.fold(0, (a, e) => a + e.$2.overdue);
  const cs = [cPurple, cBlue, Color(0xFF00A3B4), cRed];
  return PageBody([
    Sec(hero: true, children: [
      Text('Krediler', style: TextStyle(fontWeight: FontWeight.w600, color: p.mut)),
      Padding(padding: const EdgeInsets.fromLTRB(0, 4, 0, 6), child: Text(tl(rem), style: bigNum(c))),
      Text('kalan borç · ${infos.where((e) => e.$2.rem > 0).length} aktif kredi', style: TextStyle(color: p.mut)),
      if (overdue > 0)
        Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('$overdue taksidin ödeme tarihi geçti ve henüz “Ödendi” olarak işaretlenmedi.',
                style: const TextStyle(color: cRed, fontWeight: FontWeight.w700))),
      const SizedBox(height: 16),
      Kpis([
        Kpi('Toplam borç', tl(tot), 'tüm taksitlerin toplamı'),
        Kpi('Ödenen borç', tl(paid), tot > 0 ? pct(paid / tot * 100) : null, cGreen),
        Kpi('Kalan borç', tl(rem)),
        Kpi('Bu ayki taksitler', tl(mon)),
      ]),
    ]),
    Sec(children: [
      if (infos.isEmpty) const Empty('Henüz kredi eklemedin. Toplam ve kalan taksit sayısını gir; ödedikçe taksitleri “Ödendi” ile işaretle.'),
      for (var i = 0; i < infos.length; i++) _LoanCard(st, infos[i].$1, infos[i].$2, cs[i % cs.length], key: ValueKey(infos[i].$1['id'])),
      Btn('Kredi ekle', () => loanForm(c, st, {}), primary: true, wide: true),
    ]),
  ]);
}

class _LoanCard extends StatefulWidget {
  final Store st;
  final Item l;
  final LoanInfo f;
  final Color col;
  const _LoanCard(this.st, this.l, this.f, this.col, {super.key});
  @override
  State<_LoanCard> createState() => _LoanCardState();
}

class _LoanCardState extends State<_LoanCard> {
  bool all = false;

  @override
  Widget build(BuildContext c) {
    final st = widget.st, l = widget.l, f = widget.f, col = widget.col;
    final p = Pal.of(c);
    final plan = loanPlan(l);
    final principal = d(l['principal']);
    final today = today0();

    // gösterilecek taksitler
    final idx = <int>[];
    if (all) {
      idx.addAll(List.generate(f.total, (i) => i));
    } else {
      final paidBefore = [
        for (var k = 0; k < f.total; k++)
          if (f.paidSet.contains(k)) k
      ];
      idx.addAll(paidBefore.length > 2 ? paidBefore.sublist(paidBefore.length - 2) : paidBefore);
      idx.addAll([
        for (var k = 0; k < f.total; k++)
          if (!f.paidSet.contains(k)) k
      ].take(4));
      idx.sort();
    }

    Widget instRow(int k) {
      final dt = payDate(l, k);
      final isPaid = f.paidSet.contains(k);
      final late0 = !isPaid && dt.isBefore(today);
      final isNext = k == f.nextIdx;
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.ln))),
        child: Row(children: [
          SizedBox(
            width: 44,
            child: Text('${k + 1}.', style: TextStyle(fontWeight: FontWeight.w700, color: isPaid ? p.mut : p.ink, fontFeatures: tabular)),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_dt(dt), style: TextStyle(fontWeight: isNext ? FontWeight.w800 : FontWeight.w600, color: isPaid ? p.mut : null)),
              Small(
                  isPaid
                      ? 'ödendi'
                      : late0
                          ? 'ödeme tarihi geçti'
                          : isNext
                              ? 'sıradaki · ${dueTxt(dt)}'
                              : dueTxt(dt),
                  color: late0 ? cRed : null,
                  w: late0 ? FontWeight.w700 : null),
            ]),
          ),
          Text(tl(loanAmt(l, k)),
              style: TextStyle(
                  fontWeight: FontWeight.w700, fontFeatures: tabular, color: isPaid ? p.mut : null, decoration: isPaid ? TextDecoration.lineThrough : null)),
          const SizedBox(width: 12),
          SizedBox(
            width: 128,
            child: isPaid
                ? Tooltip(
                    message: 'Geri almak için tıkla',
                    child: OutlinedButton.icon(
                      onPressed: () => togglePaid(st, l, k),
                      icon: const Icon(Icons.check_circle, size: 18, color: cGreen),
                      label: const Text('Ödendi', style: TextStyle(color: cGreen, fontWeight: FontWeight.w700)),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          side: BorderSide(color: cGreen.withValues(alpha: .5)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    ),
                  )
                : FilledButton(
                    onPressed: () => togglePaid(st, l, k),
                    style: FilledButton.styleFrom(
                        backgroundColor: late0 ? cRed : cBlue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: const Text('Ödendi', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
          ),
        ]),
      );
    }

    return CardBox(
      color: col,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text((l['name'] ?? '') as String, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Small([l['bank'] ?? '', principal > 0 ? 'Çekilen ${tl(principal)}' : ''].where((s) => (s as String).isNotEmpty).join(' · ')),
            ]),
          ),
          Btn('Düzenle', () => loanForm(c, st, l)),
        ]),
        const SizedBox(height: 8),
        Text.rich(TextSpan(text: f.rem > 0 ? '${f.rem} ' : 'Bitti ', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, height: 1), children: [
          TextSpan(text: f.rem > 0 ? 'taksit kaldı' : 'tüm taksitler ödendi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.mut)),
        ])),
        const SizedBox(height: 4),
        Small('${f.total} taksitten ${f.paid} tanesi ödendi${f.overdue > 0 ? ' · ${f.overdue} taksidin tarihi geçti' : ''}',
            color: f.overdue > 0 ? cRed : null, w: f.overdue > 0 ? FontWeight.w600 : null),
        const SizedBox(height: 8),
        Bar(f.total > 0 ? f.paid / f.total * 100 : 0, col, h: 12, bg: p.surf),
        const SizedBox(height: 14),
        Kpis(bg: p.surf, [
          Kpi('Toplam borç', tl(f.totalAmt), principal > 0 && f.totalAmt > principal ? 'faiz ve masraf ≈ ${tl0(f.totalAmt - principal)}' : '${f.total} taksit'),
          Kpi('Ödenen', tl(f.paidAmt), f.totalAmt > 0 ? pct(f.paidAmt / f.totalAmt * 100) : null, cGreen),
          Kpi('Kalan borç', tl(f.remAmt)),
          if (f.next != null)
            Kpi('Sıradaki taksit', tl(f.nextAmt),
                f.change != null ? '${_dt(f.next!)} · ${f.change!.$1}. taksitten itibaren ${tl0(f.change!.$3)}' : '${_dt(f.next!)} · ${dueTxt(f.next!)}'),
        ]),
        if (plan.length > 1) ...[
          const Padding(padding: EdgeInsets.fromLTRB(0, 16, 0, 4), child: Text('Ödeme planı', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
          () {
            var from = 0;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final sg in plan)
                () {
                  final a = from, b = from + sg.$1;
                  from = b;
                  final done = [for (var k = a; k < b; k++) k].every(f.paidSet.contains);
                  final cur = f.nextIdx != null && f.nextIdx! >= a && f.nextIdx! < b;
                  final dA = payDate(l, a), dB = payDate(l, b - 1);
                  return Opacity(
                    opacity: done ? .5 : 1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.ln))),
                      child: Row(children: [
                        Dot(cur ? col : p.ln),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(sg.$1 == 1 ? '${a + 1}. taksit' : '${a + 1}–$b. taksitler',
                                style: TextStyle(fontWeight: cur ? FontWeight.w800 : FontWeight.w600)),
                            Small('${ayk[dA.month - 1]} ${dA.year}${sg.$1 > 1 ? ' – ${ayk[dB.month - 1]} ${dB.year}' : ''}'
                                '${done ? ' · ödendi' : cur ? ' · şu an bu dönemdesin' : ''}'),
                          ]),
                        ),
                        Text('${sg.$1} × ${tl(sg.$2)}', style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular)),
                      ]),
                    ),
                  );
                }(),
            ]);
          }(),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
          child: Row(children: [
            const Expanded(child: Text('Taksitler', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
            if (f.total > idx.length || all)
              TextButton(onPressed: () => setState(() => all = !all), child: Text(all ? 'Daha az göster' : 'Tüm taksitleri göster (${f.total})')),
          ]),
        ),
        for (final k in idx) instRow(k),
      ]),
    );
  }
}
