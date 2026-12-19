// Aylık rapor: seçilen aylar için özet ve değerlendirme içeren yazdırılabilir HTML üretir.
// PDF'e çevirme pdf.dart'ta (Edge ile) yapılır.
import 'dart:math' as math;

import 'bordro.dart';
import 'calc.dart';
import 'data.dart';
import 'util.dart';

String _e(Object? s) => (s ?? '').toString().replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

String _bar(double pct, String color, {int h = 8}) {
  final w = (pct.isFinite ? pct : 0).clamp(0, 100).toStringAsFixed(1);
  return '<svg class="bar" width="100%" height="$h" preserveAspectRatio="none"><rect width="100%" height="$h" rx="${h / 2}" fill="#e9ebef"/>'
      '<rect width="$w%" height="$h" rx="${h / 2}" fill="$color"/></svg>';
}

String _stack(List<(double, String)> parts, {int h = 14}) {
  final tot = parts.fold(0.0, (a, p) => a + math.max(0, p.$1));
  if (tot <= 0) return '';
  final b = StringBuffer('<svg class="bar" width="100%" height="$h" preserveAspectRatio="none">');
  var x = 0.0;
  for (final p in parts) {
    if (p.$1 <= 0) continue;
    final w = p.$1 / tot * 100;
    b.write('<rect x="${x.toStringAsFixed(2)}%" width="${w.toStringAsFixed(2)}%" height="$h" fill="${p.$2}"/>');
    x += w;
  }
  b.write('</svg>');
  return b.toString();
}

String _chg(double a, double b) {
  if (b <= 0) return '<span class="mut">önceki ay kayıt yok</span>';
  final v = (a - b) / b * 100;
  return '<span class="${v > 0 ? 'up' : 'down'}">${v > 0 ? '▲' : '▼'} %${v.abs().toStringAsFixed(0)}</span> <span class="mut">önceki aya göre (${tl(b)})</span>';
}

String _kpi(String label, String value, [String? sub, String? cls]) =>
    '<div class="kpi"><div class="kl">${_e(label)}</div><div class="kv ${cls ?? ''}">$value</div>${sub != null ? '<div class="ks">$sub</div>' : ''}</div>';

String _row(String name, String color, double amt, double pct, [String? sub]) =>
    '<div class="row"><div class="rt"><span class="dot" style="background:$color"></span><b>${_e(name)}</b><em>${tl(amt)}</em></div>${_bar(pct, color)}${sub != null ? '<div class="rs">$sub</div>' : ''}</div>';

class _M {
  final String m;
  final List<Item> xs;
  final double tot, prev, load, loadAll;
  final double? income;
  final Map<String, double> by;
  final (double, double, double) pay;
  final Item? bordro;
  final Expected ex;
  _M(this.m, this.xs, this.tot, this.prev, this.load, this.loadAll, this.income, this.by, this.pay, this.bordro, this.ex);
  double? get left => income == null ? null : income! - tot - load;
}

_M _month(Store st, String m) {
  final xs = expsMonth(st, m);
  return _M(m, xs, sumAmt(xs), sumAmt(expsMonth(st, ymAdd(m, -1))), monthLoad(st, m).t, monthLoad(st, m, withLinked: true).t, monthIncome(st, m), byCat(xs),
      paySplit(xs), bordroFor(st, m), expectedFor(st, [m]));
}

/// Ay için değerlendirme cümleleri.
List<String> _evaluate(Store st, _M d0) {
  final out = <String>[];
  final xs = d0.xs;
  if (xs.isEmpty) return ['Bu ay için harcama kaydı yok.'];
  final ranked = d0.by.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final top = catOf(ranked.first.key);
  out.add('En büyük gider kalemi <b>${top.n}</b>: ${tl(ranked.first.value)}, toplam harcamada ${pct(ranked.first.value / d0.tot * 100)} pay.');
  if (d0.prev > 0) {
    final v = (d0.tot - d0.prev) / d0.prev * 100;
    out.add(v.abs() < 3
        ? 'Toplam harcama önceki ayla neredeyse aynı (${tl(d0.prev)}).'
        : 'Toplam harcama önceki aya göre <b>%${v.abs().toStringAsFixed(0)} ${v > 0 ? 'arttı' : 'azaldı'}</b> (${tl(d0.prev)} → ${tl(d0.tot)}).');
    final pb = byCat(expsMonth(st, ymAdd(d0.m, -1)));
    final moves = <(String, double, double)>[];
    for (final k in {...d0.by.keys, ...pb.keys}) {
      final a = d0.by[k] ?? 0, b = pb[k] ?? 0;
      if ((a - b).abs() >= 500 && (b == 0 || ((a - b) / b).abs() >= .2)) moves.add((k, a, b));
    }
    moves.sort((p, q) => (q.$2 - q.$3).abs().compareTo((p.$2 - p.$3).abs()));
    for (final mv in moves.take(3)) {
      final c = catOf(mv.$1);
      out.add(mv.$3 == 0
          ? '${c.n} için önceki ay harcama yokken bu ay ${tl(mv.$2)} harcandı.'
          : '${c.n} harcaması ${tl(mv.$3)} → ${tl(mv.$2)} (${mv.$2 > mv.$3 ? '+' : '−'}${tl((mv.$2 - mv.$3).abs())}).');
    }
  }
  final budgets = (st.settings['budgets'] as Map?) ?? {};
  final over = [
    for (final c in cats)
      if (d(budgets[c.k]) > 0 && (d0.by[c.k] ?? 0) > d(budgets[c.k])) '${c.n} (${tl((d0.by[c.k] ?? 0) - d(budgets[c.k]))} aşım)'
  ];
  if (over.isNotEmpty) out.add('Bütçe limiti aşılan kategoriler: ${over.join(', ')}.');
  if (d0.income != null && d0.income! > 0) {
    final used = (d0.tot + d0.load) / d0.income! * 100;
    final l = d0.left!;
    out.add(l >= 0
        ? 'Gelirin ${pct(used)} kadarı harcama ve taksitlere gitti; <b>${tl(l)}</b> (${pct(l / d0.income! * 100)}) elde kaldı.'
        : 'Harcama ve taksitler geliri <b class="up">${tl(-l)}</b> aştı; bu ay açık verildi.');
  }
  if (d0.pay.$2 > 0) {
    final inst = xs.where((x) => x['pay'] == 'kart' && (x['taksit'] is num) && (x['taksit'] as num) > 1).toList();
    out.add('Harcamaların ${pct(d0.pay.$2 / d0.tot * 100)} kadarı kredi kartıyla yapıldı'
        '${inst.isNotEmpty ? '; ${inst.length} harcama taksitli (${tl(sumAmt(inst))}), bunlar sonraki aylarda da kart ödemesine yansıyacak' : ''}.');
  }
  if (d0.ex.loanCount > 0 && d0.ex.loanPaidCount < d0.ex.loanCount && d0.m.compareTo(ym(DateTime.now())) <= 0) {
    out.add('Bu aya ait ${d0.ex.loanCount - d0.ex.loanPaidCount} kredi taksiti “ödendi” olarak işaretlenmemiş.');
  }
  final b = d0.bordro;
  if (b != null) {
    out.add('Bordroya göre brüt ${tl(d(b['brut']))} ücretten ${tl(d(b['gv']) + d(b['dv']))} vergi ve ${tl(d(b['sgk']) + d(b['issizlik']))} SGK kesildi'
        '${kesSum(b, 'bes') > 0 ? '; ${tl(kesSum(b, 'bes'))} BES birikimine gitti' : ''}.');
  }
  return out;
}

String buildReport(Store st, String from, String to) {
  final months = <String>[];
  for (var m = from; m.compareTo(to) <= 0; m = ymAdd(m, 1)) {
    months.add(m);
    if (months.length > 36) break;
  }
  final ds = [for (final m in months) _month(st, m)];
  final h = StringBuffer();
  final title = months.length == 1 ? ymLabel(from) : '${ymLabel(from)} – ${ymLabel(to)}';
  final now = DateTime.now();
  h.write('''<!DOCTYPE html><html lang="tr"><head><meta charset="utf-8"><title>Hane raporu · ${_e(title)}</title><style>
@page{size:A4;margin:14mm 13mm 16mm}
*{box-sizing:border-box;-webkit-print-color-adjust:exact;print-color-adjust:exact}
body{font:10.5pt/1.45 "Segoe UI",system-ui,sans-serif;color:#111318;margin:0}
h1{font-size:20pt;font-weight:800;margin:0;letter-spacing:-.02em}
h2{font-size:15pt;font-weight:800;margin:20px 0 8px;padding-bottom:4px;border-bottom:2px solid #111318}
h3{font-size:11.5pt;font-weight:700;margin:14px 0 6px}
.mut{color:#5b6270}.up{color:#e6261f;font-weight:700}.down{color:#00a05a;font-weight:700}
.rail{display:flex;height:6px;margin:8px 0 14px}.rail i{flex:1}
.cover{display:flex;justify-content:space-between;align-items:flex-end;gap:12px}
.kpis{display:flex;flex-wrap:wrap;gap:8px;margin:8px 0}
.kpi{flex:1 1 140px;background:#f4f5f7;border-radius:10px;padding:8px 10px;break-inside:avoid}
.kl{font-size:8.5pt;color:#5b6270;font-weight:600}.kv{font-size:14pt;font-weight:800;font-variant-numeric:tabular-nums}.ks{font-size:8.5pt;color:#5b6270}
.kv.g{color:#00a05a}.kv.r{color:#e6261f}
.row{margin:5px 0;break-inside:avoid}.rt{display:flex;align-items:center;gap:6px}.rt b{flex:1;font-weight:600}.rt em{font-style:normal;font-weight:700;font-variant-numeric:tabular-nums}
.rs{font-size:8.5pt;color:#5b6270}.dot{width:9px;height:9px;border-radius:50%;display:inline-block}
svg.bar{display:block;margin-top:3px}
table{width:100%;border-collapse:collapse;font-variant-numeric:tabular-nums;margin:6px 0}
th{font-size:8.5pt;color:#5b6270;text-align:right;border-bottom:1.5px solid #111318;padding:4px 6px}
td{text-align:right;border-bottom:1px solid #e4e6ea;padding:4px 6px}th:first-child,td:first-child{text-align:left}
tr.tot td{font-weight:800;border-top:1.5px solid #111318}
.cols{display:grid;grid-template-columns:1fr 1fr;gap:6px 22px}
.eval{background:#eef3ff;border-left:5px solid #0a5cff;border-radius:8px;padding:8px 12px 8px 26px;margin:8px 0;break-inside:avoid}
.eval li{margin:3px 0}
.month{break-before:page}
.small{font-size:8.5pt;color:#5b6270}
.leg{display:flex;flex-wrap:wrap;gap:4px 12px;font-size:8.5pt;margin-top:4px}.leg span{display:flex;align-items:center;gap:4px;white-space:nowrap}
.chart{display:flex;align-items:flex-end;gap:6px;height:110px;margin:8px 0 2px}
.chart div{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:flex-end;height:100%}
.chart span{font-size:7.5pt;color:#5b6270}
</style></head><body>
<div class="cover"><div><div class="mut" style="font-weight:600">Hane raporu</div><h1>${_e(title)}</h1></div>
<div class="small">Oluşturulma: ${now.day} ${ay[now.month - 1]} ${now.year} ${pad(now.hour)}:${pad(now.minute)}</div></div>
<div class="rail"><i style="background:#e6261f"></i><i style="background:#0a5cff"></i><i style="background:#ffb400"></i><i style="background:#00a05a"></i></div>
''');

  // ---------- genel bakış ----------
  final tot = ds.fold(0.0, (a, x) => a + x.tot);
  final withData = ds.where((x) => x.tot > 0).toList();
  final avg = withData.isEmpty ? 0.0 : tot / withData.length;
  final incomes = ds.where((x) => x.income != null).toList();
  final incTot = incomes.fold(0.0, (a, x) => a + x.income!);
  final leftTot = incomes.fold(0.0, (a, x) => a + x.left!);
  final allBy = <String, double>{};
  for (final x in ds) {
    x.by.forEach((k, v) => allBy[k] = (allBy[k] ?? 0) + v);
  }
  final rankedAll = allBy.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final payAll = ds.fold((0.0, 0.0, 0.0), (a, x) => (a.$1 + x.pay.$1, a.$2 + x.pay.$2, a.$3 + x.pay.$3));

  if (months.length > 1) {
    h.write('<h2>Genel bakış</h2><div class="kpis">');
    h.write(_kpi('Toplam harcama', tl(tot), '${months.length} ay'));
    h.write(_kpi('Aylık ortalama', tl(avg), withData.isEmpty ? null : 'kaydı olan ${withData.length} ay'));
    if (incomes.isNotEmpty) {
      h.write(_kpi('Toplam gelir', tl(incTot), '${incomes.length} ay'));
      h.write(_kpi(leftTot >= 0 ? 'Artan' : 'Açık', tl(leftTot.abs()), incTot > 0 ? 'gelirin ${pct(leftTot / incTot * 100)}' : null, leftTot >= 0 ? 'g' : 'r'));
    }
    h.write('</div>');
    // aylık sütun grafiği
    final mx = math.max(1.0, ds.fold(0.0, (a, x) => math.max(a, math.max(x.tot + x.load, x.income ?? 0))));
    h.write('<h3>Aylara göre harcama</h3><svg class="bar" width="100%" viewBox="0 0 700 130">');
    final cw = 700 / ds.length;
    for (var i = 0; i < ds.length; i++) {
      final x = ds[i];
      final hh = x.tot / mx * 124, ll = x.load / mx * 124;
      final x0 = i * cw + cw * .18, w = cw * .64;
      h.write(
          '<rect x="${x0.toStringAsFixed(1)}" y="${(130 - hh - ll).toStringAsFixed(1)}" width="${w.toStringAsFixed(1)}" height="${ll.toStringAsFixed(1)}" fill="#7a4fd6"/>');
      h.write(
          '<rect x="${x0.toStringAsFixed(1)}" y="${(130 - hh).toStringAsFixed(1)}" width="${w.toStringAsFixed(1)}" height="${hh.toStringAsFixed(1)}" fill="#0a5cff"/>');
      if (x.income != null) {
        h.write(
            '<rect x="${(i * cw + cw * .06).toStringAsFixed(1)}" y="${(130 - x.income! / mx * 124).toStringAsFixed(1)}" width="${(cw * .88).toStringAsFixed(1)}" height="2.5" fill="#00a05a"/>');
      }
    }
    h.write('</svg><div style="display:flex">');
    for (final x in ds) {
      h.write(
          '<span style="flex:1;text-align:center;font-size:7.5pt;color:#5b6270">${ayk[int.parse(x.m.substring(5)) - 1]}${months.length > 12 || x.m.substring(5) == '01' ? ' ${x.m.substring(2, 4)}' : ''}</span>');
    }
    h.write(
        '</div><div class="leg"><span><i class="dot" style="background:#0a5cff"></i>Harcama</span><span><i class="dot" style="background:#7a4fd6"></i>Kredi ve kart taksitleri</span>'
        '${incomes.isNotEmpty ? '<span><i class="dot" style="background:#00a05a"></i>Gelir (çizgi)</span>' : ''}</div>');
    // tablo
    h.write('<table><tr><th>Ay</th><th>Harcama</th><th>Taksitler</th><th>Gelir</th><th>Kalan</th><th>Kart ile</th><th>En büyük kalem</th></tr>');
    for (final x in ds) {
      final top = x.by.isEmpty ? null : (x.by.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first;
      h.write(
          '<tr><td>${ymLabel(x.m)}${x.bordro != null ? ' ●' : ''}</td><td>${tl0(x.tot)}</td><td>${tl0(x.load)}</td><td>${x.income != null ? tl0(x.income) : '—'}</td>'
          '<td class="${x.left == null ? '' : x.left! >= 0 ? 'down' : 'up'}">${x.left != null ? tl0(x.left) : '—'}</td><td>${x.tot > 0 ? pct(x.pay.$2 / x.tot * 100) : '—'}</td>'
          '<td>${top != null ? '${_e(catOf(top.key).n)} ${tl0(top.value)}' : '—'}</td></tr>');
    }
    h.write(
        '<tr class="tot"><td>Toplam</td><td>${tl0(tot)}</td><td>${tl0(ds.fold<double>(0.0, (a, x) => a + x.load))}</td><td>${incomes.isEmpty ? '—' : tl0(incTot)}</td>'
        '<td>${incomes.isEmpty ? '—' : tl0(leftTot)}</td><td>${tot > 0 ? pct(payAll.$2 / tot * 100) : '—'}</td><td></td></tr></table>');
    if (ds.any((x) => x.bordro != null))
      h.write('<div class="small">● gerçek bordrodan. Gelir: bordrolu aylarda net ödenen + avanslar, diğerlerinde girilen maaştan hesaplanan net.</div>');

    // kategori dağılımı
    if (rankedAll.isNotEmpty) {
      h.write('<h3>Kategorilere göre (tüm dönem)</h3>');
      h.write(_stack([for (final e in rankedAll) (e.value, catOf(e.key).c)]));
      h.write('<div class="cols" style="margin-top:6px">');
      final mx2 = rankedAll.first.value;
      for (final e in rankedAll) {
        final c = catOf(e.key);
        h.write(_row(c.n, c.c, e.value, e.value / mx2 * 100, 'payı ${pct(e.value / tot * 100)} · aylık ortalama ${tl0(e.value / months.length)}'));
      }
      h.write('</div>');
    }

    // genel değerlendirme
    final ev = <String>[];
    if (withData.length >= 2) {
      final hi = withData.reduce((a, b) => a.tot >= b.tot ? a : b), lo = withData.reduce((a, b) => a.tot <= b.tot ? a : b);
      ev.add('En çok harcama <b>${ymLabel(hi.m)}</b> (${tl(hi.tot)}), en az <b>${ymLabel(lo.m)}</b> (${tl(lo.tot)}) ayında yapıldı.');
      final first = withData.first.tot, last = withData.last.tot;
      if (first > 0) {
        final v = (last - first) / first * 100;
        ev.add('Dönemin başından sonuna aylık harcama %${v.abs().toStringAsFixed(0)} ${v >= 0 ? 'arttı' : 'azaldı'}.');
      }
    }
    if (rankedAll.isNotEmpty) {
      final t3 = rankedAll.take(3).toList();
      ev.add('Paranın en çok gittiği yerler: ${t3.map((e) => '<b>${catOf(e.key).n}</b> (${pct(e.value / tot * 100)})').join(', ')}.');
    }
    final rt = routines(st, to);
    if (rt.items.isNotEmpty) {
      ev.add(
          'Düzenli tekrar eden harcamalar ayda ortalama ${tl(rt.routineAvg)}; en büyükleri ${rt.items.take(3).map((r) => '${_e(r.name)} (${tl0(r.avg)})').join(', ')}.');
    }
    if (incomes.isNotEmpty && incTot > 0) {
      ev.add(leftTot >= 0
          ? 'Gelirin ortalama ${pct(leftTot / incTot * 100)} kadarı harcanmadan kaldı (toplam ${tl(leftTot)}).'
          : 'Dönem boyunca harcama ve taksitler geliri toplam ${tl(-leftTot)} aştı.');
    }
    if (tot > 0 && payAll.$2 > 0) ev.add('Harcamaların ${pct(payAll.$2 / tot * 100)} kadarı kredi kartıyla yapıldı.');
    final bs = ds.where((x) => x.bordro != null).map((x) => x.bordro!).toList();
    if (bs.isNotEmpty) {
      final tax = bs.fold(0.0, (a, b) => a + d(b['gv']) + d(b['dv']));
      final bes = bs.fold(0.0, (a, b) => a + kesSum(b, 'bes'));
      ev.add('${bs.length} bordroda toplam ${tl(tax)} gelir ve damga vergisi ödendi${bes > 0 ? ', ${tl(bes)} BES birikimine gitti' : ''}.');
    }
    if (ev.isNotEmpty) h.write('<h3>Değerlendirme</h3><ul class="eval">${ev.map((e) => '<li>$e</li>').join()}</ul>');
  }

  // ---------- borç durumu (bugün) ----------
  final loans = st.all('loan');
  final cards = st.all('card');
  if (loans.isNotEmpty || cards.isNotEmpty) {
    h.write('<h2>Borç durumu <span class="small">(${now.day} ${ay[now.month - 1]} ${now.year} itibarıyla)</span></h2><div class="kpis">');
    final lr = loans.fold(0.0, (a, l) => a + loanInfo(l).remAmt);
    var cd = 0.0, ci = 0.0;
    for (final c in cards) {
      cd += d(c['debt']);
      for (final i in (c['inst'] as List? ?? const []).cast<Map>()) {
        ci += instInfo(i).remAmt;
      }
    }
    h.write(_kpi('Bankalara toplam borç', tl(lr + cd + ci)));
    if (cards.isNotEmpty) h.write(_kpi('Kartlar', tl(cd + ci), 'dönem borcu ${tl0(cd)} + kalan taksit ${tl0(ci)}'));
    if (loans.isNotEmpty) h.write(_kpi('Krediler (kalan)', tl(lr), '${loans.where((l) => loanInfo(l).rem > 0).length} aktif kredi'));
    h.write('</div>');
    if (loans.isNotEmpty) {
      h.write('<table><tr><th>Kredi</th><th>Toplam</th><th>Ödenen</th><th>Kalan</th><th>Kalan taksit</th><th>Sıradaki</th></tr>');
      for (final l in loans) {
        final f = loanInfo(l);
        h.write('<tr><td>${_e(l['name'])}</td><td>${tl0(f.totalAmt)}</td><td>${tl0(f.paidAmt)}</td><td>${tl0(f.remAmt)}</td><td>${f.rem}/${f.total}</td>'
            '<td>${f.next != null ? '${f.next!.day} ${ayk[f.next!.month - 1]} · ${tl0(f.nextAmt)}' : 'bitti'}</td></tr>');
      }
      h.write('</table>');
    }
  }

  // ---------- aylar ----------
  for (final x in ds) {
    h.write('<section class="${months.length > 1 || loans.isNotEmpty || cards.isNotEmpty ? 'month' : ''}"><h2>${ymLabel(x.m)}</h2><div class="kpis">');
    h.write(_kpi('Harcama', tl(x.tot), _chg(x.tot, x.prev)));
    if (x.income != null) {
      h.write(_kpi(x.bordro != null ? 'Eline geçen (bordro)' : 'Net gelir (tahmini)', tl(x.income)));
      h.write(_kpi(x.left! >= 0 ? 'Kalan' : 'Açık', tl(x.left!.abs()), 'harcama ${tl0(x.tot)} + taksit ${tl0(x.load)} sonrası', x.left! >= 0 ? 'g' : 'r'));
    }
    if (x.ex.total > 0) h.write(_kpi('Kart ve kredi ödemeleri', tl(x.ex.total), 'kart ${tl0(x.ex.cards)} · kredi ${tl0(x.ex.loan)}'));
    h.write(_kpi('Ödeme şekli', 'Kart ${x.tot > 0 ? pct(x.pay.$2 / x.tot * 100) : '—'}',
        'nakit ${tl0(x.pay.$1)} · kart ${tl0(x.pay.$2)}${x.pay.$3 > 0 ? ' · belirsiz ${tl0(x.pay.$3)}' : ''}'));
    h.write('</div>');

    h.write('<ul class="eval">${_evaluate(st, x).map((e) => '<li>$e</li>').join()}</ul>');

    if (x.by.isNotEmpty) {
      final ranked = x.by.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final budgets = (st.settings['budgets'] as Map?) ?? {};
      h.write('<h3>Kategoriler</h3>${_stack([for (final e in ranked) (e.value, catOf(e.key).c)])}<div class="cols" style="margin-top:6px">');
      for (final e in ranked) {
        final c = catOf(e.key);
        final lim = d(budgets[c.k]);
        h.write(_row(
            c.n,
            lim > 0 && e.value > lim ? '#e6261f' : c.c,
            e.value,
            lim > 0 ? e.value / lim * 100 : e.value / ranked.first.value * 100,
            lim > 0
                ? 'limit ${tl0(lim)} · ${e.value > lim ? '<span class="up">${tl0(e.value - lim)} aşıldı</span>' : '${tl0(lim - e.value)} kaldı'}'
                : 'payı ${pct(e.value / x.tot * 100)}'));
      }
      h.write('</div>');
    }

    // alt kırılımlar
    final parts = <String>[];
    final ms = mSubs(x.xs)..remove('yok');
    if (ms.isNotEmpty) {
      final r = ms.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      parts.add(
          '<div><h3>Market</h3>${r.take(6).map((e) => _row(msMap[e.key]?.n ?? 'Diğer', msMap[e.key]?.c ?? '#8a8f98', e.value, e.value / r.first.value * 100)).join()}</div>');
    }
    for (final grp in [('fatura', 'Faturalar', fatMap), ('arac', 'Araç', aracMap), ('hobi', 'Hobiler', hobiMap)]) {
      final g = <String, double>{};
      for (final e in x.xs.where((e) => e['cat'] == grp.$1)) {
        final k = (e['sub'] ?? 'diger') as String;
        g[k] = (g[k] ?? 0) + d(e['amount']);
      }
      if (g.isEmpty) continue;
      final r = g.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      parts.add(
          '<div><h3>${grp.$2}</h3>${r.map((e) => _row(grp.$3[e.key]?.n ?? 'Diğer', grp.$3[e.key]?.c ?? '#8a8f98', e.value, e.value / r.first.value * 100)).join()}</div>');
    }
    if (parts.isNotEmpty) h.write('<div class="cols">${parts.join()}</div>');

    // bordro
    final b = x.bordro;
    if (b != null) {
      h.write(
          '<h3>Bordro</h3><table><tr><th>Brüt</th><th>SGK + işsizlik</th><th>Gelir v.</th><th>Damga v.</th><th>BES</th><th>Sigorta</th><th>Avans</th><th>Net ödenen</th><th>Eline geçen</th></tr>'
          '<tr><td>${tl0(d(b['brut']))}</td><td>${tl0(d(b['sgk']) + d(b['issizlik']))}</td><td>${tl0(d(b['gv']))}</td><td>${tl0(d(b['dv']))}</td><td>${tl0(kesSum(b, 'bes'))}</td>'
          '<td>${tl0(kesSum(b, 'sigorta'))}</td><td>${tl0(kesSum(b, 'avans'))}</td><td>${tl0(d(b['net']))}</td><td><b>${tl0(cashOf(b))}</b></td></tr></table>');
    }

    // en büyük harcamalar
    if (x.xs.isNotEmpty) {
      final big = [...x.xs]..sort((a, b) => d(b['amount']).compareTo(d(a['amount'])));
      h.write(
          '<h3>En büyük harcamalar</h3><table><tr><th>Tarih</th><th style="text-align:left">Harcama</th><th style="text-align:left">Kategori</th><th>Ödeme</th><th>Tutar</th></tr>');
      for (final e in big.take(8)) {
        final card = e['pay'] == 'kart' ? (st.items[e['card']]?['name'] ?? 'Kart') : (e['pay'] == 'nakit' ? 'Nakit' : '—');
        final n = e['taksit'] is num && (e['taksit'] as num) > 1 ? ' · ${e['taksit']} taksit' : '';
        h.write(
            '<tr><td>${fd(e['date'] as String)}</td><td style="text-align:left">${_e(expTitle(e))}</td><td style="text-align:left">${_e(catOf(e['cat']).n)}</td>'
            '<td>${_e(card)}$n</td><td>${tl(d(e['amount']))}</td></tr>');
      }
      h.write('</table>');
    }
    h.write('</section>');
  }
  h.write(
      '<p class="small" style="margin-top:18px">Bu rapor Hane uygulamasındaki kayıtlardan oluşturuldu. Vergi hesapları bilgilendirme amaçlıdır; kesin tutarlar için bordronu esas al.</p></body></html>');
  return h.toString();
}
