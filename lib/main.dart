import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'data/backup_service.dart';
import 'data/punch_store.dart';
import 'screens/punch_card_screen.dart';
import 'theme/daylight.dart';
import 'package:flutter_svg/flutter_svg.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const PunchlyApp());
}

class PunchlyApp extends StatelessWidget {
  const PunchlyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Punchly',
    debugShowCheckedModeBanner: false,
    themeMode: ThemeMode.light,
    theme: daylight,
    builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: bars.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: child!,
    ),
    home: const _AppBootstrap(),
  );
}

class _AppBootstrap extends StatefulWidget {
  const _AppBootstrap();

  @override
  State<_AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<_AppBootstrap> {
  PunchStore? _store;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await Hive.initFlutter();
    final store = await PunchStore.open();
    if (!mounted) return;
    setState(() => _store = store);

    // Fire-and-forget: silently skipped if there's nothing to back up yet.
    try {
      await initAutoBackup();
      await writeAutoBackup(store.events, store.targetHours);
    } catch (e) {
      debugPrint("Automatic backup unavailable: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    if (store == null) {
      return Scaffold(
        backgroundColor: const Color(0xffd9efff),
        body: Center(child: SvgPicture.asset('assets/art/sun.svg', width: 72)),
      );
    }
    return PunchCardScreen(store: store);
  }
}
