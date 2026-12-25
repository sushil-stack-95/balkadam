import 'dart:convert';

enum AgeZone {
  baby('1_2', 'Nanhe Kadam', '1–2 Saal • Co-Play'),
  toddler('3_4', 'Little Explorer', '3–4 Saal'),
  kids('5_6', 'Junior Champ', '5–6 Saal');

  const AgeZone(this.key, this.label, this.subtitle);
  final String key;
  final String label;
  final String subtitle;

  static AgeZone fromKey(String key) {
    return AgeZone.values.firstWhere(
      (z) => z.key == key,
      orElse: () => AgeZone.toddler,
    );
  }
}

enum AppLang {
  hi('hi', 'हिंदी'),
  en('en', 'English');

  const AppLang(this.code, this.label);
  final String code;
  final String label;
}

class BilingualText {
  const BilingualText({required this.hi, required this.en});
  final String hi;
  final String en;

  String of(AppLang lang) => lang == AppLang.hi ? hi : en;

  factory BilingualText.fromJson(Map<String, dynamic> json) {
    return BilingualText(
      hi: (json['hi'] ?? '').toString(),
      en: (json['en'] ?? '').toString(),
    );
  }
}

class QuizQuestion {
  const QuizQuestion({
    required this.question,
    required this.options,
    required this.answerIndex,
  });

  final BilingualText question;
  final List<BilingualText> options;
  final int answerIndex;

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    return QuizQuestion(
      question: BilingualText.fromJson(json['q'] as Map<String, dynamic>),
      options: (json['options'] as List<dynamic>)
          .map((e) => BilingualText.fromJson(e as Map<String, dynamic>))
          .toList(),
      answerIndex: (json['answer_index'] as num).toInt(),
    );
  }
}

class ContentItem {
  const ContentItem({
    required this.id,
    required this.category,
    required this.packId,
    required this.isFreeSample,
    required this.name,
    required this.tagline12,
    required this.summary34,
    required this.detail56,
    required this.careOrMoral56,
    required this.audio12,
    required this.audio34,
    required this.audio56,
    this.symbol,
    this.quiz = const [],
  });

  final String id;
  final String category;
  final String packId;
  final bool isFreeSample;
  final BilingualText name;
  final BilingualText tagline12;
  final BilingualText summary34;
  final BilingualText detail56;
  final BilingualText careOrMoral56;
  final BilingualText audio12;
  final BilingualText audio34;
  final BilingualText audio56;
  final BilingualText? symbol;
  final List<QuizQuestion> quiz;

  String? bundledAssetImage() {
    switch (id) {
      case 'myth_bal_ganesha':
        return 'assets/images/mythology/bal_ganesha.jpg';
      case 'myth_bal_krishna':
        return 'assets/images/mythology/bal_krishna.jpg';
      case 'myth_bal_hanuman':
        return 'assets/images/mythology/bal_hanuman.jpg';
      case 'fruit_mango':
        return 'assets/images/nature/mango.jpg';
      case 'fruit_apple':
        return 'assets/images/nature/apple.jpg';
      case 'fruit_banana':
        return 'assets/images/nature/banana.jpg';
      case 'animal_elephant':
        return 'assets/images/nature/elephant.jpg';
      case 'animal_dog':
        return 'assets/images/nature/dog.jpg';
      default:
        return null;
    }
  }

  String emojiIcon() {
    switch (id) {
      case 'myth_bal_ganesha':
        return '🐘';
      case 'myth_bal_krishna':
        return '🦚';
      case 'myth_bal_hanuman':
        return '🙏';
      case 'fruit_mango':
        return '🥭';
      case 'fruit_apple':
        return '🍎';
      case 'fruit_banana':
        return '🍌';
      case 'fruit_orange':
        return '🍊';
      case 'fruit_grapes':
        return '🍇';
      case 'fruit_papaya':
        return '🧡';
      case 'fruit_watermelon':
        return '🍉';
      case 'fruit_guava':
        return '🍐';
      case 'fruit_pomegranate':
        return '❤️';
      case 'fruit_pineapple':
        return '🍍';
      case 'fruit_strawberry':
        return '🍓';
      case 'fruit_pear':
        return '🍐';
      case 'fruit_chikoo':
        return '🥔';
      case 'fruit_coconut':
        return '🥥';
      case 'fruit_lemon':
        return '🍋';
      case 'animal_cow':
        return '🐄';
      case 'animal_elephant':
        return '🐘';
      case 'animal_dog':
        return '🐶';
      case 'animal_cat':
        return '🐱';
      case 'animal_lion':
        return '🦁';
      case 'animal_tiger':
        return '🐯';
      case 'animal_monkey':
        return '🐒';
      case 'animal_rabbit':
        return '🐰';
      case 'animal_horse':
        return '🐴';
      case 'animal_deer':
        return '🦌';
      default:
        return '🌼';
    }
  }

  factory ContentItem.fromJson(Map<String, dynamic> json) {
    final age = json['age_content'] as Map<String, dynamic>;
    final t12 = age['1_2'] as Map<String, dynamic>;
    final t34 = age['3_4'] as Map<String, dynamic>;
    final t56 = age['5_6'] as Map<String, dynamic>;
    return ContentItem(
      id: json['id'] as String,
      category: json['category'] as String,
      packId: json['pack_id'] as String,
      isFreeSample: json['is_free_sample'] == true,
      name: BilingualText.fromJson(json['name'] as Map<String, dynamic>),
      symbol: json['symbol'] != null
          ? BilingualText.fromJson(json['symbol'] as Map<String, dynamic>)
          : null,
      tagline12: BilingualText.fromJson(t12['tagline'] as Map<String, dynamic>),
      summary34: BilingualText.fromJson(t34['summary'] as Map<String, dynamic>),
      detail56: BilingualText.fromJson(
        t56['benefits_or_story'] as Map<String, dynamic>,
      ),
      careOrMoral56: BilingualText.fromJson(
        t56['care_or_moral'] as Map<String, dynamic>,
      ),
      audio12: BilingualText.fromJson(t12['audio'] as Map<String, dynamic>),
      audio34: BilingualText.fromJson(t34['audio'] as Map<String, dynamic>),
      audio56: BilingualText.fromJson(t56['audio'] as Map<String, dynamic>),
      quiz: t56['quiz'] is List
          ? (t56['quiz'] as List<dynamic>)
              .map((q) => QuizQuestion.fromJson(q as Map<String, dynamic>))
              .toList()
          : const [],
    );
  }
}

class HabitTemplate {
  const HabitTemplate({
    required this.id,
    required this.slot,
    required this.title,
    required this.iconKey,
    required this.isFreeStarter,
    required this.displayOrder,
  });

  final String id;
  final String slot;
  final BilingualText title;
  final String iconKey;
  final bool isFreeStarter;
  final int displayOrder;

  String emojiIcon() {
    switch (iconKey) {
      case 'pranam':
        return '🙏';
      case 'toothbrush':
        return '🪥';
      case 'hands':
        return '🧼';
      case 'heart':
        return '💛';
      case 'toys':
        return '🧸';
      case 'leaf':
        return '🌱';
      case 'moon':
        return '🌙';
      case 'stars':
        return '⭐';
      default:
        return '✨';
    }
  }

  factory HabitTemplate.fromJson(Map<String, dynamic> json) {
    return HabitTemplate(
      id: json['id'] as String,
      slot: json['slot'] as String,
      title: BilingualText.fromJson(json['title'] as Map<String, dynamic>),
      iconKey: (json['icon_key'] ?? 'stars') as String,
      isFreeStarter: json['is_free_starter'] == true,
      displayOrder: ((json['display_order'] ?? 0) as num).toInt(),
    );
  }
}

class ChildProfile {
  ChildProfile({
    required this.id,
    required this.nickname,
    required this.avatarEmoji,
    required this.ageZone,
    this.manualZoneOverride = false,
    this.preferredLang = AppLang.hi,
  });

  final String id;
  final String nickname;
  final String avatarEmoji;
  AgeZone ageZone;
  bool manualZoneOverride;
  AppLang preferredLang;
}

class PricingPlanUi {
  const PricingPlanUi({
    required this.code,
    required this.title,
    required this.badge,
    required this.priceInr,
    required this.subLabel,
    required this.features,
    required this.isRecommended,
    required this.maxKids,
    required this.allowsAutoPay,
  });

  final String code;
  final String title;
  final String badge;
  final int priceInr;
  final String subLabel;
  final List<String> features;
  final bool isRecommended;
  final int maxKids;
  final bool allowsAutoPay;
}

List<dynamic> decodeJsonList(String raw) => jsonDecode(raw) as List<dynamic>;
