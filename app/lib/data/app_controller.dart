import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import 'audio_service.dart';
import 'local_storage_service.dart';

/// Holds app state with Hybrid Data Architecture:
/// - Entitlements & Profiles mirror Server DB (MySQL)
/// - Habit approvals, Golden Stars, game milestones, stories explored & settings persist ON DEVICE.
class AppController extends ChangeNotifier {
  AppController({
    required this.mythology,
    required this.nature,
    required List<HabitTemplate> defaultHabits,
    LocalStorageService? storage,
  })  : habits = List<HabitTemplate>.from(defaultHabits),
        _storage = storage;

  final List<ContentItem> mythology;
  final List<ContentItem> nature;
  final List<HabitTemplate> habits;
  final LocalStorageService? _storage;

  // Synced from Server DB
  final List<ChildProfile> profiles = [
    ChildProfile(
      id: 'local-kid-1',
      nickname: 'Aarav',
      avatarEmoji: '🌼',
      ageZone: AgeZone.toddler,
      preferredLang: AppLang.hi,
    ),
  ];
  int activeProfileIndex = 0;

  String activePlanCode = 'trial_7d';
  bool isTrialActive = true;
  bool earlyBirdEligible = true;
  int maxChildProfiles = 3;
  String? authToken;
  String? offlineEntitlementToken;

  // Stored STRICTLY on user's device storage (SharedPreferences JSON now; Drift/SQLite ready)
  final Map<String, Set<String>> _completedHabitsByProfile = {};
  final Map<String, int> _starsByProfile = {};
  final Map<String, Set<String>> _itemsLearnedByProfile = {};
  final Map<String, int> _gamesPlayedByProfile = {};
  final Map<String, Set<String>> _streakDaysByProfile = {};
  final List<HabitTemplate> _customHabits = [];
  bool eyeProtectionWarmMode = false;
  bool soundMuted = false;
  int? bedtimeMinutesLeft;
  bool bedtimeExpired = false;
  Timer? _bedtimeTimer;

  Future<void> hydrateFromDevice() async {
    final snap = await _storage?.load();
    if (snap == null) return;
    if (snap.profiles.isNotEmpty) {
      profiles
        ..clear()
        ..addAll(snap.profiles);
      activeProfileIndex = 0;
    }
    _completedHabitsByProfile
      ..clear()
      ..addAll(snap.completedHabitsByProfile);
    _starsByProfile
      ..clear()
      ..addAll(snap.starsByProfile);
    _itemsLearnedByProfile
      ..clear()
      ..addAll(snap.itemsLearnedByProfile);
    _gamesPlayedByProfile
      ..clear()
      ..addAll(snap.gamesPlayedByProfile);
    _streakDaysByProfile
      ..clear()
      ..addAll(snap.streakDaysByProfile);
    _customHabits
      ..clear()
      ..addAll(snap.customHabits);
    habits.addAll(snap.customHabits);
    eyeProtectionWarmMode = snap.eyeProtectionWarmMode;
    soundMuted = snap.soundMuted;
    AudioService.instance.muted = soundMuted;
    activePlanCode = snap.activePlanCode;
    isTrialActive = snap.isTrialActive;
    maxChildProfiles = snap.maxChildProfiles;
    authToken = snap.authToken;
    offlineEntitlementToken = snap.offlineEntitlementToken;
    notifyListeners();
  }

  void _persist() {
    final store = _storage;
    if (store == null) return;
    unawaited(
      store.save(
        DeviceSnapshot(
          profiles: profiles,
          completedHabitsByProfile: _completedHabitsByProfile,
          starsByProfile: _starsByProfile,
          itemsLearnedByProfile: _itemsLearnedByProfile,
          gamesPlayedByProfile: _gamesPlayedByProfile,
          streakDaysByProfile: _streakDaysByProfile,
          customHabits: _customHabits,
          eyeProtectionWarmMode: eyeProtectionWarmMode,
          soundMuted: soundMuted,
          activePlanCode: activePlanCode,
          isTrialActive: isTrialActive,
          maxChildProfiles: maxChildProfiles,
          authToken: authToken,
          offlineEntitlementToken: offlineEntitlementToken,
        ),
      ),
    );
  }

  ChildProfile get activeProfile => profiles[activeProfileIndex];
  AppLang get lang => activeProfile.preferredLang;
  AgeZone get zone => activeProfile.ageZone;

  bool get hasFullAccess =>
      activePlanCode != 'free_starter' || isTrialActive;

  Set<String> get completedHabits =>
      _completedHabitsByProfile.putIfAbsent(activeProfile.id, () => <String>{});

  int get stars => _starsByProfile[activeProfile.id] ?? 0;
  int get itemsLearnedCount =>
      (_itemsLearnedByProfile[activeProfile.id] ?? <String>{}).length;
  int get gamesPlayedCount => _gamesPlayedByProfile[activeProfile.id] ?? 0;

  Set<String> get streakDays =>
      _streakDaysByProfile.putIfAbsent(activeProfile.id, () => <String>{});

  String _dateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  /// Last 7 days booleans [6 days ago ... today] for the visual streak row.
  List<bool> get last7DaysStatus {
    final now = DateTime.now();
    final days = streakDays;
    return List.generate(7, (idx) {
      final d = now.subtract(Duration(days: 6 - idx));
      return days.contains(_dateKey(d));
    });
  }

  int get currentStreakCount {
    final days = streakDays;
    var count = 0;
    var cursor = DateTime.now();
    while (days.contains(_dateKey(cursor))) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  void toggleMute() {
    soundMuted = !soundMuted;
    AudioService.instance.muted = soundMuted;
    _persist();
    notifyListeners();
  }

  static const List<PricingPlanUi> mainPaywallPlans = [
    PricingPlanUi(
      code: 'pass_3m',
      title: '3-Month Trial Pass',
      badge: 'Low Risk',
      priceInr: 149,
      subLabel: '~₹50 / mo • 1 Kid',
      features: [
        'Full app access for 90 days',
        'On-device Dadi-Nani Voice Studio',
        'One-Time UPI • No Auto-Debit',
      ],
      isRecommended: false,
      maxKids: 1,
      allowsAutoPay: false,
    ),
    PricingPlanUi(
      code: 'annual_launch',
      title: 'Annual Family Pass',
      badge: '⭐ Most Popular',
      priceInr: 299,
      subLabel: 'Launch ₹299/yr (reg. ₹399) • ~₹25/mo',
      features: [
        'Up to 3 sibling profiles',
        '50+ Printable PDFs + Voice Studio',
        'Saves 33% vs 3-Month pass',
      ],
      isRecommended: true,
      maxKids: 3,
      allowsAutoPay: true,
    ),
    PricingPlanUi(
      code: 'lifetime_early',
      title: 'Founding Lifetime',
      badge: 'Best Value',
      priceInr: 799,
      subLabel: '7-Day Offer ₹799 (reg. ₹999) • Forever',
      features: [
        'Up to 3 sibling profiles (Ages 1–6)',
        'All future packs & regional languages',
        'Grandfathered price protection',
      ],
      isRecommended: false,
      maxKids: 3,
      allowsAutoPay: false,
    ),
  ];

  void selectProfile(int index) {
    if (index >= 0 && index < profiles.length) {
      activeProfileIndex = index;
      notifyListeners();
    }
  }

  void setZone(AgeZone newZone, {bool manualOverride = true}) {
    activeProfile.ageZone = newZone;
    activeProfile.manualZoneOverride = manualOverride;
    _persist();
    notifyListeners();
  }

  void toggleLanguage() {
    activeProfile.preferredLang =
        activeProfile.preferredLang == AppLang.hi ? AppLang.en : AppLang.hi;
    _persist();
    notifyListeners();
  }

  bool addChildProfile(String nickname, String avatarEmoji, AgeZone zone) {
    if (profiles.length >= maxChildProfiles) return false;
    final clean = nickname.trim();
    if (clean.isEmpty) return false;
    profiles.add(
      ChildProfile(
        id: 'local-kid-${DateTime.now().millisecondsSinceEpoch}',
        nickname: clean,
        avatarEmoji: avatarEmoji,
        ageZone: zone,
        preferredLang: lang,
      ),
    );
    activeProfileIndex = profiles.length - 1;
    _persist();
    notifyListeners();
    return true;
  }

  void markItemLearned(String itemId) {
    final set =
        _itemsLearnedByProfile.putIfAbsent(activeProfile.id, () => <String>{});
    if (set.add(itemId)) {
      _starsByProfile[activeProfile.id] = stars + 1;
      _persist();
      notifyListeners();
    }
  }

  void recordGameCompleted() {
    _gamesPlayedByProfile[activeProfile.id] = gamesPlayedCount + 1;
    _starsByProfile[activeProfile.id] = stars + 2;
    _persist();
    notifyListeners();
  }

  void approveHabitDone(String habitId) {
    final set = completedHabits;
    if (set.add(habitId)) {
      _starsByProfile[activeProfile.id] = stars + 1;
      streakDays.add(_dateKey(DateTime.now()));
      unawaited(AudioService.instance.playStarChime());
      _persist();
      notifyListeners();
    }
  }

  void addCustomHabit(String titleEn, String titleHi, String slot) {
    final cleanEn = titleEn.trim();
    if (cleanEn.isEmpty) return;
    final custom = HabitTemplate(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      slot: slot,
      title: BilingualText(
        hi: titleHi.trim().isEmpty ? cleanEn : titleHi.trim(),
        en: cleanEn,
      ),
      iconKey: 'heart',
      isFreeStarter: true,
      displayOrder: habits.length + 1,
    );
    _customHabits.add(custom);
    habits.add(custom);
    _persist();
    notifyListeners();
  }

  void toggleEyeProtection(bool enabled) {
    eyeProtectionWarmMode = enabled;
    _persist();
    notifyListeners();
  }

  void startBedtimeTimer(int minutes) {
    _bedtimeTimer?.cancel();
    bedtimeMinutesLeft = minutes;
    bedtimeExpired = false;
    notifyListeners();

    _bedtimeTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (bedtimeMinutesLeft == null) {
        timer.cancel();
        return;
      }
      if (bedtimeMinutesLeft! <= 1) {
        bedtimeMinutesLeft = 0;
        bedtimeExpired = true;
        timer.cancel();
      } else {
        bedtimeMinutesLeft = bedtimeMinutesLeft! - 1;
      }
      notifyListeners();
    });
  }

  void clearBedtimeTimer() {
    _bedtimeTimer?.cancel();
    bedtimeMinutesLeft = null;
    bedtimeExpired = false;
    notifyListeners();
  }

  /// Simulates verified Razorpay + UPI payment activation (in prod: calls NestJS /payments/razorpay/verify)
  void activatePlanAfterVerifiedPayment(PricingPlanUi plan) {
    activePlanCode = plan.code;
    isTrialActive = false;
    maxChildProfiles = plan.maxKids;
    _persist();
    notifyListeners();
  }

  bool redeemGiftCodeDemo(String rawCode) {
    final norm = rawCode.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (norm == 'BALKADAM2026DEMO') {
      activePlanCode = 'annual_regular';
      isTrialActive = false;
      maxChildProfiles = 3;
      _persist();
      notifyListeners();
      return true;
    }
    return false;
  }

  /// DPDP Act 2023 + Google Play: clears all local device progress & tokens
  Future<void> resetAndDeleteLocalAccountData() async {
    _completedHabitsByProfile.clear();
    _starsByProfile.clear();
    _itemsLearnedByProfile.clear();
    _gamesPlayedByProfile.clear();
    habits.removeWhere((h) => h.id.startsWith('custom_'));
    _customHabits.clear();
    profiles
      ..clear()
      ..add(
        ChildProfile(
          id: 'local-kid-1',
          nickname: 'Aarav',
          avatarEmoji: '🌼',
          ageZone: AgeZone.toddler,
          preferredLang: AppLang.hi,
        ),
      );
    activeProfileIndex = 0;
    activePlanCode = 'free_starter';
    isTrialActive = false;
    maxChildProfiles = 1;
    authToken = null;
    offlineEntitlementToken = null;
    await _storage?.clearAll();
    notifyListeners();
  }

  String offlineTipForParent() {
    final name = activeProfile.nickname;
    if (lang == AppLang.hi) {
      if (itemsLearnedCount < 3) {
        return 'आज किचन में $name के साथ 2 पीले या लाल फल ढूंढें और उनका नाम बोलें।';
      }
      return 'सोने से पहले $name से पूछें: "आज आपने किसको Thank You या Pranam कहा?"';
    }
    if (itemsLearnedCount < 3) {
      return 'Ask $name to spot 2 yellow or red fruits in the kitchen today and name them together!';
    }
    return 'At bedtime, ask $name: "Who did you say Pranam or Thank You to today?"';
  }

  @override
  void dispose() {
    _bedtimeTimer?.cancel();
    super.dispose();
  }
}
