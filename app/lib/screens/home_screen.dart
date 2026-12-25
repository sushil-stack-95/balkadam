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
                title: PopupMenuButton<int>(
                  tooltip: 'Switch Child Profile',
                  onSelected: c.selectProfile,
                  itemBuilder: (_) => List.generate(
                    c.profiles.length,
                    (i) => PopupMenuItem<int>(
                      value: i,
                      child: Row(
                        children: [
                          Text(c.profiles[i].avatarEmoji, style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 8),
                          Text('${c.profiles[i].nickname} (${c.profiles[i].ageZone.label})'),
                          if (i == c.activeProfileIndex) ...[
                            const Spacer(),
                            const Icon(Icons.check, size: 16),
                          ],
                        ],
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${c.activeProfile.avatarEmoji} ${c.activeProfile.nickname} • ${c.zone.label}',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          if (c.profiles.length > 1) const Icon(Icons.arrow_drop_down, size: 18),
                        ],
                      ),
                      Text(
                        '${c.zone.subtitle} • ⭐ ${c.stars}',
                        style: const TextStyle(fontSize: 12, color: WarmPalette.mutedInk),
                      ),
                    ],
                  ),
                ),
                actions: [
                  IconButton(
                    tooltip: c.soundMuted ? 'Unmute Sound' : 'Mute Sound',
                    icon: Icon(c.soundMuted ? Icons.volume_off : Icons.volume_up),
                    onPressed: c.toggleMute,
                  ),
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
              _BedtimeBreathingOverlay(
                lang: c.lang,
                onParentUnlock: () async {
                  final ok = await showParentalGateDialog(
                    context,
                    reason: 'Dismiss Bedtime Lock',
                  );
                  if (ok) c.clearBedtimeTimer();
                },
              ),
          ],
        );
      },
    );
  }
}

/// Calm animated breathing cloud overlay to help toddlers wind down gently at bedtime.
class _BedtimeBreathingOverlay extends StatefulWidget {
  const _BedtimeBreathingOverlay({required this.lang, required this.onParentUnlock});
  final AppLang lang;
  final VoidCallback onParentUnlock;

  @override
  State<_BedtimeBreathingOverlay> createState() => _BedtimeBreathingOverlayState();
}

class _BedtimeBreathingOverlayState extends State<_BedtimeBreathingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xF00E0B20),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _ac,
            builder: (_, _) {
              final scale = 0.85 + (_ac.value * 0.35);
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(child: Text('🌙', style: TextStyle(fontSize: 64))),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Text(
            widget.lang == AppLang.hi
                ? 'धीरे-धीरे सांस लें… छोटू को नींद आ गई! शुभ रात्रि!'
                : 'Breathe gently… Time to sleep! Good Night!',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: widget.onParentUnlock,
            child: const Text('Parent Unlock'),
          ),
        ],
      ),
    );
  }
}
