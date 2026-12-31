# Telinhas do visor: modelos, leitura e gravacao. Cada uma e um arquivo .json na pasta telinhas; as imagens ficam em telinhas\imagens.
$TiposPeca = [ordered]@{ hora = 'Hora'; data = 'Data'; numero = 'Número do PC'; texto = 'Texto'; anel = 'Anel'; cometa = 'Cometa'; estrelas = 'Estrelas'; faiscas = 'Faíscas'; ponteiros = 'Relógio de ponteiros'; segundos = 'Pontos dos segundos'; ondas = 'Ondas'; neve = 'Neve'; chuva = 'Chuva'; petalas = 'Pétalas' }
$DadosPeca = [ordered]@{ cpu = 'Uso do processador'; cputemp = 'Temperatura do processador'; ghz = 'Velocidade do processador'; gpu = 'Uso da placa de vídeo'; gputemp = 'Temperatura da placa de vídeo'; mem = 'Uso da memória' }
$RotuloDado = @{ cpu = 'Processador'; cputemp = 'Processador'; ghz = 'Processador'; gpu = 'Placa de vídeo'; gputemp = 'Placa de vídeo'; mem = 'Memória' }
$NumerosPeca = [ordered]@{ X = 0, 480, 240; Y = 0, 480, 240; Tam = 12, 236, 60; Grosso = 2, 40, 14; Vel = -2, 2, 1 }   # minimo, maximo, padrao
$ModelosTelinha = @(
    @{ Id = '*cometa'; Nome = 'Relógio com cometa'; Cor = '#221854'; Pecas = @(@{ Tipo = 'estrelas'; Cor = '#D2DCFF' }, @{ Tipo = 'cometa'; Tam = 214; Cor = '#78E1FF' }, @{ Tipo = 'numero'; Dado = 'temp'; Tam = 40; Y = 112; Cor = '#78E1FF' }, @{ Tipo = 'hora'; Tam = 132; Fina = $true; Y = 226 }, @{ Tipo = 'data'; Tam = 22; Y = 330; Cor = '#969FCD' }) }
    @{ Id = '*processador'; Nome = 'Processador'; Cor = '#0E2A3A'; Pecas = @(@{ Tipo = 'anel'; Tam = 214; Cor = '#78E1FF' }, @{ Tipo = 'numero'; Dado = 'cpu'; Tam = 120; Fina = $true; Y = 206 }, @{ Tipo = 'numero'; Dado = 'ghz'; Nome = $false; Tam = 30; Y = 316; Cor = '#78E1FF' }, @{ Tipo = 'hora'; Tam = 30; Y = 368; Cor = '#969FCD' }) }
    @{ Id = '*aneis'; Nome = 'Três anéis'; Cor = '#000000'; Pecas = @(@{ Tipo = 'faiscas'; Cor = '#78BEFF' }, @{ Tipo = 'anel'; Dado = 'cpu'; Tam = 218; Cor = '#78E1FF' }, @{ Tipo = 'anel'; Dado = 'gpu'; Tam = 194; Cor = '#B078FF' }, @{ Tipo = 'anel'; Dado = 'mem'; Tam = 170; Cor = '#5FE6AA' }, @{ Tipo = 'hora'; Tam = 78; Fina = $true; Y = 172 }, @{ Tipo = 'numero'; Dado = 'cpu'; Tam = 30; X = 158; Y = 262; Cor = '#78E1FF' }, @{ Tipo = 'numero'; Dado = 'gpu'; Tam = 30; X = 322; Y = 262; Cor = '#B078FF' }, @{ Tipo = 'numero'; Dado = 'mem'; Tam = 30; Y = 322; Cor = '#5FE6AA' }) }
    @{ Id = '*dupla'; Nome = 'Dois cometas'; Cor = '#1A1230'; Pecas = @(@{ Tipo = 'estrelas'; Cor = '#D2DCFF' }, @{ Tipo = 'cometa'; Tam = 218; Cor = '#78E1FF' }, @{ Tipo = 'cometa'; Tam = 192; Grosso = 10; Vel = -0.75; Cor = '#FF9A3D' }, @{ Tipo = 'hora'; Tam = 112; Fina = $true; Y = 192 }, @{ Tipo = 'numero'; Dado = 'cpu'; Tam = 42; X = 164; Y = 300; Cor = '#78E1FF' }, @{ Tipo = 'numero'; Dado = 'temp'; Tam = 42; X = 316; Y = 300; Cor = '#FF9A3D' }) }
    @{ Id = '*limpa'; Nome = 'Só a hora'; Cor = '#2A2F38'; Pecas = @(@{ Tipo = 'hora'; Tam = 150; Fina = $true }, @{ Tipo = 'data'; Tam = 22; Y = 340; Cor = '#969FCD' }) })
# Junta o que veio (modelo ou arquivo) com os valores padrao, e descarta o que nao serve. O arquivo pode ter sido mexido por fora.
function ConvertTo-Telinha($d, [string]$id) {
    $num = { param($v, [double]$min, [double]$max, [double]$padrao) $n = 0.0; if ($null -ne $v -and [double]::TryParse([Convert]::ToString($v, [Globalization.CultureInfo]::InvariantCulture), 'Float', [Globalization.CultureInfo]::InvariantCulture, [ref]$n) -and -not [double]::IsNaN($n)) { [math]::Max($min, [math]::Min($max, $n)) } else { $padrao } }
    $cor = { param($v, $padrao) if ("$v" -match '^#[0-9A-Fa-f]{6}$') { "$v".ToUpper() } else { $padrao } }; $curto = { param($v, $n) $t = "$v" -replace '[\x00-\x1F]'; if ($t.Length -gt $n) { $t.Substring(0, $n) } else { $t } }
    $ps = @(foreach ($p in @($d.Pecas) | Select-Object -First 24) {
            if (-not $p -or "$($p.Tipo)" -notin $TiposPeca.Keys) { continue }; $o = [ordered]@{ Tipo = "$($p.Tipo)"; Dado = "$($p.Dado)"; Texto = & $curto $p.Texto 60; Cor = & $cor $p.Cor '#E8ECEF' }
            if (($o.Tipo -in 'numero', 'anel') -and ($o.Dado -notin (@($DadosPeca.Keys) + 'temp') -or ($o.Tipo -eq 'anel' -and $o.Dado -eq 'ghz'))) { $o.Dado = 'cpu' }
            if ($o.Dado -eq 'temp') { $o.Dado = if ($SensorCpu -ge 0) { 'cputemp' } else { 'gputemp' } }   # nos modelos: a do processador, se esta placa informar
            foreach ($n in $NumerosPeca.Keys) { $o[$n] = & $num $p.$n $NumerosPeca[$n][0] $NumerosPeca[$n][1] $NumerosPeca[$n][2] }; $o.Fina = $p.Fina -eq $true; $o.Nome = $p.Nome -ne $false; [pscustomobject]$o })
    $arq = "$($d.Arquivo)"; if ($arq -notmatch '^[0-9a-f]{16}\.(png|jpg|gif)$') { $arq = '' }
    [pscustomobject]@{ Id = $id; Nome = & $curto $d.Nome 40; Cor = & $cor $d.Cor '#221854'; Arquivo = $arq; Escuro = & $num $d.Escuro 0 0.9 0; Vel = & $num $d.Vel 0.25 2 1; Zoom = & $num $d.Zoom 0.5 4 1; PX = & $num $d.PX -1 1 0; PY = & $num $d.PY -1 1 0; Contorno = $d.Contorno -ne $false; Pecas = $ps }
}
function Get-Telinhas([string]$onde) {
    foreach ($m in $ModelosTelinha) { ConvertTo-Telinha ([pscustomobject]$m) $m.Id }
    foreach ($a in Get-ChildItem -LiteralPath "$onde\telinhas" -Filter '*.json' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^[0-9a-f]{12}\.json$' -and $_.Length -lt 200KB -and -not $_.LinkType } | Sort-Object CreationTime) {
        try { ConvertTo-Telinha ([IO.File]::ReadAllText($a.FullName) | ConvertFrom-Json) $a.BaseName } catch { Write-Verbose "telinha ilegivel: $($a.Name)" }
    }
}
function Save-Telinha([string]$onde, $t) { $null = [IO.Directory]::CreateDirectory("$onde\telinhas"); [IO.File]::WriteAllText("$onde\telinhas\$($t.Id).json", ($t | Select-Object * -ExcludeProperty Id | ConvertTo-Json -Depth 4), [Text.UTF8Encoding]::new($false)) }
# Foto enorme demora a abrir toda vez. 1920 pontos no lado menor bastam ate para o zoom de 4 vezes. Devolve nada se ja for menor.
function Get-FotoMenor([byte[]]$b) {
    $m = New-Object IO.MemoryStream (, $b); $g = $null
    try {
        try { $g = [Drawing.Image]::FromStream($m, $false, $false) } catch { throw 'Não consegui abrir esta imagem. Tente outra.' }
        $l = [math]::Min($g.Width, $g.Height); if ($l -le 1920) { return }; $w = [int]($g.Width * 1920 / $l); $h = [int]($g.Height * 1920 / $l); $p = New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format24bppRgb)
        try {
            $d = [Drawing.Graphics]::FromImage($p); $d.InterpolationMode = 'HighQualityBilinear'; $d.PixelOffsetMode = 'HighQuality'; $d.DrawImage($g, 0, 0, $w, $h); $d.Dispose()
            $q = New-Object Drawing.Imaging.EncoderParameters 1; $q.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), ([long]93); $s = New-Object IO.MemoryStream
            $p.Save($s, ([Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'), $q); , $s.ToArray()
        } finally { $p.Dispose() }
    } finally { if ($g) { $g.Dispose() }; $m.Dispose() }
}
# Copia a imagem para a pasta das telinhas: a telinha continua funcionando se a pessoa apagar o arquivo original.
function Import-ImagemTelinha([string]$onde, [string]$arquivo) {
    $b = [IO.File]::ReadAllBytes($arquivo); if ($b.Length -gt 60MB) { throw 'Este arquivo passa de 60 MB. Escolha um menor.' }
    $ext = if ($b.Length -gt 12 -and $b[0] -eq 0x47 -and $b[1] -eq 0x49 -and $b[2] -eq 0x46) { 'gif' } elseif ($b.Length -gt 12 -and $b[0] -eq 0x89 -and $b[1] -eq 0x50 -and $b[2] -eq 0x4E) { 'png' } elseif ($b.Length -gt 12 -and $b[0] -eq 0xFF -and $b[1] -eq 0xD8) { 'jpg' } else { throw 'O programa abre GIF, PNG e JPG. Este arquivo é de outro tipo.' }
    $h = [Security.Cryptography.SHA256]::Create(); $n = -join ($h.ComputeHash($b)[0..7] | ForEach-Object { $_.ToString('x2') }); $h.Dispose(); $pi = "$onde\telinhas\imagens"; $null = [IO.Directory]::CreateDirectory($pi)
    foreach ($x in $ext, 'jpg') { if (Test-Path -LiteralPath "$pi\$n.$x") { return "$n.$x" } }
    if ($ext -ne 'gif' -and ($r = Get-FotoMenor $b)) { $b = $r; $ext = 'jpg' }; [IO.File]::WriteAllBytes("$pi\$n.$ext", $b); "$n.$ext"
}
# Apaga a telinha e a imagem dela, se nenhuma outra usar.
function Remove-Telinha([string]$onde, $t) {
    Remove-Item -LiteralPath "$onde\telinhas\$($t.Id).json" -Force -ErrorAction Stop
    if ($t.Arquivo -and -not (Get-Telinhas $onde | Where-Object Arquivo -eq $t.Arquivo)) { Remove-Item -LiteralPath "$onde\telinhas\imagens\$($t.Arquivo)" -Force -ErrorAction SilentlyContinue }
}
# Que sensor da placa e o do processador. So entra placa em que alguem comparou com outro programa, parado e com carga: o numero do sensor muda de um modelo para outro.
$SensoresCpu = @{ 'B550M AORUS ELITE' = 2 }; $SensorCpu = -1
function Get-SensorCpu($id) { if ("$($id[0])" -match '^Gigabyte' -and $SensoresCpu.ContainsKey("$($id[1])".Trim())) { $SensoresCpu["$($id[1])".Trim()] } else { -1 } }
# O visor de 2,1 polegadas aparece como duas portas: uma diz o modelo (CT21INCH) e a outra, que so existe com ele aceso, recebe a imagem.
function ConvertTo-Visor($portas) {
    $nome = $portas | Where-Object { $_.PNPDeviceID -like 'USB\VID_1A86&PID_CA21\CT21INCH*' } | Select-Object -First 1; $eh = [bool]$nome; $tela = $portas | Where-Object { $_.PNPDeviceID -like 'USB\VID_1D6B&PID_0121*' -and $_.Name -match '\((COM\d+)\)' } | Select-Object -First 1
    [pscustomobject]@{ Tem = $eh; Acorda = $(if ($nome -and $nome.Name -match '\((COM\d+)\)') { $Matches[1] }); Porta = $(if ($eh -and $tela -and $tela.Name -match '\((COM\d+)\)') { $Matches[1] }) }
}
function Get-Visor { ConvertTo-Visor @(try { Get-CimInstance -Query "SELECT Name, PNPDeviceID FROM Win32_PnPEntity WHERE PNPClass = 'Ports'" -ErrorAction Stop } catch { Write-Verbose $_.Exception.Message }) }
# --- Do arquivo para o motor que desenha (telinha.cs)
function Add-Motor { if (-not ('Tuner.Telinha' -as [type])) { Add-Type -AssemblyName System.Drawing; Add-Type -LiteralPath "$Aqui\monitor.cs", "$Aqui\visor.cs", "$Aqui\telinha.cs" -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml, System.Drawing, System.Management } }
$PropsPeca = 'Tipo', 'Dado', 'Texto', 'Cor', 'X', 'Y', 'Tam', 'Grosso', 'Vel', 'Fina', 'Nome'
function Novo-PecaMotor($p) { $o = New-Object Tuner.Peca; foreach ($n in $PropsPeca) { $o.$n = $p.$n }; $o.Rotulo = if ($RotuloDado[$o.Dado]) { T $RotuloDado[$o.Dado] } else { '' }; $o }
function Novo-CenaMotor($t) { $c = New-Object Tuner.Cena; $c.Cor = $t.Cor; $c.Arquivo = if ($t.Arquivo) { "$Dados\telinhas\imagens\$($t.Arquivo)" } else { '' }; $c.Escuro = $t.Escuro; $c.Vel = $t.Vel; $c.Zoom = $t.Zoom; $c.PX = $t.PX; $c.PY = $t.PY; $c.Contorno = $t.Contorno; $c.Pecas = [Tuner.Peca[]]@($t.Pecas | ForEach-Object { Novo-PecaMotor $_ }); $c }
function Ler-ConfigVisor {
    $c = Read-Config; $b = "$($c.visor_brilho)" -as [int]; $a = "$($c.visor_angulo)" -as [int]; if ($null -eq $c.visor_angulo) { $g = "$($c.visor_giro)" -as [int]; $a = if ($g -in 1, 2) { 90 * $g } elseif ($g -eq 3) { -90 } else { 0 } }   # ate a 0.56, so de 90 em 90
    [pscustomobject]@{ Brilho = $(if ($b -ge 10 -and $b -le 100) { $b } else { 80 }); Angulo = $(if ($a -ge -180 -and $a -le 180) { $a } else { 0 }); Telinha = "$($c.telinha)" }
}
# Visor apagado: so a porta do nome existe. Conectar nela, sem enviar nada, faz ele acender. As vezes precisa de mais de uma vez.
function Start-Visor($v) { if ($v.Acorda -and -not $v.Porta) { $s = New-Object IO.Ports.SerialPort $v.Acorda, 115200; try { $s.Handshake = 'RequestToSend'; $s.DtrEnable = $true; $s.Open() } catch { Write-Verbose $_.Exception.Message } finally { $s.Dispose() } } }
function Get-VisorAceso { $v = Get-Visor; for ($i = 0; $i -lt 12 -and $v.Tem -and -not $v.Porta; $i++) { Start-Visor $v; Start-Sleep 1; $v = Get-Visor; if ($v.Porta) { Start-Sleep 1 } }; $v }
