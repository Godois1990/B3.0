\
import 'package:flutter/material.dart';

class ScoreCard extends StatelessWidget {
  const ScoreCard({
    super.key,
    required this.title,
    required this.verdict,
    required this.score,
    required this.bullets,
    required this.extra,
  });

  final String title;
  final String verdict;
  final int score;
  final List<String> bullets;
  final Map<String, String> extra;

  Color _badgeColor(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    switch (verdict) {
      case 'COMPATIVEL':
        return cs.primaryContainer;
      case 'NEUTRO':
        return cs.secondaryContainer;
      case 'INCOMPATIVEL':
        return cs.errorContainer;
      default:
        return cs.surfaceContainerHighest;
    }
  }

  Color _badgeText(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    switch (verdict) {
      case 'INCOMPATIVEL':
        return cs.onErrorContainer;
      case 'COMPATIVEL':
        return cs.onPrimaryContainer;
      case 'NEUTRO':
        return cs.onSecondaryContainer;
      default:
        return cs.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: Theme.of(context).textTheme.titleMedium),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _badgeColor(context),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    verdict == 'INFO' ? 'INFO' : '$verdict • $score/100',
                    style: TextStyle(color: _badgeText(context), fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (extra.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: extra.entries.map((e) {
                  return Chip(
                    label: Text('${e.key}: ${e.value}'),
                  );
                }).toList(),
              ),
            if (extra.isNotEmpty) const SizedBox(height: 10),
            ...bullets.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('•  '),
                      Expanded(child: Text(b)),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
