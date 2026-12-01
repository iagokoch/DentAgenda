# Resultados dos testes de carga na VPS, pela internet — 30/11/2026

Carga disparada de um computador cliente contra a demonstração hospedada em uma VPS (D50), pelo mesmo caminho de quem
acessa o sistema: k6 → Cloudflare → túnel → Nginx → API → PostgreSQL. Dados fictícios. **Os quatro cenários executados
foram aprovados.** O resultado vale para este servidor e esta carga; não mede o limite do sistema.

## Ambiente

| Item | Valor |
|---|---|
| Servidor | VPS Linux x86_64, 1 vCPU, 3,8 GiB de RAM, Docker 29.10.0 e Compose 5.8.0 |
| Outros serviços no servidor | Pilha de um portfólio (túnel, backend e PostgreSQL), ligada e quase ociosa |
| Código | Imagens compiladas na VPS a partir da `main` (`2b4cea3`); aplicação igual à de `63c3190` |
| API | Compilada (`node dist/server.js`), Node 24, `NODE_ENV=production` em modo demo, limite de 768 MiB, rate limit de `/api/auth` mantido |
| Banco | PostgreSQL 17.12, limite de 1 GiB, volume descartável, banco semeado como `dentagenda_performance_test` |
| Dataset | `backend/scripts/performance/semear.ts`, quantidades padrão: 5 dentistas, 5.000 pacientes, 50.000 consultas |
| Cliente | Windows 11 com Docker Desktop, k6 em container (`grafana/k6:1.4.0`), fora da VPS |
| Rede | Internet pública, HTTPS, borda da Cloudflare em São Paulo; endereço `dentagenda.iagokoch.dev` |
| Janela | cerca de 17h38 às 17h52 (horário de Brasília) |

Operação em `docs/operacao-vps.md` (`vps.sh carga-preparar`, `scripts/carga-vps.ps1`, `vps.sh carga-encerrar`). O volume
de dados da demonstração não esteve montado durante o teste.

## Cenários e resultados

Metas: leituras p50 ≤ 200 ms, p95 ≤ 500 ms, p99 ≤ 1 s; escritas e autenticação p95 ≤ 1 s; erros inesperados < 1%.

| Cenário | Carga | Requisições | Erros inesperados | Latência | Resultado |
|---|---|---|---|---|---|
| `smoke` (`baseline.js`) | 1 usuário virtual, 20 s | 37 | 0% | leitura p50 47 ms, p95 89 ms; escrita p95 60 ms; autenticação 301 ms | aprovado |
| `conflito` (`baseline.js`) | 2 reservas simultâneas do mesmo horário | 3 | 0% | autenticação 325 ms | aprovado: exatamente 1 reserva e 1 conflito 409 |
| `consultas-tela.js` | 10 usuários virtuais, 3 min | 4.654 (≈ 26/s) | 0% | Dia p95 90 ms; Lista de 30 dias p95 96 ms; `/api/dentistas` p95 52 ms; máximo 631 ms | aprovado |
| `pico` (`baseline.js`) | 20 usuários virtuais, 10 min | 20.489 (≈ 34/s) | 0% | leitura p50 62 ms, p95 225 ms, máximo 1,35 s; escrita p95 203 ms, máximo 704 ms | aprovado |

Todos os limites de p99 definidos nos scripts passaram, mas o valor do p99 não foi exportado nesta execução.
No `conflito`, o k6 marca 33% em `http_req_failed` porque conta o 409 como falha; o 409 é a resposta esperada para a
segunda reserva.

No `pico`, o cliente recebeu cerca de 2,35 GB em 10 minutos (≈ 3,9 MB/s).

## Recursos no servidor

Amostra única de `docker stats`, 5 minutos após o início do `pico`:

| Container | CPU | Memória |
|---|---|---|
| Banco | 21,8% | 85 MiB de 1 GiB |
| API | 11,5% | 140 MiB de 768 MiB |
| Conector (túnel) | 3,0% | 26 MiB |
| Nginx | 1,3% | 5 MiB |
| Portfólio (3 containers somados) | < 1% | ≈ 330 MiB |

Naquele instante o DentAgenda usava cerca de 38% do único vCPU.

## Comparação com a execução em um só computador

Referência: `docs/performance-resultados-2026-11-30.md`.

| Medida | Um computador | VPS pela internet |
|---|---|---|
| `smoke`: leitura p50 / p95 | 14 / 27 ms | 47 / 89 ms |
| `pico`: requisições por segundo | ≈ 35 | ≈ 34 |
| `pico`: leitura p50 / p95 | 16 / 386 ms | 62 / 225 ms |
| `pico`: escrita p95 | 412 ms | 203 ms |
| Erros inesperados | 0% | 0% |

A mediana subiu porque agora há rede real entre cliente e servidor. O p95 do `pico` caiu, mas as duas execuções diferem
em mais de uma variável (hardware, API compilada em vez de `tsx`, `NODE_ENV`, separação entre cliente e servidor), então
a queda não pode ser atribuída a uma delas.

## Limitações

- Um único cliente, em um único ponto de rede: a latência inclui a conexão dele até a Cloudflare.
- Autenticação sob carga não foi medida: cada cenário tem uma amostra de login, e o rate limit de `/api/auth` (D32) limita
  muitos logins de propósito.
- A taxa de ≈ 34 requisições/s decorre do número de usuários e da pausa do script, não é o limite do sistema.
- Cenários `normal`, `spike`, `stress` (80 usuários) e `resistencia` (2 h) não foram executados.
- Recursos têm uma única amostra; disco, conexões ao banco, espera por conexão e locks não foram coletados.

## Como repetir

Seção "Teste de carga pela internet" de `docs/operacao-vps.md`. Resultados brutos desta execução:
`performance/resultados/vps-*.json` (ignorados pelo Git).
