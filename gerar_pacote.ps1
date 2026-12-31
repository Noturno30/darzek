# Gera o .zip para distribuir. So entra o que esta na lista, e nada sai se houver dado deste PC.
# Fica fora do pacote. Uso: .\gerar_pacote.ps1 [-Destino pasta]
param([string]$Destino = "$env:USERPROFILE\Downloads", [string]$Origem = $PSScriptRoot, [switch]$Exe, [switch]$Publicado, [switch]$Ponte)   # -Exe: gera tambem o portatil e o instalador, com o Inno Setup 6. -Ponte: gera tambem, em "ponte", os arquivos com os nomes que as versoes ate a 0.66 procuram
$ErrorActionPreference = 'Stop'
# Testes, simulacao e codigo do .exe ficam so no repositorio.
# O que a pessoa ve ao abrir a pasta: o .exe, o LEIA-ME, "documentos" e "programa". Cada linha: de onde vem, e para onde vai.
$Lista = [ordered]@{
    ''          = 'Darzek.exe', 'LEIA-ME.txt'
    documentos  = 'README.md', 'README.pt-BR.md', 'LICENSE', 'PRIVACY.md', 'SECURITY.md', 'TERMOS.md', 'TERCEIROS.md'
    programa    = 'painel.ps1', 'tuner_core.ps1', 'funcoes.ps1', 'idiomas.ps1', 'componentes.ps1', 'backup.ps1', 'nerd.ps1', 'resolvedor.ps1', 'guias.ps1', 'saude.ps1', 'perfis.ps1', 'telinhas.ps1', 'sozinha.ps1', 'empresa.ps1', 'upgrade.ps1', 'pacotes.ps1', 'atualizar.ps1', 'monitor.cs', 'visor.cs', 'telinha.cs', 'nativo.cs', 'abertura.cs', 'lang\*.json', 'novidades.json', 'banco.json', 'restos.txt',
        'darzek.ico', 'darzek_teste.ico', 'EXECUTAR_BIOS_TUNER.bat',
        'chaves\*.bin', 'certificados\*\*', 'mapas\*.json', 'sons\suave\*.wav', 'sons\cristal\*.wav', 'sons\discreto\*.wav', 'sons\bambu\*.wav', 'sons\chuva\*.wav', 'sons\oficina\*.wav', 'sons\noite\*.wav', 'sons\papel\*.wav', 'fundos\*.mp4', 'fontes\*.ttf', 'fontes\OFL.txt'
    telas       = 'apagar', 'aviso', 'boasvindas', 'carregando', 'como', 'componentes', 'decolagem', 'empresa', 'entrar', 'guias', 'leitura', 'menu', 'monitor', 'montar', 'nerd', 'novidades', 'pacotes', 'painel', 'pasta', 'previa', 'resolvedor', 'restaurar', 'revisao', 'sobre', 'sons', 'telinha', 'termos', 'upgrade'
}

# Dados deste PC e de quem gera o pacote. Lidos na hora: nenhum fica escrito neste arquivo.
$b = Get-CimInstance Win32_BaseBoard; $sis = Get-CimInstance Win32_ComputerSystemProduct
$pessoais = @($env:USERNAME, $env:COMPUTERNAME, (Split-Path $env:USERPROFILE -Leaf), $b.SerialNumber, (Get-CimInstance Win32_BIOS).SerialNumber, $sis.UUID, $sis.IdentifyingNumber) +
    @(Get-CimInstance Win32_NetworkAdapter | ForEach-Object { $_.MACAddress; "$($_.MACAddress)" -replace ':', '-'; "$($_.MACAddress)" -replace ':', '' }) +
    @(Get-CimInstance Win32_DiskDrive | ForEach-Object { "$($_.SerialNumber)".Trim() }) + @(Get-CimInstance Win32_PhysicalMemory | ForEach-Object { "$($_.SerialNumber)".Trim() })
if (Get-Command git -ErrorAction SilentlyContinue) { $pessoais += "$(git config --global user.name)", "$(git config --global user.email)" }
$pessoais = $pessoais | ForEach-Object { "$_".Trim() } | Where-Object { $_.Length -ge 4 -and $_ -notmatch '^(0+|default string|to be filled.*|none|system serial number)$' } | Sort-Object -Unique
$suspeitos = [ordered]@{
    'pasta de usuario'      = '(?i)[a-z]:[\\/]+users[\\/]+(?!public)[a-z0-9_]'
    'endereco MAC'          = '(?i)(?<![0-9a-f:-])[0-9a-f]{2}([:-])(?:[0-9a-f]{2}\1){4}[0-9a-f]{2}(?![0-9a-f:-])'
    'CPF'                   = '(?<!\d)\d{3}\.\d{3}\.\d{3}-\d{2}(?!\d)'
    'e-mail'                = '(?i)[a-z0-9._%+-]+@[a-z0-9-]+\.[a-z]{2,}'
    'chave de API ou token' = 'sk-[A-Za-z0-9_-]{16,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,}|xox[abpr]-|-----BEGIN [A-Z ]*PRIVATE KEY'
    'senha escrita'         = '(?i)(password|senha|api_?key|secret|token)\s*[:=]\s*["''][^"'']{4,}'
}
# so no PC de quem publica: o que nao pode aparecer no pacote e tambem nao precisa aparecer aqui
if (Test-Path -LiteralPath "$Origem\palavras_privadas.txt") { $suspeitos['palavra privada'] = [IO.File]::ReadAllText("$Origem\palavras_privadas.txt").Trim() }

$Assinatura = '\b(Brendon|Noturno30)\b'   # nome e perfil que o autor pediu para aparecer no Sobre

# Identificadores publicos usados no codigo e nos mapas. Qualquer outro pode ser o UUID de um PC.
$GuidsConhecidos = 'c1c41626-504c-4092-aca9-41f936934328', '6f0e0b52-3c1b-4e0d-9b7b-2d5c1b8a7e41', '84a35bf1-dafe-4ae8-82af-ad2ae20b6b14', 'e2011457-1546-43c5-a5fe-008deee3d3f0', '35138b9a-5d96-4fbd-8e2d-a2440225f93a', '4a2f28e3-53b9-4441-ba9c-d69d4a4a6e38', '1f676c76-80e1-4239-95bb-83d0f6d0da78', '8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a', '11111111-2222-3333-4444-555555555555', '4d36e968-e325-11ce-bfc1-08002be10318', '77fa9abd-0359-4d32-bd60-28f4e78f784b', '8be4df61-93ca-11d2-aa0d-00e098032b8c', 'a5c059a1-94e4-4aa7-87b5-ab155c2bf072', 'ec87d643-eba4-4bb5-a1e5-3f3e36b20da9', 'ee4e5898-3914-4259-9d6e-dc7bd79403cf'

function Find-Vazamento([string]$pasta) {
    foreach ($f in Get-ChildItem $pasta -Recurse -File -Force) {
        $rel = $f.FullName.Substring($pasta.Length + 1); $by = [IO.File]::ReadAllBytes($f.FullName)
        # o mesmo arquivo lido de tres jeitos, para achar texto tambem dentro de binario
        $txt = $rel + "`n" + [Text.Encoding]::UTF8.GetString($by) + "`n" + [Text.Encoding]::Unicode.GetString($by)
        if ($by.Length -gt 1) { $txt += "`n" + [Text.Encoding]::Unicode.GetString($by, 1, $by.Length - 1) }
        $txt = $txt -creplace $Assinatura, ''
        foreach ($p in $pessoais) { if ($txt.IndexOf($p, [StringComparison]::OrdinalIgnoreCase) -ge 0) { "${rel}: dado deste PC ($($p.Substring(0, 2))...)" } }
        $doMapa = if ($rel -match '\\mapas\\|\.exe$') { [regex]::Matches($txt, '"guid":"([0-9A-Fa-f-]{36})"') | ForEach-Object { $_.Groups[1].Value } }
        foreach ($u in [regex]::Matches($txt, '(?<![0-9a-fA-F-])[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}(?![0-9a-fA-F-])') | ForEach-Object Value | Sort-Object -Unique) { if ($u -notin $GuidsConhecidos -and $u -notin $doMapa) { "${rel}: identificador desconhecido ($($u.Substring(0, 4))...)" } }
        # imagem so com pixels: texto de editor pode trazer nome e pasta
        if ($f.Extension -in '.png', '.ico' -and [Text.Encoding]::ASCII.GetString($by) -cmatch 'tEXt|iTXt|zTXt|eXIf') { "${rel}: metadados na imagem" }
        if ($f.Extension -in '.jpg', '.jpeg', '.webp', '.gif') { "${rel}: formato de imagem nao conferido; use PNG" }
        # o instalador e comprimido: letras soltas se formam por acaso. O .exe de dentro e varrido aberto
        foreach ($k in $suspeitos.Keys) { if ($txt -match $suspeitos[$k] -and -not ($k -eq 'e-mail' -and $rel -like '*_instalador.exe' -and $Matches[0] -notmatch '(?i)^[a-z0-9._-]{4,}@[a-z0-9-]{4,}\.(com|net|org|br|es)$') -and -not ($k -eq 'palavra privada' -and $rel -like '*_instalador.exe' -and $Matches[0] -cnotmatch '^([a-z]+|[A-Z][a-z]+|[A-Z]+)$')) { "${rel}: $k ($(($Matches[0] -replace '[^\x20-\x7e]', '?')))" } }
    }
}

$NomesGenericos = [regex]::Match([IO.File]::ReadAllText("$Origem\programa\funcoes.ps1"), "\`$NomesGenericos = '([^']+)'").Groups[1].Value; if (-not $NomesGenericos) { throw 'Lista de nomes genericos nao encontrada.' }
# Binarios nao passam por busca de texto com seguranca: vale o conteudo exato, baixado da Microsoft. Mudou? Rode atualizar_chaves.ps1, confira e troque aqui.
$HashChaves = 'C57CAEAAD8DC4B04E0E75A2F0B2BBE80A09670DB5D1A0EBA9A04C07138077727'
# Um mapa so tem estes campos; texto livre poderia levar recado ou apelido de alguem.
function Test-FormatoMapa($j) {
    $extra = @($j.PSObject.Properties.Name | Where-Object { $_ -notin 'fabricante', 'produto', 'bios', 'data', 'revisao', 'rom_mb', 'pagina', 'origem', 'imagem_sha256', 'variaveis', 'perguntas' })
    $extra += @($j.perguntas | ForEach-Object { $_.PSObject.Properties.Name } | Sort-Object -Unique | Where-Object { $_ -notin 'nome', 'var', 'offset', 'bytes', 'opcoes' })
    $extra += @($j.variaveis.PSObject.Properties | ForEach-Object { $_.Value.PSObject.Properties.Name } | Sort-Object -Unique | Where-Object { $_ -notin 'guid', 'tamanho' })
    if ($j.pagina -and $j.pagina -notmatch '^https://[a-z0-9.-]+/[A-Za-z0-9._/-]*$') { $extra += 'pagina' }
    if ($j.revisao -and $j.revisao -notmatch '^[\w./]{1,12}$') { $extra += 'revisao' }
    $extra
}
$tmp = Join-Path $env:TEMP "tuner_pacote_$([Guid]::NewGuid().ToString('N'))"; $raiz = "$tmp\Darzek"
try {
    # o .exe sai sempre do codigo desta versao, pelo compilador que ja vem no Windows
    $null = New-Item -ItemType Directory -Force $tmp; $vs = [regex]::Match([IO.File]::ReadAllText("$Origem\programa\tuner_core.ps1"), "\`$Versao = '([\d.]+)").Groups[1].Value
    [IO.File]::WriteAllText("$tmp\versao.cs", "using System.Reflection; [assembly: AssemblyTitle(`"Darzek`")] [assembly: AssemblyProduct(`"Darzek`")] [assembly: AssemblyVersion(`"$vs`")]")
    $sma = (Get-ChildItem "$env:WINDIR\Microsoft.NET\assembly\GAC_MSIL\System.Management.Automation\*\System.Management.Automation.dll")[0].FullName
    & "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /codepage:65001 /optimize+ /target:winexe "/r:$sma" "/out:$Origem\Darzek.exe" "/win32icon:$Origem\programa\darzek.ico" "/win32manifest:$Origem\programa\iniciar.manifest" "$Origem\programa\iniciar.cs" "$tmp\versao.cs"
    if ($LASTEXITCODE) { throw 'O .exe nao compilou.' }
    foreach ($g in $Lista.Keys) {
        $de = switch ($g) { 'programa' { "$Origem\programa" } 'telas' { "$Origem\programa\telas" } default { $Origem } }; $para = switch ($g) { '' { $raiz } 'telas' { "$raiz\programa\telas" } default { "$raiz\$g" } }
        foreach ($i in $Lista[$g]) {
            $i = if ($g -eq 'telas') { "$i.xaml" } else { $i }; $achou = @(Get-ChildItem "$de\$i" -File)
            if (-not $achou) { throw "Falta no projeto: $i" }
            foreach ($f in $achou) { $d = "$para\$($f.FullName.Substring((Resolve-Path $de).Path.TrimEnd('\').Length + 1))"; $null = New-Item -ItemType Directory -Force (Split-Path $d); Copy-Item -LiteralPath $f.FullName $d }
        }
    }
    # tela nova no projeto e esquecida na lista daria erro so no PC dos outros
    if ($x = Get-ChildItem "$Origem\programa\telas\*.xaml" | Where-Object { $_.BaseName -notin $Lista.telas }) { throw "Tela fora da lista: $($x.Name -join ', ')" }
    $lista = (Get-ChildItem "$raiz\programa\chaves\*.bin") + (Get-ChildItem "$raiz\programa\certificados" -Recurse -File)
    $nomesC = [string[]]@($lista | ForEach-Object { $_.FullName.Substring("$raiz\programa".Length + 1).Replace('\', '/').ToLower() }); [Array]::Sort($nomesC, [StringComparer]::Ordinal)
    $junto = ($nomesC | ForEach-Object { (Get-FileHash -LiteralPath "$raiz\programa\$_").Hash }) -join ''
    if ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::ASCII.GetBytes($junto))).Replace('-', '') -ne $HashChaves) { throw 'As chaves ou os certificados nao sao os conferidos.' }
    foreach ($m in Get-ChildItem "$raiz\programa\mapas\*.json") {
        $j = [IO.File]::ReadAllText($m.FullName) | ConvertFrom-Json
        if ($x = Test-FormatoMapa $j) { throw "Mapa com campo fora do formato ($($x -join ', ')): $($m.Name)" }
        if (-not ($j.fabricante -and $j.produto -and $j.bios -and $j.data)) { throw "Mapa sem identificacao confirmada: $($m.Name)" }
        if ("$($j.fabricante)" -match $NomesGenericos -or "$($j.produto)" -match $NomesGenericos) { throw "Mapa de placa com nome generico: $($m.Name). Antes, o painel precisa pedir que a pessoa confirme o modelo impresso." }
        if ($j.origem -and $j.origem -ne 'oficial') { throw "Mapa de origem nao oficial: $($m.Name)" }
    }
    $versao = [regex]::Match([IO.File]::ReadAllText("$raiz\programa\tuner_core.ps1"), "\`$Versao = '([\d.]+)").Groups[1].Value
    $zip = "$tmp\pacote.zip"; Compress-Archive $raiz $zip
    # confere o que esta dentro do zip pronto, nao a pasta de origem
    Expand-Archive $zip "$tmp\conferir"
    $v = @(Find-Vazamento "$tmp\conferir")
    if ($v) { $v | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }; throw 'Pacote NAO gerado: remova os itens acima.' }
    $final = "$Destino\Darzek_v$versao.zip"; Copy-Item $zip $final -Force
    Write-Host "[OK] $final" -ForegroundColor Green
    Write-Host "$(@(Get-ChildItem "$tmp\conferir" -Recurse -File).Count) arquivos, $([math]::Round((Get-Item $final).Length / 1KB)) KB, $($pessoais.Count) dados deste PC procurados, nenhum encontrado.`nSHA256 $((Get-FileHash $final).Hash)"
    if ($Ponte) {
        # o mesmo programa, com a pasta e o .exe que os atualizadores ate a 0.66 exigem. O .exe de nome antigo sai na segunda abertura.
        $rp = "$tmp\antigo\BIOS_1-Click_Tuner"; $null = New-Item -ItemType Directory "$tmp\antigo", "$Destino\ponte" -Force; Copy-Item -LiteralPath $raiz $rp -Recurse; Copy-Item -LiteralPath "$rp\Darzek.exe" "$rp\BIOS 1-Click Tuner.exe"
        # os da 0.20 e antes procuram o painel na raiz; somem na primeira abertura (restos.txt)
        [IO.File]::WriteAllText("$rp\painel.ps1", "param([switch]`$Novidades)`r`nStart-Process powershell -WindowStyle Hidden -ArgumentList `"-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ```"`$PSScriptRoot\programa\painel.ps1```"`$(if (`$Novidades) { ' -Novidades' })`"`r`n", [Text.UTF8Encoding]::new($true))
        foreach ($n in 'tuner_core.ps1', 'atualizar.ps1', 'EXECUTAR_BIOS_TUNER.bat') { [IO.File]::WriteAllText("$rp\$n", "rem mudou para a pasta programa`r`n") }
        Compress-Archive $rp "$tmp\ponte.zip"; Expand-Archive "$tmp\ponte.zip" "$tmp\conferir2"; $v = @(Find-Vazamento "$tmp\conferir2"); if ($v) { $v | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }; throw 'Ponte NAO gerada: remova os itens acima.' }
        Copy-Item "$tmp\ponte.zip" "$Destino\ponte\BIOS_1-Click_Tuner_v$versao.zip" -Force; Write-Host "[OK] $Destino\ponte\BIOS_1-Click_Tuner_v$versao.zip" -ForegroundColor Green
    }
    if ($Exe) {
        $iscc = @("$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1; if (-not $iscc) { throw 'Falta o Inno Setup 6.' }
        $null = New-Item -ItemType Directory "$tmp\exe"; $port = "$tmp\exe\Darzek_portatil.exe"; $inst = "Darzek_v${versao}_instalador"
        & "$Origem\gerar_exe.ps1" -Saida $port
        & "$Origem\gerar_termos.ps1" -Saida "$tmp\termos"
        $vt = [regex]::Match([IO.File]::ReadAllText("$Origem\programa\painel.ps1"), "\`$VersaoTermos = '(\d+)'").Groups[1].Value; if (-not $vt) { throw 'Versao dos termos nao encontrada.' }
        & $iscc /Q "/DVersao=$versao" "/DExe=$port" "/DTermos=$tmp\termos" "/DVersaoTermos=$vt" $(if ($Publicado) { "/DPublicado=1" } else { "/DEnsaio=1" }) "/O$tmp\exe" "/F$inst" "$Origem\instalador.iss"; if ($LASTEXITCODE) { throw 'O instalador nao compilou.' }
        $v = @(Find-Vazamento "$tmp\exe"); if ($v) { $v | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }; throw 'Portatil e instalador NAO gerados: remova os itens acima.' }
        foreach ($f in Get-ChildItem "$tmp\exe\*.exe") { Copy-Item -LiteralPath $f.FullName $Destino -Force; Write-Host "[OK] $Destino\$($f.Name)" -ForegroundColor Green; Write-Host "$([math]::Round($f.Length / 1KB)) KB, SHA256 $((Get-FileHash -LiteralPath $f.FullName).Hash)" }
        if ($Ponte) { Copy-Item -LiteralPath $port "$Destino\ponte\BIOS_1-Click_Tuner_portatil.exe" -Force; Copy-Item -LiteralPath "$tmp\exe\$inst.exe" "$Destino\ponte\BIOS_1-Click_Tuner_v${versao}_instalador.exe" -Force }
    }
} catch { Write-Host "[ERRO] $($_.Exception.Message)" -ForegroundColor Red; exit 1 }
finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
