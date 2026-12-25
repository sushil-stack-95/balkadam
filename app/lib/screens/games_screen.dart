import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/app_controller.dart';
import '../data/audio_service.dart';
import '../models/models.dart';
import '../widgets/warm_theme.dart';
import 'solar_system_screen.dart';

class GamesScreen extends StatelessWidget {
  const GamesScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final lang = controller.lang;
    final games = [
      (
        title: lang == AppLang.hi ? 'जादुई बुलबुले' : 'Magic Bubble Pop',
        zone: '1–2 • Co-Play',
        emoji: '🫧',
        color: const Color(0xFFE0F7FA),
        builder: () => _BubblePopGame(onComplete: controller.recordGameCompleted),
      ),
      (
        title: lang == AppLang.hi ? 'सुर संगम (ज़ाइलोफ़ोन)' : 'Musical Xylophone',
        zone: '1–2 • Co-Play',
        emoji: '🎵',
        color: const Color(0xFFFFF3E0),
        builder: () => _XylophoneGame(onPlayNote: () {}),
      ),
      (
        title: lang == AppLang.hi ? 'आकार और छाया मिलान' : 'Shape & Shadow Match',
        zone: '3–4 • Toddler',
        emoji: '🔷',
        color: const Color(0xFFFCE4EC),
        builder: () => _ShapeMatchGame(onWin: controller.recordGameCompleted),
      ),
      (
        title: lang == AppLang.hi ? 'याददाश्त खेल (Memory)' : 'Dynamic Memory Match',
        zone: '5–6 • Kids',
        emoji: '🃏',
        color: const Color(0xFFE8F5E9),
        builder: () => _MemoryMatchGame(onWin: controller.recordGameCompleted),
      ),
      (
        title: lang == AppLang.hi ? 'गिनती और जोड़' : 'Infinite Visual Math',
        zone: '5–6 • Kids',
        emoji: '➕',
        color: const Color(0xFFEDE7F6),
        builder: () => _VisualMathGame(onCorrect: controller.recordGameCompleted),
      ),
      (
        title: lang == AppLang.hi ? 'सौरमंडल और दिन-रात' : 'Solar System & Day/Night',
        zone: '3–6 • Science',
        emoji: '🪐',
        color: const Color(0xFFE3F2FD),
        builder: () => SolarSystemScreen(lang: lang),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 840
            ? 4
            : constraints.maxWidth >= 600
                ? 3
                : 2;
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 1.0,
          ),
          itemCount: games.length,
          itemBuilder: (context, i) {
            final g = games[i];
            return InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) {
                    final screen = g.builder();
                    if (screen is SolarSystemScreen) return screen;
                    return Scaffold(
                      appBar: AppBar(title: Text(g.title)),
                      body: screen,
                    );
                  },
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: g.color,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(g.emoji, style: const TextStyle(fontSize: 44)),
                    const SizedBox(height: 10),
                    Text(
                      g.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: WarmPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      g.zone,
                      style: const TextStyle(
                        fontSize: 12,
                        color: WarmPalette.mutedInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _BubblePopGame extends StatefulWidget {
  const _BubblePopGame({required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<_BubblePopGame> createState() => _BubblePopGameState();
}

class _BubblePopGameState extends State<_BubblePopGame> {
  final _rand = Random();
  final List<({double x, double y, double size, Color color, int id})> _bubbles = [];
  int _nextId = 0;
  int _popped = 0;
  static const _colors = [
    Color(0xFF4FC3F7),
    Color(0xFFF48FB1),
    Color(0xFFFFD54F),
    Color(0xFF81C784),
    Color(0xFFCE93D8),
  ];

  void _spawn(Offset pos) {
    HapticFeedback.lightImpact();
    setState(() {
      _bubbles.add((
        x: pos.dx,
        y: pos.dy,
        size: 54 + _rand.nextDouble() * 34,
        color: _colors[_rand.nextInt(_colors.length)],
        id: _nextId++,
      ));
      if (_bubbles.length > 16) _bubbles.removeAt(0);
    });
  }

  void _pop(int id) {
    HapticFeedback.selectionClick();
    AudioService.instance.playBubblePop();
    setState(() {
      _bubbles.removeWhere((b) => b.id == id);
      _popped++;
      if (_popped % 5 == 0) {
        AudioService.instance.playStarChime();
        widget.onComplete();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (d) => _spawn(d.localPosition),
      child: Container(
        color: const Color(0xFFE0F7FA),
        width: double.infinity,
        height: double.infinity,
        child: Stack(
          children: [
            Center(
              child: Text(
                'Tap anywhere to make bubbles! 🫧\nPopped: $_popped',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: WarmPalette.mutedInk),
              ),
            ),
            for (final b in _bubbles)
              Positioned(
                left: b.x - b.size / 2,
                top: b.y - b.size / 2,
                child: GestureDetector(
                  onTap: () => _pop(b.id),
                  child: Container(
                    width: b.size,
                    height: b.size,
                    decoration: BoxDecoration(
                      color: b.color.withValues(alpha: 0.78),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Center(child: Text('✨', style: TextStyle(fontSize: 18))),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _XylophoneGame extends StatefulWidget {
  const _XylophoneGame({required this.onPlayNote});
  final VoidCallback onPlayNote;

  @override
  State<_XylophoneGame> createState() => _XylophoneGameState();
}

class _XylophoneGameState extends State<_XylophoneGame> {
  static const _notes = [
    ('सा (Sa)', 'sa', Color(0xFFE57373)),
    ('रे (Re)', 're', Color(0xFFFFB74D)),
    ('ग (Ga)', 'ga', Color(0xFFFFF176)),
    ('म (Ma)', 'ma', Color(0xFF81C784)),
    ('प (Pa)', 'pa', Color(0xFF4FC3F7)),
    ('ध (Dha)', 'dha', Color(0xFF7986CB)),
    ('नि (Ni)', 'ni', Color(0xFFBA68C8)),
  ];
  String _active = 'Tap any bar to play!';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(_active, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < _notes.length; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: i * 10.0),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          AudioService.instance.playSargamNote(_notes[i].$2);
                          widget.onPlayNote();
                          setState(() => _active = '♪ ${_notes[i].$1}');
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: _notes[i].$3,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Center(
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: Text(
                                _notes[i].$1,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: WarmPalette.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShapeMatchGame extends StatefulWidget {
  const _ShapeMatchGame({required this.onWin});
  final VoidCallback onWin;

  @override
  State<_ShapeMatchGame> createState() => _ShapeMatchGameState();
}

class _ShapeMatchGameState extends State<_ShapeMatchGame> {
  final List<(String key, String label, IconData icon, Color color)> _shapes = const [
    ('circle', 'Circle', Icons.circle, Color(0xFFF28C28)),
    ('star', 'Star', Icons.star, Color(0xFF2A9D8F)),
    ('heart', 'Heart', Icons.favorite, Color(0xFFE76F51)),
  ];
  final Set<String> _matched = {};

  @override
  Widget build(BuildContext context) {
    final allDone = _matched.length == _shapes.length;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Text(
            allDone ? '🎉 Shabash! All Matched!' : 'Drag each shape to its shadow!',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _shapes.map((s) {
              final done = _matched.contains(s.$1);
              return DragTarget<String>(
                onAcceptWithDetails: (d) {
                  if (d.data == s.$1) {
                    HapticFeedback.mediumImpact();
                    setState(() => _matched.add(s.$1));
                    if (_matched.length == _shapes.length) {
                      AudioService.instance.playShabash();
                      widget.onWin();
                    } else {
                      AudioService.instance.playStarChime();
                    }
                  }
                },
                builder: (_, _, _) => Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: done ? s.$4.withValues(alpha: 0.2) : Colors.black12,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: done ? s.$4 : Colors.black26,
                      width: 3,
                    ),
                  ),
                  child: Icon(s.$3, size: 54, color: done ? s.$4 : Colors.black38),
                ),
              );
            }).toList(),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _shapes.where((s) => !_matched.contains(s.$1)).map((s) {
              return Draggable<String>(
                data: s.$1,
                feedback: Icon(s.$3, size: 68, color: s.$4),
                childWhenDragging: Icon(s.$3, size: 56, color: Colors.black12),
                child: Column(
                  children: [
                    Icon(s.$3, size: 60, color: s.$4),
                    Text(s.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              );
            }).toList(),
          ),
          if (allDone)
            ElevatedButton(
              onPressed: () => setState(() => _matched.clear()),
              child: const Text('Play Again'),
            ),
        ],
      ),
    );
  }
}

class _MemoryMatchGame extends StatefulWidget {
  const _MemoryMatchGame({required this.onWin});
  final VoidCallback onWin;

  @override
  State<_MemoryMatchGame> createState() => _MemoryMatchGameState();
}

class _MemoryMatchGameState extends State<_MemoryMatchGame> {
  late List<String> _cards;
  final Set<int> _revealed = {};
  final Set<int> _matched = {};
  int? _firstIndex;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    final base = ['🦚', '🥭', '🐘'];
    final deck = [...base, ...base];
    final rand = Random();
    // Fisher-Yates shuffle
    for (var i = deck.length - 1; i > 0; i--) {
      final j = rand.nextInt(i + 1);
      final tmp = deck[i];
      deck[i] = deck[j];
      deck[j] = tmp;
    }
    setState(() {
      _cards = deck;
      _revealed.clear();
      _matched.clear();
      _firstIndex = null;
    });
  }

  void _tap(int idx) {
    if (_matched.contains(idx) || _revealed.contains(idx) || _revealed.length == 2) return;
    setState(() => _revealed.add(idx));
    if (_firstIndex == null) {
      _firstIndex = idx;
      return;
    }
    final first = _firstIndex!;
    _firstIndex = null;
    if (_cards[first] == _cards[idx]) {
      setState(() {
        _matched.addAll([first, idx]);
        _revealed.clear();
      });
      if (_matched.length == _cards.length) {
        AudioService.instance.playShabash();
        widget.onWin();
      } else {
        AudioService.instance.playStarChime();
      }
    } else {
      Future.delayed(const Duration(milliseconds: 650), () {
        if (mounted) setState(() => _revealed.clear());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final won = _matched.length == _cards.length;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(
            won ? '🎉 Amazing Memory!' : 'Find matching pairs!',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: _cards.length,
              itemBuilder: (_, i) {
                final open = _matched.contains(i) || _revealed.contains(i);
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _tap(i),
                  child: Container(
                    decoration: BoxDecoration(
                      color: open ? Colors.white : WarmPalette.saffron,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.black12, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        open ? _cards[i] : '❓',
                        style: const TextStyle(fontSize: 40),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (won)
            ElevatedButton(onPressed: _reset, child: const Text('Shuffle & Play Again')),
        ],
      ),
    );
  }
}

class _VisualMathGame extends StatefulWidget {
  const _VisualMathGame({required this.onCorrect});
  final VoidCallback onCorrect;

  @override
  State<_VisualMathGame> createState() => _VisualMathGameState();
}

class _VisualMathGameState extends State<_VisualMathGame> {
  final _rand = Random();
  late int _a;
  late int _b;
  late List<int> _options;
  String _feedback = '';

  @override
  void initState() {
    super.initState();
    _nextProblem();
  }

  void _nextProblem() {
    _a = 1 + _rand.nextInt(4);
    _b = 1 + _rand.nextInt(4);
    final sum = _a + _b;
    final set = <int>{sum};
    while (set.length < 3) {
      set.add(max(1, sum + _rand.nextInt(5) - 2));
    }
    _options = set.toList()..shuffle(_rand);
    _feedback = '';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Count the mangoes together!',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            children: [
              Text('🥭' * _a, style: const TextStyle(fontSize: 34)),
              const Text(' + ', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
              Text('🥭' * _b, style: const TextStyle(fontSize: 34)),
            ],
          ),
          const SizedBox(height: 24),
          Text('$_a + $_b = ?', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _options.map((opt) {
              return ElevatedButton(
                onPressed: () {
                  if (opt == _a + _b) {
                    AudioService.instance.playShabash();
                    widget.onCorrect();
                    setState(() => _feedback = '🌟 Correct! Great job!');
                    Future.delayed(const Duration(milliseconds: 700), () {
                      if (mounted) setState(_nextProblem);
                    });
                  } else {
                    setState(() => _feedback = 'Try counting again 🙂');
                  }
                },
                child: Text('$opt', style: const TextStyle(fontSize: 24)),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(_feedback, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
