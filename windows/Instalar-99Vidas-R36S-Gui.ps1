# 99Vidas no R36S - instalador com janela (Windows Forms)
# Deixa o cartão do R36S pronto para o port 99Vidas: acha o 99Vidas do Steam, o cartão e o
# 99vidas-pc.zip; descompacta o pacote em ports\ e copia os arquivos do jogo para
# ports\99vidas-pc\gamedata\. Rode com dois cliques em Instalar-99Vidas-R36S-Gui.bat.
#
# Usa as funções do Instalar-99Vidas-R36S.ps1 (mesma pasta). Precisa rodar em -STA (o .bat passa).

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$script:GuiDir = $PSScriptRoot
if (-not $script:GuiDir) { $script:GuiDir = (Get-Location).Path }
. (Join-Path $script:GuiDir 'Instalar-99Vidas-R36S.ps1')
$script:LogFile = Join-Path $script:GuiDir 'instalador-log.txt'

$script:GameDir = $null
$script:Ports = $null
$script:Zip = $null

$fonte = New-Object System.Drawing.Font('Segoe UI', 9)
$fonteNegrito = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)

$form = New-Object System.Windows.Forms.Form
$form.Text = '99Vidas no R36S - Instalador'
$form.ClientSize = New-Object System.Drawing.Size(680, 560)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.Font = $fonte

$titulo = New-Object System.Windows.Forms.Label
$titulo.Text = '99Vidas no R36S - instalador'
$titulo.Font = New-Object System.Drawing.Font('Segoe UI', 14, [System.Drawing.FontStyle]::Bold)
$titulo.AutoSize = $true
$titulo.Location = New-Object System.Drawing.Point(16, 12)
$form.Controls.Add($titulo)

$sub = New-Object System.Windows.Forms.Label
$sub.Text = 'Deixa o cartão do R36S pronto para o port 99Vidas: descompacta o pacote e copia o jogo do seu Steam.'
$sub.AutoSize = $true
$sub.Location = New-Object System.Drawing.Point(18, 46)
$form.Controls.Add($sub)

function Novo-Campo([int]$y, [string]$rotulo) {
  $lbl = New-Object System.Windows.Forms.Label
  $lbl.Text = $rotulo
  $lbl.Font = $fonteNegrito
  $lbl.AutoSize = $true
  $lbl.Location = New-Object System.Drawing.Point(18, $y)
  $form.Controls.Add($lbl)

  $val = New-Object System.Windows.Forms.Label
  $val.Text = '(procurando...)'
  $val.AutoSize = $false
  $val.Size = New-Object System.Drawing.Size(470, 20)
  $val.Location = New-Object System.Drawing.Point(18, ($y + 20))
  $form.Controls.Add($val)
  return $val
}

$lblJogo = Novo-Campo 82 '1) Jogo (99Vidas do Steam)'
$lblCartao = Novo-Campo 136 '2) Cartão do R36S (pasta ports)'
$lblZip = Novo-Campo 190 '3) Pacote do port (99vidas-pc.zip)'

$btnJogo = New-Object System.Windows.Forms.Button
$btnJogo.Text = 'Procurar jogo'
$btnJogo.Size = New-Object System.Drawing.Size(150, 28)
$btnJogo.Location = New-Object System.Drawing.Point(500, 98)
$form.Controls.Add($btnJogo)

$btnCartao = New-Object System.Windows.Forms.Button
$btnCartao.Text = 'Escolher pasta...'
$btnCartao.Size = New-Object System.Drawing.Size(150, 28)
$btnCartao.Location = New-Object System.Drawing.Point(500, 152)
$form.Controls.Add($btnCartao)

$btnZip = New-Object System.Windows.Forms.Button
$btnZip.Text = 'Escolher .zip...'
$btnZip.Size = New-Object System.Drawing.Size(150, 28)
$btnZip.Location = New-Object System.Drawing.Point(500, 206)
$form.Controls.Add($btnZip)

$progresso = New-Object System.Windows.Forms.ProgressBar
$progresso.Style = 'Marquee'
$progresso.Visible = $false
$progresso.Size = New-Object System.Drawing.Size(632, 18)
$progresso.Location = New-Object System.Drawing.Point(18, 252)
$form.Controls.Add($progresso)

$caixa = New-Object System.Windows.Forms.TextBox
$caixa.Multiline = $true
$caixa.ReadOnly = $true
$caixa.ScrollBars = 'Vertical'
$caixa.Size = New-Object System.Drawing.Size(632, 190)
$caixa.Location = New-Object System.Drawing.Point(18, 280)
$caixa.BackColor = [System.Drawing.Color]::White
$form.Controls.Add($caixa)

$btnInstalar = New-Object System.Windows.Forms.Button
$btnInstalar.Text = 'Instalar no cartão'
$btnInstalar.Size = New-Object System.Drawing.Size(200, 36)
$btnInstalar.Location = New-Object System.Drawing.Point(18, 486)
$btnInstalar.Font = $fonteNegrito
$btnInstalar.Enabled = $false
$form.Controls.Add($btnInstalar)

$btnFechar = New-Object System.Windows.Forms.Button
$btnFechar.Text = 'Fechar'
$btnFechar.Size = New-Object System.Drawing.Size(110, 36)
$btnFechar.Location = New-Object System.Drawing.Point(540, 486)
$form.Controls.Add($btnFechar)

function GuiLog([string]$texto) {
  $caixa.AppendText(("[" + (Get-Date -Format 'HH:mm:ss') + "] " + $texto + "`r`n"))
  $caixa.SelectionStart = $caixa.Text.Length
  $caixa.ScrollToCaret()
  Write-Log $texto
  [System.Windows.Forms.Application]::DoEvents()
}

function Atualizar-Botao {
  if ($script:GameDir -and $script:Ports -and $script:Zip) { $btnInstalar.Enabled = $true }
  elseif ($script:GameDir -and $script:Ports -and (Test-Path -LiteralPath (Join-Path $script:Ports '99vidas-pc\setup\patchscript'))) { $btnInstalar.Enabled = $true }
  else { $btnInstalar.Enabled = $false }
}

function Procurar-Jogo {
  $lblJogo.Text = '(procurando no Steam...)'
  [System.Windows.Forms.Application]::DoEvents()
  $g = $null
  try { $g = Find-GameFolder } catch { $g = $null }
  $script:GameDir = $g
  if ($g) {
    $tipo = 'Windows'
    if (-not (Test-Path -LiteralPath (Join-Path $g '99VidasGame.exe'))) { $tipo = 'Linux' }
    $lblJogo.Text = ('OK [' + $tipo + ']: ' + $g)
    $lblJogo.ForeColor = [System.Drawing.Color]::DarkGreen
    GuiLog ('Jogo encontrado (' + $tipo + '): ' + $g)
  } else {
    $lblJogo.Text = 'NÃO ENCONTRADO: instale o 99Vidas pelo Steam (app 557040) e clique em "Procurar jogo".'
    $lblJogo.ForeColor = [System.Drawing.Color]::DarkRed
    GuiLog 'Jogo do 99Vidas não encontrado no Steam.'
  }
  Atualizar-Botao
}

function Procurar-Cartao {
  $cands = @()
  try { $cands = @(Get-PortsFolders) } catch { $cands = @() }
  if ($cands.Count -ge 1) {
    $script:Ports = $cands[0]
    $lblCartao.Text = ('OK: ' + $script:Ports)
    $lblCartao.ForeColor = [System.Drawing.Color]::DarkGreen
    GuiLog ('Cartão encontrado: ' + $script:Ports)
  } else {
    $script:Ports = $null
    $lblCartao.Text = 'Conecte o cartão do R36S no PC e clique em "Escolher pasta..." (ou "Procurar jogo").'
    $lblCartao.ForeColor = [System.Drawing.Color]::DarkRed
    GuiLog 'Cartão do R36S não encontrado automaticamente.'
  }
  Atualizar-Botao
}

function Procurar-Pacote {
  $z = $null
  try { $z = Find-PortZip } catch { $z = $null }
  $script:Zip = $z
  if ($z) {
    $lblZip.Text = ('OK: ' + $z)
    $lblZip.ForeColor = [System.Drawing.Color]::DarkGreen
    GuiLog ('Pacote do port encontrado: ' + $z)
  } else {
    $lblZip.Text = 'Não achei o 99vidas-pc.zip (baixe nas Releases): clique em "Escolher .zip...".'
    $lblZip.ForeColor = [System.Drawing.Color]::DarkRed
    GuiLog 'Pacote 99vidas-pc.zip não encontrado; escolha manualmente.'
  }
  Atualizar-Botao
}

$btnJogo.Add_Click({ Procurar-Jogo })
$btnCartao.Add_Click({
  $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
  $dlg.Description = 'Escolha a pasta do cartão do R36S (a que tem a pasta ports ou a raiz do cartão)'
  $dlg.ShowNewFolderButton = $false
  if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }
  $sel = $dlg.SelectedPath
  $ports = $null
  if ((Split-Path -Leaf $sel) -eq 'ports') { $ports = $sel }
  elseif (Test-Path -LiteralPath (Join-Path $sel 'ports')) { $ports = Join-Path $sel 'ports' }
  elseif (Test-Path -LiteralPath (Join-Path $sel 'EASYROMS\ports')) { $ports = Join-Path $sel 'EASYROMS\ports' }
  elseif (Test-Path -LiteralPath (Join-Path $sel 'roms\ports')) { $ports = Join-Path $sel 'roms\ports' }
  if (-not $ports) {
    $r = [System.Windows.Forms.MessageBox]::Show(('Não existe a pasta ports em ' + $sel + '. Criar a pasta ports aí?' + "`r`n" + 'Só faça isso se essa pasta for a raiz do cartão (ou a pasta EASYROMS/roms).'), 'Criar pasta ports?', 'YesNo', 'Question')
    if ($r -eq [System.Windows.Forms.DialogResult]::Yes) {
      $ports = Join-Path $sel 'ports'
      New-Item -ItemType Directory -Force -Path $ports | Out-Null
    }
  }
  if ($ports) {
    $script:Ports = $ports
    $lblCartao.Text = ('OK: ' + $ports)
    $lblCartao.ForeColor = [System.Drawing.Color]::DarkGreen
    GuiLog ('Cartão escolhido: ' + $ports)
  }
  Atualizar-Botao
})
$btnZip.Add_Click({
  $dlg = New-Object System.Windows.Forms.OpenFileDialog
  $dlg.Title = 'Escolha o 99vidas-pc.zip (pacote do port)'
  $dlg.Filter = 'Pacote do port (*.zip)|*.zip|Todos os arquivos (*.*)|*.*'
  if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }
  $script:Zip = $dlg.FileName
  $lblZip.Text = ('OK: ' + $script:Zip)
  $lblZip.ForeColor = [System.Drawing.Color]::DarkGreen
  GuiLog ('Pacote escolhido: ' + $script:Zip)
  Atualizar-Botao
})

$btnInstalar.Add_Click({
  if (-not ($script:Ports -and ($script:Zip -or (Test-Path -LiteralPath (Join-Path $script:Ports '99vidas-pc\setup\patchscript'))))) { return }
  $btnInstalar.Enabled = $false
  $btnJogo.Enabled = $false; $btnCartao.Enabled = $false; $btnZip.Enabled = $false
  $progresso.Visible = $true
  [System.Windows.Forms.Application]::DoEvents()
  try {
    $ports = $script:Ports
    if (-not (Test-Path -LiteralPath (Join-Path $ports '99vidas-pc\setup\patchscript'))) {
      GuiLog ('Descompactando ' + $script:Zip + ' em ' + $ports + ' ...')
      Expand-Archive -LiteralPath $script:Zip -DestinationPath $ports -Force
      if (-not (Test-Path -LiteralPath (Join-Path $ports '99vidas-pc\setup\patchscript'))) {
        throw 'o zip escolhido nao parece ser o pacote do port 99Vidas (faltou a pasta 99vidas-pc/setup)'
      }
      GuiLog 'Pacote descompactado.'
    } else {
      GuiLog 'O port 99Vidas ja esta no cartao: nao precisa descompactar.'
    }
    $gamedata = Join-Path $ports '99vidas-pc\gamedata'
    New-Item -ItemType Directory -Force -Path $gamedata | Out-Null
    $destino = Join-Path $gamedata '99Vidas - The Game'
    if (Test-Path -LiteralPath (Join-Path $destino '99VidasGame_Data')) {
      $r = [System.Windows.Forms.MessageBox]::Show('Os arquivos do jogo ja estao no cartao. Copiar de novo e substituir?', 'Substituir?', 'YesNo', 'Question')
      if ($r -ne [System.Windows.Forms.DialogResult]::Yes) { throw 'copiar cancelado pelo usuario' }
      Remove-Item -LiteralPath $destino -Recurse -Force
    }
    if (-not $script:GameDir) { throw 'jogo do 99Vidas nao encontrado (clique em Procurar jogo)' }
    GuiLog ('Copiando os arquivos do jogo de ' + $script:GameDir + ' para o cartao...')
    $dest = Copy-GameBuild $script:GameDir $gamedata
    GuiLog ('Arquivos copiados para: ' + $dest)
    $ok1 = Test-Path -LiteralPath (Join-Path $gamedata '99Vidas - The Game\99VidasGame_Data\globalgamemanagers')
    $ok2 = Test-Path -LiteralPath (Join-Path $ports '99vidas-pc\setup\patchscript')
    $n = 0
    try { $n = (Get-ChildItem -LiteralPath (Join-Path $gamedata '99Vidas - The Game') -Recurse -File | Measure-Object).Count } catch { }
    if (-not ($ok1 -and $ok2)) { throw 'algo ficou faltando na conferencia' }
    GuiLog ('Conferido: ' + $n + ' arquivos do jogo no cartao.')
    $progresso.Visible = $false
    [System.Windows.Forms.MessageBox]::Show(("Tudo pronto!`r`n`r`nEjete o cartao com seguranca, ponha no R36S e escolha 99Vidas no menu Ports.`r`nNa primeira vez o aparelho converte o jogo (uns 5 a 10 minutos)."), '99Vidas no R36S', 'OK', 'Information') | Out-Null
    GuiLog 'PRONTO.'
  } catch {
    $progresso.Visible = $false
    GuiLog ('ERRO: ' + $_.Exception.Message)
    [System.Windows.Forms.MessageBox]::Show(('Nao deu para terminar: ' + $_.Exception.Message), '99Vidas no R36S', 'OK', 'Error') | Out-Null
  } finally {
    $btnInstalar.Enabled = $true
    $btnJogo.Enabled = $true; $btnCartao.Enabled = $true; $btnZip.Enabled = $true
  }
})

$btnFechar.Add_Click({ $form.Close() })

$form.Add_Shown({
  Procurar-Jogo
  Procurar-Cartao
  Procurar-Pacote
})

[void]$form.ShowDialog()
