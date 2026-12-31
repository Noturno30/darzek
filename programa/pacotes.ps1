# Pacotes que os jogos pedem (Visual C++, DirectX antigo e .NET) e programas com versao nova. Ver os pacotes nao usa a internet. Instalar, so quando a pessoa confirma, e sempre dos servidores da Microsoft.
# Fim = ultima versao que a Microsoft publicou, que nao muda mais. Sem Fim = ainda recebe versao nova, e so o winget sabe qual e. Mb = tamanho aproximado de cada arquivo.
$Pacotes = @(
    @{ Id = 'vc14'; Nome = 'Visual C++ 2015 ou mais novo'; Para = 'O mais importante: a maioria dos jogos atuais.'; Ano = '14'; Winget = 'Microsoft.VCRedist.2015+'; Mb = 18 }
    @{ Id = 'vc2013'; Nome = 'Visual C++ 2013'; Para = 'Jogos de 2013 a 2016.'; Ano = '2013'; Winget = 'Microsoft.VCRedist.2013'; Fim = '12.0.40664.0'; Mb = 7 }
    @{ Id = 'vc2012'; Nome = 'Visual C++ 2012'; Para = 'Jogos de 2012 a 2015.'; Ano = '2012'; Winget = 'Microsoft.VCRedist.2012'; Fim = '11.0.61030.0'; Mb = 7 }
    @{ Id = 'vc2010'; Nome = 'Visual C++ 2010'; Para = 'Jogos de 2010 a 2013.'; Ano = '2010'; Winget = 'Microsoft.VCRedist.2010'; Fim = '10.0.40219'; Mb = 10 }
    @{ Id = 'vc2008'; Nome = 'Visual C++ 2008'; Para = 'Jogos de 2008 a 2011.'; Ano = '2008'; Winget = 'Microsoft.VCRedist.2008'; Fim = '9.0.30729.6161'; Mb = 5 }
    @{ Id = 'vc2005'; Nome = 'Visual C++ 2005'; Para = 'Jogos de 2005 a 2008.'; Ano = '2005'; Winget = 'Microsoft.VCRedist.2005'; Fim = '8.0.61000'; Mb = 3 }
    @{ Id = 'dx'; Nome = 'DirectX antigo (junho de 2010)'; Para = 'Jogos de DirectX 9, 10 e 11 que pedem arquivos como d3dx9_43.dll. Não troca o DirectX 12 do Windows.'; Mb = 96 }
    @{ Id = 'net35'; Nome = '.NET Framework 3.5'; Para = 'Jogos e programas antigos. É uma parte do próprio Windows, que vem desligada.'; Opcional = $true; Mb = 70 }
    @{ Id = 'net10'; Nome = '.NET Desktop 10'; Para = 'Alguns programas e launchers novos.'; Winget = 'Microsoft.DotNet.DesktopRuntime.10'; Opcional = $true; Mb = 58 }
)
$UrlDirectX = 'https://download.microsoft.com/download/8/4/A/84A35BF1-DAFE-4AE8-82AF-AD2AE20B6B14/directx_Jun2010_redist.exe'
$ArquivosDx = 'd3dx9_43.dll', 'd3dx10_43.dll', 'd3dx11_43.dll', 'D3DCompiler_43.dll', 'XAudio2_7.dll', 'xinput1_3.dll'

# --- O que ja existe. O instalador do Visual C++ de 64 bits se registra na parte de 32: por isso le as duas e separa pelo nome. ---
function Get-ProgramasInstalados { foreach ($v in 'SOFTWARE', 'SOFTWARE\WOW6432Node') { Get-ItemProperty "HKLM:\$v\Microsoft\Windows\CurrentVersion\Uninstall\*" -ErrorAction SilentlyContinue | Where-Object DisplayName | Select-Object DisplayName, DisplayVersion } }
function ConvertTo-Versao([string]$t) { $v = $null; if ([version]::TryParse([regex]::Match($t, '\d+(\.\d+){1,3}').Value, [ref]$v)) { $v } }
function Get-VersaoVc([string]$ano, [string]$arq, $lista) {
    $lista | Where-Object { $_.DisplayName -match "^Microsoft Visual C\+\+ $ano\b.*Redistributable" -and $_.DisplayName -notmatch 'arm64|ia64' -and ($_.DisplayName -match 'x64') -eq ($arq -eq 'x64') } | ForEach-Object { ConvertTo-Versao $_.DisplayVersion } | Sort-Object -Descending | Select-Object -First 1
}
function Get-VersaoVc14([string]$arq) {
    foreach ($v in 'SOFTWARE\WOW6432Node', 'SOFTWARE') { $r = Get-ItemProperty "HKLM:\$v\Microsoft\VisualStudio\14.0\VC\Runtimes\$arq" -ErrorAction SilentlyContinue; if ($r.Installed -eq 1) { return ConvertTo-Versao $r.Version } }
}
# Uma parte por arquivo: 32 e 64 bits, no Visual C++. Versao vazia = falta.
function Get-PartesPacote($p, $lista) {
    if ($p.Ano) { foreach ($a in 'x86', 'x64') { @{ Arq = $a; Versao = $(if ($p.Ano -eq '14') { Get-VersaoVc14 $a } else { Get-VersaoVc $p.Ano $a $lista }) } }; return }
    switch ($p.Id) {
        'dx' { foreach ($x in @('x86', 'SysWOW64'), @('x64', 'System32')) { $f = @($ArquivosDx | Where-Object { -not (Test-Path -LiteralPath "$env:SystemRoot\$($x[1])\$_") }); @{ Arq = $x[0]; Versao = $(if (-not $f) { [version]'9.29.1974' }) } } }
        'net35' { @{ Arq = ''; Versao = $(if (($r = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v3.5' -ErrorAction SilentlyContinue).Install -eq 1) { ConvertTo-Versao $r.Version }) } }
        'net10' { @{ Arq = ''; Versao = (Get-ChildItem "$env:ProgramFiles\dotnet\shared\Microsoft.WindowsDesktop.App" -Directory -Filter '10.*' -ErrorAction SilentlyContinue | ForEach-Object { ConvertTo-Versao $_.Name } | Sort-Object -Descending | Select-Object -First 1) } }
    }
}
# Estado: falta, velho ou ok. $novas: o que o winget disse, por Id, depois de a pessoa pedir.
function Get-EstadoPacote($p, $partes, $nova) {
    $fim = ConvertTo-Versao $(if ($nova) { "$nova" } else { $p.Fim }); $faltam = @($partes | Where-Object { -not $_.Versao }); $velhas = @($partes | Where-Object { $_.Versao -and $fim -and $_.Versao -lt $fim }); $tem = @($partes | Where-Object { $_.Versao })
    [pscustomobject]@{ Id = $p.Id; Nome = $p.Nome; Para = $p.Para; Opcional = [bool]$p.Opcional; Estado = $(if ($faltam) { 'falta' } elseif ($velhas) { 'velho' } else { 'ok' })
        Faltam = @($faltam | ForEach-Object Arq); Velhas = @($velhas | ForEach-Object Arq); Todas = @($partes | ForEach-Object Arq); Metade = [bool]($faltam -and $tem); Versao = "$(@($tem | ForEach-Object Versao | Sort-Object)[0])"; Nova = $(if ($velhas) { "$fim" }); Mb = $p.Mb; Repara = [bool]$p.Winget; Winget = $p.Winget }
}
function Get-PacotesPc($novas = @{}) { $l = @(Get-ProgramasInstalados); foreach ($p in $Pacotes) { Get-EstadoPacote $p @(Get-PartesPacote $p $l) $novas[$p.Id] } }

# --- O que fazer ---
# instalar e atualizar mexem so na parte que precisa; reparar e reinstalar, em todas. Reinstalar vai por cima: nada e removido antes, para uma queda de internet nao deixar a pessoa sem o pacote.
function Get-PartesAcao($e, [string]$acao) { switch ($acao) { 'instalar' { @($e.Faltam) + @($e.Velhas) } 'atualizar' { $e.Velhas } default { $e.Todas } } }
function Get-TamanhoAcao($e, [string]$acao) { if ($e.Id -in 'dx', 'net35', 'net10') { $e.Mb } else { $e.Mb * @(Get-PartesAcao $e $acao).Count } }
$FimWinget = @('--source', 'winget', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
function Get-ComandoWinget([string]$id, [string]$acao) { switch ($acao) { 'atualizar' { @('upgrade', '--id', $id, '-e') + $FimWinget } 'reparar' { @('repair', '--id', $id, '-e') + $FimWinget } 'reinstalar' { @('install', '--id', $id, '-e', '--force') + $FimWinget } default { @('install', '--id', $id, '-e') + $FimWinget } } }
# Codigos do winget e dos instaladores: 0 = certo; ja estava na ultima versao tambem e certo; alguns pedem para reiniciar o PC.
function ConvertFrom-Codigo([int]$c) { [pscustomobject]@{ Ok = $c -in 0, 3010, 1641, -1978335189, -1978335135, -1978334967, -1978334965; Reinicia = $c -in 3010, 1641, -1978334967, -1978334966, -1978334965; Nada = $c -eq -1978335189; Codigo = $(if ($c -lt 0) { '0x{0:X8}' -f $c } else { "$c" }) } }
# -Ler devolve o texto. Para instalar, nao: um programa que o instalador abrisse seguraria a leitura para sempre. Passou de 30 minutos, segue sem fechar o instalador.
function Invoke-Winget([string]$wg, [string[]]$o, [switch]$Ler) {
    $i = New-Object Diagnostics.ProcessStartInfo $wg, ($o -join ' '); $i.UseShellExecute = $false; $i.CreateNoWindow = $true; if ($Ler) { $i.RedirectStandardOutput = $true; $i.StandardOutputEncoding = [Text.Encoding]::UTF8 }
    $x = [Diagnostics.Process]::Start($i); if ($Ler) { $l = $x.StandardOutput.ReadToEnd(); $x.WaitForExit(); return [pscustomobject]@{ Codigo = $x.ExitCode; Texto = $l } }
    if (-not $x.WaitForExit(1800000)) { throw 'O instalador demorou mais de 30 minutos. Ele pode ainda estar rodando.' }; $x.ExitCode
}

# O winget proibe, a partir de um administrador, mexer no que foi instalado so para a conta da pessoa (0x8A15007D). Quem abre entao e a area de trabalho, sem administrador.
# O resultado volta por um arquivo da propria pessoa, e dele so se aproveita um numero.
function Invoke-WingetComum([string]$wg, [string[]]$o) {
    $f = "$env:TEMP\tuner_comum_$([Guid]::NewGuid().ToString('N')).txt"; $h = 0; $area = (New-Object -ComObject Shell.Application).Windows().FindWindowSW(0, 0, 8, [ref]$h, 1); if (-not $area) { return -1978335107 }
    try {
        $area.Document.Application.ShellExecute("$env:SystemRoot\System32\cmd.exe", "/d /v:on /c `"echo i>`"$f`" & `"$wg`" $($o -join ' ') & echo !errorlevel!>`"$f`"`"", '', 'open', 0); $rel = [Diagnostics.Stopwatch]::StartNew()
        while ($rel.Elapsed.TotalMinutes -lt 30) { Start-Sleep -Milliseconds 300; $x = try { "$([IO.File]::ReadAllText($f))".Trim() } catch { '' }; $n = 0; if ([int]::TryParse($x, [ref]$n)) { return $n }; if (-not $x -and $rel.Elapsed.TotalSeconds -gt 20) { return -1978335107 } }
        throw 'O instalador demorou mais de 30 minutos. Ele pode ainda estar rodando.'
    } finally { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
}

# Pasta em que so administradores mexem: ninguem troca o arquivo entre a conferencia da assinatura e a hora de abrir. Nasce ja fechada, com nome que nao da para adivinhar.
# Pelos numeros dos grupos, e nao pelo nome: no Windows em portugues, o grupo se chama Administradores.
function New-PastaFechada([string]$onde = "$env:SystemRoot\Temp") {
    $a = New-Object Security.AccessControl.DirectorySecurity; $a.SetAccessRuleProtection($true, $false)
    foreach ($g in 'S-1-5-18', 'S-1-5-32-544') { $a.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule (New-Object Security.Principal.SecurityIdentifier $g), 'FullControl', 'ContainerInherit, ObjectInherit', 'None', 'Allow')) }
    $p = "$onde\tuner_$([Guid]::NewGuid().ToString('N'))"; $null = [IO.Directory]::CreateDirectory($p, $a); $p
}
function Test-AssinaMicrosoft([string]$arq) { $x = Get-AuthenticodeSignature -LiteralPath $arq; $x.Status -eq 'Valid' -and $x.SignerCertificate.Subject -match '(^|, )O=Microsoft Corporation(,|$)' }
function Install-DirectXAntigo {
    $p = New-PastaFechada
    try {
        $f = "$p\directx.exe"; $c = New-Object Net.WebClient; try { $c.DownloadFile($UrlDirectX, $f) } finally { $c.Dispose() }
        if (-not (Test-AssinaMicrosoft $f)) { throw 'O arquivo baixado não tem a assinatura da Microsoft. Nada foi instalado.' }
        $x = Start-Process $f -ArgumentList "/Q /C /T:`"$p\dx`"" -Wait -PassThru; if ($x.ExitCode -or -not (Test-Path -LiteralPath "$p\dx\DXSETUP.exe")) { throw 'Não consegui abrir o pacote do DirectX.' }
        if (-not (Test-AssinaMicrosoft "$p\dx\DXSETUP.exe")) { throw 'O arquivo baixado não tem a assinatura da Microsoft. Nada foi instalado.' }
        (Start-Process "$p\dx\DXSETUP.exe" -ArgumentList '/silent' -Wait -PassThru).ExitCode
    } finally { Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue }
}
# Um pacote por vez, em segundo plano. Reparar depende do instalador: quando ele nao sabe, instala por cima.
function Invoke-Pacote($e, [string]$acao, [string]$wg) {
    $w = $e.Winget; $r = @()
    if ($e.Id -eq 'dx') { $r += ConvertFrom-Codigo (Install-DirectXAntigo) }
    elseif ($e.Id -eq 'net35') { $null = & "$env:SystemRoot\System32\dism.exe" /online /enable-feature /featurename:NetFx3 /all /norestart /quiet; $r += ConvertFrom-Codigo $LASTEXITCODE }
    else {
        foreach ($a in @(Get-PartesAcao $e $acao)) {
            $id = if ($a) { "$w.$a" } else { $w }; $cod = Invoke-Winget $wg (Get-ComandoWinget $id $acao); if ($cod -eq -1978335107) { $cod = Invoke-WingetComum $wg (Get-ComandoWinget $id $acao) }; $k = ConvertFrom-Codigo $cod
            if ($acao -eq 'reparar' -and -not $k.Ok -and -not $k.Reinicia) { $k = ConvertFrom-Codigo (Invoke-Winget $wg (Get-ComandoWinget $id 'reinstalar')) }
            $r += $k
        }
    }
    $ruim = @($r | Where-Object { -not $_.Ok })[0]; [pscustomobject]@{ Id = $e.Id; Ok = -not $ruim; Reinicia = [bool]($r | Where-Object Reinicia); Nada = [bool]$r.Count -and -not ($r | Where-Object { -not $_.Nada }); Codigo = "$($ruim.Codigo)" }
}
# --- Programa de drivers da propria fabricante, se ja estiver instalado. O menu Iniciar de todos so muda com administrador, e a assinatura confirma de quem e. ---
# Marcas que tem driver proprio neste PC: a da placa de video e a do processador, por causa do chipset e do video integrado.
function Get-MarcasDriver($d) { @(switch -Regex ("$($d.Gpu)", "$($d.Cpu)") { 'Radeon|AMD|Ryzen|Athlon' { 'AMD' } 'GeForce|NVIDIA|Quadro' { 'NVIDIA' } 'Intel' { 'Intel' } }) | Select-Object -Unique }
$AppsDriver = [ordered]@{ 'AMD Install Manager' = 'Advanced Micro Devices', 'AMD'; 'NVIDIA App' = 'NVIDIA', 'NVIDIA'; 'Intel* Driver & Support Assistant' = 'Intel', 'Intel'; 'Intel* Graphics Software' = 'Intel', '' }   # nome do atalho (o da Intel leva o simbolo de marca) = quem assina, e de que marca ele cuida por inteiro
function Get-AppsDriver([string]$menu = "$env:ProgramData\Microsoft\Windows\Start Menu\Programs", [scriptblock]$assina = { param($f) $x = Get-AuthenticodeSignature -LiteralPath $f; if ($x.Status -eq 'Valid') { $x.SignerCertificate.GetNameInfo('SimpleName', $false) } }) {
    $sh = New-Object -ComObject WScript.Shell; foreach ($n in $AppsDriver.Keys) {
        $l = Get-ChildItem -LiteralPath $menu -Recurse -Filter "$n.lnk" -ErrorAction SilentlyContinue | Select-Object -First 1; if (-not $l) { continue }; $f = $sh.CreateShortcut($l.FullName).TargetPath
        if ($f -like '*.exe' -and (Test-Path -LiteralPath $f) -and "$(& $assina $f)" -match "^$($AppsDriver[$n][0])\b") { [pscustomobject]@{ Nome = $l.BaseName -replace "[$([char]0xAE)$([char]0x2122)]"; Marca = $AppsDriver[$n][1]; Arquivo = $f } } }
}

# --- Programas com versao nova, como no "winget upgrade". So a fonte winget: o catalogo vem inteiro e a comparacao e feita neste PC. A da loja receberia os nomes. ---
# A tabela sai no idioma do Windows: vale a ordem das colunas, e so a primeira tabela. A segunda, quando existe, e de programas que o proprio "--all" pula.
function ConvertFrom-ListaWinget([string]$t) {
    $dentro = $false; foreach ($l in $t -split "`r?`n") {
        if ($l -match '^-{10,}\s*$') { if ($dentro) { break }; $dentro = $true; continue }; if (-not $dentro) { continue }
        if ($l -match '^(?<n>.+?)\s+(?<id>[\w+-]+(?:\.[\w+-]+)+)\s+(?<v>(?:[<>] )?\S+)\s+(?<nova>\S*\d\S*)(?:\s+winget)?\s*$') { [pscustomobject]@{ Id = $Matches.id; Winget = $Matches.id; Nome = $Matches.n.Trim(); Versao = $Matches.v; Nova = $Matches.nova; Todas = @(''); Velhas = @(''); Faltam = @() } } else { break }
    }
}
function Get-Atualizacoes([string]$wg) {
    $r = Invoke-Winget $wg @('upgrade', '--source', 'winget', '--accept-source-agreements', '--disable-interactivity') -Ler
    if ($r.Codigo -notin 0, -1978335212, -1978335189) { throw "O winget respondeu com o erro $((ConvertFrom-Codigo $r.Codigo).Codigo)." }; ConvertFrom-ListaWinget $r.Texto
}
# Quem fez, para que serve e o site, do catalogo do winget. Os rotulos saem no idioma do Windows: a fabricante e a segunda linha, a descricao pode ocupar uma ou varias, e o site e a linha seguinte a ela.
# Pagina muito funda costuma ser artigo de ajuda: fica so o endereco do site.
function ConvertFrom-FichaWinget([string]$t) {
    $l = @($t -split "`r?`n"); $r = @{ Autor = ''; Texto = ''; Site = '' }; $p = @($l | Where-Object { $_ -match '^\S[^:\uFF1A]{1,40}[:\uFF1A]\s*\S' }); if ($p.Count -ge 2) { $r.Autor = ($p[1] -replace '^[^:\uFF1A]+[:\uFF1A]\s*').Trim() }
    for ($i = 0; $i -lt $l.Count; $i++) { if ($l[$i] -match '^(Description|Descri\u00E7\u00E3o|Descripci\u00F3n|Beschreibung|\u041E\u043F\u0438\u0441\u0430\u043D\u0438\u0435|\u63CF\u8FF0|\u8BF4\u660E|\u8AAA\u660E|\u8AAC\u660E)\s*[:\uFF1A]\s*(.*)$') { $x = $Matches[2]; while (-not $r.Texto) { $r.Texto = "$x "; while ($i + 1 -lt $l.Count -and $l[$i + 1] -match '^\s+\S') { $i++; $r.Texto += "$($l[$i].Trim() -replace '^- ') " } }
        do { $i++ } while ($i -lt $l.Count -and $l[$i] -notmatch '^\S'); if ("$($l[$i])" -match '[:\uFF1A]\s*(https://\S+)\s*$' -and (Test-EnderecoLimpo $Matches[1])) { $u = [Uri]$Matches[1]; $r.Site = if ($u.AbsolutePath.Trim('/').Split('/').Count -gt 3) { "https://$($u.Host)/" } else { $u.AbsoluteUri } }; break } }
    $r.Texto = $r.Texto.Trim(); if ($r.Texto.Length -gt 420) { $r.Texto = ($r.Texto.Substring(0, 420) -replace '\s+\S*$') + '...' }; $r
}
function Get-SobrePrograma([string]$wg, [string]$id) { ConvertFrom-FichaWinget (Invoke-Winget $wg @('show', '--id', $id, '-e', '--source', 'winget', '--accept-source-agreements', '--disable-interactivity') -Ler).Texto }
# Os que ainda recebem versao nova: Id do pacote = versao mais nova, ou vazio quando ja esta em dia.
function Get-VersoesNovas([string]$wg) {
    $l = @(Get-Atualizacoes $wg); $n = @{}; foreach ($p in $Pacotes | Where-Object { $_.Winget -and -not $_.Fim }) { $n[$p.Id] = "$(@($l | Where-Object { $_.Id -eq $p.Winget -or $_.Id -like "$($p.Winget).x*" } | ForEach-Object Nova)[0])" }; $n
}
