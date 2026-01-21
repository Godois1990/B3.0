\
import 'package:flutter/material.dart';

import '../services/brapi_client.dart';
import '../services/scoring.dart';
import '../widgets/score_card.dart';
import '../widgets/metric_table.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController(text: 'PETR4');
  bool _loading = false;
  String? _error;

  QuoteBundle? _bundle;
  AnalysisBundle? _analysis;

  Future<void> _run() async {
    setState(() {
      _loading = true;
      _error = null;
      _bundle = null;
      _analysis = null;
    });

    try {
      final ticker = _controller.text.trim().toUpperCase();
      if (ticker.isEmpty) throw Exception('Digite um ticker.');

      final client = BrapiClient();
      final bundle = await client.fetchQuoteAndOptionalFundamentals(ticker);

      final analysis = AnalysisEngine().analyze(bundle);

      setState(() {
        _bundle = bundle;
        _analysis = analysis;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bundle = _bundle;
    final analysis = _analysis;

    return Scaffold(
      appBar: AppBar(
        title: const Text('B3 Analyzer'),
        actions: [
          IconButton(
            tooltip: 'Configurações',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Digite o ticker (ex.: PETR4, VALE3, ITUB4)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Ticker',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _run(),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _loading ? null : _run,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.analytics),
                label: Text(_loading ? 'Analisando...' : 'Analisar'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Aviso: Isso é uma análise de aderência a estilos (não é recomendação).',
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ),
          ],
          if (bundle != null) ...[
            const SizedBox(height: 16),
            Text(
              '${bundle.symbol} — ${bundle.shortName ?? ''}'.trim(),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            MetricTable(metrics: [
              MetricRow('Preço', bundle.regularMarketPrice?.toStringAsFixed(2) ?? '—'),
              MetricRow('Variação', bundle.regularMarketChangePercent == null
                  ? '—'
                  : '${bundle.regularMarketChangePercent!.toStringAsFixed(2)}%'),
              MetricRow('Market Cap', bundle.marketCap == null ? '—' : bundle.marketCap!.toString()),
              MetricRow('DY (12m)', bundle.dividendYield12m == null
                  ? '—'
                  : '${(bundle.dividendYield12m! * 100).toStringAsFixed(2)}%'),
            ]),
          ],
          if (analysis != null) ...[
            const SizedBox(height: 16),
            ScoreCard(
              title: 'Barsi/Bazin (Dividendos)',
              verdict: analysis.barsi.verdict,
              score: analysis.barsi.score,
              bullets: analysis.barsi.reasons,
              extra: analysis.barsi.extra,
            ),
            const SizedBox(height: 12),
            ScoreCard(
              title: 'Buffett (Qualidade)',
              verdict: analysis.buffett.verdict,
              score: analysis.buffett.score,
              bullets: analysis.buffett.reasons,
              extra: analysis.buffett.extra,
            ),
            const SizedBox(height: 12),
            ScoreCard(
              title: 'Clube do Valor (Value)',
              verdict: analysis.clube.verdict,
              score: analysis.clube.score,
              bullets: analysis.clube.reasons,
              extra: analysis.clube.extra,
            ),
            const SizedBox(height: 12),
            ScoreCard(
              title: 'Sugestões (Screener simples)',
              verdict: 'INFO',
              score: 0,
              bullets: analysis.suggestions,
              extra: const {},
            ),
          ],
        ],
      ),
    );
  }
}
