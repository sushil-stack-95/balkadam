import 'package:flutter/material.dart';
import '../data/app_controller.dart';
import '../models/models.dart';
import '../widgets/parental_gate.dart';
import '../widgets/warm_theme.dart';
import 'art_screen.dart';
import 'games_screen.dart';
import 'habits_screen.dart';
import 'library_screen.dart';
import 'parent_corner_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final pages = [
          GamesScreen(controller: c),
          ArtScreen(controller: c),
          LibraryScreen(
            controller: c,
            items: c.mythology,
            title: 'Mythology',
          ),
          LibraryScreen(
            controller: c,
            items: c.nature,
            title: 'Nature',
          ),
          HabitsScreen(controller: c),
        ];

        return Stack(
          children: [
            Scaffold(
              appBar: AppBar(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${c.activeProfile.avatarEmoji} ${c.activeProfile.nickname} • ${c.zone.label}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${c.zone.subtitle} • ⭐ ${c.stars}',
                      style: const TextStyle(fontSize: 12, color: WarmPalette.mutedInk),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: c.toggleLanguage,
                    child: Text(
                      c.lang == AppLang.hi ? 'EN' : 'हिं',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Parent Corner',
                    icon: const Icon(Icons.lock_person_outlined),
                    onPressed: () async {
                      final ok = await showParentalGateDialog(
                        context,
                        reason: 'Parent Corner',
                      );
                      if (ok && context.mounted) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ParentCornerScreen(controller: c),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
              body: pages[_tab],
              bottomNavigationBar: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.sports_esports_outlined),
                    selectedIcon: const Icon(Icons.sports_esports),
                    label: c.lang == AppLang.hi ? 'खेल' : 'Games',
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.palette_outlined),
                    selectedIcon: const Icon(Icons.palette),
                    label: c.lang == AppLang.hi ? 'कला' : 'Art',
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.temple_hindu_outlined),
                    selectedIcon: const Icon(Icons.temple_hindu),
                    label: c.lang == AppLang.hi ? 'कथा' : 'Bhakti',
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.eco_outlined),
                    selectedIcon: const Icon(Icons.eco),
                    label: c.lang == AppLang.hi ? 'प्रकृति' : 'Nature',
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.star_outline),
                    selectedIcon: const Icon(Icons.star),
                    label: c.lang == AppLang.hi ? 'संस्कार' : 'Sanskar',
                  ),
                ],
              ),
            ),
            if (c.eyeProtectionWarmMode)
              IgnorePointer(
                child: Container(color: const Color(0x28FF9E2C)),
              ),
            if (c.bedtimeExpired)
              Container(
                color: Colors.black.withValues(alpha: 0.9),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🌙😴', style: TextStyle(fontSize: 68)),
                    const SizedBox(height: 16),
                    Text(
                      c.lang == AppLang.hi
                          ? 'छोटू को नींद आ गई! शुभ रात्रि!'
                          : 'Time to sleep! Good Night!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () async {
                        final ok = await showParentalGateDialog(
                          context,
                          reason: 'Dismiss Bedtime Lock',
                        );
                        if (ok) c.clearBedtimeTimer();
                      },
                      child: const Text('Parent Unlock'),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
