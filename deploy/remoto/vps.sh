#!/bin/sh
# D50: operação da demonstração na VPS. Uso: sh deploy/remoto/vps.sh <acao>
# Roteiro completo em docs/operacao-vps.md. Nenhuma ação imprime segredos.
set -eu

pasta_do_pacote=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
arquivo_de_ambiente=${DENTAGENDA_ENV:-/opt/dentagenda/remoto.env}
volume_de_carga=dentagenda-carga-dados

compose() {
  docker compose --env-file "$arquivo_de_ambiente" \
    -f "$pasta_do_pacote/compose.yaml" -f "$pasta_do_pacote/vps.compose.yaml" "$@"
}

compose_de_carga() {
  compose -f "$pasta_do_pacote/carga.compose.yaml" "$@"
}

segredo_aleatorio() {
  openssl rand -hex 24
}

gerar_ambiente() {
  if [ -e "$arquivo_de_ambiente" ]; then
    echo "Ja existe $arquivo_de_ambiente; nada foi sobrescrito." >&2
    exit 1
  fi
  umask 077
  mkdir -p "$(dirname -- "$arquivo_de_ambiente")"
  senha_do_runtime=$(segredo_aleatorio)
  senha_das_migrations=$(segredo_aleatorio)
  {
    echo "BANCO_ADMIN_SENHA=$(segredo_aleatorio)"
    echo "BANCO_RUNTIME_SENHA=$senha_do_runtime"
    echo "BANCO_MIGRATIONS_SENHA=$senha_das_migrations"
    echo "JWT_SEGREDO=$(segredo_aleatorio)"
    echo "CODIGO_HMAC_SEGREDO=$(segredo_aleatorio)"
    echo "DEMO_ADMIN_SENHA=$(segredo_aleatorio)"
    echo "DEMO_RECEPCAO_SENHA=$(segredo_aleatorio)"
    echo "DEMO_DENTISTA_SENHA=$(segredo_aleatorio)"
    echo "DEMO_PACIENTE_SENHA=$(segredo_aleatorio)"
    echo "PERFORMANCE_SENHA=$(segredo_aleatorio)"
    echo "DATABASE_URL=postgresql://app_demo:$senha_do_runtime@banco:5432/dentagenda_demo_remota"
    echo "DATABASE_URL_MIGRATIONS=postgresql://migrations_demo:$senha_das_migrations@banco:5432/dentagenda_demo_remota"
    echo "DATABASE_URL_CARGA=postgresql://migrations_demo:$senha_das_migrations@banco:5432/dentagenda_performance_test"
    echo "TUNNEL_TOKEN="
  } > "$arquivo_de_ambiente"
  echo "Criado $arquivo_de_ambiente. Falta preencher TUNNEL_TOKEN."
}

# Deixa em texto_lido o que foi digitado, sem exibir e sem espaços ou quebras no fim.
ler_sem_exibir() {
  printf '%s (nada aparece na tela): ' "$1"
  trap 'stty echo 2>/dev/null; exit 130' INT
  stty -echo 2>/dev/null || true
  IFS= read -r texto_lido || true
  stty echo 2>/dev/null || true
  trap - INT
  echo
  texto_lido=$(printf '%s' "$texto_lido" | sed 's/[[:space:]]*$//')
}

gravar_no_ambiente() {
  umask 077
  {
    grep -v "^$1=" "$arquivo_de_ambiente"
    printf '%s=%s\n' "$1" "$2"
  } > "$arquivo_de_ambiente.novo"
  mv "$arquivo_de_ambiente.novo" "$arquivo_de_ambiente"
}

# Aceita o comando inteiro copiado do painel da Cloudflare.
gravar_token() {
  ler_sem_exibir 'Cole o token da Cloudflare e tecle Enter'
  token=$(printf '%s' "$texto_lido" | grep -o 'eyJ[A-Za-z0-9+/=_-]*' | head -n 1) || true
  # Um token completo tem bem mais de 100 caracteres; a versão mascarada do painel não passa.
  if [ "${#token}" -lt 100 ]; then
    echo "Token ausente ou incompleto; use o icone de copiar do painel. Nada foi alterado." >&2
    exit 1
  fi
  gravar_no_ambiente TUNNEL_TOKEN "$token"
  echo "Token gravado."
}

# Lê as quatro antes de gravar qualquer uma; depois a etapa preparar atualiza o banco sem apagar dados.
definir_senhas() {
  senhas_lidas=
  for conta in ADMIN RECEPCAO DENTISTA PACIENTE; do
    ler_sem_exibir "Senha de $conta"
    # Aceita a linha inteira "Papel login: senha": vale a última palavra.
    senha=${texto_lido##* }
    case "$senha" in
      *[!A-Za-z0-9]*) senha= ;;
    esac
    if [ "${#senha}" -lt 12 ] || [ "${#senha}" -gt 72 ]; then
      echo "Senha invalida: use de 12 a 72 letras e numeros. Nada foi alterado." >&2
      exit 1
    fi
    senhas_lidas="$senhas_lidas $conta:$senha"
  done
  for par in $senhas_lidas; do
    gravar_no_ambiente "DEMO_${par%%:*}_SENHA" "${par#*:}"
  done
  compose --profile preparacao run --rm --no-deps preparar
}

compilar() {
  compose build migrations api front
  compose --profile preparacao build preparar
}

inicializar_banco() {
  compose up -d --wait banco
  compose run --rm --no-deps migrations
  compose --profile preparacao run --rm --no-deps preparar
}

subir() {
  compose up -d --wait banco api front
  compose --profile tunel up -d conector
}

# O verificador usa o mesmo IP do conector, por isso o túnel para durante a verificação.
verificar() {
  compose --profile tunel stop conector
  resultado=0
  compose --profile verificacao run --rm --no-deps verificar || resultado=$?
  compose --profile tunel up -d --no-deps conector
  return "$resultado"
}

esperar_banco() {
  tentativas=0
  # Por TCP: durante a criação do volume o PostgreSQL só atende no socket local.
  until compose_de_carga exec -T banco pg_isready -h 127.0.0.1 -U postgres >/dev/null 2>&1; do
    tentativas=$((tentativas + 1))
    if [ "$tentativas" -ge 60 ]; then
      echo "Banco de carga nao ficou pronto em 2 minutos." >&2
      exit 1
    fi
    sleep 2
  done
}

renomear_banco() {
  compose_de_carga exec -T banco psql -U postgres -d postgres -v ON_ERROR_STOP=1 \
    -c "ALTER DATABASE $1 RENAME TO $2"
}

preparar_carga() {
  if docker volume inspect "$volume_de_carga" >/dev/null 2>&1; then
    echo "Volume de carga ja existe; execute carga-encerrar antes." >&2
    exit 1
  fi
  compose_de_carga --profile carga build semear-carga
  compose --profile tunel down
  compose_de_carga up -d banco
  esperar_banco
  # O gerador exige o sufixo _performance_test; a API em modo demo exige dentagenda_demo_remota.
  # O banco descartável usa cada nome na sua etapa.
  renomear_banco dentagenda_demo_remota dentagenda_performance_test
  mkdir -p "$pasta_do_pacote/../../performance/resultados"
  compose_de_carga run --rm --no-deps migrations
  compose_de_carga --profile carga run --rm --no-deps semear-carga
  renomear_banco dentagenda_performance_test dentagenda_demo_remota
  compose_de_carga up -d --wait banco api front
  compose_de_carga --profile tunel up -d conector
  echo "Ambiente de carga no ar. Dados da demonstracao nao estao montados. Ao terminar: carga-encerrar."
}

encerrar_carga() {
  compose_de_carga --profile tunel down
  if docker volume inspect "$volume_de_carga" >/dev/null 2>&1; then
    docker volume rm "$volume_de_carga"
  fi
  subir
  echo "Demonstracao de volta."
}

acao=${1:-}
if [ "$acao" != gerar-ambiente ] && [ ! -f "$arquivo_de_ambiente" ]; then
  echo "Falta $arquivo_de_ambiente; execute gerar-ambiente." >&2
  exit 1
fi

case "$acao" in
  gerar-ambiente) gerar_ambiente ;;
  gravar-token) gravar_token ;;
  definir-senhas) definir_senhas ;;
  compilar) compilar ;;
  inicializar-banco) inicializar_banco ;;
  subir) subir ;;
  verificar) verificar ;;
  estado) compose --profile tunel ps --all ;;
  logs) compose --profile tunel logs --tail 100 conector front api ;;
  parar) compose --profile tunel stop conector front api banco ;;
  carga-preparar) preparar_carga ;;
  carga-encerrar) encerrar_carga ;;
  *)
    echo "Acoes: gerar-ambiente gravar-token definir-senhas compilar inicializar-banco subir verificar estado logs parar carga-preparar carga-encerrar" >&2
    exit 2
    ;;
esac
