import 'package:flutter/material.dart';

import '../calc.dart';
import '../data.dart';
import '../forms.dart';
import '../util.dart';
import '../widgets.dart';

/// Ekranların ortak durumu: dönem modu ve referans tarih.
class Ctx {
  final Store st;
  final String mode;
  final DateTime ref;
  const Ctx(this.st, this.mode, this.ref);
  Range get r => range(mode, ref);
  Range get prevR => range(mode, shiftRef(mode, ref, -1));
  String get label => perLabel(mode, ref);
}

Widget txRow(BuildContext c, Store st, Item x) {
  final ct = catOf(x['cat']);
  final sub = subOf(x);
  final t = x['cat'] == 'fatura'
      ? (sub?.n ?? 'Fatura')
      : sub != null && ((x['note'] ?? '') as String).isEmpty
          ? sub.n
          : ((x['store'] ?? '') as String).isNotEmpty
              ? x['store'] as String
              : ((x['note'] ?? '') as String).isNotEmpty
                  ? x['note'] as String
                  : ct.n;
  final extra = [fd(x['date'] as String), ct.n];
  final its = x['items'] as List?;
  if (its != null && its.isNotEmpty) extra.add('${its.length} ürün');
  if (kdvSum(x) > 0) extra.add('KDV ${tl(kdvSum(x))}');
  if (x['pay'] == 'kart') {
    final cd = st.items[x['card']];
    final n = x['taksit'] is num ? (x['taksit'] as num).toInt() : 1;
    extra.add('${cd?['name'] ?? 'Kart'}${n > 1 ? ' · $n taksit' : ''}');
  } else if (x['pay'] == 'nakit') {
    extra.add('Nakit');
  }
  if (sub != null && x['cat'] != 'fatura' && sub.n != t) extra.add(sub.n);
  if (d(x['litre']) > 0) extra.add('${inNum(x['litre'])} L · ${tl(d(x['amount']) / d(x['litre']))}/L');
  if (d(x['km']) > 0) extra.add('${tl0(d(x['km'])).substring(1)} km');
  final note = (x['note'] ?? '') as String;
  if (note.isNotEmpty && note != t) extra.add(note);
  return TxRow(
    color: hex(ct.c),
    title: t,
    sub: extra.join(' · '),
    amount: tl(d(x['amount'])),
    onTap: () => x['cat'] == 'market' ? receiptForm(c, st, x) : expForm(c, st, x),
  );
}
