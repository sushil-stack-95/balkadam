import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/audio_service.dart';
import '../models/models.dart';
import '../widgets/warm_theme.dart';

class _CelestialBody {
  const _CelestialBody({
    required this.nameHi,
    required this.nameEn,
    required this.kind,
    required this.color,
    required this.size,
    required this.factHi,
    required this.factEn,
  });

  final String nameHi;
  final String nameEn;
  final String kind;
  final Color color;
  final double size;
  final String factHi;
  final String factEn;
}

/// Scientifically accurate Solar System (v1.5):
/// Sun (star) + 8 planets (Mercury through Neptune) + Earth's Moon (natural satellite).
class SolarSystemScreen extends StatefulWidget {
  const SolarSystemScreen({super.key, required this.lang});
  final AppLang lang;

  @override
  State<SolarSystemScreen> createState() => _SolarSystemScreenState();
}

class _SolarSystemScreenState extends State<SolarSystemScreen> {
  static const List<_CelestialBody> _bodies = [
    _CelestialBody(
      nameHi: 'सूर्य (Suraj)',
      nameEn: 'Sun',
      kind: 'Star',
      color: Color(0xFFFFB703),
      size: 64,
      factHi: 'सूर्य एक तारा है — यही हमें रोशनी और गर्माहट देता है!',
      factEn: 'The Sun is our star — it gives Earth light and warmth!',
    ),
    _CelestialBody(
      nameHi: 'बुध (Budh)',
      nameEn: 'Mercury',
      kind: 'Planet 1',
      color: Color(0xFFBDBDBD),
      size: 30,
      factHi: 'सूर्य के सबसे पास और सबसे छोटा ग्रह।',
      factEn: 'Smallest planet and closest to the Sun!',
    ),
    _CelestialBody(
      nameHi: 'शुक्र (Shukra)',
      nameEn: 'Venus',
      kind: 'Planet 2',
      color: Color(0xFFE9C46A),
      size: 38,
      factHi: 'सबसे चमकीला और सबसे गर्म ग्रह।',
      factEn: 'Brightest and hottest planet in our Solar System!',
    ),
    _CelestialBody(
      nameHi: 'पृथ्वी (Prithvi)',
      nameEn: 'Earth',
      kind: 'Planet 3',
      color: Color(0xFF2A9D8F),
      size: 42,
      factHi: 'हमारा प्यारा घर — जहाँ हवा, पानी और पेड़-पौधे हैं!',
      factEn: 'Our home planet — full of water, air, trees, and life!',
    ),
    _CelestialBody(
      nameHi: 'चंद्रमा (Chaand)',
      nameEn: 'Moon',
      kind: 'Natural Satellite',
      color: Color(0xFFECEFF1),
      size: 28,
      factHi: 'चंद्रमा ग्रह नहीं है — यह पृथ्वी के चारों ओर घूमने वाला प्राकृतिक उपग्रह है।',
      factEn: 'The Moon is Earth’s natural satellite (not a planet!).',
    ),
    _CelestialBody(
      nameHi: 'मंगल (Mangal)',
      nameEn: 'Mars',
      kind: 'Planet 4',
      color: Color(0xFFE76F51),
      size: 34,
      factHi: 'लाल मिट्टी के कारण इसे "लाल ग्रह" कहते हैं।',
      factEn: 'Called the Red Planet because of its rusty red dust!',
    ),
    _CelestialBody(
      nameHi: 'बृहस्पति (Guru)',
      nameEn: 'Jupiter',
      kind: 'Planet 5',
      color: Color(0xFFDDA15E),
      size: 56,
      factHi: 'सौरमंडल का सबसे बड़ा ग्रह!',
      factEn: 'The biggest planet in our entire Solar System!',
    ),
    _CelestialBody(
      nameHi: 'शनि (Shani)',
      nameEn: 'Saturn',
      kind: 'Planet 6',
      color: Color(0xFFF4D35E),
      size: 50,
      factHi: 'बर्फ और चट्टानों के सुंदर छल्लों वाला ग्रह!',
      factEn: 'Famous for its sparkling rings of ice and dust!',
    ),
    _CelestialBody(
      nameHi: 'अरुण (Uranus)',
      nameEn: 'Uranus',
      kind: 'Planet 7',
      color: Color(0xFF8ECAE6),
      size: 40,
      factHi: 'हल्का नीला बर्फीला ग्रह जो करवट लेकर घूमता है।',
      factEn: 'An icy blue planet that rolls gently on its side!',
    ),
    _CelestialBody(
      nameHi: 'वरुण (Neptune)',
      nameEn: 'Neptune',
      kind: 'Planet 8',
      color: Color(0xFF457B9D),
      size: 40,
      factHi: 'सूर्य से सबसे दूर का तेज़ हवाओं वाला नीला ग्रह।',
      factEn: 'Deep blue, windy planet farthest from the Sun!',
    ),
  ];

  int _selected = 3; // Earth
  double _rotation = 0.0; // 0 = Day, 1 = Night

  @override
  Widget build(BuildContext context) {
    final b = _bodies[_selected];
    final isHi = widget.lang == AppLang.hi;
    final isNight = _rotation > 0.5;
    final skyColor = Color.lerp(
      const Color(0xFF6EC6FF),
      const Color(0xFF14112B),
      _rotation,
    )!;

    return Scaffold(
      backgroundColor: const Color(0xFF0E0B20),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E0B20),
        foregroundColor: Colors.white,
        title: Text(isHi ? 'सौरमंडल और दिन-रात' : 'Solar System & Day/Night'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Sun (Star) • 8 Planets • Earth’s Moon (Satellite)',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 14),
          // Horizontal scrollable celestial selector
          SizedBox(
            height: 112,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _bodies.length,
              itemBuilder: (_, i) {
                final item = _bodies[i];
                final sel = i == _selected;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    AudioService.instance.playStarChime();
                    setState(() => _selected = i);
                  },
                  child: Container(
                    width: 86,
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: sel ? Colors.white12 : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: sel ? WarmPalette.turmeric : Colors.white12,
                        width: sel ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: min(item.size, 48),
                          height: min(item.size, 48),
                          decoration: BoxDecoration(
                            color: item.color,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: item.color.withValues(alpha: 0.45),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.nameEn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          // Selected Planet Fact Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: b.color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isHi ? b.nameHi : b.nameEn,
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                          Text(b.kind, style: const TextStyle(color: WarmPalette.turmeric, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  isHi ? b.factHi : b.factEn,
                  style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          // Interactive Day / Night Earth Rotation Control
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: skyColor,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Text(
                  isNight
                      ? (isHi ? '🌙 रात (Raat) — चाँद और तारे' : '🌙 Night — Moon & Stars')
                      : (isHi ? '☀️ दिन (Din) — चमकता सूरज' : '☀️ Day — Bright Sunshine'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isNight ? Colors.white : WarmPalette.ink,
                  ),
                ),
                const SizedBox(height: 16),
                Transform.rotate(
                  angle: _rotation * pi,
                  child: const Text('🌍', style: TextStyle(fontSize: 78)),
                ),
                const SizedBox(height: 10),
                Slider(
                  value: _rotation,
                  activeColor: WarmPalette.turmeric,
                  onChanged: (v) => setState(() => _rotation = v),
                ),
                Text(
                  isHi ? 'पृथ्वी घुमाकर दिन-रात देखें!' : 'Slide to spin Earth between Day & Night!',
                  style: TextStyle(color: isNight ? Colors.white70 : Colors.black54),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Note: In Indian cultural tradition, Navagraha is studied separately from modern astronomy (8 planets).',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
