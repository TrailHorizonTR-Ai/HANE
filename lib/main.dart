// Hane — Windows masaüstü ve web (iPhone) sürümü.
import 'dart:ui' show AppExitResponse;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'calc.dart';
import 'data.dart';
import 'forms.dart';
import 'sync.dart';
import 'util.dart' show ym;
import 'views/analiz.dart';
import 'views/arac.dart';
import 'views/hesap.dart';
import 'views/hobi.dart';
import 'views/common.dart';
import 'views/maas.dart';
import 'views/others.dart';
import 'views/ozet.dart';
import 'widgets.dart';
import 'win.dart' as win;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Bir ekran hata verirse gri kutu yerine hatanın kendisini göster (bildirmesi kolay olsun).
  ErrorWidget.builder = (details) => Material(
        color: const Color(0xFFFFF1F0),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: SelectableText(
              'Bu bölüm gösterilirken bir hata oluştu. Bu metni kopyalayıp gönderebilirsin:\n\n${details.exceptionAsString()}\n\n${details.stack?.toString().split('\n').take(8).join('\n') ?? ''}',
              style: const TextStyle(color: Color(0xFF8A1C14), fontSize: 13),
            ),
          ),
        ),
      );
  final st = Store();
  final sy = Sync(st);
  st.init().then((_) => sy.init());
  runApp(HaneApp(st, sy));
}

class HaneApp extends StatelessWidget {
  final Store st;
  final Sync sy;
  const HaneApp(this.st, this.sy, {super.key});

  ThemeData _theme(Brightness b) {
    final p = b == Brightness.dark ? Pal.dark : Pal.light;
    final scheme = ColorScheme.fromSeed(seedColor: cBrand, brightness: b).copyWith(
      primary: b == Brightness.dark ? const Color(0xFF5FD3A6) : cBrand,
      onPrimary: b == Brightness.dark ? const Color(0xFF003824) : Colors.white,
      secondary: cMustard,
      surface: p.surf,
      onSurface: p.ink,
      surfaceContainerHighest: p.card,
      outline: p.ln,
      outlineVariant: p.ln,
    );
    OutlineInputBorder ib(Color col, [double w = 1]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: col, width: w));
    final base = ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      fontFamily: 'Manrope',
      dividerColor: p.ln,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink, fontFamily: 'Manrope'),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(color: const Color(0xFF101828), borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(color: Colors.white, fontSize: 12.5, fontFamily: 'Manrope', fontWeight: FontWeight.w600),
      ),
      dividerTheme: DividerThemeData(color: p.ln, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.card,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: ib(p.ln),
        enabledBorder: ib(p.ln),
        focusedBorder: ib(scheme.primary, 1.6),
        hintStyle: TextStyle(color: p.mut, fontWeight: FontWeight.w500),
      ),
      dialogTheme: DialogThemeData(
          backgroundColor: p.surf, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26))),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surf,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: p.surf,
        showDragHandle: true,
        dragHandleColor: p.ln,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF101828),
        contentTextStyle: const TextStyle(color: Colors.white, fontFamily: 'Manrope', fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      popupMenuTheme:
          PopupMenuThemeData(color: p.surf, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      menuTheme:
          MenuThemeData(style: MenuStyle(backgroundColor: WidgetStatePropertyAll(p.surf), surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent))),
      listTileTheme: ListTileThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), iconColor: p.mut),
      checkboxTheme: CheckboxThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          side: WidgetStatePropertyAll(BorderSide(color: p.ln)),
          textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w700)),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide(color: p.ln),
        labelStyle: TextStyle(color: p.ink, fontFamily: 'Manrope', fontWeight: FontWeight.w600),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w700),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surf,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: .12),
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontFamily: 'Manrope',
              fontSize: 11.5,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
              color: s.contains(WidgetState.selected) ? scheme.primary : p.mut,
            )),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(size: 24, color: s.contains(WidgetState.selected) ? scheme.primary : p.mut)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: cBrand,
        foregroundColor: Colors.white,
        elevation: 4,
        highlightElevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Hane',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: ThemeMode.system,
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Shell(st, sy),
      );
}

class _Tab {
  final String key, name;
  final Color color;
  final IconData icon;
  const _Tab(this.key, this.name, this.color, this.icon);
}

const _filled = {
  'ozet': Icons.dashboard_rounded,
  'market': Icons.shopping_basket_rounded,
  'kartlar': Icons.credit_card_rounded,
  'krediler': Icons.account_balance_rounded,
};

const _tabs = [
  _Tab('ozet', 'Özet', cBrand, Icons.dashboard_outlined),
  _Tab('analiz', 'Analiz', Color(0xFF00A3B4), Icons.donut_large_outlined),
  _Tab('maas', 'Maaş', cBrand, Icons.account_balance_wallet_outlined),
  _Tab('market', 'Market', cGreen, Icons.shopping_basket_outlined),
  _Tab('faturalar', 'Faturalar', cAmber, Icons.receipt_long_outlined),
  _Tab('arac', 'Araç', Color(0xFF4A6FA5), Icons.directions_car_outlined),
  _Tab('hobi', 'Hobiler', cBlue, Icons.directions_run_outlined),
  _Tab('kartlar', 'Kartlar', cRed, Icons.credit_card_outlined),
  _Tab('krediler', 'Krediler', cPurple, Icons.account_balance_outlined),
];

class Shell extends StatefulWidget {
  final Store st;
  final Sync sy;
  const Shell(this.st, this.sy, {super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  String mode = 'ay';
  DateTime ref = DateTime.now();
  final _scroll = <int, Key>{};
  late final AppLifecycleListener _lc;

  Store get st => widget.st;
  Sync get sy => widget.sy;
  String get view => _tabs[tab].key;
  String get effMode => view == 'maas' ? 'ay' : mode;

  @override
  void initState() {
    super.initState();
    st.addListener(_changed);
    sy.addListener(_changed);
    _lc = AppLifecycleListener(
      onResume: () => sy.syncNow(),
      onExitRequested: () async {
        await st.flush();
        return AppExitResponse.exit;
      },
      onInactive: () => st.flush(),
    );
  }

  @override
  void dispose() {
    st.removeListener(_changed);
    sy.removeListener(_changed);
    _lc.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  void add() {
    if (view == 'market') {
      receiptForm(context, st, {});
    } else if (view == 'arac') {
      expForm(context, st, {'cat': 'arac', 'sub': 'yakit'});
    } else if (view == 'hobi') {
      expForm(context, st, {'cat': 'hobi', 'sub': 'spor'});
    } else {
      expForm(context, st, {'cat': 'diger'});
    }
  }

  Future<void> pickFolder() async {
    final p = await win.pickFolder('Hane verilerinin yazılacağı klasörü seç (örneğin Bütçem\\veriler)', start: st.dataDir);
    if (p == null || !mounted) return;
    final m = await st.useFolder(p);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  /// Hafta / Ay / Yıl seçici (koyu zemin üzerinde).
  Widget periodSeg({bool small = false}) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final m in const [('hafta', 'Hafta'), ('ay', 'Ay'), ('yil', 'Yıl')])
            GestureDetector(
              onTap: () => setState(() {
                mode = m.$1;
                ref = DateTime.now();
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(horizontal: small ? 13 : 16, vertical: small ? 7 : 9),
                decoration: BoxDecoration(
                  color: mode == m.$1 ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: mode == m.$1 ? const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2))] : null,
                ),
                child: Text(m.$2, style: TextStyle(color: mode == m.$1 ? cBrandDeep : Colors.white, fontWeight: FontWeight.w700, fontSize: small ? 13 : 14)),
              ),
            ),
        ]),
      );

  /// ‹ dönem › seçici.
  Widget periodNav({bool small = false}) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _navArrow(Icons.chevron_left_rounded, 'Önceki dönem', -1, small),
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: small ? 64 : 150),
            child: Text(perLabel(effMode, ref),
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: small ? 13 : 14)),
          ),
          _navArrow(Icons.chevron_right_rounded, 'Sonraki dönem', 1, small),
        ]),
      );

  Widget _navArrow(IconData i, String tip, int n, bool small) => Tooltip(
        message: tip,
        child: InkWell(
          onTap: () => setState(() => ref = shiftRef(effMode, ref, n)),
          borderRadius: BorderRadius.circular(10),
          child: Padding(padding: EdgeInsets.all(small ? 5 : 7), child: Icon(i, color: Colors.white, size: small ? 20 : 22)),
        ),
      );

  /// Koyu üst bölümdeki yarı saydam düğme.
  Widget hdrBtn(String t, IconData? i, VoidCallback onTap, {bool accent = false}) {
    final style = TextButton.styleFrom(
      backgroundColor: accent ? cMustard : Colors.white.withValues(alpha: .1),
      foregroundColor: accent ? const Color(0xFF2A1A00) : Colors.white,
      minimumSize: const Size(0, 42),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontFamily: 'Manrope'),
    );
    return i == null
        ? TextButton(onPressed: onTap, style: style, child: Text(t))
        : TextButton.icon(onPressed: onTap, icon: Icon(i, size: 18), label: Text(t), style: style);
  }

  Widget header(BuildContext c) {
    final showPer = view != 'kartlar' && view != 'krediler';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      decoration: BoxDecoration(gradient: brandGradient, borderRadius: BorderRadius.circular(26), boxShadow: Pal.of(c).soft),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        const Positioned(right: -60, top: -80, child: _Glow(220)),
        const Positioned(right: 160, bottom: -120, child: _Glow(200, alpha: .05)),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 20, 18),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(sy.signedIn && sy.inHousehold ? (sy.householdName ?? 'Hane') : 'Hane',
                      style: TextStyle(color: Colors.white.withValues(alpha: .65), fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: .3)),
                  Text(_tabs[tab].name,
                      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -.6, height: 1.1)),
                ]),
                const SizedBox(width: 20),
                hdrBtn('Ayarlar', Icons.tune_rounded, () => settingsForm(c, st)),
                const SizedBox(width: 8),
                accountButton(c),
                const SizedBox(width: 8),
                hdrBtn('Fiş tara', Icons.document_scanner_outlined, () => scanReceipt(c, st), accent: true),
                if (!kIsWeb) ...[const SizedBox(width: 8), hdrBtn('Rapor (PDF)', Icons.picture_as_pdf_outlined, () => reportForm(c, st, ym(ref)))],
              ]),
              if (showPer)
                Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  if (view != 'maas') periodSeg(),
                  periodNav(),
                ]),
            ],
          ),
        ),
      ]),
    );
  }

  Widget banners(BuildContext c) {
    final out = <Widget>[];
    if (st.error != null) {
      out.add(Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
            color: cAmber.withValues(alpha: .18), borderRadius: BorderRadius.circular(16), border: Border.all(color: cAmber.withValues(alpha: .5))),
        child: Text(st.error!, textAlign: TextAlign.center, style: TextStyle(color: Pal.of(c).ink, fontSize: 14, fontWeight: FontWeight.w600)),
      ));
    }
    if (st.ready && !st.customDir && !st.bannerHidden) {
      out.add(Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: cBrand, borderRadius: BorderRadius.circular(18)),
        child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, runSpacing: 8, children: [
          const Text('Veriler şu an varsayılan konuma kaydediliyor. Önceki sürümdeki “veriler” klasörünü ya da istediğin bir klasörü seçebilirsin.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 15)),
          FilledButton(
            onPressed: pickFolder,
            style: FilledButton.styleFrom(backgroundColor: cMustard, foregroundColor: const Color(0xFF2A1A00)),
            child: const Text('Klasör seç'),
          ),
          TextButton(
            onPressed: st.hideBanner,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Varsayılanda kalsın'),
          ),
        ]),
      ));
    }
    return Column(children: out);
  }

  Widget body(BuildContext c) {
    if (!st.ready) return const Center(child: CircularProgressIndicator());
    final x = Ctx(st, effMode, ref);
    switch (view) {
      case 'analiz':
        return analizView(c, x);
      case 'maas':
        return maasView(c, x, (m) => setState(() => ref = m));
      case 'market':
        return marketView(c, x);
      case 'faturalar':
        return faturaView(c, x);
      case 'arac':
        return aracView(c, x);
      case 'hobi':
        return hobiView(c, x);
      case 'kartlar':
        return kartView(c, x);
      case 'krediler':
        return krediView(c, x);
      default:
        return ozetView(c, x);
    }
  }

  Widget accountButton(BuildContext c, {bool compact = false}) {
    final s = sy.status;
    final icon = !sy.signedIn || !sy.inHousehold
        ? Icons.person_outline
        : s == 'idle'
            ? Icons.cloud_done_outlined
            : s == 'busy'
                ? Icons.sync
                : Icons.cloud_off_outlined;
    final label = sy.signedIn && sy.inHousehold ? (sy.householdName ?? 'Hane') : 'Hesap';
    if (compact) {
      return _roundBtn(icon, '$label · ${sy.statusText}', () => accountSheet(c, sy, st));
    }
    return Tooltip(
      message: sy.statusText,
      child: TextButton.icon(
        onPressed: () => accountSheet(c, sy, st),
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: TextButton.styleFrom(
          backgroundColor: Colors.white.withValues(alpha: .1),
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontFamily: 'Manrope'),
        ),
      ),
    );
  }

  static const _bottom = ['ozet', 'market', 'kartlar', 'krediler'];

  void _go(String key) => setState(() {
        tab = _tabs.indexWhere((t) => t.key == key);
        _scroll[tab] = UniqueKey();
      });

  void _more(BuildContext c) {
    showModalBottomSheet(
      context: c,
      builder: (bc) {
        final p = Pal.of(bc);
        Widget tile(IconData i, Color col, String t, VoidCallback onTap, {bool on = false}) => InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                decoration: BoxDecoration(
                  color: on ? cBrand.withValues(alpha: .08) : p.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: on ? cBrand.withValues(alpha: .4) : Colors.transparent),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  IconBadge(i, col, size: 44),
                  const SizedBox(height: 8),
                  Text(t,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                ]),
              ),
            );
        void go(VoidCallback f) {
          Navigator.of(bc).pop();
          f();
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Padding(
                  padding: EdgeInsets.fromLTRB(4, 0, 0, 12), child: Text('Tüm bölümler', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.15,
                children: [
                  for (final t in _tabs.where((t) => !_bottom.contains(t.key)))
                    tile(t.icon, t.key == 'maas' ? cBrand : t.color, t.name, () => go(() => _go(t.key)), on: t.key == view),
                ],
              ),
              const SizedBox(height: 12),
              ListTile(
                tileColor: p.card,
                leading: IconBadge(Icons.person_outline_rounded, cBrand, size: 38),
                title: const Text('Hane hesabı', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(sy.statusText, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => go(() => accountSheet(c, sy, st)),
              ),
              const SizedBox(height: 8),
              ListTile(
                tileColor: p.card,
                leading: IconBadge(Icons.tune_rounded, cBlue, size: 38),
                title: const Text('Ayarlar ve yedek', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => go(() => settingsForm(c, st)),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _roundBtn(IconData i, String tip, VoidCallback onTap) => Tooltip(
        message: tip,
        child: Material(
          color: Colors.white.withValues(alpha: .12),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(10), child: Icon(i, color: Colors.white, size: 22)),
          ),
        ),
      );

  Widget phoneHeader(BuildContext c) {
    final showPer = view != 'kartlar' && view != 'krediler';
    final hh = sy.signedIn && sy.inHousehold ? (sy.householdName ?? 'Hane') : 'Hane';
    return Container(
      decoration: const BoxDecoration(
        gradient: brandGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [BoxShadow(color: Color(0x33062F23), blurRadius: 18, offset: Offset(0, 6))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        const Positioned(right: -70, top: -90, child: _Glow(240)),
        const Positioned(left: -60, bottom: -110, child: _Glow(200, alpha: .05)),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset('assets/hane_logo.png', width: 34, height: 34, filterQuality: FilterQuality.medium),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(hh,
                        style: TextStyle(color: Colors.white.withValues(alpha: .65), fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: .3),
                        overflow: TextOverflow.ellipsis),
                    Text(_tabs[tab].name,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.4, height: 1.15),
                        overflow: TextOverflow.ellipsis),
                  ]),
                ),
                _roundBtn(Icons.document_scanner_outlined, 'Fiş tara', () => scanReceipt(c, st)),
                const SizedBox(width: 8),
                accountButton(c, compact: true),
              ]),
              if (showPer) ...[
                const SizedBox(height: 14),
                Row(children: [
                  if (view != 'maas') periodSeg(small: true),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(alignment: Alignment.centerRight, child: FittedBox(fit: BoxFit.scaleDown, child: periodNav(small: true))),
                  ),
                ]),
              ],
            ]),
          ),
        ),
      ]),
    );
  }

  Widget phone(BuildContext c, bool showFab) {
    final bi = _bottom.indexOf(view);
    return Scaffold(
      floatingActionButton: showFab ? FloatingActionButton(onPressed: add, tooltip: 'Harcama ekle', child: const Icon(Icons.add_rounded, size: 30)) : null,
      body: Column(children: [
        phoneHeader(c),
        banners(c),
        Expanded(child: KeyedSubtree(key: _scroll[tab] ?? ValueKey(tab), child: body(c))),
      ]),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(boxShadow: [BoxShadow(color: Pal.of(c).shadow, blurRadius: 20, offset: const Offset(0, -4))]),
        child: NavigationBar(
          selectedIndex: bi < 0 ? 4 : bi,
          height: 64,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (i) => i == 4 ? _more(c) : _go(_bottom[i]),
          destinations: [
            for (final k in _bottom)
              () {
                final t = _tabs.firstWhere((t) => t.key == k);
                return NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(_filled[t.key] ?? t.icon), label: t.name);
              }(),
            NavigationDestination(icon: const Icon(Icons.grid_view_rounded), label: bi < 0 ? _tabs[tab].name : 'Daha fazla'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    final narrow = MediaQuery.of(c).size.width < 760;
    final showFab = view == 'ozet' || view == 'market' || view == 'analiz' || view == 'arac' || view == 'hobi';
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): add,
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () => setState(() => ref = shiftRef(effMode, ref, -1)),
        const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): () => setState(() => ref = shiftRef(effMode, ref, 1)),
      },
      child: Focus(
        autofocus: true,
        child: narrow
            ? phone(c, showFab)
            : Scaffold(
                floatingActionButton: showFab
                    ? Tooltip(
                        message: 'Harcama ekle (Ctrl+N)',
                        child: FloatingActionButton.extended(
                          onPressed: add,
                          icon: const Icon(Icons.add_rounded, size: 26),
                          label: const Text('Harcama ekle', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        ),
                      )
                    : null,
                body: Row(children: [
                  Container(
                    decoration: BoxDecoration(color: p.surf, border: Border(right: BorderSide(color: p.ln))),
                    child: NavigationRail(
                      backgroundColor: p.surf,
                      selectedIndex: tab,
                      labelType: NavigationRailLabelType.all,
                      minWidth: 92,
                      leading: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 18, 0, 18),
                        child: Column(children: [
                          ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset('assets/hane_logo.png', width: 48, height: 48, filterQuality: FilterQuality.medium)),
                          const SizedBox(height: 6),
                          const Text('Hane', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: cBrand, letterSpacing: -.2)),
                        ]),
                      ),
                      onDestinationSelected: (i) => setState(() {
                        tab = i;
                        _scroll[i] = UniqueKey();
                      }),
                      indicatorColor: cBrand.withValues(alpha: .1),
                      indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      selectedLabelTextStyle: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 13),
                      unselectedLabelTextStyle: TextStyle(color: p.mut, fontWeight: FontWeight.w600, fontSize: 13),
                      destinations: [
                        for (final t in _tabs)
                          NavigationRailDestination(
                            icon: Icon(t.icon, color: p.mut),
                            selectedIcon: Icon(t.icon, color: t.color),
                            label: Text(t.name),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(children: [
                      header(c),
                      banners(c),
                      Expanded(child: KeyedSubtree(key: _scroll[tab] ?? ValueKey(tab), child: body(c))),
                    ]),
                  ),
                ]),
              ),
      ),
    );
  }
}

/// Koyu zemindeki yumuşak ışık halkası (süs).
class _Glow extends StatelessWidget {
  final double size;
  final double alpha;
  const _Glow(this.size, {this.alpha = .08});
  @override
  Widget build(BuildContext c) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [Colors.white.withValues(alpha: alpha * 1.6), Colors.white.withValues(alpha: 0)]),
            border: Border.all(color: Colors.white.withValues(alpha: alpha), width: 1.2),
          ),
        ),
      );
}
