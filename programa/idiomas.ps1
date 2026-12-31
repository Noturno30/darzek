# Idiomas da tela. O codigo escreve em portugues; T() troca pela frase do arquivo do idioma na hora de mostrar.
# Um arquivo por idioma em lang\, com nome, bandeira e frases. Arquivo novo ali aparece sozinho no menu.
# {0}, {1}... marcam as partes que mudam (nomes, numeros). Frase que faltar sai em ingles; se nem la houver, em portugues.
# Variante (pt-PT, en-GB, es-419) so precisa ter o que muda: o resto vem do idioma de origem (pt, en, es).
# --- De onde vem cada parte do programa ---
# No .exe, tudo esta dentro dele ([Tuner.Exe], em exe.cs). Rodando da pasta, sao arquivos. O resto do codigo nao precisa saber.
$NoExe = [bool]('Tuner.Exe' -as [type]); $Aqui = $PSScriptRoot   # $Aqui vai junto para o segundo plano; $PSScriptRoot, nao
function Read-Bytes([string]$nome) { if ($NoExe) { return , [Tuner.Exe]::Ler($nome) }; , [IO.File]::ReadAllBytes("$Aqui\$($nome.Replace('/', '\'))") }   # sem $( ) em volta: viraria lista solta, e o volume mudaria so uma copia
# A letra do programa vai junto com ele, sem instalar nada no Windows. O que ela nao tem (russo, chines, japones) sai na Segoe UI.
$LetraWindows = 'Segoe UI Variable Text, Segoe UI'
$Letra = "$(if ($NoExe) { [Tuner.Exe]::Letra } else { ([Uri]"$Aqui\fontes\").AbsoluteUri.Replace(',', '%2C').Replace("'", '%27') + '#Figtree' }), $LetraWindows"
function Read-Texto([string]$nome) { $t = [Text.Encoding]::UTF8.GetString((Read-Bytes $nome)).TrimStart([char]0xFEFF); if ($nome -like 'telas/*') { $t = $t.Replace($LetraWindows, [Security.SecurityElement]::Escape($Letra)) }; $t }
function Get-Recursos([string]$pasta) { if ($NoExe) { [Tuner.Exe]::Lista("$pasta/") } else { Get-ChildItem -LiteralPath "$Aqui\$pasta" -File -ErrorAction SilentlyContinue | ForEach-Object { "$pasta/$($_.Name)" } } }
$AppId = '{6F0E0B52-3C1B-4E0D-9B7B-2D5C1B8A7E41}'   # o mesmo do instalador
$NomePerfil0 = 'Darzek'; $NomeAntigo = 'BIOS 1-Click Tuner'   # o nome ate a 0.66
# A pasta de preferencias com o nome antigo ganha o novo. Presa por outro programa? Continua valendo a de antes, e a proxima abertura tenta de novo.
function Trocar-NomePasta([string]$nova) {
    $velha = "$(Split-Path $nova)\$((Split-Path $nova -Leaf).Replace($NomePerfil0, $NomeAntigo))"
    if ((Test-Path -LiteralPath "$velha\config.json") -and -not (Test-Path -LiteralPath "$nova\config.json")) { try { if ((Test-Path -LiteralPath $nova) -and -not (Get-ChildItem -LiteralPath $nova -Force)) { [IO.Directory]::Delete($nova) }; [IO.Directory]::Move($velha, $nova) } catch { return $velha } }
    $nova
}
# Instalado = o Windows registrou esta mesma pasta. Uma copia portatil no mesmo PC continua portatil.
function Test-Instalado([string]$pasta) {
    $r = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${AppId}_is1" -ErrorAction SilentlyContinue).InstallLocation
    [bool]($r -and $r.TrimEnd('\') -eq $pasta.TrimEnd('\'))
}
# Pasta que a pessoa ve. Rodando da pasta, o programa mora em "programa", dentro dela.
$Raiz = if ($NoExe) { [Tuner.Exe]::Pasta } elseif ((Split-Path $PSScriptRoot -Leaf) -eq 'programa') { Split-Path $PSScriptRoot } else { $PSScriptRoot }
# $Perfil: onde ficam as preferencias. $Padrao: onde ficam os dados de quem nao escolheu outro lugar.
$Instalado = $false; $Perfil = $PSScriptRoot; $Padrao = $Raiz
if ($NoExe) {
    $Instalado = Test-Instalado $Raiz
    $Perfil = Trocar-NomePasta $(if ($Instalado) { "$env:LOCALAPPDATA\$NomePerfil0" } else { "$Raiz\$NomePerfil0 (dados)" })
    # pendrive travado contra gravacao: guarda no PC
    if (-not $Instalado) {
        $tinha = Test-Path -LiteralPath $Perfil
        try { $null = [IO.Directory]::CreateDirectory($Perfil); $t = "$Perfil\teste_$([Guid]::NewGuid().ToString('N')).tmp"; [IO.File]::WriteAllText($t, 'x'); [IO.File]::Delete($t); if (-not $tinha) { [IO.Directory]::Delete($Perfil) } }
        catch {
            $velho = "$Perfil\config.json"; $Perfil = Trocar-NomePasta "$env:LOCALAPPDATA\$NomePerfil0 (portatil)"
            if ((Test-Path -LiteralPath $velho) -and -not (Test-Path -LiteralPath "$Perfil\config.json")) { $null = [IO.Directory]::CreateDirectory($Perfil); [IO.File]::WriteAllText("$Perfil\config.json", [IO.File]::ReadAllText($velho)) }
        }
    }
    $Padrao = $Perfil
}
$ArqConfig = "$Perfil\config.json"
# ate a 0.20, as preferencias ficavam na raiz; a de la so sai em Remove-Restos, depois que esta versao abriu
if (-not $NoExe -and $Raiz -ne $PSScriptRoot -and -not (Test-Path -LiteralPath $ArqConfig) -and (Test-Path -LiteralPath "$Raiz\config.json")) { Copy-Item -LiteralPath "$Raiz\config.json" $ArqConfig }
Add-Type -AssemblyName System.Web.Extensions   # ConvertFrom-Json recusa frases que so mudam na maiuscula
# Arquivo com defeito fica de fora, e o programa abre do mesmo jeito.
# $texto vem pronto quando o arquivo esta dentro do .exe
function Read-Idioma([string]$arquivo, [string]$texto) {
    try {
        $s = New-Object Web.Script.Serialization.JavaScriptSerializer; $s.MaxJsonLength = 20MB; $j = $s.DeserializeObject($(if ($texto) { $texto } else { [IO.File]::ReadAllText($arquivo) }))
        $codigo = [IO.Path]::GetFileNameWithoutExtension($arquivo); $cultura = [Globalization.CultureInfo]::GetCultureInfo("$($j['cultura'])").Name
        if ($codigo -notmatch '^[A-Za-z]{2,3}(-[A-Za-z0-9]{2,8})?$' -or -not "$($j['nome'])".Trim() -or -not $cultura) { throw 'falta codigo, nome ou cultura' }
        [pscustomobject]@{ Codigo = $codigo; Nome = "$($j['nome'])".Trim(); Cultura = $cultura; Bandeira = @($j['bandeira']); Frases = $(if ($j['frases']) { $j['frases'] } else { @{} }) }
    } catch { Write-Verbose "idioma ignorado, $(Split-Path $arquivo -Leaf): $($_.Exception.Message)" }
}
$Idiomas = @(Get-Recursos 'lang' | Where-Object { $_ -like '*.json' } | ForEach-Object { Read-Idioma $_ (Read-Texto $_) })
# ao lado do .exe, a pasta "lang" aceita idiomas novos e correcoes: vale o de fora
if ($NoExe) { foreach ($x in Get-ChildItem -LiteralPath "$Raiz\lang" -Filter *.json -File -ErrorAction SilentlyContinue | ForEach-Object { Read-Idioma $_.FullName }) { $Idiomas = @($Idiomas | Where-Object Codigo -ne $x.Codigo) + $x } }
$Idiomas = @($Idiomas | Sort-Object Nome)

function Get-Idioma([string]$codigo) { $Idiomas | Where-Object Codigo -eq $codigo | Select-Object -First 1 }
# Idiomas a consultar, do mais fraco ao mais forte: o ultimo vence. O portugues e o proprio texto do programa.
function Get-Reservas([string]$codigo) {
    $origem = $codigo.Split('-')[0]; if ($origem -eq $codigo -or -not (Get-Idioma $origem)) { $origem = '' }
    if ($origem -eq 'pt') { return $codigo }   # variante do portugues nunca cai no ingles
    @('en', $origem, $codigo) | Where-Object { $_ } | Select-Object -Unique
}
function Set-Idioma([string]$codigo) {
    $script:Idioma = $codigo
    $script:Exatos = New-Object 'Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal); $moldes = New-Object 'Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    $script:Modelos = @()
    if ($codigo -eq 'pt') { return }
    foreach ($i in @(Get-Reservas $codigo | ForEach-Object { Get-Idioma $_ })) { foreach ($k in $i.Frases.Keys) { $v = "$($i.Frases[$k])"; if (-not $v) { continue }; if ($k -match '\{\d\}') { $moldes[$k] = $v } else { $script:Exatos[$k] = $v } } }
    $script:Modelos = @($(foreach ($k in $moldes.Keys) { [pscustomobject]@{ Re = [regex]('^' + ([regex]::Escape($k) -replace '\\\{\d}', '(.+?)') + '$'); Para = $moldes[$k]; Peso = ($k -replace '\{\d\}').Length } }) | Sort-Object Peso -Descending)   # o mais especifico primeiro
}
# "1 pente(s)" vira "1 pente", e "2 pente(s)" vira "2 pentes". Vale para os idiomas em que o plural so acrescenta letras.
function Format-Plural([string]$texto) {
    if ($texto -notmatch '\((?:s|es|n)\)|vez/veces') { return $texto }
    [regex]::Replace($texto, '(?<![\d.,])(\d+)((?: (?:vez/veces|\p{L}+(?:\((?:s|es|n)\))?)){1,4})', { param($m) $um = $m.Groups[1].Value -eq '1'
            $m.Groups[1].Value + (($m.Groups[2].Value -replace 'vez/veces', $(if ($um) { 'vez' } else { 'veces' })) -replace '\((s|es|n)\)', $(if ($um) { '' } else { '$1' })) })
}
# Modo gravacao / live: tudo o que vai para a tela passa por aqui, e o que identifica a pessoa vira bolinha.
$Gravando = $false; $Bolinhas = "$([char]0x2022)" * 3
function Cobrir([string]$texto) {
    if (-not $Gravando -or -not $texto) { return $texto }
    $r = [regex]::Replace($texto, '[A-Za-z]:\\(?:[^\\\r\n"]+\\)+', "$Bolinhas\")   # do caminho, so fica a ultima pasta
    foreach ($n in $env:USERNAME, $env:COMPUTERNAME, (Split-Path "$env:USERPROFILE" -Leaf)) { if ("$n".Length -ge 3) { $r = [regex]::Replace($r, "(?i)(?<!\w)$([regex]::Escape($n))(?!\w)", $Bolinhas) } }
    $r
}
function T([string]$texto) {
    if ($script:Idioma -eq 'pt' -or -not $texto) { return Cobrir (Format-Plural $texto) }
    Cobrir (Format-Plural (($texto -split "`n" | ForEach-Object {
            $l = $_.TrimEnd("`r"); $fim = $_.Substring($l.Length); $ini = [regex]::Match($l, '^(\s*(- )?)').Value; $l = $l.Substring($ini.Length); $cauda = [regex]::Match($l, '\s*$').Value; $l = $l.TrimEnd()
            $r = $l
            if ($script:Exatos.ContainsKey($l)) { $r = $script:Exatos[$l] }
            elseif ($l -and $l -notmatch ' = ') {   # "opcao = valor" vem da BIOS e nao se traduz
                foreach ($m in $script:Modelos) {
                    $a = $m.Re.Match($l); if (-not $a.Success) { continue }
                    $partes = @(for ($i = 1; $i -lt $a.Groups.Count; $i++) { ($a.Groups[$i].Value -split '; ' | ForEach-Object { T $_ }) -join '; ' })
                    $r = [regex]::Replace($m.Para, '\{(\d)\}', { param($g) $partes[[int]$g.Groups[1].Value] }); break
                }
            }
            "$ini$r$cauda$fim"
        }) -join "`n"))
}

# Traduz uma tela inteira. Guarda o texto original para poder trocar de idioma de novo.
$Originais = New-Object Collections.ArrayList
function Add-Tela($raiz) {
    foreach ($p in 'Title', 'Text', 'Content', 'ToolTip') {
        $v = $raiz.PSObject.Properties[$p]
        if ($v -and $v.Value -is [string] -and $v.Value.Trim()) { $null = $Originais.Add(@{ Obj = $raiz; Prop = $p; Pt = $v.Value }); $raiz.$p = T $v.Value }
    }
    if ($raiz -is [Windows.DependencyObject]) {
        $n = [Windows.Automation.AutomationProperties]::GetName($raiz); if ($n) { [Windows.Automation.AutomationProperties]::SetName($raiz, (T $n)) }
        foreach ($f in [Windows.LogicalTreeHelper]::GetChildren($raiz)) { if ($f -is [Windows.DependencyObject]) { Add-Tela $f } }
    }
}
function Update-Telas { foreach ($o in $Originais) { $o.Obj.($o.Prop) = T $o.Pt } }

# Preferencias da tela. So isto fica em config.json: idioma e se quer avisos de versao nova.
function Read-Config { try { [IO.File]::ReadAllText($ArqConfig) | ConvertFrom-Json } catch { [pscustomobject]@{} } }
# Arquivo preso da erro, em vez de gravar por cima so com esta chave. Grava ao lado e troca: pendrive tirado no meio nao corta o que havia.
function Save-Config([string]$chave, $valor) {
    if ($S.SemRastro) { return }
    $c = $null; if (Test-Path -LiteralPath $ArqConfig) { $t = [IO.File]::ReadAllText($ArqConfig); try { $c = $t | ConvertFrom-Json } catch { } }; if (-not $c) { $c = [pscustomobject]@{} }
    $c | Add-Member $chave $valor -Force; $null = [IO.Directory]::CreateDirectory((Split-Path $ArqConfig)); $novo = $c | ConvertTo-Json
    if (-not (Test-Path -LiteralPath $ArqConfig)) { [IO.File]::WriteAllText($ArqConfig, $novo); return }
    try { [IO.File]::WriteAllText("$ArqConfig.novo", $novo); [IO.File]::Replace("$ArqConfig.novo", $ArqConfig, [NullString]::Value) } catch { [IO.File]::WriteAllText($ArqConfig, $novo); [IO.File]::Delete("$ArqConfig.novo") }
}
# "2026-12-26" por extenso, no idioma da tela e sem o dia da semana.
function Format-DataLonga([string]$data) {
    $c = [Globalization.CultureInfo]::GetCultureInfo($(if ($i = Get-Idioma $Idioma) { $i.Cultura } else { 'pt-BR' }))
    [datetime]::ParseExact($data, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture).ToString(($c.DateTimeFormat.LongDatePattern -replace "^dddd,? (de )?|,? ?dddd$"), $c)
}
# O que a pessoa escolheu; senao, o do Windows, se houver arquivo dele; senao, ingles.
function Get-IdiomaInicial([string]$windows = (Get-UICulture).Name) {
    foreach ($c in "$((Read-Config).idioma)", $windows, $(if ($windows -like 'es-*' -and $windows -ne 'es-ES') { 'es-419' }), $(if ($windows -match '^zh-(TW|HK|MO|Hant)') { 'zh-TW' } elseif ($windows -like 'zh*') { 'zh-CN' }), $windows.Split('-')[0], 'en') { if ($c -eq 'pt' -or ($c -and (Get-Idioma $c))) { return $(if ($c -eq 'pt') { 'pt' } else { (Get-Idioma $c).Codigo }) } }
    'pt'
}
Set-Idioma (Get-IdiomaInicial)
