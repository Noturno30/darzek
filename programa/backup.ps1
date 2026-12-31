# Pontos de backup: tudo que o painel pode mudar, para voltar a qualquer momento anterior.
# Cada ponto e uma pasta com ponto.json (data, motivo, energia, SHA256 dos arquivos) e as opcoes da BIOS.

function Get-Energia {
    if ("$(powercfg /getactivescheme)" -notmatch '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}') { return }
    $esq = $Matches[0]; $v = @{}
    foreach ($a in 'STANDBYIDLE', 'HIBERNATEIDLE') {
        # o texto muda com o idioma do Windows; os dois ultimos numeros sao sempre tomada e bateria
        $h = [regex]::Matches((powercfg /query $esq SUB_SLEEP $a | Out-String), '0x([0-9a-fA-F]{8})')
        $v[$a] = if ($h.Count -ge 2) { [Convert]::ToUInt32($h[$h.Count - 2].Groups[1].Value, 16) }
    }
    [pscustomobject]@{ Esquema = $esq; Suspender = $v.STANDBYIDLE; Hibernar = $v.HIBERNATEIDLE }
}
function Test-Sem24h($e) { [bool](-not $e -or $e.Suspender -or $e.Hibernar) }   # $true = o Windows ainda pode suspender
# $false = o Windows nao disse; ai nao se conclui nada
function Test-EnergiaLida($e) { [bool]($e -and ($e.Suspender -or $e.Hibernar -or ($null -ne $e.Suspender -and $null -ne $e.Hibernar))) }
function Set-Energia($e) {
    if ($null -ne $e.Suspender) { powercfg /setacvalueindex $e.Esquema SUB_SLEEP STANDBYIDLE $e.Suspender }
    if ($null -ne $e.Hibernar) { powercfg /setacvalueindex $e.Esquema SUB_SLEEP HIBERNATEIDLE $e.Hibernar }
    if ("$(powercfg /getactivescheme)" -match $e.Esquema) { powercfg /setactive $e.Esquema }   # aplica sem trocar o plano do usuario
}

# $nativo: resultado de Get-Nativo. Vazio = so energia e chaves.
# $titulo: o motivo no idioma da tela, para o nome da pasta.
function New-Ponto([string]$raiz, [string]$motivo, [string]$bios, $nativo, [string]$titulo = $motivo) {
    $null = New-Item -ItemType Directory -Force $raiz
    $tmp = "$raiz\_incompleto_$([Guid]::NewGuid().ToString('N'))"; $null = New-Item -ItemType Directory $tmp
    try {
        $motor = if ($nativo) { Save-Nativo $nativo "$tmp\nativo.json"; 'nativo' } else { 'nenhum' }
        foreach ($n in 'PK', 'KEK', 'db', 'dbx') { $b = Get-Var $n; if ($b) { [IO.File]::WriteAllBytes("$tmp\chave_$n.bin", $b) } }
        $arqs = [ordered]@{}; foreach ($f in Get-ChildItem $tmp -File) { $arqs[$f.Name] = (Get-FileHash -LiteralPath $f.FullName).Hash }
        $agora = Get-Date
        $o = [ordered]@{ Data = $agora.ToString('dd/MM/yyyy HH:mm:ss'); Motivo = $motivo; Bios = $bios; Motor = $motor; Energia = Get-Energia; Arquivos = $arqs }
        [IO.File]::WriteAllText("$tmp\ponto.json", (ConvertTo-Json $o -Depth 4))
        # so ganha o nome final depois de completo
        $nome = Get-NomePonto $raiz $agora $titulo
        Rename-Item -LiteralPath $tmp $nome
    } catch { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue; throw "O backup falhou: $($_.Exception.Message)" }
    Read-Ponto "$raiz\$nome"
}

# "2026-12-25 20h33m53 - Feito por voce": em ordem de data no Explorador, e da para saber qual e qual.
function Get-NomePonto([string]$raiz, [datetime]$quando, [string]$titulo) {
    $base = "$($quando.ToString('yyyy-MM-dd HH\hmm\mss')) - $(Get-NomeLimpo $titulo)"; if ($base.Length -gt 80) { $base = $base.Substring(0, 80).TrimEnd(' ', '.') }
    $n = $base; $i = 1; while (Test-Path -LiteralPath "$raiz\$n") { $i++; $n = "$base ($i)" }; $n
}
# Backups da 0.18: saem de "pontos\20261225_203353" para o nome legivel. So muda o nome da pasta, nenhum arquivo.
function Rename-Antigos([string]$pasta) {
    foreach ($d in Get-ChildItem -LiteralPath "$pasta\pontos" -Directory -ErrorAction SilentlyContinue | Where-Object { -not $_.LinkType -and $_.Name -match '^\d{8}_\d{6}' }) {
        try { $x = Read-Ponto $d.FullName; Move-Item -LiteralPath $d.FullName "$pasta\$(Get-NomePonto $pasta (Get-DataPonto $x) (T $x.Motivo))" -ErrorAction Stop } catch { Write-Verbose "ficou com o nome antigo: $($d.Name)" }
    }
    Remove-PastasVazias "$pasta\pontos"
}
function Get-DataPonto($ponto) { [datetime]::ParseExact($ponto.Data, 'dd/MM/yyyy HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture) }

function Read-Ponto([string]$pasta) {
    $p = Get-Content -LiteralPath "$pasta\ponto.json" -Raw -Encoding UTF8 | ConvertFrom-Json
    $p | Add-Member Pasta $pasta -PassThru
}
# Vale qualquer pasta com ponto.json, para a pessoa poder renomear. Mais novo primeiro.
function Get-Pontos([string]$raiz) {
    $raiz, "$raiz\pontos" | ForEach-Object { Get-ChildItem -LiteralPath $_ -Directory -ErrorAction SilentlyContinue } | Where-Object { $_.Name -notlike '_incompleto_*' -and (Test-Path -LiteralPath "$($_.FullName)\ponto.json") } |
        ForEach-Object { try { $x = Read-Ponto $_.FullName; [pscustomobject]@{ D = Get-DataPonto $x; E = (Get-Item -LiteralPath "$($_.FullName)\ponto.json").LastWriteTimeUtc; P = $x } } catch { Write-Verbose "ponto ilegivel: $($_.Exception.Message)" } } | Sort-Object D, E -Descending | ForEach-Object P
}
function Test-Ponto($ponto) {
    foreach ($a in $ponto.Arquivos.PSObject.Properties) {
        $f = "$($ponto.Pasta)\$($a.Name)"
        if (-not (Test-Path -LiteralPath $f) -or (Get-FileHash -LiteralPath $f).Hash -ne $a.Value) { return $false }
    }
    $true
}

function Format-Espera($s) { if ($null -eq $s) { '?' } elseif ($s -eq 0) { 'nunca' } else { "$([math]::Round($s / 60)) min" } }

# O que muda se voltar para este ponto. $perguntas = opcoes atuais.
function Compare-Ponto($ponto, $perguntas, $energia) {
    $nomes = @{}
    if ($ponto.Motor -eq 'nativo') {
        $b = @{}; foreach ($v in (Get-Content -LiteralPath "$($ponto.Pasta)\nativo.json" -Raw | ConvertFrom-Json)) { $b[$v.Nome] = [Convert]::FromBase64String($v.Dados) }
        foreach ($q in $perguntas | Where-Object Var) {
            if (-not $b[$q.Var] -or $q.Offset + $q.Bytes -gt $b[$q.Var].Length) { continue }
            $antes = Get-Valor $b[$q.Var] $q.Offset $q.Bytes; $a = $q.Opcoes | Where-Object Ativa | Select-Object -First 1; $chave = "$($q.Var)$($q.Offset)"
            if ($antes -ne $a.Codigo -and -not $nomes[$chave]) { $nomes[$chave] = 1; "$($q.Nome): $($a.Texto) > $(($q.Opcoes | Where-Object Codigo -eq $antes | Select-Object -First 1).Texto)" }
        }
    }
    if ($ponto.Energia -and $energia -and $ponto.Energia.Esquema -eq $energia.Esquema) {
        if ($null -ne $ponto.Energia.Suspender -and $ponto.Energia.Suspender -ne $energia.Suspender) { "Windows, suspender na tomada: $(Format-Espera $energia.Suspender) > $(Format-Espera $ponto.Energia.Suspender)" }
        if ($null -ne $ponto.Energia.Hibernar -and $ponto.Energia.Hibernar -ne $energia.Hibernar) { "Windows, hibernar na tomada: $(Format-Espera $energia.Hibernar) > $(Format-Espera $ponto.Energia.Hibernar)" }
    }
}

# Devolve o que a placa nao aceitou. As chaves do Secure Boot ficam no ponto so para consulta.
function Restore-Ponto($ponto, [string]$bios, [string]$motorAtual) {
    if (-not (Test-Ponto $ponto)) { throw 'Este backup está incompleto ou foi alterado. Nada foi mudado.' }
    if ($ponto.Bios -ne $bios) { throw "Este backup é da BIOS $($ponto.Bios), e a placa está com a $bios. Nada foi mudado." }
    if ($ponto.Motor -ne 'nenhum' -and $ponto.Motor -ne $motorAtual) { throw "Este backup foi feito pelo modo $($ponto.Motor), que não está disponível agora. Nada foi mudado." }
    if ($ponto.Motor -eq 'nativo') { Restore-Nativo "$($ponto.Pasta)\nativo.json" }
    if ($ponto.Energia) { $null = Set-Energia $ponto.Energia }
}
