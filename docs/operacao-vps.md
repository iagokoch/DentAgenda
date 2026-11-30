# Operação da demonstração na VPS (D50)

Endereço: `https://dentagenda.iagokoch.dev`. Somente dados fictícios. Todos os comandos `vps.sh` rodam na VPS, na raiz
do repositório clonado. O arquivo de ambiente fica em `/opt/dentagenda/remoto.env` (fora do Git, permissão 600); para
usar outro caminho, defina `DENTAGENDA_ENV`.

## Requisitos

Docker com Compose v2, `git`, `openssl` e cerca de 1,5 GB de RAM livres. Nenhuma porta precisa ser aberta.

## Primeira subida

1. Clonar o repositório e entrar na pasta. Criar a pasta do arquivo de ambiente para o usuário que opera:
   `sudo install -d -o "$USER" -m 700 /opt/dentagenda`.
2. `sh deploy/remoto/vps.sh gerar-ambiente`
3. No painel da Cloudflare (Zero Trust → Networks → Tunnels): criar o túnel `dentagenda-demo` (cloudflared) e o
   *public hostname* `dentagenda.iagokoch.dev` com serviço `HTTP` → `172.30.247.3:8080`.
4. `sh deploy/remoto/vps.sh gravar-token` e colar o token do túnel (ou o comando inteiro mostrado pelo painel). O token
   é segredo e não aparece na tela.
5. `sh deploy/remoto/vps.sh compilar`
6. `sh deploy/remoto/vps.sh inicializar-banco` (uma única vez)
7. `sh deploy/remoto/vps.sh subir`
8. `sh deploy/remoto/vps.sh verificar` (o endereço fica fora do ar durante a verificação)

As senhas das quatro contas fictícias estão no arquivo de ambiente (`DEMO_*_SENHA`). Contas: `admin@exemplo.dev`,
`carla.souza@exemplo.dev`, `ana.costa@exemplo.dev` e o paciente de CPF `12345678909`. Consulte só em terminal privado.

Para escolher as senhas (12 a 72 letras e números), com o banco no ar: `sh deploy/remoto/vps.sh definir-senhas`. Os
dados são preservados e as sessões abertas das contas alteradas são encerradas.

## Dia a dia

| Quero | Comando |
|---|---|
| Ver o estado | `sh deploy/remoto/vps.sh estado` |
| Ver os logs | `sh deploy/remoto/vps.sh logs` |
| Atualizar o código | `git pull`, `compilar`, `inicializar-banco` só se houver migration nova (ver abaixo), `subir` |
| Parar sem apagar dados | `sh deploy/remoto/vps.sh parar` |

Migration nova sem recriar os usuários fictícios:

```sh
docker compose --env-file /opt/dentagenda/remoto.env -f deploy/remoto/compose.yaml -f deploy/remoto/vps.compose.yaml run --rm --no-deps migrations
```

## Teste de carga pela internet

A demonstração fica fora do ar do passo 1 ao passo 4 (cerca de 40 minutos). Os dados dela não são montados.

1. Na VPS: `sh deploy/remoto/vps.sh carga-preparar` (5 dentistas, 5.000 pacientes, 50.000 consultas).
2. No computador que dispara a carga (Git Bash, na raiz do repositório), trazer as referências e a senha fictícia sem
   exibi-la. Trocar `usuario@vps` e o caminho do clone:

   ```sh
   scp usuario@vps:DentAgenda/performance/resultados/dataset.json performance/resultados/dataset.json
   export PERFORMANCE_SENHA="$(ssh usuario@vps "sed -n 's/^PERFORMANCE_SENHA=//p' /opt/dentagenda/remoto.env")"
   ```

3. Um cenário por vez, começando pelo `smoke`. Se o `smoke` reprovar com 403, conferir Bot Fight Mode e regras de WAF
   da Cloudflare antes de continuar.

   ```sh
   MSYS_NO_PATHCONV=1 docker run --rm -e BASE_URL=https://dentagenda.iagokoch.dev -e PERFORMANCE_SENHA -e CENARIO=smoke -v "$(pwd -W)/performance:/perf" -w /perf grafana/k6:1.4.0 run --summary-export resultados/vps-smoke.json baseline.js
   ```

   Repetir com `CENARIO=conflito` e `CENARIO=pico` (arquivos `vps-conflito.json` e `vps-pico.json`) e com
   `consultas-tela.js` (`vps-consultas-tela.json`). Durante o `pico`, na VPS: `docker stats --no-stream`.

4. Na VPS: `sh deploy/remoto/vps.sh carga-encerrar` (apaga o volume de carga e sobe a demonstração).

Se `carga-preparar` falhar no meio, `carga-encerrar` volta ao estado normal.
