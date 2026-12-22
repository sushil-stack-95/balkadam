import 'package:flutter/material.dart';
import 'data/app_controller.dart';
import 'data/content_repository.dart';
import 'data/local_storage_service.dart';
import 'screens/home_screen.dart';
import 'widgets/warm_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BharatSanskarApp());
}

class BharatSanskarApp extends StatefulWidget {
  const BharatSanskarApp({super.key, this.controller});
  final AppController? controller;

  @override
  State<BharatSanskarApp> createState() => _BharatSanskarAppState();
}

class _BharatSanskarAppState extends State<BharatSanskarApp> {
  AppController? _controller;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller;
    } else {
      _boot();
    }
  }

  Future<void> _boot() async {
    final bundled = await ContentRepository().loadBundled();
    final ctrl = AppController(
      mythology: bundled.mythology,
      nature: bundled.nature,
      defaultHabits: bundled.habits,
      storage: LocalStorageService(),
    );
    await ctrl.hydrateFromDevice();
    if (!mounted) return;
    setState(() => _controller = ctrl);
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BalKadam',
      debugShowCheckedModeBanner: false,
      theme: WarmPalette.buildTheme(),
      home: _controller == null
          ? const Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('🌼', style: TextStyle(fontSize: 54)),
                    SizedBox(height: 12),
                    CircularProgressIndicator(),
                  ],
                ),
              ),
            )
          : HomeScreen(controller: _controller!),
    );
  }
}
