# Troca os arquivos do programa pelos de um pacote novo. Quem chama e o painel, que fecha em seguida.
# Nao toca em backups, registros, relatorios nem config.json. Se algo falhar, volta tudo como estava.
param([Parameter(Mandatory)][string]$Zip, [Parameter(Mandatory)][string]$Sha256, [string]$Destino, [int]$Esperar, [switch]$Abrir)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem, PresentationFramework
. "$PSScriptRoot\idiomas.ps1"
if (-not $Destino) { $Destino = $Raiz }   # como padrao do parametro viria vazio no PowerShell 5.1
$Destino = [IO.Path]::GetFullPath($Destino).TrimEnd('\')
$tmp = [IO.Path]::GetFullPath("$env:TEMP\tuner_novo_$([Guid]::NewGuid().ToString('N'))"); $velha = "$Destino\versao_anterior"; $feitos = @(); $erro = $null

# OneDrive e antivirus seguram arquivos por instantes
function Insistir([scriptblock]$acao) { for ($vez = 1; ; $vez++) { try { & $acao; return } catch { if ($vez -ge 6) { throw }; Start-Sleep -Milliseconds 500 } } }

try {
    if ($Esperar) { Wait-Process -Id $Esperar -Timeout 30 -ErrorAction SilentlyContinue }
    # le uma vez so: o que foi conferido e exatamente o que sera instalado
    $bytes = [IO.File]::ReadAllBytes($Zip)
    $hash = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($bytes)).Replace('-', '')
    if ($hash -ne $Sha256) { throw 'O pacote baixado não confere com o publicado. Nada foi mudado.' }
    $z = New-Object IO.Compression.ZipArchive (New-Object IO.MemoryStream (, $bytes))
    foreach ($e in $z.Entries | Where-Object Name) {
        $alvo = [IO.Path]::GetFullPath("$tmp\$($e.FullName)")
        if (-not $alvo.StartsWith("$tmp\", [StringComparison]::OrdinalIgnoreCase)) { throw 'O pacote tem um caminho inválido. Nada foi mudado.' }
        $null = New-Item -ItemType Directory -Force (Split-Path $alvo); [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $alvo)
    }
    $nova = "$tmp\Darzek"
    foreach ($f in 'Darzek.exe', 'programa\painel.ps1', 'programa\tuner_core.ps1', 'programa\atualizar.ps1') { if (-not (Test-Path -LiteralPath "$nova\$f")) { throw 'O pacote está incompleto. Nada foi mudado.' } }
    if (Get-ChildItem -LiteralPath $nova, "$nova\programa" -Force | Where-Object { $_.Name -in 'backups', 'logs', 'relatorios', 'config.json', 'versao_anterior' }) { throw 'O pacote está incompleto. Nada foi mudado.' }
    # item por item dentro de "programa", para as preferencias e os registros que moram ali ficarem onde estao.
    # os quatro nomes soltos na raiz do pacote so servem a quem vem da 0.20 ou antes
    $itens = @(Get-ChildItem -LiteralPath $nova -Force | Where-Object { $_.Name -notin 'programa', 'painel.ps1', 'tuner_core.ps1', 'atualizar.ps1', 'EXECUTAR_BIOS_TUNER.bat' } | ForEach-Object Name) + @(Get-ChildItem -LiteralPath "$nova\programa" -Force | ForEach-Object { "programa\$($_.Name)" })

    if (Test-Path -LiteralPath $velha) { Insistir { Remove-Item -LiteralPath $velha -Recurse -Force } }
    $null = New-Item -ItemType Directory -Force "$velha\programa", "$Destino\programa"
    foreach ($i in $itens) {
        if (Test-Path -LiteralPath "$Destino\$i") { Insistir { Move-Item -LiteralPath "$Destino\$i" "$velha\$i" -Force } }
        $feitos += $i
        Insistir { Copy-Item -LiteralPath "$nova\$i" (Split-Path "$Destino\$i") -Recurse -Force }
    }
    # idioma que alguem acrescentou e nao vem no pacote continua
    foreach ($l in Get-ChildItem -LiteralPath "$velha\programa\lang" -Filter *.json -File -ErrorAction SilentlyContinue) { if (-not (Test-Path -LiteralPath "$Destino\programa\lang\$($l.Name)")) { Insistir { Copy-Item -LiteralPath $l.FullName "$Destino\programa\lang" } } }
} catch {
    $erro = $_.Exception.Message
    foreach ($n in $feitos) {
        try { Insistir { if (Test-Path -LiteralPath "$Destino\$n") { Remove-Item -LiteralPath "$Destino\$n" -Recurse -Force } }; if (Test-Path -LiteralPath "$velha\$n") { Insistir { Move-Item -LiteralPath "$velha\$n" "$Destino\$n" } } }
        catch { $erro += " | $n : $($_.Exception.Message)" }
    }
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    if ((Split-Path $Zip -Leaf) -match '^tuner_v[\d.]+_[0-9a-f]{32}\.zip$') { Remove-Item -LiteralPath $Zip -Force -ErrorAction SilentlyContinue }   # so o que o painel baixou
}

$null = New-Item -ItemType Directory -Force "$Destino\programa\logs"
Add-Content -LiteralPath "$Destino\programa\logs\atualizacao.txt" "$(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')  $(if ($erro) { "ERRO: $erro" } else { "Atualizado com o pacote $hash" })" -Encoding UTF8
if ($Abrir) {
    if ($erro) { $null = [Windows.MessageBox]::Show((T "A atualização falhou, e a versão anterior foi mantida.") + "`n`n" + (T $erro), 'Darzek', 'OK', 'Error') }
    # pelo .exe, para aparecer com o nome do programa. Sem administrador, ele pediria permissao no meio da atualizacao: ai vai pelo PowerShell, como antes
    $adm = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator); $exe = "$Destino\Darzek.exe"
    if ($adm -and (Test-Path -LiteralPath $exe)) { if ($erro) { Start-Process -FilePath $exe } else { Start-Process -FilePath $exe -ArgumentList '-Novidades' } }
    else { Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$Destino\programa\painel.ps1`"$(if (-not $erro) { ' -Novidades' })" }
}
if ($erro) { Write-Output $erro; exit 1 }
