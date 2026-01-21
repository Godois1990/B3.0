\
import 'package:flutter/material.dart';

class MetricRow {
  MetricRow(this.label, this.value);
  final String label;
  final String value;
}

class MetricTable extends StatelessWidget {
  const MetricTable({super.key, required this.metrics});
  final List<MetricRow> metrics;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: metrics
              .map(
                (m) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(child: Text(m.label, style: const TextStyle(fontWeight: FontWeight.w600))),
                      Text(m.value),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
