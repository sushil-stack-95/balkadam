import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class DeviceSnapshot {
  const DeviceSnapshot({
    this.profiles = const [],
    this.completedHabitsByProfile = const {},
    this.starsByProfile = const {},
    this.itemsLearnedByProfile = const {},
    this.gamesPlayedByProfile = const {},
    this.streakDaysByProfile = const {},
    this.customHabits = const [],
    this.eyeProtectionWarmMode = false,
    this.soundMuted = false,
    this.activePlanCode = 'trial_7d',
    this.isTrialActive = true,
    this.maxChildProfiles = 3,
    this.authToken,
    this.offlineEntitlementToken,
  });

  final List<ChildProfile> profiles;
  final Map<String, Set<String>> completedHabitsByProfile;
  final Map<String, int> starsByProfile;
  final Map<String, Set<String>> itemsLearnedByProfile;
  final Map<String, int> gamesPlayedByProfile;
  final Map<String, Set<String>> streakDaysByProfile;
  final List<HabitTemplate> customHabits;
  final bool eyeProtectionWarmMode;
  final bool soundMuted;
  final String activePlanCode;
  final bool isTrialActive;
  final int maxChildProfiles;
  final String? authToken;
  final String? offlineEntitlementToken;
}

/// Persists device-only state (habits, stars, game milestones, settings, cached offline token)
/// so zero personal child activity needs to be stored on our Server DB.
class LocalStorageService {
  static const String _keyState = 'balkadam_device_state_v1';

  Future<DeviceSnapshot?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyState);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final profiles = ((map['profiles'] as List<dynamic>?) ?? [])
          .map((e) {
            final p = e as Map<String, dynamic>;
            return ChildProfile(
              id: p['id'] as String,
              nickname: p['nickname'] as String,
              avatarEmoji: (p['avatarEmoji'] ?? '🌼') as String,
              ageZone: AgeZone.fromKey((p['ageZone'] ?? '3_4') as String),
              manualZoneOverride: p['manualZoneOverride'] == true,
              preferredLang: (p['preferredLang'] ?? 'hi') == 'en'
                  ? AppLang.en
                  : AppLang.hi,
            );
          })
          .toList();

      Map<String, Set<String>> decodeStringSets(String key) {
        final src = (map[key] as Map<String, dynamic>?) ?? {};
        return src.map(
          (k, v) => MapEntry(k, ((v as List<dynamic>)).map((e) => e.toString()).toSet()),
        );
      }

      Map<String, int> decodeInts(String key) {
        final src = (map[key] as Map<String, dynamic>?) ?? {};
        return src.map((k, v) => MapEntry(k, (v as num).toInt()));
      }

      final customHabits = ((map['customHabits'] as List<dynamic>?) ?? [])
          .map((e) => HabitTemplate.fromJson(e as Map<String, dynamic>))
          .toList();

      return DeviceSnapshot(
        profiles: profiles,
        completedHabitsByProfile: decodeStringSets('completedHabitsByProfile'),
        starsByProfile: decodeInts('starsByProfile'),
        itemsLearnedByProfile: decodeStringSets('itemsLearnedByProfile'),
        gamesPlayedByProfile: decodeInts('gamesPlayedByProfile'),
        streakDaysByProfile: decodeStringSets('streakDaysByProfile'),
        customHabits: customHabits,
        eyeProtectionWarmMode: map['eyeProtectionWarmMode'] == true,
        soundMuted: map['soundMuted'] == true,
        activePlanCode: (map['activePlanCode'] ?? 'trial_7d') as String,
        isTrialActive: map['isTrialActive'] != false,
        maxChildProfiles: ((map['maxChildProfiles'] ?? 3) as num).toInt(),
        authToken: map['authToken'] as String?,
        offlineEntitlementToken: map['offlineEntitlementToken'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save(DeviceSnapshot s) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'profiles': s.profiles
          .map((p) => {
                'id': p.id,
                'nickname': p.nickname,
                'avatarEmoji': p.avatarEmoji,
                'ageZone': p.ageZone.key,
                'manualZoneOverride': p.manualZoneOverride,
                'preferredLang': p.preferredLang.code,
              })
          .toList(),
      'completedHabitsByProfile': s.completedHabitsByProfile
          .map((k, v) => MapEntry(k, v.toList())),
      'starsByProfile': s.starsByProfile,
      'itemsLearnedByProfile': s.itemsLearnedByProfile
          .map((k, v) => MapEntry(k, v.toList())),
      'gamesPlayedByProfile': s.gamesPlayedByProfile,
      'streakDaysByProfile': s.streakDaysByProfile
          .map((k, v) => MapEntry(k, v.toList())),
      'customHabits': s.customHabits
          .map((h) => {
                'id': h.id,
                'slot': h.slot,
                'title': {'hi': h.title.hi, 'en': h.title.en},
                'icon_key': h.iconKey,
                'is_free_starter': h.isFreeStarter,
                'display_order': h.displayOrder,
              })
          .toList(),
      'eyeProtectionWarmMode': s.eyeProtectionWarmMode,
      'soundMuted': s.soundMuted,
      'activePlanCode': s.activePlanCode,
      'isTrialActive': s.isTrialActive,
      'maxChildProfiles': s.maxChildProfiles,
      'authToken': s.authToken,
      'offlineEntitlementToken': s.offlineEntitlementToken,
    };
    await prefs.setString(_keyState, jsonEncode(payload));
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyState);
  }
}
