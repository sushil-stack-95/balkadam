import 'package:flutter/services.dart';
import '../models/models.dart';

class BundledContent {
  const BundledContent({
    required this.mythology,
    required this.nature,
    required this.habits,
  });

  final List<ContentItem> mythology;
  final List<ContentItem> nature;
  final List<HabitTemplate> habits;
}

/// Offline-first repository reading validated JSON v2 packs bundled in assets/content/.
/// In production, downloaded pack updates from S3/CloudFront override these safely on device.
class ContentRepository {
  Future<BundledContent> loadBundled() async {
    final mythRaw = await rootBundle.loadString('assets/content/mvp_mythology.json');
    final natureRaw = await rootBundle.loadString('assets/content/mvp_nature.json');
    final habitsRaw = await rootBundle.loadString('assets/content/default_habits.json');

    final mythology = decodeJsonList(mythRaw)
        .map((e) => ContentItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final nature = decodeJsonList(natureRaw)
        .map((e) => ContentItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final habits = decodeJsonList(habitsRaw)
        .map((e) => HabitTemplate.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

    return BundledContent(mythology: mythology, nature: nature, habits: habits);
  }
}
