# B3 Analyzer (Barsi • Buffett • Clube do Valor) — Flutter (Web + Android)

Este projeto é um app Flutter **único** que roda em **Android** e **Web**.

## O que ele faz
- Você digita um ticker (ex.: PETR4, ITUB4, VALE3).
- O app busca preço e (quando disponível) fundamentos/dividendos via **brapi.dev**.
- Ele gera uma análise de **aderência** (não recomendação) aos estilos:
  - **Barsi/Bazin**: preço-teto por dividendo (DY alvo 6%).
  - **Buffett**: qualidade (moat/proxies), retorno e endividamento.
  - **Clube do Valor**: value por múltiplos (EV/EBIT, ROE, ROIC etc.).

## Importante (token)
A brapi.dev permite testar **sem token** apenas alguns tickers (ex.: PETR4, VALE3, MGLU3, ITUB4).
Para **qualquer ticker**, você precisa configurar um token (Settings → Token).
> Nunca exponha token em app publicado. Para produção, use um backend proxy.

## Como rodar (você precisa ter Flutter instalado)
1) `flutter pub get`
2) Android (debug): `flutter run`
3) Web: `flutter run -d chrome`

## Build para instalar
- APK (debug): `flutter build apk --debug`
- APK (release): `flutter build apk --release`

## Observação
Esse app é um MVP. Você pode evoluir:
- backend (proxy e cache)
- histórico de preços
- watchlist
- alertas
