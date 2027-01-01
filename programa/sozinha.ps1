# A telinha volta sozinha: ao entrar no Windows, uma tarefa abre o programa so com a telinha e um icone perto do relogio (-SoTelinha).
# Ela roda como administrador, sem perguntar, por causa da temperatura do processador. Por isso nunca abre os arquivos da pasta da pessoa, que qualquer
# programa dela poderia trocar: abre uma copia em Arquivos de Programas, onde so administrador escreve. So os dados (telinha, foto, preferencias) vem de fora.
$NomeSozinha = 'Darzek Telinha'; $SinalSozinha = 'BIOS1ClickTuner.Telinha'; $PastaSozinha = "$([Environment]::GetFolderPath('ProgramFiles'))\$NomeSozinha"
$NomeSozinha0 = "$NomeAntigo Telinha"; $PastaSozinha0 = "$([Environment]::GetFolderPath('ProgramFiles'))\$NomeSozinha0"   # ate a 0.66
$PartesSozinha = 'painel.ps1', 'idiomas.ps1', 'telinhas.ps1', 'sozinha.ps1', 'monitor.cs', 'visor.cs', 'telinha.cs', 'darzek.ico', 'lang'
# So como administrador, como o programa sempre roda: uma copia de ensaio, sem essa permissao, nao mexe na telinha de verdade.
function Test-Tarefa([string]$nome) { (Test-Admin) -and (Test-Path -LiteralPath "$([Environment]::GetFolderPath('System'))\Tasks\$nome") }
function Test-Sozinha { Test-Tarefa $NomeSozinha }
# As instalacoes deste PC dividem uma telinha so. E desta quando foi ela que ligou, ou quando a que ligou nao existe mais.
function Test-SozinhaMinha { $o = try { [IO.File]::ReadAllText("$PastaSozinha\origem.json") | ConvertFrom-Json } catch { }; -not $o.config -or $o.config -eq $ArqConfig -or ($o.abrir -and -not (Test-Path -LiteralPath $o.abrir)) }
function Test-SozinhaAberta { try { ([Threading.Mutex]::OpenExisting($SinalSozinha)).Dispose(); $true } catch { $false } }
# Pede para a que esta aberta sair, e espera soltar o visor. Devolve se havia uma.
function Parar-Sozinha {
    if (-not (Test-Admin)) { return $false }
    try { $e = [Threading.EventWaitHandle]::OpenExisting("$SinalSozinha.Sair"); $null = $e.Set(); $e.Dispose() } catch { return $false }
    for ($i = 0; $i -lt 80 -and (Test-SozinhaAberta); $i++) { Start-Sleep -Milliseconds 100 }; $true
}
function Rodar-Sozinha { if ((Test-Sozinha) -and -not (Test-SozinhaAberta)) { try { Start-ScheduledTask -TaskName $NomeSozinha -ErrorAction Stop } catch { Write-Verbose $_.Exception.Message } } }
function Get-OrigemSozinha { [ordered]@{ versao = $Versao; config = $ArqConfig; dados = $Dados; sensor = $SensorCpu; abrir = "$(Get-Abridor)"; instalado = $Instalado; fabricante = @($DesligadasSozinha) } | ConvertTo-Json }
# O programa da fabricante tambem abre com o Windows, por uma tarefa, e ficaria com o visor. As que este programa desligou ficam anotadas na copia protegida, para ligar de novo.
$DesligadasSozinha = @()
function Select-TarefaFabricante($tarefas) { @($tarefas | Where-Object { "$($_.State)" -ne 'Disabled' -and @($_.Actions | Where-Object { "$($_.Execute)".Trim('"') -match '(^|\\)PCYES\.exe$' }) -and @($_.Triggers | Where-Object { "$($_.CimClass.CimClassName)" -match 'Logon|Boot' }) } | ForEach-Object { "$($_.TaskPath)$($_.TaskName)" }) }
function Get-TarefaFabricante { Select-TarefaFabricante @(Get-ScheduledTask -ErrorAction SilentlyContinue) }
function Read-DesligadasSozinha { try { @(([IO.File]::ReadAllText("$PastaSozinha\origem.json") | ConvertFrom-Json).fabricante | Where-Object { $_ }) } catch { @() } }
# Tela deixada apagada continua apagada ao ligar o PC. A marca fica na copia protegida: quem roda como administrador nao grava na pasta da pessoa por causa de um clique no icone.
function Test-LuzApagada { Test-Path -LiteralPath "$PastaSozinha\apagada" }
function Save-LuzApagada([bool]$sim) { if (-not (Test-Path -LiteralPath "$PastaSozinha\origem.json")) { return }; try { if ($sim) { [IO.File]::WriteAllText("$PastaSozinha\apagada", '') } else { [IO.File]::Delete("$PastaSozinha\apagada") } } catch { Write-Verbose $_.Exception.Message } }
function New-TarefaSozinha([string]$exe, [string]$quem, [string]$arg = '-SoTelinha', [string]$nivel = 'Highest') {
    $g = New-ScheduledTaskTrigger -AtLogOn -User $quem; $g.Delay = 'PT5S'; $ac = if ($arg) { New-ScheduledTaskAction -Execute $exe -Argument $arg } else { New-ScheduledTaskAction -Execute $exe }
    New-ScheduledTask -Action $ac -Trigger $g -Principal (New-ScheduledTaskPrincipal -UserId $quem -LogonType Interactive -RunLevel $nivel) -Settings (New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew -Priority 5)
}
function Remove-PastaSozinha([string]$pasta = $PastaSozinha) { for ($i = 0; Test-Path -LiteralPath $pasta; $i++) { try { Remove-Item -LiteralPath $pasta -Recurse -Force -ErrorAction Stop } catch { if ($i -ge 8) { throw }; Start-Sleep -Milliseconds 400 } } }
function Copy-Sozinha {
    $exe = if ($NoExe) { [Tuner.Exe]::Arquivo } else { "$Raiz\Darzek.exe" }; if (-not (Test-Path -LiteralPath $exe)) { throw 'Falta o arquivo Darzek.exe na pasta do programa.' }
    $ap = Test-LuzApagada; Remove-PastaSozinha; $null = [IO.Directory]::CreateDirectory("$PastaSozinha\programa"); Copy-Item -LiteralPath $exe "$PastaSozinha\Darzek.exe" -ErrorAction Stop
    if (-not $NoExe) { foreach ($n in $PartesSozinha) { Copy-Item -LiteralPath "$Kit\$n" "$PastaSozinha\programa" -Recurse -ErrorAction Stop } }
    [IO.File]::WriteAllText("$PastaSozinha\origem.json", (Get-OrigemSozinha)); Save-LuzApagada $ap
}
function Ligar-Sozinha([string[]]$fabricante) {
    $script:DesligadasSozinha = @(@(Read-DesligadasSozinha) + @($fabricante | Where-Object { $_ }) | Select-Object -Unique); $null = Parar-Sozinha; Copy-Sozinha
    $null = Register-ScheduledTask -TaskName $NomeSozinha -InputObject (New-TarefaSozinha "$PastaSozinha\Darzek.exe" ([Security.Principal.WindowsIdentity]::GetCurrent().Name)) -Force -ErrorAction Stop
    foreach ($x in $fabricante | Where-Object { $_ }) { $null = Disable-ScheduledTask -TaskPath ($x -replace '[^\\]+$') -TaskName ($x -replace '^.*\\') -ErrorAction Stop }
}
function Tirar-Sozinha {
    $null = Parar-Sozinha; foreach ($x in Read-DesligadasSozinha) { $null = Enable-ScheduledTask -TaskPath ($x -replace '[^\\]+$') -TaskName ($x -replace '^.*\\') -ErrorAction SilentlyContinue }; $script:DesligadasSozinha = @()
    if (Test-Sozinha) { Unregister-ScheduledTask -TaskName $NomeSozinha -Confirm:$false -ErrorAction Stop }; Remove-PastaSozinha
}
# A tarefa e a copia com o nome antigo dao lugar as novas, que so entao ficam no lugar delas. As de outra instalacao ficam como estao.
function Migrar-Sozinha {
    if (-not (Test-Tarefa $NomeSozinha0)) { return }
    $o = try { [IO.File]::ReadAllText("$PastaSozinha0\origem.json") | ConvertFrom-Json } catch { }; if (-not $o.config -or $ArqConfig -notin $o.config, $o.config.Replace($NomeAntigo, $NomePerfil0)) { return }
    $ap = Test-Path -LiteralPath "$PastaSozinha0\apagada"; $script:DesligadasSozinha = @($o.fabricante | Where-Object { $_ }); $script:SensorCpu = if ($S.Diag.Id) { Get-SensorCpu $S.Diag.Id } else { -1 }
    $null = Parar-Sozinha; Copy-Sozinha; Save-LuzApagada $ap
    $null = Register-ScheduledTask -TaskName $NomeSozinha -InputObject (New-TarefaSozinha "$PastaSozinha\$NomePerfil0.exe" ([Security.Principal.WindowsIdentity]::GetCurrent().Name)) -Force -ErrorAction Stop
    Unregister-ScheduledTask -TaskName $NomeSozinha0 -Confirm:$false -ErrorAction Stop; Rodar-Sozinha; Remove-PastaSozinha $PastaSozinha0   # abre mesmo se estava fechada: a 0.67 a fechava por engano
}
# Programa atualizado, ou pasta dos dados trocada: refaz a copia. A de outra instalacao fica como esta.
function Atualizar-Sozinha {
    try { Migrar-Sozinha } catch { Registrar "Não consegui atualizar a cópia que mostra a telinha: $($_.Exception.Message)" }
    if (-not (Test-Sozinha)) { return }
    try {
        $script:DesligadasSozinha = @(Read-DesligadasSozinha); $script:SensorCpu = if ($S.Diag.Id) { Get-SensorCpu $S.Diag.Id } else { -1 }; $de = try { [IO.File]::ReadAllText("$PastaSozinha\origem.json") } catch { '{}' }
        if ($de -ceq (Get-OrigemSozinha) -or (($de | ConvertFrom-Json).config -and ($de | ConvertFrom-Json).config -ne $ArqConfig)) { return }
        $aberta = Parar-Sozinha; Copy-Sozinha; if ($aberta) { Rodar-Sozinha }
    } catch { Registrar "Não consegui atualizar a cópia que mostra a telinha: $($_.Exception.Message)" }
}
# O programa aberto pela tarefa. Nenhuma janela: se algo falhar, fica escrito em logs\telinha.txt.
function Iniciar-Sozinha([switch]$SemIcone) {
    $sair = New-Object Threading.EventWaitHandle $false, 'ManualReset', "$SinalSozinha.Sair"; $nova = $false; $vez = [Threading.Mutex]::new($false, $SinalSozinha, [ref]$nova); $ic = $null; $Dados = $null
    try {
        if (-not $nova) { return }; $o = [IO.File]::ReadAllText("$Raiz\origem.json") | ConvertFrom-Json
        # a pasta do programa foi apagada: a tarefa sai junto. Disco desligado so espera a proxima vez.
        if (-not (Test-Path -LiteralPath $o.config)) { if (Test-Path -LiteralPath ([IO.Path]::GetPathRoot($o.config))) { Unregister-ScheduledTask -TaskName $NomeSozinha -Confirm:$false -ErrorAction SilentlyContinue }; return }
        $PastaSozinha = $Raiz; $ArqConfig = $o.config; $Dados = $o.dados; $SensorCpu = [int]$o.sensor; Set-Idioma (Get-IdiomaInicial); Add-Motor; $tl = [Tuner.Telinha]; [Tuner.Monitor]::Sensor = $SensorCpu
        $i = Get-Idioma $Idioma; if ($i) { $tl::Cultura = [Globalization.CultureInfo]::GetCultureInfo($i.Cultura) }; $cf = Ler-ConfigVisor; $tl::Angulo = $cf.Angulo; $tl::Luz = $cf.Brilho; $tl::Apagada = Test-LuzApagada; $tl::Despedida = T 'Deixe uma estrela no GitHub'
        $ja = @(Get-Telinhas $Dados); $t = $ja | Where-Object Id -eq $cf.Telinha; if (-not $t) { $t = $ja[0] }; $tl::Atual = Novo-CenaMotor $t; $tl::Iniciar()
        $ic = New-Object Windows.Forms.NotifyIcon; $ic.Icon = New-Object Drawing.Icon (New-Object IO.MemoryStream (, (Read-Bytes 'darzek.ico'))); $ic.Text = T 'Telinha no visor'; $m = New-Object Windows.Forms.ContextMenuStrip; $ic.ContextMenuStrip = $m
        # instalado: abre direto, porque so administrador altera a pasta dele. Da pasta da pessoa: pelo Explorador, e o Windows pergunta
        $abrir = { if ($o.instalado -eq $true) { Start-Process -FilePath $o.abrir } else { Start-Process explorer.exe "`"$($o.abrir)`"" } }; $null = $m.Items.Add((T 'Abrir o programa'), $null, $abrir); $ic.Add_DoubleClick($abrir)
        $luz = $m.Items.Add((T 'Apagar a tela'), $null, { $tl::Apagada = -not $tl::Apagada; Save-LuzApagada $tl::Apagada }); $m.Add_Opening({ $luz.Enabled = $tl::NoVisor; $luz.Text = T $(if ($tl::NoVisor -and $tl::Apagada) { 'Acender a tela' } else { 'Apagar a tela' }) })
        $null = $m.Items.Add((T 'Fechar'), $null, { $null = $sair.Set() }); $ic.Visible = -not $SemIcone
        # tenta o visor de tempos em tempos: ele pode demorar a aparecer, ou estar com o programa da fabricante
        $z = @{ Em = Get-Date }; $r = New-Object Windows.Threading.DispatcherTimer; $r.Interval = [TimeSpan]::FromMilliseconds(300)
        $r.Add_Tick({
                if ($sair.WaitOne(0) -or -not $tl::Rodando) { [Windows.Threading.Dispatcher]::ExitAllFrames(); return }
                if ($tl::NoVisor -or (Get-Date) -lt $z.Em) { return }; $z.Em = (Get-Date).AddSeconds(10); if (Get-Process PCYES -ErrorAction SilentlyContinue) { return }; $v = Get-Visor; if ($v.Porta) { $tl::Ligar($v.Porta) } elseif ($v.Tem) { Start-Visor $v; $z.Em = (Get-Date).AddSeconds(2) }
            }); $r.Start(); [Windows.Threading.Dispatcher]::Run(); $r.Stop(); if ($tl::Erro -and -not $tl::Rodando) { throw $tl::Erro }
    } catch { if ($Dados) { try { $null = [IO.Directory]::CreateDirectory("$Dados\logs"); Add-Content -LiteralPath "$Dados\logs\telinha.txt" "$(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')  $($_.Exception.Message)" -Encoding UTF8 } catch { Write-Verbose $_.Exception.Message } } }
    finally { if ($ic) { $ic.Visible = $false; $ic.Dispose() }; if ('Tuner.Telinha' -as [type]) { [Tuner.Telinha]::Parar(); [Tuner.Monitor]::Parar() }; $vez.Dispose(); $sair.Dispose() }
}
# --- Abrir o programa inteiro junto com o Windows ---
# Instalado: abre direto, porque so administrador altera a pasta dele. Da pasta ou portatil: pelo Explorador, e o Windows pergunta como sempre;
# abrir sem perguntar um arquivo que qualquer programa pode trocar daria a ele o poder de administrador.
$NomeInicio = "Darzek Inicio$(if (-not $Instalado) { ' (pasta)' })"
function Test-Inicio { Test-Tarefa $NomeInicio }
function Get-UltimoInicio { try { (Get-ScheduledTaskInfo -TaskName $NomeInicio -ErrorAction Stop).LastRunTime } catch { [datetime]::MinValue } }
# Foi o Windows que abriu o programa agora, ou a pessoa? Quem demora a dar a permissao ainda conta.
function Test-AbriuSozinho([datetime]$rodou, [datetime]$agora = (Get-Date)) { $m = ($agora - $rodou).TotalMinutes; $m -ge 0 -and $m -lt 5 }
# A tarefa com o nome antigo, se for desta instalacao, da lugar a nova.
function Trocar-Inicio {
    $n = $NomeInicio.Replace($NomePerfil0, $NomeAntigo); if (-not (Test-Tarefa $n)) { return }
    $x = (Get-ScheduledTask -TaskName $n -ErrorAction Stop).Actions[0]; if ("$($x.Execute)|$($x.Arguments)" -notin @(@(Get-AbridorAntigo) + (Get-Abridor) | ForEach-Object { "$_|"; "$([Environment]::GetFolderPath('Windows'))\explorer.exe|`"$_`"" })) { return }
    Set-Inicio $true; Unregister-ScheduledTask -TaskName $n -Confirm:$false -ErrorAction Stop
}
function New-TarefaInicio([string]$abre, [bool]$protegido, [string]$quem) { if ($protegido) { New-TarefaSozinha $abre $quem '' 'Highest' } else { New-TarefaSozinha "$([Environment]::GetFolderPath('Windows'))\explorer.exe" $quem "`"$abre`"" 'Limited' } }
function Set-Inicio([bool]$sim) {
    if ($sim) { $null = Register-ScheduledTask -TaskName $NomeInicio -InputObject (New-TarefaInicio (Get-Abridor) $Instalado ([Security.Principal.WindowsIdentity]::GetCurrent().Name)) -Force -ErrorAction Stop }
    elseif (Test-Inicio) { Unregister-ScheduledTask -TaskName $NomeInicio -Confirm:$false -ErrorAction Stop }
}
