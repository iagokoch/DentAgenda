# Resultados dos testes de carga — 30/11/2026

Execução local, com dados fictícios, sobre a `main` (`8ef3bd8`), seguindo `docs/performance-baseline.md`. **Não representa a capacidade do servidor final nem do túnel**: cliente, API e banco rodaram na mesma máquina. Não houve carga pelo Cloudflare Quick Tunnel nem contra o banco da demonstração.

Execução posterior no mesmo dia, com servidor separado e tráfego pela internet:
`docs/performance-resultados-2026-11-30-vps.md`.

## Ambiente

| Item | Valor |
|---|---|
| Código | `main`, commit `8ef3bd8` |
| API | `node --import tsx src/server.ts`, Node 24.19.0, `NODE_ENV=development`, porta 3100, rate limit de `/api/auth` mantido |
| Banco | PostgreSQL 17.12 em container descartável (`--cpus 2`, `--memory 1g`), banco `dentagenda_performance_test` |
| Dataset | `backend/scripts/performance/semear.ts`, quantidades padrão: 5 dentistas, 5.000 pacientes, 50.000 consultas |
| Ferramenta | k6, imagem `grafana/k6:1.4.0`, em container, chegando à API por `host.docker.internal` |
| Máquina | Windows 11, Docker Desktop 29.10.1 (8 CPUs, 7,6 GiB) |
| Em paralelo | A demonstração remota (banco, API, Nginx e túnel) estava ligada na mesma máquina |

## Cenários e resultados

Metas: leituras p50 ≤ 200 ms, p95 ≤ 500 ms, p99 ≤ 1 s; escritas e autenticação p95 ≤ 1 s; erros inesperados < 1%.

| Cenário | Carga | Requisições | Erros inesperados | Latência | Resultado |
|---|---|---|---|---|---|
| `smoke` (`baseline.js`) | 1 usuário virtual, 20 s | 40 | 0% | leitura p50 14 ms, p95 27 ms, p99 44 ms; escrita p95 42 ms | aprovado |
| `conflito` (`baseline.js`) | 2 reservas simultâneas do mesmo horário | 3 | 0% | autenticação 212 ms | aprovado: exatamente 1 reserva e 1 conflito 409 |
| `consultas-tela.js` | 10 usuários virtuais, 3 min | 5.053 (≈ 28/s) | 0% | Dia p95 60 ms, p99 82 ms; Lista de 30 dias p95 69 ms, p99 101 ms; `/api/dentistas` p95 34 ms | aprovado |
| `pico` (`baseline.js`) | 20 usuários virtuais, 10 min | 21.007 (≈ 35/s) | 0% | leitura p50 16 ms, p95 386 ms, p99 669 ms; escrita p95 412 ms, máximo 2,17 s | aprovado |

No `conflito`, o k6 marca 33% em `http_req_failed` porque conta o 409 como falha; o 409 é a resposta esperada para a segunda reserva.

Amostra única de recursos, 5 minutos após o início do `pico`: banco com 23% de CPU e 95 MiB; processo da API com 412 MiB.

## Comparação com 15/11/2026

| Medida (`pico`) | 15/11 | 30/11 |
|---|---|---|
| Requisições por segundo | ≈ 35 | ≈ 35 |
| Leitura p95 / p99 | 403 / 658 ms | 386 / 669 ms |
| Escrita p95 | 364 ms | 412 ms |
| Erros inesperados | 0% | 0% |

As duas execuções usaram versões diferentes do k6 e limites diferentes de CPU no Docker (12 e 8), por isso diferenças pequenas não indicam melhora ou piora.

## Limitações

- Autenticação sob carga não foi medida: cada cenário tem uma amostra de login, e o rate limit de `/api/auth` (D32) limita muitos logins de propósito.
- A taxa de ≈ 35 requisições/s é consequência do número de usuários e da pausa do script, não o limite do sistema.
- Cenários `normal`, `spike`, `stress` (80 usuários) e `resistencia` (2 h) não foram executados.
- Pela internet a latência é maior: na apresentação o tráfego passa pela Cloudflare e pela conexão de casa.

## Como repetir

Comandos em `docs/performance-resultados-2026-11-15.md`, seção "Como repetir". Resultados brutos desta execução: `performance/resultados/*.json` (ignorados pelo Git).
