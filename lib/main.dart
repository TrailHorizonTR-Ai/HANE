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
    final base = ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: ColorScheme.fromSeed(seedColor: cBlue, brightness: b, surface: p.bg),
      scaffoldBackgroundColor: p.bg,
      fontFamily: 'Segoe UI',
      dividerColor: p.ln,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink),
      tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 300)),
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

const _tabs = [
  _Tab('ozet', 'Özet', cBlue, Icons.dashboard_outlined),
  _Tab('analiz', 'Analiz', Color(0xFF00A3B4), Icons.donut_large_outlined),
  _Tab('maas', 'Maaş', Color(0xFF111318), Icons.account_balance_wallet_outlined),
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

  Widget header(BuildContext c) {
    final showPer = view != 'kartlar' && view != 'krediler';
    Widget seg() => Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (final m in const [('hafta', 'Hafta'), ('ay', 'Ay'), ('yil', 'Yıl')])
              TextButton(
                onPressed: () => setState(() {
                  mode = m.$1;
                  ref = DateTime.now();
                }),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  backgroundColor: mode == m.$1 ? Colors.white : Colors.transparent,
                  foregroundColor: mode == m.$1 ? const Color(0xFF111318) : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
                child: Text(m.$2),
              ),
          ]),
        );
    Widget navBtn(String t, String tip, int n) => IconButton(
          tooltip: tip,
          onPressed: () => setState(() => ref = shiftRef(effMode, ref, n)),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white.withValues(alpha: .1),
            foregroundColor: Colors.white,
            minimumSize: const Size(44, 44),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: Text(t, style: const TextStyle(fontSize: 22, color: Colors.white)),
        );
    return Material(
      color: Pal.of(c).top,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Text(_tabs[tab].name, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.5, height: 1.05)),
                const SizedBox(width: 16),
                TextButton(
                  onPressed: () => settingsForm(c, st),
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: .1),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  child: const Text('Ayarlar'),
                ),
                const SizedBox(width: 8),
                accountButton(c),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => scanReceipt(c, st),
                  icon: const Icon(Icons.document_scanner_outlined, size: 18),
                  label: const Text('Fiş tara'),
                  style: TextButton.styleFrom(
                    backgroundColor: cGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (!kIsWeb) const SizedBox(width: 8),
                if (!kIsWeb)
                  TextButton.icon(
                    onPressed: () => reportForm(c, st, ym(ref)),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Rapor (PDF)'),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: .1),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      textStyle: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
              ]),
              if (showPer)
                Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  if (view != 'maas') seg(),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    navBtn('‹', 'Önceki dönem', -1),
                    SizedBox(
                      width: 170,
                      child:
                          Text(perLabel(effMode, ref), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    ),
                    navBtn('›', 'Sonraki dönem', 1),
                  ]),
                ]),
            ],
          ),
        ),
        const SizedBox(
          height: 10,
          child: Row(children: [
            Expanded(child: ColoredBox(color: cRed)),
            Expanded(child: ColoredBox(color: cBlue)),
            Expanded(child: ColoredBox(color: cAmber)),
            Expanded(child: ColoredBox(color: cGreen)),
          ]),
        ),
      ]),
    );
  }

  Widget banners(BuildContext c) {
    final out = <Widget>[];
    if (st.error != null) {
      out.add(Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: cAmber,
        child: Text(st.error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF111318), fontSize: 14)),
      ));
    }
    if (st.ready && !st.customDir && !st.bannerHidden) {
      out.add(Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: cBlue,
        child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, runSpacing: 8, children: [
          const Text('Veriler şu an varsayılan konuma kaydediliyor. Önceki sürümdeki “veriler” klasörünü ya da istediğin bir klasörü seçebilirsin.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 15)),
          FilledButton(
            onPressed: pickFolder,
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF0A3AA8)),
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
      return IconButton(tooltip: '$label · ${sy.statusText}', onPressed: () => accountSheet(c, sy, st), icon: Icon(icon, color: Colors.white));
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
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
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
      showDragHandle: true,
      builder: (bc) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final t in _tabs.where((t) => !_bottom.contains(t.key)))
            ListTile(
              leading: Icon(t.icon, color: t.key == 'maas' ? Pal.of(bc).ink : t.color),
              title: Text(t.name, style: TextStyle(fontWeight: t.key == view ? FontWeight.w800 : FontWeight.w500)),
              onTap: () {
                Navigator.of(bc).pop();
                _go(t.key);
              },
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Hane hesabı'),
            subtitle: Text(sy.statusText),
            onTap: () {
              Navigator.of(bc).pop();
              accountSheet(c, sy, st);
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Ayarlar ve yedek'),
            onTap: () {
              Navigator.of(bc).pop();
              settingsForm(c, st);
            },
          ),
        ]),
      ),
    );
  }

  Widget phoneHeader(BuildContext c) {
    final showPer = view != 'kartlar' && view != 'krediler';
    Widget chip(String k, String t) => GestureDetector(
          onTap: () => setState(() {
            mode = k;
            ref = DateTime.now();
          }),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: mode == k ? Colors.white : Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(8)),
            child: Text(t, style: TextStyle(color: mode == k ? const Color(0xFF111318) : Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
          ),
        );
    return Material(
      color: Pal.of(c).top,
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 4, 4),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/hane_logo.png', width: 30, height: 30)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_tabs[tab].name,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
              ),
              IconButton(tooltip: 'Fiş tara', onPressed: () => scanReceipt(c, st), icon: const Icon(Icons.document_scanner_outlined, color: Colors.white)),
              accountButton(c, compact: true),
            ]),
          ),
          if (showPer)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
              child: Row(children: [
                if (view != 'maas') ...[chip('hafta', 'Hafta'), const SizedBox(width: 4), chip('ay', 'Ay'), const SizedBox(width: 4), chip('yil', 'Yıl')],
                const Spacer(),
                IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => ref = shiftRef(effMode, ref, -1)),
                    icon: const Icon(Icons.chevron_left, color: Colors.white)),
                Text(perLabel(effMode, ref), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => ref = shiftRef(effMode, ref, 1)),
                    icon: const Icon(Icons.chevron_right, color: Colors.white)),
              ]),
            ),
          const SizedBox(
            height: 6,
            child: Row(children: [
              Expanded(child: ColoredBox(color: cRed)),
              Expanded(child: ColoredBox(color: cBlue)),
              Expanded(child: ColoredBox(color: cAmber)),
              Expanded(child: ColoredBox(color: cGreen)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget phone(BuildContext c, bool showFab) {
    final bi = _bottom.indexOf(view);
    return Scaffold(
      floatingActionButton: showFab
          ? FloatingActionButton(
              onPressed: add, backgroundColor: cBlue, foregroundColor: Colors.white, shape: const CircleBorder(), child: const Icon(Icons.add, size: 30))
          : null,
      body: Column(children: [
        phoneHeader(c),
        banners(c),
        Expanded(child: KeyedSubtree(key: _scroll[tab] ?? ValueKey(tab), child: body(c))),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: bi < 0 ? 4 : bi,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (i) => i == 4 ? _more(c) : _go(_bottom[i]),
        destinations: [
          for (final k in _bottom)
            () {
              final t = _tabs.firstWhere((t) => t.key == k);
              return NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.icon, color: t.color), label: t.name);
            }(),
          NavigationDestination(icon: const Icon(Icons.menu), label: bi < 0 ? _tabs[tab].name : 'Daha fazla'),
        ],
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
                        child: FloatingActionButton.large(
                          onPressed: add,
                          backgroundColor: cBlue,
                          foregroundColor: Colors.white,
                          shape: const CircleBorder(),
                          child: const Icon(Icons.add, size: 36),
                        ),
                      )
                    : null,
                body: Row(children: [
                  Container(
                    decoration: BoxDecoration(border: Border(right: BorderSide(color: p.ln))),
                    child: NavigationRail(
                      backgroundColor: p.bg,
                      selectedIndex: tab,
                      labelType: NavigationRailLabelType.all,
                      minWidth: 92,
                      leading: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 18, 0, 18),
                        child: Column(children: [
                          ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset('assets/hane_logo.png', width: 48, height: 48)),
                          const SizedBox(height: 6),
                          const Text('Hane', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                        ]),
                      ),
                      onDestinationSelected: (i) => setState(() {
                        tab = i;
                        _scroll[i] = UniqueKey();
                      }),
                      indicatorColor: p.card,
                      selectedLabelTextStyle: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 13),
                      unselectedLabelTextStyle: TextStyle(color: p.mut, fontWeight: FontWeight.w600, fontSize: 13),
                      destinations: [
                        for (final t in _tabs)
                          NavigationRailDestination(
                            icon: Icon(t.icon, color: p.mut),
                            selectedIcon: Icon(t.icon, color: t.key == 'maas' ? p.ink : t.color),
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
