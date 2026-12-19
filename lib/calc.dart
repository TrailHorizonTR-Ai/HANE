// Dönemler, borç hesapları, analizler ve maaş dağılımı.
import 'bordro.dart';
import 'data.dart';
import 'tax.dart';
import 'util.dart';

class Range {
  final String s, e;
  final DateTime sd, ed;
  const Range(this.s, this.e, this.sd, this.ed);
}

/// Dönem modu: 'hafta' | 'ay' | 'yil'
Range range(String m, DateTime ref) {
  late DateTime s, e;
  if (m == 'hafta') {
    final x = DateTime(ref.year, ref.month, ref.day);
    s = DateTime(x.year, x.month, x.day - (x.weekday - 1));
    e = DateTime(s.year, s.month, s.day + 6);
  } else if (m == 'ay') {
    s = DateTime(ref.year, ref.month, 1);
    e = DateTime(ref.year, ref.month + 1, 0);
  } else {
    s = DateTime(ref.year, 1, 1);
    e = DateTime(ref.year, 12, 31);
  }
  return Range(ymd(s), ymd(e), s, e);
}

DateTime shiftRef(String m, DateTime ref, int n) {
  if (m == 'hafta') return DateTime(ref.year, ref.month, ref.day + 7 * n);
  if (m == 'ay') return DateTime(ref.year, ref.month + n, 1);
  return DateTime(ref.year + n, 1, 1);
}

String perLabel(String m, DateTime ref) {
  final r = range(m, ref);
  final a = r.sd, b = r.ed;
  if (m == 'hafta') {
    return '${a.day}${a.month != b.month ? ' ${ayk[a.month - 1]}' : ''} – ${b.day} ${ayk[b.month - 1]} ${b.year}';
  }
  if (m == 'ay') return '${ay[a.month - 1]} ${a.year}';
  return '${a.year}';
}

const prevWord = {'hafta': 'geçen haftaya', 'ay': 'geçen aya', 'yil': 'geçen yıla'};
const prevName = {'hafta': 'Geçen hafta', 'ay': 'Geçen ay', 'yil': 'Geçen yıl'};
double limFor(double l, String m) => l * {'hafta': 12 / 52, 'ay': 1.0, 'yil': 12.0}[m]!;

List<Item> exps(Store st, String s, String e) {
  final xs = st.all('exp').where((x) {
    final dt = (x['date'] ?? '') as String;
    return dt.compareTo(s) >= 0 && dt.compareTo(e) <= 0;
  }).toList();
  xs.sort((a, b) {
    final c = (b['date'] as String).compareTo(a['date'] as String);
    return c != 0 ? c : ((b['ts'] ?? 0) as num).compareTo((a['ts'] ?? 0) as num);
  });
  return xs;
}

List<Item> expsR(Store st, Range r) => exps(st, r.s, r.e);
List<Item> expsMonth(Store st, String m) => exps(st, '$m-01', '$m-31');

Map<String, double> byCat(List<Item> xs) {
  final o = <String, double>{};
  for (final x in xs) {
    final k = catMap.containsKey(x['cat']) ? x['cat'] as String : 'diger';
    o[k] = (o[k] ?? 0) + d(x['amount']);
  }
  return o;
}

// ---------- borçlar ----------
class InstInfo {
  final int idx, rem;
  final bool due, done;
  final double remAmt;
  const InstInfo(this.idx, this.rem, this.due, this.done, this.remAmt);
}

InstInfo instInfo(Map i, [String? cur]) {
  cur ??= ym(DateTime.now());
  final total = (i['total'] as num).toInt();
  final idx = ymDiff(i['start'] as String, cur);
  final rem = idx < 0 ? total : (total - idx < 0 ? 0 : total - idx);
  return InstInfo(idx, rem, idx >= 0 && idx < total, idx >= total, rem * d(i['monthly']));
}

DateTime payDate(Item l, int k) {
  final p = ymAdd(l['first'] as String, k).split('-').map(int.parse).toList();
  final day = (l['day'] as num).toInt();
  final ld = lastDay(p[0], p[1]);
  return DateTime(p[0], p[1], day < ld ? day : ld);
}

/// Kredinin ödeme planı: [(taksit sayısı, tutar)]. Plan yoksa tek dönem: total × monthly.
List<(int, double)> loanPlan(Item l) {
  final p = l['plan'];
  if (p is List && p.isNotEmpty) {
    return [
      for (final s in p)
        if (s is Map && (s['n'] as num? ?? 0) > 0) ((s['n'] as num).toInt(), d(s['monthly']))
    ];
  }
  return [((l['total'] as num?)?.toInt() ?? 0, d(l['monthly']))];
}

int loanTotal(Item l) => loanPlan(l).fold(0, (a, s) => a + s.$1);

/// k. taksitin tutarı (0'dan başlar).
double loanAmt(Item l, int k) {
  if (k < 0) return 0;
  var i = 0;
  for (final s in loanPlan(l)) {
    if (k < i + s.$1) return s.$2;
    i += s.$1;
  }
  return 0;
}

class LoanInfo {
  final int paid, rem, total, overdue;
  final int? nextIdx;
  final DateTime? next;
  final DateTime end;
  final double remAmt, nextAmt, paidAmt, totalAmt;

  /// Sonraki tutar değişikliği: (kaçıncı taksitte, ödeme tarihi, yeni tutar)
  final (int, DateTime, double)? change;
  final Set<int> paidSet;
  const LoanInfo(this.paid, this.rem, this.total, this.next, this.end, this.remAmt, this.nextAmt, this.change,
      {required this.paidAmt, required this.totalAmt, required this.overdue, required this.nextIdx, required this.paidSet});
}

/// Tarihe göre ödenmiş sayılan taksit sayısı (eski kayıtlar için başlangıç değeri).
int autoPaid(Item l) {
  final t = DateTime.now();
  final total = loanTotal(l);
  final day = (l['day'] as num).toInt();
  final ld = lastDay(t.year, t.month);
  final paid = ymDiff(l['first'] as String, ym(t)) + (t.day > (day < ld ? day : ld) ? 1 : 0);
  return paid < 0 ? 0 : (paid > total ? total : paid);
}

/// Ödendi olarak işaretlenmiş taksitler (0'dan başlayan sıra). İşaret yoksa tarihe göre.
Set<int> paidSet(Item l) {
  final p = l['paid'];
  final total = loanTotal(l);
  if (p is List)
    return {
      for (final x in p)
        if (x is num && x >= 0 && x < total) x.toInt()
    };
  return {for (var i = 0; i < autoPaid(l); i++) i};
}

LoanInfo loanInfo(Item l) {
  final total = loanTotal(l);
  final ps = paidSet(l);
  final today = today0();
  var remAmt = 0.0, paidAmt = 0.0, totalAmt = 0.0;
  var overdue = 0;
  int? nextIdx;
  for (var k = 0; k < total; k++) {
    final a = loanAmt(l, k);
    totalAmt += a;
    if (ps.contains(k)) {
      paidAmt += a;
    } else {
      remAmt += a;
      nextIdx ??= k;
      if (payDate(l, k).isBefore(today)) overdue++;
    }
  }
  final rem = total - ps.length;
  final nextAmt = nextIdx != null ? loanAmt(l, nextIdx) : 0.0;
  (int, DateTime, double)? change;
  if (nextIdx != null) {
    for (var k = nextIdx + 1; k < total; k++) {
      final a = loanAmt(l, k);
      if ((a - nextAmt).abs() > 0.009) {
        change = (k + 1, payDate(l, k), a);
        break;
      }
    }
  }
  return LoanInfo(ps.length, rem, total, nextIdx != null ? payDate(l, nextIdx) : null, payDate(l, total - 1), remAmt, nextAmt, change,
      paidAmt: paidAmt, totalAmt: totalAmt, overdue: overdue, nextIdx: nextIdx, paidSet: ps);
}

/// Taksidi ödendi / ödenmedi olarak değiştirir.
void togglePaid(Store st, Item l, int k) {
  final s = paidSet(l);
  if (!s.remove(k)) s.add(k);
  st.put(deepCopy(l)..['paid'] = (s.toList()..sort()));
}

class Load {
  final double k, c;
  const Load(this.k, this.c);
  double get t => k + c;
}

/// Aya düşen kredi ve kart taksitleri. Harcama kaydından gelen kart taksitleri, harcama zaten
/// sayıldığı için varsayılan olarak dahil edilmez ([withLinked] ile dahil edilir).
Load monthLoad(Store st, String month, {bool withLinked = false}) {
  var k = 0.0, c = 0.0;
  for (final l in st.all('loan')) {
    final i = ymDiff(l['first'] as String, month);
    if (i >= 0) k += loanAmt(l, i);
  }
  for (final cd in st.all('card')) {
    for (final i in (cd['inst'] as List? ?? const [])) {
      if (!withLinked && i['exp'] != null) continue;
      final x = ymDiff(i['start'] as String, month);
      if (x >= 0 && x < (i['total'] as num)) c += d(i['monthly']);
    }
  }
  return Load(k, c);
}

DateTime nextDue(int day) {
  final t = today0();
  var x = DateTime(t.year, t.month, day < lastDay(t.year, t.month) ? day : lastDay(t.year, t.month));
  if (x.isBefore(t)) {
    final y = t.year, m = t.month + 1;
    final ld = DateTime(y, m + 1, 0).day;
    x = DateTime(y, m, day < ld ? day : ld);
  }
  return x;
}

/// Market fişlerini ürün kategorilerine dağıtır.
Map<String, double> mSubs(List<Item> xs) {
  final o = <String, double>{};
  for (final x in xs.where((x) => x['cat'] == 'market')) {
    final its = (x['items'] as List? ?? const []).cast<Map>();
    final s = its.fold(0.0, (a, i) => a + d(i['p']));
    if (its.isEmpty || s <= 0) {
      o['yok'] = (o['yok'] ?? 0) + d(x['amount']);
      continue;
    }
    final f = d(x['amount']) / s;
    for (final i in its) {
      final k = (i['c'] ?? 'diger') as String;
      o[k] = (o[k] ?? 0) + d(i['p']) * f;
    }
  }
  return o;
}

// ---------- rutin harcamalar ----------
class Routine {
  final String key, name;
  final Cat cat;
  final int months, count;
  final double total, avg;
  final double last;
  const Routine(this.key, this.name, this.cat, this.months, this.count, this.total, this.avg, this.last);
}

class RoutineResult {
  final List<String> months; // incelenen aylar
  final int dataMonths; // kaydı olan ay sayısı
  final int threshold;
  final List<Routine> items;
  final double avgTotal; // aylık ortalama toplam harcama
  final Map<String, List<double>> catSeries; // kategori -> aylık tutarlar
  const RoutineResult(this.months, this.dataMonths, this.threshold, this.items, this.avgTotal, this.catSeries);
  double get routineAvg => items.fold(0.0, (a, r) => a + r.avg);
}

String _norm(Object? s) => (s ?? '').toString().trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

String _title(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// [endMonth] dahil son [n] ayda en az 3 ayda (veri azsa 2) tekrar eden harcamalar.
RoutineResult routines(Store st, String endMonth, {int n = 6}) {
  final months = [for (var i = n - 1; i >= 0; i--) ymAdd(endMonth, -i)];
  final g = <String, Map<String, dynamic>>{};
  final perMonth = {for (final m in months) m: 0.0};
  final catSeries = <String, List<double>>{};
  for (var mi = 0; mi < months.length; mi++) {
    final m = months[mi];
    for (final x in expsMonth(st, m)) {
      final a = d(x['amount']);
      perMonth[m] = perMonth[m]! + a;
      final c = catOf(x['cat']);
      catSeries.putIfAbsent(c.k, () => List.filled(n, 0.0))[mi] += a;
      String key, name;
      if (c.k == 'fatura') {
        final s = (x['sub'] ?? 'diger') as String;
        key = 'fatura:$s';
        name = fatMap[s]?.n ?? 'Fatura';
        if (s == 'diger' && _norm(x['note']).isNotEmpty) {
          key += ':${_norm(x['note'])}';
          name = _title(x['note'].toString().trim());
        }
      } else if (c.k == 'market') {
        final s = _norm(x['store']);
        key = 'market:$s';
        name = s.isEmpty ? 'Market alışverişi' : _title(x['store'].toString().trim());
      } else {
        final s = _norm(x['note']);
        key = '${c.k}:$s';
        name = s.isEmpty ? c.n : _title(x['note'].toString().trim());
      }
      final e = g.putIfAbsent(key, () => {'name': name, 'cat': c, 'months': <String>{}, 'count': 0, 'total': 0.0, 'last': 0.0});
      (e['months'] as Set<String>).add(m);
      e['count'] = (e['count'] as int) + 1;
      e['total'] = (e['total'] as double) + a;
      if (mi == months.length - 1) e['last'] = (e['last'] as double) + a;
    }
  }
  final dataMonths = perMonth.values.where((v) => v > 0).length;
  final th = dataMonths >= 3 ? 3 : 2;
  final list = <Routine>[];
  if (dataMonths >= 2) {
    g.forEach((k, e) {
      final ms = (e['months'] as Set<String>).length;
      if (ms >= th) {
        final total = e['total'] as double;
        list.add(Routine(k, e['name'] as String, e['cat'] as Cat, ms, e['count'] as int, total, total / dataMonths, e['last'] as double));
      }
    });
  }
  list.sort((a, b) => b.avg.compareTo(a.avg));
  final tot = perMonth.values.fold(0.0, (a, b) => a + b);
  return RoutineResult(months, dataMonths, th, list, dataMonths > 0 ? tot / dataMonths : 0, catSeries);
}

// ---------- maaş ----------
Map<String, dynamic> salaryCfg(Store st) {
  final s = st.settings['salary'];
  return s is Map ? s.cast<String, dynamic>() : <String, dynamic>{};
}

Item? bordroFor(Store st, String month) => st.items['bordro-$month'];

List<Item> bordros(Store st) => st.all('bordro')..sort((a, b) => (a['month'] as String).compareTo(b['month'] as String));

BordroAy bordroToAy(Item b, double kumOnceTahmin) {
  final m = b['month'] as String;
  final bi = (b['bilgi'] as Map?) ?? {};
  double? pos(Object? v) => v is num && v > 0 ? v.toDouble() : null;
  return fromActual(taxFor(int.parse(m.substring(0, 4))), int.parse(m.substring(5)),
      brut: d(b['brut']),
      sgk: d(b['sgk']),
      issizlik: d(b['issizlik']),
      gv: d(b['gv']),
      dv: d(b['dv']),
      matrah: pos(bi['gvMatrah']),
      kumSonra: pos(bi['kumMatrah']),
      kumOnceTahmin: kumOnceTahmin,
      gvIndirim: d(bi['gvIndirim']),
      dvMuaf: d(bi['dvMuaf']));
}

bool hasSalary(Store st) =>
    bordros(st).isNotEmpty || d(salaryCfg(st)['amount']) > 0 || (salaryCfg(st)['byMonth'] is Map && (salaryCfg(st)['byMonth'] as Map).isNotEmpty);

/// Ay için girilen maaş (aya özel değer varsa o).
Maas? salaryFor(Store st, String month) {
  final s = salaryCfg(st);
  final bm = s['byMonth'];
  if (bm is Map && bm[month] is Map) {
    final o = bm[month] as Map;
    return Maas(o['type'] != 'brut', d(o['amount']));
  }
  final a = d(s['amount']);
  if (a <= 0) return null;
  final from = s['from'];
  if (from is String && from.isNotEmpty && month.compareTo(from) < 0) return null;
  return Maas(s['type'] != 'brut', a);
}

List<BordroAy?> yearPayroll(Store st, int year) {
  final g = <BordroAy?>[];
  var kum = 0.0;
  // bordrosuz aylarda kümülatif tahmini için önce tahmini yılı hesapla
  final est = yilBordro(year, [for (var m = 1; m <= 12; m++) salaryFor(st, '$year-${pad(m)}')]);
  for (var i = 0; i < 12; i++) {
    final b = bordroFor(st, '$year-${pad(i + 1)}');
    if (b != null) {
      final a = bordroToAy(b, kum);
      g.add(a);
      kum = a.kumSonra;
    } else {
      g.add(null);
      kum = est[i]?.kumSonra ?? kum;
    }
  }
  return yilBordro(year, [for (var m = 1; m <= 12; m++) salaryFor(st, '$year-${pad(m)}')], gercek: g);
}

/// Ay için eline geçen nakit: bordro varsa net ödenen + avanslar, yoksa tahmini net.
double? monthIncome(Store st, String month) {
  final b = bordroFor(st, month);
  if (b != null) return cashOf(b);
  final y = int.parse(month.substring(0, 4)), m = int.parse(month.substring(5));
  return yearPayroll(st, y)[m - 1]?.net;
}

/// Ay için beklenen ödemeler: kartlar (bu ay ise dönem borcu + o ayın taksitleri) ve krediler.
class Expected {
  final double cardDebt, cardInst, loan;
  final int loanCount, loanPaidCount, cardCount;
  final double loanPaid;
  const Expected(this.cardDebt, this.cardInst, this.loan, this.loanCount, this.loanPaidCount, this.loanPaid, this.cardCount);
  double get cards => cardDebt + cardInst;
  double get total => cards + loan;
}

Expected expectedFor(Store st, List<String> months) {
  final cur = ym(DateTime.now());
  var debt = 0.0, inst = 0.0, loan = 0.0, lp = 0.0;
  var lc = 0, lpc = 0;
  final cards = st.all('card');
  for (final m in months) {
    for (final cd in cards) {
      if (m == cur) debt += d(cd['debt']);
      for (final i in (cd['inst'] as List? ?? const [])) {
        final x = ymDiff(i['start'] as String, m);
        if (x >= 0 && x < (i['total'] as num)) inst += d(i['monthly']);
      }
    }
    for (final l in st.all('loan')) {
      final k = ymDiff(l['first'] as String, m);
      if (k >= 0 && k < loanTotal(l)) {
        final a = loanAmt(l, k);
        loan += a;
        lc++;
        if (paidSet(l).contains(k)) {
          lp += a;
          lpc++;
        }
      }
    }
  }
  return Expected(debt, inst, loan, lc, lpc, lp, cards.length);
}

/// Nakit / kart dağılımı: (nakit, kart, belirtilmemiş)
(double, double, double) paySplit(List<Item> xs) {
  var n = 0.0, k = 0.0, u = 0.0;
  for (final x in xs) {
    final a = d(x['amount']);
    if (x['pay'] == 'kart') {
      k += a;
    } else if (x['pay'] == 'nakit') {
      n += a;
    } else {
      u += a;
    }
  }
  return (n, k, u);
}
