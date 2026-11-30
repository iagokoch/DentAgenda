# D50: dispara a carga deste computador contra a demonstracao na VPS, pela internet.
# Antes: `sh deploy/remoto/vps.sh carga-preparar` na VPS. Depois: `carga-encerrar`. Roteiro em docs/operacao-vps.md.
[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$Servidor,
  [string]$Endereco = 'https://dentagenda.iagokoch.dev',
  [ValidateSet('smoke', 'conflito', 'consultas-tela', 'pico')]
  [string[]]$Cenarios = @('smoke', 'conflito', 'consultas-tela', 'pico')
)
$ErrorActionPreference = 'Stop'
$pastaDeCarga = Join-Path (Split-Path $PSScriptRoot -Parent) 'performance'
$pastaDeResultados = Join-Path $pastaDeCarga 'resultados'
New-Item -ItemType Directory -Force $pastaDeResultados | Out-Null

Write-Host 'Copiando as referencias do banco de carga...'
scp "${Servidor}:DentAgenda/performance/resultados/dataset.json" (Join-Path $pastaDeResultados 'vps-dataset.json')
if ($LASTEXITCODE -ne 0) { throw 'Referencias nao copiadas. O carga-preparar terminou na VPS?' }

Write-Host 'Lendo a senha ficticia de carga (nao sera exibida)...'
$senhaDeCarga = ssh $Servidor "sed -n 's/^PERFORMANCE_SENHA=//p' /opt/dentagenda/remoto.env"
if ($LASTEXITCODE -ne 0 -or -not $senhaDeCarga) { throw 'Senha de carga nao obtida.' }

$env:PERFORMANCE_SENHA = $senhaDeCarga
$reprovados = @()
try {
  foreach ($cenario in $Cenarios) {
    $roteiro = if ($cenario -eq 'consultas-tela') { 'consultas-tela.js' } else { 'baseline.js' }
    Write-Host "=== $cenario - inicio $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss') ==="
    if ($cenario -eq 'pico') { Write-Host 'Na VPS, daqui a 5 minutos: docker stats --no-stream' }
    docker run --rm -e "BASE_URL=$Endereco" -e PERFORMANCE_SENHA -e "CENARIO=$cenario" `
      -e PERFORMANCE_REFERENCIAS=./resultados/vps-dataset.json -v "${pastaDeCarga}:/perf" -w /perf `
      grafana/k6:1.4.0 run --summary-trend-stats 'avg,min,med,max,p(90),p(95),p(99)' `
      --summary-export "resultados/vps-$cenario.json" $roteiro
    $codigoDoCenario = $LASTEXITCODE
    Write-Host "=== $cenario - fim $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss') - codigo $codigoDoCenario ==="
    if ($codigoDoCenario -ne 0) {
      $reprovados += $cenario
      # Sem o smoke aprovado, carga maior so repetiria o mesmo erro.
      if ($cenario -eq 'smoke') { throw 'Smoke reprovado; os demais cenarios nao foram executados.' }
    }
  }
} finally {
  Remove-Item Env:PERFORMANCE_SENHA
}
if ($reprovados) { Write-Host "Cenarios reprovados: $($reprovados -join ', ')" } else { Write-Host 'Todos os cenarios aprovados.' }
Write-Host 'Agora, na VPS: sh deploy/remoto/vps.sh carga-encerrar'
