# 99Vidas no R36S - instalador para Windows
# Deixa o cartao do R36S pronto para o port 99Vidas: descompacta o pacote do port em ports/
# e copia os arquivos do jogo (a build do Steam que ja esta no seu PC) para
# ports/99vidas-pc/gamedata/. Rode com dois cliques em Instalar-99Vidas-R36S.bat.
#
# Requisitos: Windows 10/11 com PowerShell (ja vem no Windows) e o 99Vidas instalado pelo Steam.
# O port nao traz nenhum arquivo do jogo: a copia sai do seu proprio PC.
#
# Funciona com a build Windows (99VidasGame.exe) e com a build Linux (99VidasGame.x86_64).

$ErrorActionPreference = 'Stop'

$script:ScriptDir = $null
if ($PSScriptRoot) { $script:ScriptDir = $PSScriptRoot } else { $script:ScriptDir = (Get-Location).Path }
$script:LogFile = Join-Path $script:ScriptDir 'instalador-log.txt'

function Write-Log([string]$texto) {
  try {
    Add-Content -LiteralPath $script:LogFile -Value ("[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $texto) -Encoding UTF8
  } catch { }
}

function Titulo([string]$t) {
  Write-Host ''
  Write-Host ('== ' + $t) -ForegroundColor Cyan
  Write-Log ('== ' + $t)
}

function Info([string]$t) { Write-Host ('   ' + $t); Write-Log ('   ' + $t) }

function Aviso([string]$t) { Write-Host ('   ' + $t) -ForegroundColor Yellow; Write-Log ('AVISO: ' + $t) }

function Erro([string]$t) {
  Write-Host ''
  Write-Host ('ERRO: ' + $t) -ForegroundColor Red
  Write-Log ('ERRO: ' + $t)
  Write-Host ''
  exit 1
}

function Perguntar([string]$pergunta) {
  $r = Read-Host $pergunta
  if ($null -eq $r) { return '' }
  return $r.Trim()
}

function SimNao([string]$pergunta, [bool]$padraoSim) {
  while ($true) {
    $r = (Perguntar $pergunta).ToLower()
    if ($r -eq '') { return $padraoSim }
    if ($r -eq 's' -or $r -eq 'sim' -or $r -eq 'y' -or $r -eq 'yes') { return $true }
    if ($r -eq 'n' -or $r -eq 'nao' -or $r -eq 'não' -or $r -eq 'no') { return $false }
    Write-Host '   Responda S (sim) ou N (nao).'
  }
}

# ---------- achar o Steam, o 99Vidas e o cartao ----------

function Get-SteamRoots {
  $lista = New-Object 'System.Collections.Generic.List[string]'
  $chaves = @('HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam')
  foreach ($chave in $chaves) {
    try {
      $item = Get-ItemProperty -Path $chave -ErrorAction Stop
      foreach ($nome in @('SteamPath', 'InstallPath')) {
        $valor = $null
        try { $valor = $item.$nome } catch { $valor = $null }
        if ($valor -and ($valor -is [string])) {
          $caminho = $valor.Replace('/', '\')
          if (-not $lista.Contains($caminho)) { $lista.Add($caminho) }
        }
      }
    } catch { }
  }
  return @($lista)
}

function Get-SteamLibraries {
  $libs = New-Object 'System.Collections.Generic.List[string]'
  foreach ($raiz in @(Get-SteamRoots)) {
    if (-not (Test-Path -LiteralPath $raiz)) { continue }
    if (-not $libs.Contains($raiz)) { $libs.Add($raiz) }
    $vdf = Join-Path $raiz 'steamapps\libraryfolders.vdf'
    if (Test-Path -LiteralPath $vdf) {
      try {
        $texto = [System.IO.File]::ReadAllText($vdf)
        foreach ($m in [regex]::Matches($texto, '"path"\s+"([^"]+)"')) {
          $p = $m.Groups[1].Value.Replace('\\', '\').Replace('/', '\')
          if (-not $libs.Contains($p)) { $libs.Add($p) }
        }
      } catch { }
    }
  }
  return @($libs | Where-Object { Test-Path -LiteralPath $_ })
}

function Find-GameFolder {
  foreach ($lib in @(Get-SteamLibraries)) {
    $candidatos = New-Object 'System.Collections.Generic.List[string]'
    $acf = Join-Path $lib 'steamapps\appmanifest_557040.acf'
    if (Test-Path -LiteralPath $acf) {
      try {
        $texto = [System.IO.File]::ReadAllText($acf)
        $m = [regex]::Match($texto, '"installdir"\s+"([^"]+)"')
        if ($m.Success) { $candidatos.Add((Join-Path $lib ('steamapps\common\' + $m.Groups[1].Value))) }
      } catch { }
    }
    $candidatos.Add((Join-Path $lib 'steamapps\common\99Vidas - The Game'))
    foreach ($d in $candidatos) {
      if (-not (Test-Path -LiteralPath $d)) { continue }
      $temDados = Test-Path -LiteralPath (Join-Path $d '99VidasGame_Data')
      $temWin = Test-Path -LiteralPath (Join-Path $d '99VidasGame.exe')
      $temLin = Test-Path -LiteralPath (Join-Path $d '99VidasGame.x86_64')
      if ($temDados -and ($temWin -or $temLin)) { return $d }
    }
  }
  return $null
}

function Get-PortsFolders {
  $encontradas = New-Object 'System.Collections.Generic.List[string]'
  $drives = @()
  try { $drives = [System.IO.DriveInfo]::GetDrives() } catch { $drives = @() }
  foreach ($d in $drives) {
    try {
      if (-not $d.IsReady) { continue }
      $raiz = $d.RootDirectory.FullName
      foreach ($sub in @('', 'EASYROMS\', 'roms\')) {
        $p = Join-Path $raiz ($sub + 'ports')
        if ((Test-Path -LiteralPath $p) -and (-not $encontradas.Contains($p))) { $encontradas.Add($p) }
      }
    } catch { }
  }
  return @($encontradas)
}

function Get-CardFreeGB([string]$caminho) {
  try {
    $q = Split-Path -Qualifier $caminho
    if ($q) {
      $di = New-Object System.IO.DriveInfo($q)
      return [math]::Round($di.AvailableFreeSpace / 1GB, 1)
    }
  } catch { }
  return -1
}

function Find-PortZip {
  $pastas = New-Object 'System.Collections.Generic.List[string]'
  if ($script:ScriptDir) { $pastas.Add($script:ScriptDir) }
  if ($env:USERPROFILE) {
    foreach ($n in @('Downloads', 'Desktop', 'OneDrive\Desktop')) {
      $p = Join-Path $env:USERPROFILE $n
      if ((Test-Path -LiteralPath $p) -and (-not $pastas.Contains($p))) { $pastas.Add($p) }
    }
  }
  foreach ($pasta in $pastas) {
    try {
      $hit = Get-ChildItem -LiteralPath $pasta -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like '*99vidas*.zip' -or $_.Name -like '*99Vidas*.zip' } |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
      if ($hit) { return $hit.FullName }
    } catch { }
  }
  return $null
}

# ---------- copiar os arquivos do jogo ----------

function Copy-GameBuild {
  param([string]$GameDir, [string]$GamedataDir)
  $ignorar = @('unins000.dat', 'unins000.exe', '_CommonRedist')
  $itens = @(Get-ChildItem -LiteralPath $GameDir | Where-Object { $ignorar -notcontains $_.Name })
  $totalBytes = 0
  foreach ($it in $itens) {
    if ($it.PSIsContainer) {
      $soma = (Get-ChildItem -LiteralPath $it.FullName -Recurse -File | Measure-Object -Property Length -Sum).Sum
      if ($soma) { $totalBytes += [int64]$soma }
    } else {
      $totalBytes += [int64]$it.Length
    }
  }
  Info ('Tamanho a copiar: {0} MB' -f [math]::Round($totalBytes / 1MB, 0))
  $livreGB = Get-CardFreeGB $GamedataDir
  if ($livreGB -ge 0) {
    Info ('Espaco livre no cartao: {0} GB' -f $livreGB)
    if (($livreGB * 1GB) -lt ($totalBytes + 100MB)) {
      Erro ('espaco insuficiente no cartao: precisa de {0} MB livres' -f [math]::Round(($totalBytes + 100MB) / 1MB, 0))
    }
  }
  $destino = Join-Path $GamedataDir '99Vidas - The Game'
  New-Item -ItemType Directory -Force -Path $destino | Out-Null
  foreach ($it in $itens) {
    Copy-Item -LiteralPath $it.FullName -Destination $destino -Recurse -Force
  }
  $marcador = Join-Path $GamedataDir 'PUT_GAME_FILES_HERE.txt'
  if (Test-Path -LiteralPath $marcador) { Remove-Item -LiteralPath $marcador -Force -ErrorAction SilentlyContinue }
  return $destino
}

# ---------- o assistente ----------

function Invoke-Install {
  Write-Host ''
  Write-Host '=====================================================' -ForegroundColor Cyan
  Write-Host '  99Vidas no R36S - instalador para Windows' -ForegroundColor Cyan
  Write-Host '=====================================================' -ForegroundColor Cyan
  Info 'Deixa o cartao do R36S pronto para o port 99Vidas.'
  Info 'Usa o 99Vidas instalado no Steam (deste PC) e o pacote do port (99vidas-pc.zip).'
  Write-Log 'inicio'

  # 1) o jogo
  Titulo '1. Procurando o 99Vidas no Steam'
  $gameDir = Find-GameFolder
  if (-not $gameDir) {
    Aviso 'Nao achei o 99Vidas instalado pelo Steam neste PC.'
    Info 'Para instalar: abra o Steam, procure 99Vidas (app 557040) e clique em Instalar.'
    if (SimNao 'Abrir a instalacao do 99Vidas no Steam agora? [S/n]' $true) {
      try { Start-Process 'steam://install/557040' } catch { Aviso 'Nao consegui abrir o Steam. Abra manualmente.' }
    }
    Erro 'instale o 99Vidas pelo Steam e rode o instalador de novo'
  }
  Info ('Jogo encontrado: ' + $gameDir)
  if (Test-Path -LiteralPath (Join-Path $gameDir '99VidasGame.exe')) { Info 'Build: Windows' }
  elseif (Test-Path -LiteralPath (Join-Path $gameDir '99VidasGame.x86_64')) { Info 'Build: Linux' }

  # 2) o cartao
  Titulo '2. Procurando o cartao do R36S'
  $ports = $null
  $cands = @(Get-PortsFolders)
  if ($cands.Count -eq 1) {
    Info ('Cartao encontrado: ' + $cands[0])
    if (SimNao 'Usar esse cartao? [S/n]' $true) { $ports = $cands[0] }
  } elseif ($cands.Count -gt 1) {
    Info 'Achei mais de um cartao/pasta ports:'
    for ($i = 0; $i -lt $cands.Count; $i++) { Info ('{0}) {1}' -f ($i + 1), $cands[$i]) }
    $r = Perguntar 'Digite o numero do cartao do R36S (vazio = escolher por caminho)'
    $n = 0
    if ([int]::TryParse($r, [ref]$n) -and $n -ge 1 -and $n -le $cands.Count) { $ports = $cands[$n - 1] }
  }
  while (-not $ports) {
    Info 'Unidades encontradas:'
    $drives = @()
    try { $drives = [System.IO.DriveInfo]::GetDrives() } catch { $drives = @() }
    foreach ($d in $drives) {
      try {
        if ($d.IsReady) {
          Info ('  {0}  [{1}]  {2} GB livres  ({3})' -f $d.Name, $d.VolumeLabel, [math]::Round($d.AvailableFreeSpace / 1GB, 1), $d.DriveFormat)
        }
      } catch { }
    }
    $entrada = Perguntar 'Digite a letra do cartao (ex.: E) ou o caminho da pasta ports (vazio = sair)'
    if (-not $entrada) { Erro 'nenhum cartao escolhido' }
    $entrada = $entrada.Trim('"')
    $raiz = $entrada
    if ($entrada -match '^[A-Za-z]$') { $raiz = $entrada.ToUpper() + ':\' }
    if (-not (Test-Path -LiteralPath $raiz)) { Aviso ('nao existe: ' + $raiz); continue }
    $achou = $null
    foreach ($sub in @('', 'EASYROMS\', 'roms\')) {
      $p = Join-Path $raiz ($sub + 'ports')
      if (Test-Path -LiteralPath $p) { $achou = $p; break }
    }
    if ($achou) { $ports = $achou; break }
    if (SimNao ('A pasta ports nao existe em ' + $raiz + '. Criar? [S/n]') $true) {
      $novo = Join-Path $raiz 'ports'
      New-Item -ItemType Directory -Force -Path $novo | Out-Null
      $ports = $novo
    }
  }
  Info ('Pasta ports do cartao: ' + $ports)
  try {
    if ($ports.StartsWith(($env:SystemDrive + '\'), [System.StringComparison]::OrdinalIgnoreCase)) {
      Aviso 'Atencao: essa pasta esta no disco do sistema (nao no cartao).'
      if (-not (SimNao 'Continuar mesmo assim? [s/N]' $false)) { Erro 'pasta errada' }
    }
  } catch { }

  # 3) o pacote do port
  Titulo '3. O pacote do port (99vidas-pc.zip)'
  $portJa = Test-Path -LiteralPath (Join-Path $ports '99vidas-pc\setup\patchscript')
  if ($portJa) {
    Info 'O port 99Vidas ja esta descompactado nesse cartao.'
  } else {
    $zip = Find-PortZip
    if ($zip) {
      Info ('Pacote encontrado: ' + $zip)
      if (-not (SimNao 'Usar esse pacote? [S/n]' $true)) { $zip = $null }
    }
    while (-not $zip) {
      $z = Perguntar 'Cole o caminho completo do 99vidas-pc.zip (vazio = sair)'
      if (-not $z) { Erro 'o 99vidas-pc.zip e necessario para montar o cartao' }
      $z = $z.Trim('"')
      if (Test-Path -LiteralPath $z) { $zip = $z } else { Aviso ('arquivo nao encontrado: ' + $z) }
    }
    Info 'Descompactando...'
    Expand-Archive -LiteralPath $zip -DestinationPath $ports -Force
    if (-not (Test-Path -LiteralPath (Join-Path $ports '99vidas-pc\setup\patchscript'))) {
      Erro 'esse zip nao parece ser o pacote do port 99Vidas (faltou a pasta 99vidas-pc/setup)'
    }
    Info ('Pacote descompactado em ' + $ports)
  }

  # 4) os arquivos do jogo
  Titulo '4. Copiando os arquivos do jogo para o cartao'
  $gamedata = Join-Path $ports '99vidas-pc\gamedata'
  New-Item -ItemType Directory -Force -Path $gamedata | Out-Null
  $destinoExistente = Join-Path $gamedata '99Vidas - The Game'
  $copiar = $true
  if (Test-Path -LiteralPath (Join-Path $destinoExistente '99VidasGame_Data')) {
    Aviso 'Os arquivos do jogo ja estao no cartao.'
    $copiar = SimNao 'Copiar de novo e substituir? [s/N]' $false
    if ($copiar) { Remove-Item -LiteralPath $destinoExistente -Recurse -Force }
  }
  if ($copiar) {
    Info 'Copiando... (pode levar alguns minutos)'
    $destino = Copy-GameBuild $gameDir $gamedata
    Info ('Arquivos copiados para: ' + $destino)
  }

  # 5) conferir
  Titulo '5. Conferindo'
  $okDados = Test-Path -LiteralPath (Join-Path $gamedata '99Vidas - The Game\99VidasGame_Data\globalgamemanagers')
  $okSetup = Test-Path -LiteralPath (Join-Path $ports '99vidas-pc\setup\patchscript')
  if (-not ($okDados -and $okSetup)) { Erro 'algo ficou faltando; rode o instalador de novo' }
  $n = 0
  try { $n = (Get-ChildItem -LiteralPath (Join-Path $gamedata '99Vidas - The Game') -Recurse -File | Measure-Object).Count } catch { }
  Info ('Arquivos do jogo no cartao: ' + $n)
  if (Test-Path -LiteralPath (Join-Path $ports '99VidasGame.sh')) { Info 'Launcher 99VidasGame.sh: presente' }
  else { Aviso 'Launcher 99VidasGame.sh nao encontrado na pasta ports' }

  Titulo 'Pronto!'
  Info 'Ejete o cartao com seguranca e ponha no R36S.'
  Info 'Ligue o R36S, abra o menu Ports e escolha 99Vidas.'
  Info 'Na primeira vez o proprio aparelho converte o jogo (leva uns 5 a 10 minutos).'
  Info ('Log: ' + $script:LogFile)
  Write-Log 'fim'
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-Install }
