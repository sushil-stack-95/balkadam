import 'package:flutter/material.dart';
import '../data/app_controller.dart';
import '../models/models.dart';
import '../widgets/warm_theme.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.controller,
    required this.items,
    required this.title,
  });

  final AppController controller;
  final List<ContentItem> items;
  final String title;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  ContentItem? _selected;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= 780;
        final cols = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 600
                ? 3
                : 2;

        final grid = GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isTablet ? 2 : cols,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 0.95,
          ),
          itemCount: widget.items.length,
          itemBuilder: (context, i) {
            final item = widget.items[i];
            final unlocked = c.hasFullAccess || item.isFreeSample;
            return InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                if (!unlocked) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ask Mummy or Papa to unlock in Parent Corner.'),
                    ),
                  );
                  return;
                }
                c.markItemLearned(item.id);
                if (isTablet) {
                  setState(() => _selected = item);
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: Text(item.name.of(c.lang))),
                        body: _DetailCard(controller: c, item: item),
                      ),
                    ),
                  );
                }
              },
              child: Card(
                color: unlocked ? Colors.white : Colors.grey.shade100,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (item.bundledAssetImage() != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            item.bundledAssetImage()!,
                            width: 84,
                            height: 84,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        Text(item.emojiIcon(), style: const TextStyle(fontSize: 44)),
                      const SizedBox(height: 8),
                      Text(
                        item.name.of(c.lang),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        unlocked
                            ? (item.isFreeSample ? 'Free Starter' : c.zone.label)
                            : '🔒 Parents Unlock',
                        style: TextStyle(
                          fontSize: 11,
                          color: unlocked ? WarmPalette.peacockTeal : WarmPalette.mutedInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );

        if (!isTablet) return grid;

        final activeItem = _selected ?? widget.items.first;
        return Row(
          children: [
            Expanded(flex: 5, child: grid),
            const VerticalDivider(width: 1),
            Expanded(
              flex: 6,
              child: _DetailCard(controller: c, item: activeItem),
            ),
          ],
        );
      },
    );
  }
}

class _DetailCard extends StatefulWidget {
  const _DetailCard({required this.controller, required this.item});
  final AppController controller;
  final ContentItem item;

  @override
  State<_DetailCard> createState() => _DetailCardState();
}

class _DetailCardState extends State<_DetailCard> {
  final Map<int, int> _answers = {};

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final item = widget.item;
    final lang = c.lang;
    final zone = c.zone;
    final audioRef = switch (zone) {
      AgeZone.baby => item.audio12.of(lang),
      AgeZone.toddler => item.audio34.of(lang),
      AgeZone.kids => item.audio56.of(lang),
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0D4),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                if (item.bundledAssetImage() != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      item.bundledAssetImage()!,
                      width: 160,
                      height: 160,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Text(item.emojiIcon(), style: const TextStyle(fontSize: 72)),
                const SizedBox(height: 8),
                Text(
                  item.name.of(lang),
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                Text(
                  lang == AppLang.hi ? item.name.en : item.name.hi,
                  style: const TextStyle(fontSize: 16, color: WarmPalette.mutedInk),
                ),
                if (item.symbol != null) ...[
                  const SizedBox(height: 8),
                  Chip(label: Text(item.symbol!.of(lang))),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('🔊 Audio pack clip: $audioRef')),
              );
            },
            icon: const Icon(Icons.volume_up),
            label: Text(lang == AppLang.hi ? 'सुनें (Human VO)' : 'Listen (Human VO)'),
          ),
          const SizedBox(height: 16),
          if (zone == AgeZone.baby)
            _InfoTile(
              title: lang == AppLang.hi ? 'प्यारा परिचय (Co-Play)' : 'Co-Play Intro',
              body: item.tagline12.of(lang),
              color: const Color(0xFFE0F7FA),
            ),
          if (zone == AgeZone.toddler)
            _InfoTile(
              title: lang == AppLang.hi ? 'पहचान' : 'Quick Discovery',
              body: item.summary34.of(lang),
              color: const Color(0xFFE8F5E9),
            ),
          if (zone == AgeZone.kids) ...[
            _InfoTile(
              title: item.category == 'mythology'
                  ? (lang == AppLang.hi ? 'छोटी कहानी' : 'Short Story')
                  : (lang == AppLang.hi ? 'फायदे' : 'Benefits'),
              body: item.detail56.of(lang),
              color: const Color(0xFFE8F5E9),
            ),
            const SizedBox(height: 12),
            _InfoTile(
              title: item.category == 'mythology'
                  ? (lang == AppLang.hi ? 'सीख (Moral)' : 'Moral')
                  : (lang == AppLang.hi ? 'देखभाल व सुरक्षा' : 'Care & Safety'),
              body: item.careOrMoral56.of(lang),
              color: const Color(0xFFFFF3E0),
            ),
            if (item.quiz.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                lang == AppLang.hi ? 'छोटा क्विज़ (3 सवाल)' : 'Fun Quiz (3 Questions)',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              for (var qi = 0; qi < item.quiz.length; qi++)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${qi + 1}. ${item.quiz[qi].question.of(lang)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var oi = 0; oi < item.quiz[qi].options.length; oi++)
                              ChoiceChip(
                                label: Text(item.quiz[qi].options[oi].of(lang)),
                                selected: _answers[qi] == oi,
                                selectedColor: oi == item.quiz[qi].answerIndex
                                    ? Colors.green.shade200
                                    : Colors.red.shade100,
                                onSelected: (_) => setState(() => _answers[qi] = oi),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.title, required this.body, required this.color});
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(fontSize: 16, height: 1.4)),
        ],
      ),
    );
  }
}
