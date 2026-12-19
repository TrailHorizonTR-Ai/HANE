import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:flutter/foundation.dart' show kIsWeb;

import '../bordro.dart';
import '../calc.dart';
import '../data.dart';
import '../forms.dart';
import '../tax.dart';
import '../util.dart';
import '../widgets.dart';
import '../win.dart' as win;
import 'common.dart';

const _cSgk = Color(0xFFA9B0BC);
const _cTax = Color(0xFF5B6270);

Widget maasView(BuildContext c, Ctx x, ValueChanged<DateTime> pickMonth) {
  final st = x.st, p = Pal.of(c);
  final y = x.ref.year, mi = x.ref.month - 1;
  final month = '$y-${pad(mi + 1)}';
  final t = taxFor(y);

  if (!hasSalary(st)) {
    return PageBody([
      Sec(hero: true, children: [
        Text('Maaş ve vergi', style: TextStyle(fontWeight: FontWeight.w600, color: p.mut)),
        const SizedBox(height: 6),
        const Text('Maaşını gir; her ay ne kadar vergi kesildiğini ve kalan paranın nereye gittiğini gör.',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
        const SizedBox(height: 12),
        Text(
            'Hesap 2026 ücret gelir vergisi dilimlerine (%15 · %20 · %27 · %35 · %40), SGK ve işsizlik işçi payına (%14 + %1), damga vergisine (binde 7,59) ve asgari ücret istisnasına göre yapılır. Gelir vergisi yıl başından itibaren birikerek (kümülatif) hesaplandığı için yıl içinde üst dilime geçtiğin ay da gösterilir.',
            style: TextStyle(color: p.mut, fontSize: 15)),
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Wrap(spacing: 10, runSpacing: 10, children: [
            if (!kIsWeb) Btn('Bordro yükle (fotoğraf / PDF)', () => loadBordro(c, st, month), primary: true),
            Btn('Maaşını elle gir', () => salaryForm(c, st, month)),
          ]),
        ),
      ]),
    ]);
  }

  final yearB = yearPayroll(st, y);
  final b = yearB[mi];
  final sal = salaryFor(st, month);
  final notice = y != t.year
      ? Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: cAmber, borderRadius: BorderRadius.circular(12)),
          child: Text('$y için vergi dilimleri bu uygulamada henüz tanımlı değil; ${t.year} dilimleri ve asgari ücreti kullanılıyor.',
              style: const TextStyle(color: Color(0xFF111318), fontWeight: FontWeight.w600)),
        )
      : const SizedBox.shrink();

  if (b == null) {
    return PageBody([
      Sec(hero: true, children: [
        Text('${ymLabel(month)} maaşı', style: TextStyle(fontWeight: FontWeight.w600, color: p.mut)),
        const SizedBox(height: 10),
        const Empty('Bu ay için maaş girilmemiş.'),
        Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Wrap(spacing: 10, runSpacing: 10, children: [
              if (!kIsWeb) Btn('Bordro yükle', () => loadBordro(c, st, month), primary: true),
              Btn('Bordroyu elle gir', () => bordroForm(c, st, emptyBordro(st, month))),
              Btn('Maaşı gir', () => salaryForm(c, st, month)),
            ])),
      ]),
      if (bordros(st).isNotEmpty) bordroList(c, st, y, month),
    ]);
  }

  // harcamalar
  final xs = expsMonth(st, month);
  final by = byCat(xs);
  final spent = sumAmt(xs);
  final load = monthLoad(st, month);
  final bd = bordroFor(st, month);
  final income = bd != null ? cashOf(bd) : b.net;
  final incName = bd != null ? 'Eline geçenin' : 'Net maaşın';
  final left = income - spent - load.t;
  final ranked = cats.where((k) => (by[k.k] ?? 0) > 0).toList()..sort((a, b2) => by[b2.k]!.compareTo(by[a.k]!));

  // dilime geçiş ayı
  String? nextBracket;
  for (var i = mi + 1; i < 12; i++) {
    final o = yearB[i];
    if (o != null && o.oran > b.oran) {
      nextBracket = '${ay[i]} ayında %${(o.oran * 100).round()} dilimine geçiyorsun.';
      break;
    }
  }

  final hero = Sec(hero: true, children: [
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('${ymLabel(month)} · eline geçen', style: TextStyle(fontWeight: FontWeight.w600, color: p.mut)),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: bd != null ? cGreen : p.card, borderRadius: BorderRadius.circular(8)),
              child: Text(bd != null ? 'gerçek bordro' : 'tahmin',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: bd != null ? Colors.white : p.mut)),
            ),
          ]),
          Padding(padding: const EdgeInsets.fromLTRB(0, 4, 0, 6), child: Text(tl(income), style: bigNum(c))),
          Text(
              bd != null
                  ? 'Net ödenen ${tl(d(bd['net']))}${kesSum(bd, 'avans') > 0 ? ' + ay içinde alınan avanslar ${tl(kesSum(bd, 'avans'))}' : ''} · brüt ${tl(b.brut)}'
                  : 'Brüt ${tl(b.brut)} · kesintiler ${tl(b.kesinti)} (brütün ${pct(b.kesinti / b.brut * 100, 1)})${sal != null && sal.net ? ' · net sabit girildi' : ''}',
              style: TextStyle(color: p.mut, fontSize: 15)),
        ]),
      ),
      ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: [
            if (bd != null) Btn('Bordroyu düzenle', () => bordroForm(c, st, bd)),
            if (!kIsWeb) Btn(bd != null ? 'Yeni bordro yükle' : 'Bordro yükle', () => loadBordro(c, st, month), primary: bd == null),
            if (kIsWeb && bd == null) Btn('Bordroyu elle gir', () => bordroForm(c, st, emptyBordro(st, month))),
            if (bd == null) Btn('Maaşı düzenle', () => salaryForm(c, st, month)),
          ])),
    ]),
    notice,
    const SizedBox(height: 16),
    Kpis([
      Kpi('Gelir vergisi dilimi', '%${(b.oran * 100).round()}',
          nextBracket ?? (b.dilimDegisti ? 'Bu ay üst dilime geçtin.' : 'Yıl sonuna kadar bu dilimde kalıyorsun.')),
      Kpi('Bu ay kesilen vergi', tl(b.vergi), 'Gelir ${tl0(b.gv)} · Damga ${tl0(b.dv)}'),
      Kpi('SGK + işsizlik', tl(b.sgk + b.issizlik)),
      if (bd != null && kesSum(bd, 'bes') > 0) Kpi('Bu ay BES / emeklilik', tl(kesSum(bd, 'bes')), 'bordrodan kesilen'),
      Kpi(left >= 0 ? 'Ay sonunda kalan' : 'Bu ay açık', tl(left.abs()), 'harcama + taksitlerden sonra', left >= 0 ? cGreen : cRed),
    ]),
  ]);

  // ---- maaşın dağılımı ----
  final parts = <(String, double, Color)>[
    ('SGK ve işsizlik', b.sgk + b.issizlik, _cSgk),
    ('Gelir ve damga vergisi', b.vergi, _cTax),
    if (bd != null) ...[
      ('BES / emeklilik', kesSum(bd, 'bes'), const Color(0xFF6B8E23)),
      ('Sigorta kesintileri', kesSum(bd, 'sigorta'), const Color(0xFFE5489B)),
      ('Borç ödemeleri (bordrodan)', kesSum(bd, 'borc'), const Color(0xFF8A5A2B)),
      ('Diğer kesintiler', kesSum(bd, 'diger'), const Color(0xFFC3C7CE)),
    ],
    for (final k in ranked) (k.n, by[k.k]!, hex(k.c)),
    if (load.t > 0) ('Kredi ve kart taksitleri', load.t, cPurple),
    if (left > 0) ('Kalan', left, cGreen),
  ];
  final netMax = math.max(1.0, [for (final k in ranked) by[k.k]!, load.t, left.abs()].fold(0.0, math.max));
  final dist = Sec(title: 'Maaşın bu ay nereye gitti', note: 'brüt ${tl(b.brut)} üzerinden', children: [
    Metro([for (final q in parts) (q.$2, q.$3)], h: 28),
    Legend([for (final q in parts) ('${q.$1} ${pct(q.$2 / b.brut * 100)}', q.$3)]),
    Padding(
      padding: const EdgeInsets.fromLTRB(0, 22, 0, 4),
      child: Text(bd != null ? 'Eline geçen paranın dağılımı' : 'Net maaşın dağılımı', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
    ),
    if (ranked.isEmpty && load.t == 0) const Empty('Bu ay için harcama kaydı yok.'),
    for (final k in ranked) BarRow(k.n, hex(k.c), by[k.k]!, by[k.k]! / netMax * 100, sub: Small('$incName ${pct(by[k.k]! / income * 100, 1)} kadarı')),
    if (load.t > 0)
      BarRow('Kredi ve kart taksitleri', cPurple, load.t, load.t / netMax * 100,
          sub: Small('$incName ${pct(load.t / income * 100, 1)} kadarı · Kredi ${tl(load.k)} · Kart ${tl(load.c)}')),
    BarRow(left >= 0 ? 'Kalan' : 'Açık (maaşı aşan harcama)', left >= 0 ? cGreen : cRed, left.abs(), left.abs() / netMax * 100,
        sub: Small(left >= 0 ? '$incName ${pct(left / income * 100, 1)} kadarı harcanmadı' : 'Harcamalar eline geçeni ${tl(-left)} aşıyor',
            color: left >= 0 ? null : cRed)),
  ]);

  // ---- vergi dilimi ----
  final brackets = Sec(title: 'Vergi dilimin', note: 'yıl başından bu yana matrah ${tl(b.kumSonra)}', children: [
    hintText(c,
        'Gelir vergisi her ay, yıl başından o aya kadar biriken matraha göre hesaplanır. Matrah bir dilimin sınırını aştıkça aynı brüt maaştan daha çok vergi kesilir.'),
    for (var i = 0; i < t.brackets.length; i++)
      () {
        final lo = i == 0 ? 0.0 : t.brackets[i - 1][0];
        final hi = t.brackets[i][0];
        final rate = t.brackets[i][1];
        final fill = hi.isInfinite ? (b.kumSonra > lo ? 100.0 : 0.0) : ((b.kumSonra - lo) / (hi - lo) * 100).clamp(0, 100).toDouble();
        final cur = rate == b.oran;
        return BarRow(
          '%${(rate * 100).round()} dilimi${cur ? '  ← bu ay' : ''}',
          cur ? cRed : (fill > 0 ? _cTax : _cSgk),
          0,
          fill,
          amtText: hi.isInfinite ? '${tl0(lo)} üzeri' : '${tl0(lo)} – ${tl0(hi)}',
          sub: fill > 0 && !hi.isInfinite && fill < 100 ? Small('Dilim sınırına ${tl(hi - b.kumSonra)} kaldı') : null,
        );
      }(),
  ]);

  // ---- bordro ----
  Widget line(String a, String v, {bool strong = false, Color? col, String? note}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.ln))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a, style: TextStyle(fontWeight: strong ? FontWeight.w800 : FontWeight.w500)),
              if (note != null) Small(note),
            ]),
          ),
          Text(v, style: TextStyle(fontWeight: strong ? FontWeight.w800 : FontWeight.w600, color: col, fontFeatures: tabular)),
        ]),
      );
  final bordro = bd != null
      ? realBordro(c, st, bd, b, mi, line)
      : Sec(title: 'Tahmini bordro', note: ymLabel(month), children: [
          line('Brüt ücret', tl(b.brut), strong: true),
          line('SGK işçi primi (%14)', '−${tl(b.sgk)}', note: b.brut > t.sgkTavan ? 'SGK tavanı (${tl0(t.sgkTavan)}) üzerinden' : null),
          line('İşsizlik sigortası işçi payı (%1)', '−${tl(b.issizlik)}'),
          line('Gelir vergisi matrahı', tl(b.matrah), note: 'Kümülatif: ${tl(b.kumOnce)} → ${tl(b.kumSonra)}'),
          line('Hesaplanan gelir vergisi', tl(b.gvHesaplanan)),
          line('Asgari ücret gelir vergisi istisnası', '−${tl(b.gvIstisna)}', col: cGreen),
          line('Ödenecek gelir vergisi', '−${tl(b.gv)}'),
          line('Damga vergisi (binde 7,59)', '−${tl(b.dv)}', note: 'Hesaplanan ${tl(b.dvHesaplanan)} − asgari ücret istisnası ${tl(b.dvIstisna)}'),
          line('Net ücret', tl(b.net), strong: true, col: cGreen),
        ]);

  // ---- yıl tablosu ----
  TextStyle hs = TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.mut);
  Widget cell(String s, {TextStyle? st0, TextAlign al = TextAlign.right}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6), child: Text(s, textAlign: al, style: st0 ?? const TextStyle(fontFeatures: tabular)));
  final table = Sec(title: '$y ay ay', note: 'satıra tıklayarak o aya geç', children: [
    LayoutBuilder(
        builder: (c, cs) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: math.max(860.0, cs.maxWidth),
                child: Table(
                  columnWidths: const {0: FlexColumnWidth(1.1)},
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    TableRow(
                      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.ln, width: 2))),
                      children: [
                        cell('Ay', st0: hs, al: TextAlign.left),
                        cell('Brüt', st0: hs),
                        cell('Vergi', st0: hs),
                        cell('Dilim', st0: hs),
                        cell('Eline geçen', st0: hs),
                        cell('Harcama + taksit', st0: hs),
                        cell('Kalan', st0: hs),
                      ],
                    ),
                    for (var i = 0; i < 12; i++)
                      () {
                        final o = yearB[i];
                        final m = '$y-${pad(i + 1)}';
                        final sp = sumAmt(expsMonth(st, m)) + monthLoad(st, m).t;
                        final hasB = bordroFor(st, m) != null;
                        final inc = hasB ? cashOf(bordroFor(st, m)!) : o?.net;
                        final k = inc == null ? 0.0 : inc - sp;
                        final on = i == mi;
                        TableCell tc(String s, {Color? col, bool l = false}) => TableCell(
                              child: InkWell(
                                onTap: () => pickMonth(DateTime(y, i + 1, 1)),
                                child: cell(s,
                                    al: l ? TextAlign.left : TextAlign.right,
                                    st0: TextStyle(fontFeatures: tabular, color: col, fontWeight: on ? FontWeight.w800 : FontWeight.w500)),
                              ),
                            );
                        return TableRow(
                          decoration: BoxDecoration(color: on ? p.card : null, border: Border(bottom: BorderSide(color: p.ln))),
                          children: [
                            tc(hasB ? '${ay[i]} ●' : ay[i], l: true, col: hasB ? cGreen : null),
                            tc(o == null ? '—' : tl0(o.brut)),
                            tc(o == null ? '—' : tl0(o.vergi)),
                            tc(o == null ? '—' : '%${(o.oran * 100).round()}', col: o != null && o.dilimDegisti ? cRed : null),
                            tc(inc == null ? '—' : tl0(inc)),
                            tc(sp > 0 ? tl0(sp) : '—'),
                            tc(inc == null ? '—' : tl0(k), col: inc == null ? null : (k >= 0 ? cGreen : cRed)),
                          ],
                        );
                      }(),
                  ],
                ),
              ),
            )),
    () {
      final ok = yearB.whereType<BordroAy>().toList();
      if (ok.isEmpty) return const SizedBox.shrink();
      final net = ok.fold(0.0, (a, o) => a + o.net), tax = ok.fold(0.0, (a, o) => a + o.vergi), brut = ok.fold(0.0, (a, o) => a + o.brut);
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Kpis([
          Kpi('Yıllık brüt', tl(brut)),
          Kpi('Yıllık vergi', tl(tax), 'brütün ${pct(tax / brut * 100, 1)}'),
          Kpi('Yıllık net', tl(net)),
        ]),
      );
    }(),
    Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Small(
          '● işaretli aylar gerçek bordrodan, diğerleri girdiğin maaştan hesaplanır; bordro aylarında “eline geçen” net ödenen ile avansların toplamıdır. Tahmin, yıl içinde her ay aynı işyerinden ücret aldığını ve başka indirim (engellilik, BES, özel sigorta vb.) olmadığını varsayar. Aya özel tutar girerek ikramiye ya da zam aylarını ekleyebilirsin. Kesin tutarlar için bordronu esas al.'),
    ),
  ]);

  return PageBody([
    hero,
    dist,
    brackets,
    bordro,
    if (bordros(st).any((e) => (e['month'] as String).startsWith('$y-'))) besSigorta(c, st, y),
    table,
    if (bordros(st).isNotEmpty) bordroList(c, st, y, month)
  ]);
}

const _turNames = {...kazTypes, ...kesTypes};

/// Gerçek bordro bölümü + uygulamanın hesabıyla karşılaştırma.
Widget realBordro(BuildContext c, Store st, Item bd, BordroAy b, int mi, Widget Function(String, String, {bool strong, Color? col, String? note}) line) {
  final p = Pal.of(c);
  final m = bd['month'] as String;
  final t = taxFor(int.parse(m.substring(0, 4)));
  final bi = (bd['bilgi'] as Map?) ?? {};
  final asgMatrah = t.asgariBrut * (1 - sgkRate - issizlikRate);
  final calc = bordroAy(t, mi + 1, d(bd['brut']), b.kumOnce, asgMatrah * mi,
      sgkMatrah: d(bi['sskMatrah']) > 0 ? d(bi['sskMatrah']) : null, indirim: d(bi['ozelSigInd']));
  Widget cmp(String n, double real, double est) {
    final ok = (real - est).abs() < 1;
    return line(n, tl(real),
        col: ok ? null : cAmber, note: ok ? 'Uygulamanın hesabı: ${tl(est)} ✓ tutuyor' : 'Uygulamanın hesabı: ${tl(est)} · fark ${tl(real - est)}');
  }

  final kaz = (bd['kazanc'] as List? ?? const []).cast<Map>();
  final oz = (bd['ozel'] as List? ?? const []).cast<Map>();
  return Sec(
      title: 'Bordro',
      note: ymLabel(m),
      trailing: bd['dosya'] != null && !kIsWeb
          ? TextButton(onPressed: () => win.openInExplorer('${st.dataDir}\\${bd['dosya']}'), child: const Text('Dosyayı aç'))
          : null,
      children: [
        const Text('Kazançlar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        for (final e in kaz)
          line(e['ad'].toString(), tl(d(e['tutar'])), note: '${_turNames[e['tur']] ?? ''}${e['gun'] != null ? ' · ${inNum(e['gun'])} gün' : ''}'),
        line('Brüt toplamı', tl(d(bd['brut'])), strong: true),
        const SizedBox(height: 14),
        const Text('Yasal kesintiler', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        cmp('SSK primi', d(bd['sgk']), calc.sgk),
        cmp('İşsizlik sigortası', d(bd['issizlik']), calc.issizlik),
        cmp('Gelir vergisi', d(bd['gv']), calc.gv),
        cmp('Damga vergisi', d(bd['dv']), calc.dv),
        if (d(bi['ozelSigInd']) > 0)
          line('Özel sigorta matrah indirimi', tl(d(bi['ozelSigInd'])),
              col: cGreen, note: 'Vergi matrahından düşüldü; yaklaşık ${tl(d(bi['ozelSigInd']) * b.oran)} daha az gelir vergisi'),
        if (d(bi['gvIndirim']) > 0) line('Asgari ücret gelir vergisi istisnası', tl(d(bi['gvIndirim'])), col: cGreen),
        const SizedBox(height: 14),
        const Text('Özel kesintiler', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        if (oz.isEmpty) Small('Yok'),
        for (final e in oz) line(e['ad'].toString(), '−${tl(d(e['tutar']))}', note: _turNames[e['tur']]),
        line('Net ödenen', tl(d(bd['net'])), strong: true, col: cGreen),
        if (kesSum(bd, 'avans') > 0) line('Eline geçen (net + avanslar)', tl(cashOf(bd)), strong: true, col: cGreen),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text('Vergi hesabı bordronla karşılaştırıldı: tutan kalemlerde ✓ görünür. Fark varsa bordrodaki tutar esas alınır.',
              style: TextStyle(color: p.mut, fontSize: 13)),
        ),
      ]);
}

/// Yıl içi BES, sigorta, avans ve bordrodan ödenen borçlar.
Widget besSigorta(BuildContext c, Store st, int y) {
  final bs = bordros(st).where((e) => (e['month'] as String).startsWith('$y-')).toList();
  double sumT(String tur) => bs.fold(0.0, (a, b) => a + kesSum(b, tur));
  final besM = [
    for (var i = 1; i <= 12; i++)
      () {
        final b = bordroFor(st, '$y-${pad(i)}');
        return b == null ? 0.0 : kesSum(b, 'bes');
      }()
  ];
  final isvBes =
      bs.fold(0.0, (a, b) => a + (b['kazanc'] as List).where((e) => normKey(e['ad'].toString()).contains('BES')).fold(0.0, (s, e) => s + d(e['tutar'])));
  final ozInd = bs.fold(0.0, (a, b) => a + d(((b['bilgi'] as Map?) ?? {})['ozelSigInd']));
  final last = bs.last;
  final kumOz = d(((last['bilgi'] as Map?) ?? {})['kumOzelSigInd']);
  final besLines = <String, double>{};
  for (final b in bs) {
    for (final e in (b['ozel'] as List).where((e) => e['tur'] == 'bes')) {
      besLines[e['ad'].toString()] = (besLines[e['ad'].toString()] ?? 0) + d(e['tutar']);
    }
  }
  return Sec(title: 'BES, sigorta ve avanslar', note: '$y · ${bs.length} bordro', children: [
    Kpis([
      Kpi('BES / emeklilik birikimi', tl(sumT('bes')), 'bordrolardan kesilen toplam'),
      if (isvBes > 0) Kpi('İşveren BES katkısı', tl(isvBes), 'kazanç olarak görünen'),
      Kpi('Sigorta kesintileri', tl(sumT('sigorta')),
          kumOz > 0 ? 'Yıl içi özel sigorta indirimi ${tl0(kumOz)}' : (ozInd > 0 ? 'Özel sigorta indirimi ${tl0(ozInd)}' : null)),
      Kpi('Alınan avanslar', tl(sumT('avans'))),
      if (sumT('borc') > 0) Kpi('Bordrodan ödenen borç', tl(sumT('borc'))),
    ]),
    if (sumT('bes') > 0) ...[
      const SizedBox(height: 16),
      Cols(besM, ayk, const Color(0xFF6B8E23), on: -1, h: 60),
      for (final e in besLines.entries) BarRow(e.key, const Color(0xFF6B8E23), e.value, e.value / sumT('bes') * 100, sub: Small('Yıl içinde toplam')),
    ],
  ]);
}

/// Yüklenmiş bordroların listesi.
Widget bordroList(BuildContext c, Store st, int y, String cur) {
  final bs = bordros(st).reversed.toList();
  return Sec(title: 'Bordrolar', note: '${bs.length} kayıt', children: [
    Wrap(spacing: 8, runSpacing: 8, children: [
      for (final b in bs)
        ActionChip(
          label: Text('${ymLabel(b['month'] as String)} · ${tl0(cashOf(b))}'),
          avatar: Icon(Icons.description_outlined, size: 18, color: b['month'] == cur ? cGreen : null),
          onPressed: () => bordroForm(c, st, b),
        ),
    ]),
  ]);
}
