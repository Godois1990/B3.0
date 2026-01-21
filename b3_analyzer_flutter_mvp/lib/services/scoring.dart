\
import 'brapi_client.dart';

class MethodResult {
  MethodResult({
    required this.score,
    required this.verdict,
    required this.reasons,
    required this.extra,
  });

  final int score; // 0..100
  final String verdict; // COMPATIVEL / NEUTRO / INCOMPATIVEL / INFO
  final List<String> reasons;
  final Map<String, String> extra;
}

class AnalysisBundle {
  AnalysisBundle({
    required this.barsi,
    required this.buffett,
    required this.clube,
    required this.suggestions,
  });

  final MethodResult barsi;
  final MethodResult buffett;
  final MethodResult clube;
  final List<String> suggestions;
}

class AnalysisEngine {
  AnalysisBundle analyze(QuoteBundle q) {
    final barsi = _barsi(q);
    final buffett = _buffett(q);
    final clube = _clube(q);

    final suggestions = <String>[];
    // We don't "recommend tickers". We recommend what to look for.
    if (barsi.verdict == 'INCOMPATIVEL') {
      suggestions.add('Para estilo Barsi/Bazin: procure dividendos estáveis e preço abaixo do preço-teto (DY alvo 6%).');
    }
    if (buffett.verdict == 'INCOMPATIVEL') {
      suggestions.add('Para estilo Buffett: procure negócio com qualidade (margens/retornos estáveis) e baixa dívida, com margem de segurança.');
    }
    if (clube.verdict == 'INCOMPATIVEL') {
      suggestions.add('Para Clube do Valor: procure EV/EBIT menor (ou EY = EBIT/EV maior) mantendo ROIC/ROE bons.');
    }
    if (suggestions.isEmpty) {
      suggestions.add('Ação parece aderente aos 3 estilos (pelo que os dados permitiram medir).');
    }

    return AnalysisBundle(
      barsi: barsi,
      buffett: buffett,
      clube: clube,
      suggestions: suggestions,
    );
  }

  MethodResult _barsi(QuoteBundle q) {
    final reasons = <String>[];
    int score = 0;

    final price = q.regularMarketPrice;
    final dividends12m = q.dividends12m;

    if (price == null) {
      return MethodResult(
        score: 0,
        verdict: 'INFO',
        reasons: ['Preço não disponível.'],
        extra: const {},
      );
    }

    // Preço-teto (modelo Bazin/Barsi): Dividendo anual por ação / 0,06
    // Se não tivermos dividendo em R$/ação, tentamos aproximar via DY*Preço.
    if (dividends12m != null && dividends12m > 0) {
      final teto = dividends12m / 0.06;
      final margem = (teto - price) / teto; // >0 is good

      reasons.add('Preço-teto (DY 6%): ~R\$ ${teto.toStringAsFixed(2)}');
      if (price <= teto) {
        score += 60;
        reasons.add('Preço está abaixo do preço-teto (margem: ${(margem * 100).toStringAsFixed(1)}%).');
      } else {
        reasons.add('Preço acima do preço-teto (acima em ${(100 * (price - teto) / teto).toStringAsFixed(1)}%).');
      }
    } else {
      reasons.add('Sem dados de dividendos/12m suficientes para calcular preço-teto.');
    }

    final dy = q.dividendYield12m;
    if (dy != null) {
      if (dy >= 0.06) {
        score += 25;
        reasons.add('DY (12m) >= 6% (bom para a lógica de renda).');
      } else if (dy >= 0.03) {
        score += 10;
        reasons.add('DY (12m) moderado; pode ser ok dependendo do setor.');
      } else {
        reasons.add('DY (12m) baixo para a lógica de renda.');
      }
    } else {
      reasons.add('DY (12m) não disponível.');
    }

    // Dívida (proxy simples)
    final ndEbitda = q.netDebtToEbitda;
    if (ndEbitda != null) {
      if (ndEbitda <= 2.5) {
        score += 15;
        reasons.add('Dívida/EBITDA parece controlada (<=2,5).');
      } else {
        reasons.add('Dívida/EBITDA elevada (>2,5).');
      }
    } else {
      reasons.add('Dívida/EBITDA não disponível.');
    }

    final verdict = score >= 70 ? 'COMPATIVEL' : score >= 45 ? 'NEUTRO' : 'INCOMPATIVEL';

    final extra = <String, String>{};
    if (dividends12m != null && dividends12m > 0 && price != null) {
      extra['Dividendo 12m (aprox.)'] = 'R\$ ${dividends12m.toStringAsFixed(2)}';
      extra['DY alvo'] = '6%';
    }

    return MethodResult(score: score, verdict: verdict, reasons: reasons, extra: extra);
  }

  MethodResult _buffett(QuoteBundle q) {
    final reasons = <String>[];
    int score = 0;

    // Proxies do estilo Buffett: qualidade/retornos + pouca dívida + "margem de segurança".
    final roe = q.roe;
    final roic = q.roic;
    final ndEbitda = q.netDebtToEbitda;

    if (roe != null) {
      if (roe >= 0.15) {
        score += 30;
        reasons.add('ROE >= 15% (retorno bom).');
      } else if (roe >= 0.10) {
        score += 15;
        reasons.add('ROE razoável (10–15%).');
      } else {
        reasons.add('ROE baixo (<10%).');
      }
    } else {
      reasons.add('ROE não disponível.');
    }

    if (roic != null) {
      if (roic >= 0.12) {
        score += 30;
        reasons.add('ROIC >= 12% (eficiência boa).');
      } else if (roic >= 0.08) {
        score += 15;
        reasons.add('ROIC razoável (8–12%).');
      } else {
        reasons.add('ROIC baixo (<8%).');
      }
    } else {
      reasons.add('ROIC não disponível.');
    }

    if (ndEbitda != null) {
      if (ndEbitda <= 2.0) {
        score += 25;
        reasons.add('Dívida/EBITDA <= 2,0 (conservador).');
      } else if (ndEbitda <= 3.0) {
        score += 12;
        reasons.add('Dívida/EBITDA moderada (2–3).');
      } else {
        reasons.add('Dívida/EBITDA alta (>3).');
      }
    } else {
      reasons.add('Dívida/EBITDA não disponível.');
    }

    // Margem de segurança: aqui é placeholder (sem DCF no MVP).
    // Se EV/EBIT baixo, usamos como sinal de preço "não esticado".
    final evEbit = q.evEbit;
    if (evEbit != null) {
      if (evEbit <= 10) {
        score += 15;
        reasons.add('EV/EBIT <= 10 pode indicar valuation mais “ok” (proxy).');
      } else if (evEbit <= 15) {
        score += 8;
        reasons.add('EV/EBIT entre 10–15 (neutro).');
      } else {
        reasons.add('EV/EBIT alto (>15) (pode estar caro).');
      }
    } else {
      reasons.add('EV/EBIT não disponível.');
    }

    final verdict = score >= 75 ? 'COMPATIVEL' : score >= 50 ? 'NEUTRO' : 'INCOMPATIVEL';

    final extra = <String, String>{};
    if (roe != null) extra['ROE'] = '${(roe * 100).toStringAsFixed(1)}%';
    if (roic != null) extra['ROIC'] = '${(roic * 100).toStringAsFixed(1)}%';
    if (ndEbitda != null) extra['Dívida/EBITDA'] = ndEbitda.toStringAsFixed(2);

    return MethodResult(score: score, verdict: verdict, reasons: reasons, extra: extra);
  }

  MethodResult _clube(QuoteBundle q) {
    final reasons = <String>[];
    int score = 0;

    // Clube do Valor: EV/EBIT e retornos.
    final evEbit = q.evEbit;
    final ebit = q.ebit;
    final ev = q.enterpriseValue;
    final roic = q.roic;
    final roe = q.roe;

    // EV/EBIT (quanto menor, melhor)
    if (evEbit != null) {
      if (evEbit <= 8) {
        score += 45;
        reasons.add('EV/EBIT <= 8 (muito “barato” em tese).');
      } else if (evEbit <= 12) {
        score += 30;
        reasons.add('EV/EBIT 8–12 (bom).');
      } else if (evEbit <= 16) {
        score += 15;
        reasons.add('EV/EBIT 12–16 (neutro).');
      } else {
        reasons.add('EV/EBIT alto (>16).');
      }
    } else {
      reasons.add('EV/EBIT não disponível.');
    }

    // Earning Yield “alterado”: EBIT / EV (quanto maior, melhor)
    if (ebit != null && ev != null && ev > 0) {
      final ey = ebit / ev;
      if (ey >= 0.12) {
        score += 25;
        reasons.add('EY (EBIT/EV) >= 12% (alto).');
      } else if (ey >= 0.08) {
        score += 15;
        reasons.add('EY (EBIT/EV) 8–12% (ok).');
      } else {
        reasons.add('EY (EBIT/EV) baixo (<8%).');
      }
    } else {
      reasons.add('Não foi possível calcular EY (EBIT/EV).');
    }

    if (roic != null) {
      if (roic >= 0.10) {
        score += 15;
        reasons.add('ROIC >= 10% (eficiente).');
      } else {
        reasons.add('ROIC baixo (<10%).');
      }
    } else {
      reasons.add('ROIC não disponível.');
    }

    if (roe != null) {
      if (roe >= 0.12) {
        score += 15;
        reasons.add('ROE >= 12% (bom).');
      } else {
        reasons.add('ROE baixo (<12%).');
      }
    } else {
      reasons.add('ROE não disponível.');
    }

    final verdict = score >= 70 ? 'COMPATIVEL' : score >= 45 ? 'NEUTRO' : 'INCOMPATIVEL';

    final extra = <String, String>{};
    if (evEbit != null) extra['EV/EBIT'] = evEbit.toStringAsFixed(2);
    if (ebit != null && ev != null && ev > 0) {
      final ey = ebit / ev;
      extra['EY (EBIT/EV)'] = '${(ey * 100).toStringAsFixed(2)}%';
    }

    return MethodResult(score: score, verdict: verdict, reasons: reasons, extra: extra);
  }
}
