\
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class QuoteBundle {
  QuoteBundle({
    required this.symbol,
    this.shortName,
    this.regularMarketPrice,
    this.regularMarketChangePercent,
    this.marketCap,
    this.dividendYield12m,
    this.dividends12m,
    this.roe,
    this.roic,
    this.evEbit,
    this.ebit,
    this.enterpriseValue,
    this.netDebtToEbitda,
  });

  final String symbol;
  final String? shortName;
  final double? regularMarketPrice;
  final double? regularMarketChangePercent;
  final double? marketCap;

  // dividends / fundamentals (when available)
  final double? dividendYield12m; // 0.08 = 8%
  final double? dividends12m; // BRL per share (best-effort)
  final double? roe; // 0.18 = 18%
  final double? roic; // 0.14 = 14%
  final double? evEbit;
  final double? ebit;
  final double? enterpriseValue;
  final double? netDebtToEbitda;
}

class BrapiClient {
  static const _base = 'https://brapi.dev/api';

  Future<String?> _token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('brapi_token');
  }

  Future<QuoteBundle> fetchQuoteAndOptionalFundamentals(String ticker) async {
    final token = await _token();

    // brapi docs indicate optional params: fundamental=true & dividends=true for richer response.
    final uri = Uri.parse('$_base/quote/$ticker?fundamental=true&dividends=true');
    final resp = await http.get(
      uri,
      headers: token == null || token.isEmpty
          ? {}
          : {'Authorization': 'Bearer $token'},
    );

    if (resp.statusCode != 200) {
      throw Exception(
        'Falha ao buscar dados ($ticker). HTTP ${resp.statusCode}. '
        'Se não for um dos 4 tickers gratuitos, configure token em Configurações.',
      );
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final results = (data['results'] as List?) ?? [];
    if (results.isEmpty) throw Exception('Ticker não encontrado: $ticker');

    final r = results.first as Map<String, dynamic>;

    double? _d(dynamic v) => v == null ? null : (v as num).toDouble();

    final symbol = (r['symbol'] ?? ticker).toString();
    final shortName = r['shortName']?.toString();

    final price = _d(r['regularMarketPrice']);
    final chgPct = _d(r['regularMarketChangePercent']);
    final marketCap = _d(r['marketCap']);

    // The following fields are best-effort, because API modules/plans can vary.
    // We'll try a few common paths.
    final dy = _tryPathsDouble(r, [
      ['dividendYield'],
      ['fundamental', 'dividendYield'],
      ['fundamental', 'dividendsYield'],
      ['summaryDetail', 'dividendYield'],
    ]);

    // dividends: some responses include a 'dividendsData' object or 'dividends' list.
    final dividends12m = _inferDividends12m(r);

    final roe = _tryPathsDouble(r, [
      ['fundamental', 'roe'],
      ['defaultKeyStatistics', 'returnOnEquity'],
      ['financialData', 'returnOnEquity'],
    ]);

    final roic = _tryPathsDouble(r, [
      ['fundamental', 'roic'],
      ['financialData', 'returnOnInvestedCapital'],
    ]);

    final evEbit = _tryPathsDouble(r, [
      ['fundamental', 'evToEbit'],
      ['fundamental', 'evEbit'],
    ]);

    final ebit = _tryPathsDouble(r, [
      ['fundamental', 'ebit'],
      ['financialData', 'ebit'],
    ]);

    final enterpriseValue = _tryPathsDouble(r, [
      ['fundamental', 'enterpriseValue'],
      ['defaultKeyStatistics', 'enterpriseValue'],
    ]);

    final netDebtToEbitda = _tryPathsDouble(r, [
      ['fundamental', 'netDebtToEbitda'],
      ['financialData', 'netDebtToEbitda'],
    ]);

    return QuoteBundle(
      symbol: symbol,
      shortName: shortName,
      regularMarketPrice: price,
      regularMarketChangePercent: chgPct,
      marketCap: marketCap,
      dividendYield12m: dy,
      dividends12m: dividends12m,
      roe: roe,
      roic: roic,
      evEbit: evEbit,
      ebit: ebit,
      enterpriseValue: enterpriseValue,
      netDebtToEbitda: netDebtToEbitda,
    );
  }

  double? _tryPathsDouble(Map<String, dynamic> root, List<List<String>> paths) {
    for (final path in paths) {
      dynamic cur = root;
      bool ok = true;
      for (final key in path) {
        if (cur is Map<String, dynamic> && cur.containsKey(key)) {
          cur = cur[key];
        } else {
          ok = false;
          break;
        }
      }
      if (ok && cur != null) {
        if (cur is Map && cur.containsKey('raw')) cur = cur['raw'];
        if (cur is num) return cur.toDouble();
      }
    }
    return null;
  }

  double? _inferDividends12m(Map<String, dynamic> r) {
    // Try to sum dividends entries when present
    final dd = r['dividendsData'];
    if (dd is Map<String, dynamic>) {
      final cash = dd['cashDividends'];
      if (cash is List) {
        double sum = 0;
        for (final it in cash) {
          if (it is Map && it['value'] is num) sum += (it['value'] as num).toDouble();
        }
        if (sum > 0) return sum;
      }
    }
    final divs = r['dividends'];
    if (divs is List) {
      double sum = 0;
      for (final it in divs) {
        if (it is Map && it['value'] is num) sum += (it['value'] as num).toDouble();
      }
      if (sum > 0) return sum;
    }
    // If only dividend yield exists, we can approximate dividends12m = dy * price (rough).
    final dy = _tryPathsDouble(r, [
      ['dividendYield'],
      ['fundamental', 'dividendYield'],
      ['summaryDetail', 'dividendYield'],
    ]);
    final price = r['regularMarketPrice'];
    if (dy != null && price is num) return dy * price.toDouble();
    return null;
  }
}
