import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../data/app_controller.dart';
import '../models/models.dart';
import '../widgets/parental_gate.dart';
import '../widgets/warm_theme.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final lang = c.lang;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF0D4),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Text('⭐', style: TextStyle(fontSize: 36)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${c.activeProfile.nickname}: ${c.stars} Golden Stars',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      lang == AppLang.hi
                          ? 'मम्मी-पापा की मंजूरी के बाद ही स्टार मिलता है (saved on device).'
                          : 'Stars unlock only after Parent approval (saved on device).',
                      style: const TextStyle(fontSize: 12, color: WarmPalette.mutedInk),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 7-Day Sanskar Streak Visual Calendar + Champion Badge
        Builder(
          builder: (context) {
            final days = c.last7DaysStatus;
            final streak = c.currentStreakCount;
            final isChampion = streak >= 7;
            const labels = ['6d', '5d', '4d', '3d', '2d', 'Y', 'T'];
            return Card(
              color: isChampion ? const Color(0xFFFFF3C4) : Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(isChampion ? '🏆' : '🔥', style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isChampion
                                ? '${c.activeProfile.nickname} is a 7-Day Sanskar Champion!'
                                : (lang == AppLang.hi
                                    ? '7-दिन संस्कार स्ट्रीक: $streak दिन'
                                    : '7-Day Sanskar Streak: $streak day(s)'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ),
                        if (streak > 0)
                          IconButton(
                            tooltip: 'Share Achievement (Parents)',
                            icon: const Icon(Icons.share_outlined, size: 20),
                            onPressed: () async {
                              final ok = await showParentalGateDialog(
                                context,
                                reason: 'Share Achievement',
                              );
                              if (!ok) return;
                              await SharePlus.instance.share(
                                ShareParams(
                                  text:
                                      '🌟 ${c.activeProfile.nickname} earned ${c.stars} Golden Stars (${streak}-day Sanskar streak) on BalKadam! https://balkadam.vibears.in',
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(7, (i) {
                        final ok = days[i];
                        return Column(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: ok ? WarmPalette.saffron : Colors.black12,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(ok ? '⭐' : '·', style: const TextStyle(fontSize: 16)),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(labels[i], style: const TextStyle(fontSize: 10, color: WarmPalette.mutedInk)),
                          ],
                        );
                      }),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        for (final habit in c.habits) ...[
          Builder(
            builder: (context) {
              final done = c.completedHabits.contains(habit.id);
              final unlocked = c.hasFullAccess || habit.isFreeStarter;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Text(habit.emojiIcon(), style: const TextStyle(fontSize: 32)),
                  title: Text(
                    habit.title.of(lang),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(habit.slot.toUpperCase()),
                  trailing: done
                      ? const Chip(
                          avatar: Icon(Icons.check_circle, color: WarmPalette.safeGreen),
                          label: Text('Done ⭐'),
                        )
                      : unlocked
                          ? ElevatedButton(
                              onPressed: () async {
                                // Anti-star-farming soft Parent Gate
                                final ok = await showParentalGateDialog(
                                  context,
                                  reason: 'Parent Habit Approval',
                                );
                                if (ok) c.approveHabitDone(habit.id);
                              },
                              child: const Text('Done'),
                            )
                          : const Text('🔒 Unlock'),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
