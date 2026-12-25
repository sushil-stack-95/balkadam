import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../data/app_controller.dart';
import '../data/audio_service.dart';
import '../models/models.dart';
import '../widgets/parental_gate.dart';
import '../widgets/warm_theme.dart';

/// Saved artwork item kept strictly on-device (zero cloud upload).
class SavedArtwork {
  SavedArtwork({
    required this.id,
    required this.title,
    required this.pngBytes,
    required this.filePath,
    required this.createdAt,
  });

  final String id;
  final String title;
  final Uint8List pngBytes;
  final String? filePath;
  final DateTime createdAt;
}

class ArtScreen extends StatefulWidget {
  const ArtScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<ArtScreen> createState() => _ArtScreenState();
}

class _ArtScreenState extends State<ArtScreen> {
  final List<SavedArtwork> _gallery = [];

  @override
  void initState() {
    super.initState();
    _loadSavedFromDisk();
  }

  Future<Directory?> _galleryDir() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/balkadam_art_gallery');
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir;
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadSavedFromDisk() async {
    final dir = await _galleryDir();
    if (dir == null) return;
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.png'))
        .toList()
      ..sort((a, b) => b.path.compareTo(a.path));

    final loaded = <SavedArtwork>[];
    for (final f in files.take(20)) {
      final name = f.uri.pathSegments.last.replaceAll('.png', '');
      final parts = name.split('__');
      loaded.add(
        SavedArtwork(
          id: parts.first,
          title: parts.length > 1 ? parts[1].replaceAll('_', ' ') : 'BalKadam Art',
          pngBytes: await f.readAsBytes(),
          filePath: f.path,
          createdAt: f.lastModifiedSync(),
        ),
      );
    }
    if (mounted) setState(() => _gallery..clear()..addAll(loaded));
  }

  Future<void> _addSaved(String title, Uint8List bytes) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    String? savedPath;
    final dir = await _galleryDir();
    if (dir != null) {
      final safeTitle = title.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_');
      final file = File('${dir.path}/${id}__$safeTitle.png');
      await file.writeAsBytes(bytes, flush: true);
      savedPath = file.path;
    }
    AudioService.instance.playShabash();
    if (!mounted) return;
    setState(() {
      _gallery.insert(
        0,
        SavedArtwork(
          id: id,
          title: title,
          pngBytes: bytes,
          filePath: savedPath,
          createdAt: DateTime.now(),
        ),
      );
      if (_gallery.length > 20) _gallery.removeLast();
    });
    widget.controller.recordGameCompleted();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.controller.lang == AppLang.hi
              ? '✨ आपकी कला फ़ोन गैलरी में सेव हो गई! (+2 ⭐)'
              : '✨ Saved permanently on device! (+2 ⭐)',
        ),
      ),
    );
  }

  Future<void> _shareArtwork(SavedArtwork art) async {
    final ok = await showParentalGateDialog(
      context,
      reason: 'Share Artwork with Family',
    );
    if (!ok || !mounted) return;
    try {
      String? path = art.filePath;
      if (path == null) {
        final tmp = await getTemporaryDirectory();
        final f = File('${tmp.path}/balkadam_${art.id}.png');
        await f.writeAsBytes(art.pngBytes);
        path = f.path;
      }
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path)],
          text: 'Made with BalKadam (Ad-Free Indian Kids App) — https://balkadam.vibears.in 🌼',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Share ready on Android/iOS devices!')),
        );
      }
    }
  }

  Future<void> _deleteArtwork(SavedArtwork art) async {
    if (art.filePath != null) {
      final f = File(art.filePath!);
      if (await f.exists()) await f.delete();
    }
    if (mounted) setState(() => _gallery.removeWhere((a) => a.id == art.id));
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.controller.lang;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _ModeCard(
          emoji: '🪔✨',
          title: lang == AppLang.hi ? 'रंगोली और दीया ग्लो पैड' : 'Rangoli & Diya Glow Pad',
          subtitle: lang == AppLang.hi
              ? 'चमकीली नियॉन रेखाओं से जादुई रंगोली बनाएं (4× / 8× मिरर!)'
              : 'Neon glow strokes with magical 4× / 8× mandala symmetry!',
          badge: '1–6 yrs • Neon',
          color: const Color(0xFF1F1B3D),
          dark: true,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => _GlowRangoliPage(
                lang: lang,
                onSave: (bytes) => _addSaved('Glow Rangoli', bytes),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ModeCard(
          emoji: '🎨🪷',
          title: lang == AppLang.hi ? 'रंग भरो (Color & Magic Reveal)' : 'Indian Coloring Studio',
          subtitle: lang == AppLang.hi
              ? 'दीया, कमल, मोर पंख, आम और रंगोली में रंग भरें!'
              : 'Tap-to-fill or swipe magic colors on Diya, Lotus, Peacock & Mango!',
          badge: '1–6 yrs • 6 Templates',
          color: const Color(0xFFFFF3E0),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => _ColoringStudioPage(
                lang: lang,
                zone: widget.controller.zone,
                onSave: (title, bytes) => _addSaved(title, bytes),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ModeCard(
          emoji: '🔢🌈',
          title: lang == AppLang.hi ? 'नंबर देखकर रंग भरो' : 'Color by Number',
          subtitle: lang == AppLang.hi
              ? '1 = केसरिया, 2 = पीला, 3 = हरा — गिनती और रंग साथ सीखें!'
              : 'Match numbers 1–5 to Indian pastel colors on a lotus mandala!',
          badge: '3–6 yrs • Learn + Art',
          color: const Color(0xFFE8F5E9),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => _ColorByNumberPage(
                lang: lang,
                onComplete: () => widget.controller.recordGameCompleted(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Text('🖼️ ', style: TextStyle(fontSize: 20)),
            Text(
              lang == AppLang.hi
                  ? 'मेरी आर्ट गैलरी (${_gallery.length})'
                  : 'My Art Gallery (${_gallery.length})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_gallery.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.black12),
            ),
            child: Text(
              lang == AppLang.hi
                  ? 'अपनी पहली रंगोली या चित्र बनाकर यहाँ सेव करें! (सिर्फ आपके फ़ोन पर सुरक्षित)'
                  : 'Save your first Rangoli or coloring to admire it here! (Saved privately on device.)',
              textAlign: TextAlign.center,
              style: const TextStyle(color: WarmPalette.mutedInk),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: _gallery.length,
            itemBuilder: (context, i) {
              final art = _gallery[i];
              return Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Expanded(
                      child: Image.memory(art.pngBytes, fit: BoxFit.cover, width: double.infinity),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              art.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                          IconButton(
                            iconSize: 18,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: 'Delete',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _deleteArtwork(art),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            iconSize: 18,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: 'Share (Parents)',
                            icon: const Icon(Icons.share_outlined),
                            onPressed: () => _shareArtwork(art),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.color,
    required this.onTap,
    this.dark = false,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final String badge;
  final Color color;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : WarmPalette.ink;
    final subFg = dark ? Colors.white70 : WarmPalette.mutedInk;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 40)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: dark ? Colors.white12 : Colors.black.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(badge, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
                  ),
                  const SizedBox(height: 6),
                  Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: fg)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: subFg)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: subFg),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// 1. RANGOLI & DIYA GLOW SYMMETRY PAD (Neon Draw with 1x / 4x / 8x)
// =====================================================================

class _GlowStroke {
  _GlowStroke({required this.color, required this.width, required this.symmetry});
  final Color color;
  final double width;
  final int symmetry;
  final List<Offset> points = [];
}

class _GlowRangoliPage extends StatefulWidget {
  const _GlowRangoliPage({required this.lang, required this.onSave});
  final AppLang lang;
  final ValueChanged<Uint8List> onSave;

  @override
  State<_GlowRangoliPage> createState() => _GlowRangoliPageState();
}

class _GlowRangoliPageState extends State<_GlowRangoliPage> {
  final GlobalKey _boundaryKey = GlobalKey();
  final List<_GlowStroke> _strokes = [];
  final List<({Offset pos, String emoji})> _stickers = [];
  Color _color = const Color(0xFFFFC857);
  double _width = 6.0;
  int _symmetry = 8;
  String? _activeSticker;

  static const _stickerPack = ['🪔', '🪷', '⭐', '🦚', '🐘', '🥭', '🙏', '🌸', '✨', '🌙', '💖', '🎀'];

  static const _palette = [
    Color(0xFFFFC857), // Gold
    Color(0xFFF28C28), // Saffron
    Color(0xFFF48FB1), // Lotus Pink
    Color(0xFF4DD0E1), // Peacock Cyan
    Color(0xFF81C784), // Mint
    Color(0xFFCE93D8), // Lavender
    Color(0xFFFFFFFF), // White sparkle
  ];

  Future<void> _savePng() async {
    try {
      final boundary = _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final img = await boundary.toImage(pixelRatio: 2.0);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      widget.onSave(data.buffer.asUint8List());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14112B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14112B),
        foregroundColor: Colors.white,
        title: Text(widget.lang == AppLang.hi ? 'रंगोली ग्लो पैड' : 'Rangoli Glow Pad'),
        actions: [
          IconButton(
            tooltip: 'Undo',
            icon: const Icon(Icons.undo),
            onPressed: _strokes.isEmpty ? null : () => setState(() => _strokes.removeLast()),
          ),
          IconButton(
            tooltip: 'Clear',
            icon: const Icon(Icons.delete_outline),
            onPressed: (_strokes.isEmpty && _stickers.isEmpty)
                ? null
                : () => setState(() {
                      _strokes.clear();
                      _stickers.clear();
                    }),
          ),
          IconButton(
            tooltip: 'Save to Gallery',
            icon: const Icon(Icons.save_alt),
            onPressed: (_strokes.isEmpty && _stickers.isEmpty) ? null : _savePng,
          ),
        ],
      ),
      body: Column(
        children: [
          // Symmetry selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final sym in [1, 4, 8])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(sym == 1 ? 'Free' : '$sym× Rangoli'),
                      selected: _symmetry == sym,
                      onSelected: (_) => setState(() => _symmetry = sym),
                    ),
                  ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Brush size',
                  icon: Icon(
                    Icons.circle,
                    color: _color,
                    size: _width == 4 ? 14 : (_width == 6 ? 20 : 26),
                  ),
                  onPressed: () => setState(() {
                    _width = _width == 4 ? 6 : (_width == 6 ? 10 : 4);
                  }),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: RepaintBoundary(
                  key: _boundaryKey,
                  child: GestureDetector(
                    onTapDown: _activeSticker != null
                        ? (d) {
                            HapticFeedback.lightImpact();
                            AudioService.instance.playStarChime();
                            setState(() => _stickers.add((pos: d.localPosition, emoji: _activeSticker!)));
                          }
                        : null,
                    onPanStart: _activeSticker != null
                        ? null
                        : (d) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              final s = _GlowStroke(
                                color: _color,
                                width: _width,
                                symmetry: _symmetry,
                              )..points.add(d.localPosition);
                              _strokes.add(s);
                            });
                          },
                    onPanUpdate: _activeSticker != null
                        ? null
                        : (d) {
                            setState(() => _strokes.last.points.add(d.localPosition));
                          },
                    child: Container(
                      width: double.infinity,
                      height: double.infinity,
                      color: const Color(0xFF0E0B20),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _GlowRangoliPainter(_strokes),
                              child: (_strokes.isEmpty && _stickers.isEmpty)
                                  ? Center(
                                      child: Text(
                                        widget.lang == AppLang.hi
                                            ? 'अपनी उंगली घुमाकर जादुई रंगोली बनाएं! ✨'
                                            : 'Draw with your finger or stamp stickers! ✨',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(color: Colors.white54, fontSize: 16),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          for (final st in _stickers)
                            Positioned(
                              left: st.pos.dx - 20,
                              top: st.pos.dy - 20,
                              child: Text(st.emoji, style: const TextStyle(fontSize: 36)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Color & Sticker palette bar
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: const Text('Brush'),
                    selected: _activeSticker == null,
                    onSelected: (_) => setState(() => _activeSticker = null),
                  ),
                ),
                for (final e in _stickerPack)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ChoiceChip(
                      label: Text(e, style: const TextStyle(fontSize: 18)),
                      selected: _activeSticker == e,
                      onSelected: (_) => setState(() => _activeSticker = e),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            height: 68,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: _palette.map((col) {
                final selected = _activeSticker == null && _color == col;
                return GestureDetector(
                  onTap: () => setState(() {
                    _activeSticker = null;
                    _color = col;
                  }),
                  child: Container(
                    width: selected ? 50 : 42,
                    height: selected ? 50 : 42,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: col,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? Colors.white : Colors.white24,
                        width: selected ? 4 : 1.5,
                      ),
                      boxShadow: selected
                          ? [BoxShadow(color: col.withValues(alpha: 0.7), blurRadius: 12)]
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowRangoliPainter extends CustomPainter {
  _GlowRangoliPainter(this.strokes);
  final List<_GlowStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Subtle faint center guide dot
    canvas.drawCircle(
      center,
      4,
      Paint()..color = Colors.white.withValues(alpha: 0.14),
    );

    for (final s in strokes) {
      if (s.points.length < 2) continue;
      final glowPaint = Paint()
        ..color = s.color.withValues(alpha: 0.45)
        ..strokeWidth = s.width * 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      final corePaint = Paint()
        ..color = s.color
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
      for (var i = 1; i < s.points.length; i++) {
        path.lineTo(s.points[i].dx, s.points[i].dy);
      }

      for (var k = 0; k < s.symmetry; k++) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate((2 * pi * k) / s.symmetry);
        canvas.translate(-center.dx, -center.dy);
        canvas.drawPath(path, glowPaint);
        canvas.drawPath(path, corePaint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GlowRangoliPainter old) => true;
}

// =====================================================================
// 2. INDIAN TAP-TO-FILL & SWIPE-MAGIC COLORING STUDIO (6 Templates)
// =====================================================================

class _TemplateRegion {
  const _TemplateRegion(this.id, this.buildPath, this.magicColor);
  final String id;
  final Path Function(Size s) buildPath;
  final Color magicColor;
}

class _ColorTemplate {
  const _ColorTemplate({required this.id, required this.label, required this.emoji, required this.regions});
  final String id;
  final String label;
  final String emoji;
  final List<_TemplateRegion> regions;
}

List<_ColorTemplate> _buildIndianTemplates() {
  return [
    _ColorTemplate(
      id: 'diya',
      label: 'Diya',
      emoji: '🪔',
      regions: [
        _TemplateRegion(
          'halo',
          (s) => Path()..addOval(Rect.fromCircle(center: Offset(s.width * 0.5, s.height * 0.30), radius: s.width * 0.22)),
          const Color(0xFFFFF3B0),
        ),
        _TemplateRegion(
          'flame',
          (s) => Path()
            ..moveTo(s.width * 0.5, s.height * 0.14)
            ..quadraticBezierTo(s.width * 0.62, s.height * 0.31, s.width * 0.5, s.height * 0.44)
            ..quadraticBezierTo(s.width * 0.38, s.height * 0.31, s.width * 0.5, s.height * 0.14)
            ..close(),
          const Color(0xFFFF9F1C),
        ),
        _TemplateRegion(
          'bowl',
          (s) => Path()
            ..moveTo(s.width * 0.16, s.height * 0.52)
            ..quadraticBezierTo(s.width * 0.5, s.height * 0.44, s.width * 0.84, s.height * 0.52)
            ..quadraticBezierTo(s.width * 0.78, s.height * 0.82, s.width * 0.5, s.height * 0.82)
            ..quadraticBezierTo(s.width * 0.22, s.height * 0.82, s.width * 0.16, s.height * 0.52)
            ..close(),
          const Color(0xFFE07A5F),
        ),
        _TemplateRegion(
          'band',
          (s) => Path()
            ..addRRect(RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(s.width * 0.5, s.height * 0.63), width: s.width * 0.46, height: s.height * 0.08),
              const Radius.circular(18),
            )),
          const Color(0xFFFFC857),
        ),
      ],
    ),
    _ColorTemplate(
      id: 'lotus',
      label: 'Lotus',
      emoji: '🪷',
      regions: [
        _TemplateRegion(
          'water',
          (s) => Path()..addOval(Rect.fromCenter(center: Offset(s.width * 0.5, s.height * 0.76), width: s.width * 0.78, height: s.height * 0.16)),
          const Color(0xFF81D4FA),
        ),
        _TemplateRegion(
          'left_petal',
          (s) => Path()
            ..moveTo(s.width * 0.46, s.height * 0.70)
            ..quadraticBezierTo(s.width * 0.14, s.height * 0.64, s.width * 0.22, s.height * 0.34)
            ..quadraticBezierTo(s.width * 0.40, s.height * 0.42, s.width * 0.46, s.height * 0.70)
            ..close(),
          const Color(0xFFF48FB1),
        ),
        _TemplateRegion(
          'right_petal',
          (s) => Path()
            ..moveTo(s.width * 0.54, s.height * 0.70)
            ..quadraticBezierTo(s.width * 0.86, s.height * 0.64, s.width * 0.78, s.height * 0.34)
            ..quadraticBezierTo(s.width * 0.60, s.height * 0.42, s.width * 0.54, s.height * 0.70)
            ..close(),
          const Color(0xFFF48FB1),
        ),
        _TemplateRegion(
          'center_petal',
          (s) => Path()
            ..moveTo(s.width * 0.5, s.height * 0.16)
            ..quadraticBezierTo(s.width * 0.68, s.height * 0.44, s.width * 0.5, s.height * 0.70)
            ..quadraticBezierTo(s.width * 0.32, s.height * 0.44, s.width * 0.5, s.height * 0.16)
            ..close(),
          const Color(0xFFEC407A),
        ),
        _TemplateRegion(
          'dot',
          (s) => Path()..addOval(Rect.fromCircle(center: Offset(s.width * 0.5, s.height * 0.56), radius: s.width * 0.08)),
          const Color(0xFFFFD54F),
        ),
      ],
    ),
    _ColorTemplate(
      id: 'peacock',
      label: 'Mor Pankh',
      emoji: '🦚',
      regions: [
        _TemplateRegion(
          'outer',
          (s) => Path()..addOval(Rect.fromCenter(center: Offset(s.width * 0.5, s.height * 0.42), width: s.width * 0.56, height: s.height * 0.66)),
          const Color(0xFF66BB6A),
        ),
        _TemplateRegion(
          'gold',
          (s) => Path()..addOval(Rect.fromCenter(center: Offset(s.width * 0.5, s.height * 0.42), width: s.width * 0.40, height: s.height * 0.46)),
          const Color(0xFFFFC857),
        ),
        _TemplateRegion(
          'teal',
          (s) => Path()..addOval(Rect.fromCenter(center: Offset(s.width * 0.5, s.height * 0.42), width: s.width * 0.26, height: s.height * 0.30)),
          const Color(0xFF2A9D8F),
        ),
        _TemplateRegion(
          'eye',
          (s) => Path()..addOval(Rect.fromCenter(center: Offset(s.width * 0.5, s.height * 0.43), width: s.width * 0.14, height: s.height * 0.16)),
          const Color(0xFF283593),
        ),
        _TemplateRegion(
          'stem',
          (s) => Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s.width * 0.48, s.height * 0.72, s.width * 0.04, s.height * 0.2), const Radius.circular(8))),
          const Color(0xFF8D6E63),
        ),
      ],
    ),
    _ColorTemplate(
      id: 'mango',
      label: 'Mango',
      emoji: '🥭',
      regions: [
        _TemplateRegion(
          'body',
          (s) => Path()
            ..moveTo(s.width * 0.52, s.height * 0.26)
            ..cubicTo(s.width * 0.85, s.height * 0.28, s.width * 0.82, s.height * 0.76, s.width * 0.46, s.height * 0.82)
            ..cubicTo(s.width * 0.22, s.height * 0.82, s.width * 0.20, s.height * 0.42, s.width * 0.52, s.height * 0.26)
            ..close(),
          const Color(0xFFFFC107),
        ),
        _TemplateRegion(
          'leaf1',
          (s) => Path()
            ..moveTo(s.width * 0.52, s.height * 0.24)
            ..quadraticBezierTo(s.width * 0.24, s.height * 0.10, s.width * 0.18, s.height * 0.28)
            ..quadraticBezierTo(s.width * 0.36, s.height * 0.34, s.width * 0.52, s.height * 0.24)
            ..close(),
          const Color(0xFF66BB6A),
        ),
        _TemplateRegion(
          'leaf2',
          (s) => Path()
            ..moveTo(s.width * 0.54, s.height * 0.24)
            ..quadraticBezierTo(s.width * 0.76, s.height * 0.08, s.width * 0.80, s.height * 0.24)
            ..quadraticBezierTo(s.width * 0.66, s.height * 0.30, s.width * 0.54, s.height * 0.24)
            ..close(),
          const Color(0xFF4CAF50),
        ),
      ],
    ),
    _ColorTemplate(
      id: 'rangoli',
      label: 'Rangoli',
      emoji: '🌺',
      regions: [
        _TemplateRegion(
          'ring',
          (s) => Path()..addOval(Rect.fromCircle(center: Offset(s.width * 0.5, s.height * 0.5), radius: s.width * 0.36)),
          const Color(0xFFFFE0B2),
        ),
        _TemplateRegion(
          'p1',
          (s) => Path()..addOval(Rect.fromCircle(center: Offset(s.width * 0.5, s.height * 0.26), radius: s.width * 0.13)),
          const Color(0xFFF48FB1),
        ),
        _TemplateRegion(
          'p2',
          (s) => Path()..addOval(Rect.fromCircle(center: Offset(s.width * 0.74, s.height * 0.5), radius: s.width * 0.13)),
          const Color(0xFF4DD0E1),
        ),
        _TemplateRegion(
          'p3',
          (s) => Path()..addOval(Rect.fromCircle(center: Offset(s.width * 0.5, s.height * 0.74), radius: s.width * 0.13)),
          const Color(0xFFF48FB1),
        ),
        _TemplateRegion(
          'p4',
          (s) => Path()..addOval(Rect.fromCircle(center: Offset(s.width * 0.26, s.height * 0.5), radius: s.width * 0.13)),
          const Color(0xFF4DD0E1),
        ),
        _TemplateRegion(
          'core',
          (s) => Path()..addOval(Rect.fromCircle(center: Offset(s.width * 0.5, s.height * 0.5), radius: s.width * 0.12)),
          const Color(0xFFFFC857),
        ),
      ],
    ),
    _ColorTemplate(
      id: 'heart',
      label: 'Pranam Heart',
      emoji: '💖',
      regions: [
        _TemplateRegion(
          'bg',
          (s) => Path()..addOval(Rect.fromCircle(center: Offset(s.width * 0.5, s.height * 0.5), radius: s.width * 0.38)),
          const Color(0xFFFFF8E1),
        ),
        _TemplateRegion(
          'heart',
          (s) => Path()
            ..moveTo(s.width * 0.5, s.height * 0.76)
            ..cubicTo(s.width * 0.14, s.height * 0.56, s.width * 0.18, s.height * 0.22, s.width * 0.5, s.height * 0.38)
            ..cubicTo(s.width * 0.82, s.height * 0.22, s.width * 0.86, s.height * 0.56, s.width * 0.5, s.height * 0.76)
            ..close(),
          const Color(0xFFE91E63),
        ),
      ],
    ),
  ];
}

class _ColoringStudioPage extends StatefulWidget {
  const _ColoringStudioPage({required this.lang, required this.zone, required this.onSave});
  final AppLang lang;
  final AgeZone zone;
  final void Function(String title, Uint8List bytes) onSave;

  @override
  State<_ColoringStudioPage> createState() => _ColoringStudioPageState();
}

class _ColoringStudioPageState extends State<_ColoringStudioPage> {
  late final List<_ColorTemplate> _templates = _buildIndianTemplates();
  final GlobalKey _boundaryKey = GlobalKey();
  int _index = 0;
  Color _selectedColor = WarmPalette.saffron;
  late bool _magicMode = widget.zone == AgeZone.baby;
  final Map<String, Color> _fills = {};

  static const _swatches = [
    Color(0xFFF28C28),
    Color(0xFFFFC857),
    Color(0xFFEC407A),
    Color(0xFF2A9D8F),
    Color(0xFF4EA8DE),
    Color(0xFF66BB6A),
    Color(0xFFAB47BC),
    Color(0xFFE07A5F),
  ];

  void _paintAt(Offset pos, Size size) {
    final tpl = _templates[_index];
    // Hit test top-most region first
    for (final r in tpl.regions.reversed) {
      final path = r.buildPath(size);
      if (path.contains(pos)) {
        final col = _magicMode ? r.magicColor : _selectedColor;
        if (_fills[r.id] != col) {
          HapticFeedback.selectionClick();
          setState(() => _fills[r.id] = col);
        }
        return;
      }
    }
  }

  Future<void> _saveCurrent() async {
    try {
      final b = _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (b == null) return;
      final img = await b.toImage(pixelRatio: 2.0);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      widget.onSave(_templates[_index].label, data.buffer.asUint8List());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tpl = _templates[_index];
    final complete = _fills.length >= tpl.regions.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lang == AppLang.hi ? 'रंग भरो (${tpl.label})' : 'Coloring: ${tpl.label}'),
        actions: [
          IconButton(
            tooltip: 'Clear',
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(_fills.clear),
          ),
          IconButton(
            tooltip: 'Save',
            icon: const Icon(Icons.save_alt),
            onPressed: _saveCurrent,
          ),
        ],
      ),
      body: Column(
        children: [
          // Template selector chips
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _templates.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('${_templates[i].emoji} ${_templates[i].label}'),
                  selected: _index == i,
                  onSelected: (_) => setState(() {
                    _index = i;
                    _fills.clear();
                  }),
                ),
              ),
            ),
          ),
          // Magic Reveal switch for 1-2 Co-Play
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Switch(
                  value: _magicMode,
                  onChanged: (v) => setState(() => _magicMode = v),
                ),
                Expanded(
                  child: Text(
                    _magicMode
                        ? '✨ Magic Swipe Mode (auto-colors perfectly!)'
                        : '🎨 Free Tap-to-Fill Mode',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          if (complete)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('🎉 Shabash! Beautiful Artwork!', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  ElevatedButton.icon(
                    onPressed: _saveCurrent,
                    icon: const Icon(Icons.save),
                    label: const Text('Save'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: RepaintBoundary(
                    key: _boundaryKey,
                    child: LayoutBuilder(
                      builder: (_, constraints) {
                        final sz = Size(constraints.maxWidth, constraints.maxHeight);
                        return GestureDetector(
                          onTapDown: (d) => _paintAt(d.localPosition, sz),
                          onPanUpdate: _magicMode ? (d) => _paintAt(d.localPosition, sz) : null,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.black12, width: 2),
                            ),
                            child: CustomPaint(
                              painter: _TemplatePainter(tpl, _fills),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (!_magicMode)
            Container(
              height: 76,
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: _swatches.map((col) {
                  final sel = _selectedColor == col;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = col),
                    child: Container(
                      width: sel ? 50 : 42,
                      height: sel ? 50 : 42,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: col,
                        shape: BoxShape.circle,
                        border: Border.all(color: sel ? WarmPalette.ink : Colors.black12, width: sel ? 4 : 1.5),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _TemplatePainter extends CustomPainter {
  _TemplatePainter(this.template, this.fills);
  final _ColorTemplate template;
  final Map<String, Color> fills;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..color = WarmPalette.ink
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    for (final r in template.regions) {
      final path = r.buildPath(size);
      final fill = Paint()
        ..color = fills[r.id] ?? Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, fill);
      canvas.drawPath(path, outline);
    }
  }

  @override
  bool shouldRepaint(covariant _TemplatePainter old) => true;
}

// =====================================================================
// 3. COLOR-BY-NUMBER (Learn Numbers 1–5 + Indian Pastel Colors)
// =====================================================================

class _ColorByNumberPage extends StatefulWidget {
  const _ColorByNumberPage({required this.lang, required this.onComplete});
  final AppLang lang;
  final VoidCallback onComplete;

  @override
  State<_ColorByNumberPage> createState() => _ColorByNumberPageState();
}

class _ColorByNumberPageState extends State<_ColorByNumberPage> {
  static const _legend = [
    (1, 'Saffron', Color(0xFFF28C28)),
    (2, 'Gold', Color(0xFFFFC857)),
    (3, 'Teal', Color(0xFF2A9D8F)),
    (4, 'Pink', Color(0xFFF48FB1)),
    (5, 'Green', Color(0xFF66BB6A)),
  ];

  static const _gridTargets = [
    3, 4, 2, 4, 3,
    4, 1, 2, 1, 4,
    2, 2, 1, 2, 2,
    5, 1, 2, 1, 5,
    5, 5, 3, 5, 5,
  ];

  int _activeNum = 1;
  final Set<int> _filled = {};

  @override
  Widget build(BuildContext context) {
    final done = _filled.length == _gridTargets.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lang == AppLang.hi ? 'नंबर देखकर रंग भरो' : 'Color by Number'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: () => setState(_filled.clear)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              done ? '🎉 Amazing! Lotus Rangoli Complete! (+2 ⭐)' : 'Pick a number & tap matching tiles!',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _legend.map((entry) {
                final sel = _activeNum == entry.$1;
                return ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: entry.$3, radius: 10),
                  label: Text('${entry.$1} = ${entry.$2}'),
                  selected: sel,
                  onSelected: (_) => setState(() => _activeNum = entry.$1),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                    ),
                    itemCount: _gridTargets.length,
                    itemBuilder: (_, i) {
                      final target = _gridTargets[i];
                      final isFilled = _filled.contains(i);
                      final color = _legend.firstWhere((e) => e.$1 == target).$3;
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          if (target == _activeNum && !isFilled) {
                            HapticFeedback.lightImpact();
                            setState(() => _filled.add(i));
                            if (_filled.length == _gridTargets.length) {
                              widget.onComplete();
                            }
                          }
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isFilled ? color : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: target == _activeNum ? WarmPalette.saffron : Colors.black26,
                              width: target == _activeNum ? 2.5 : 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              isFilled ? '✨' : '$target',
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
