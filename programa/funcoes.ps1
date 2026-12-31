# Funcoes usadas por painel.ps1, tuner_core.ps1 e testar_kit.ps1
$ErrorActionPreference = 'Stop'
$Kit = $PSScriptRoot
$Docs = if (Test-Path -LiteralPath "$Raiz\documentos") { "$Raiz\documentos" } else { $Raiz }   # no repositorio, os textos ficam na raiz
$Textos0 = 'README.md', 'README.pt-BR.md', 'LICENSE', 'PRIVACY.md', 'SECURITY.md', 'TERMOS.md', 'TERCEIROS.md'
function Read-Doc([string]$nome) { if ($NoExe) { Read-Texto "documentos/$nome" } else { [IO.File]::ReadAllText("$Docs\$nome") } }
$Dados = $Padrao   # onde ficam backups, relatorios e registros; o painel troca pela pasta que a pessoa escolheu
$GuidX509 = [Guid]'a5c059a1-94e4-4aa7-87b5-ab155c2bf072'
# nomes que as fabricantes deixam por preencher; varias placas diferentes respondem igual
$NomesGenericos = '(?i)to be filled|default string|system manufacturer|system product|base ?board product|not applicable|^o\.?e\.?m\.?$|^n/?a$|^none$|^\s*$'
$GuidMicrosoft = '77fa9abd-0359-4d32-bd60-28f4e78f784b'

# Le uma EFI_SIGNATURE_LIST (conteudo de PK/KEK/db) e devolve os certificados.
function Get-EslCerts([byte[]]$b) {
    $o = 0
    while ($b -and $o -lt $b.Length) {
        if ($b.Length - $o -lt 28) { throw 'Lista de assinaturas truncada.' }
        $tipo = [Guid][byte[]]$b[$o..($o + 15)]
        $tam = [BitConverter]::ToUInt32($b, $o + 16)
        $cab = [BitConverter]::ToUInt32($b, $o + 20)
        $item = [BitConverter]::ToUInt32($b, $o + 24)
        if ($tam -lt 28 -or $o + $tam -gt $b.Length -or $item -le 16) { throw 'Lista de assinaturas inválida.' }
        if ($tipo -eq $GuidX509) {
            for ($p = $o + 28 + $cab; $p + $item -le $o + $tam; $p += $item) {
                New-Object Security.Cryptography.X509Certificates.X509Certificate2 (, [byte[]]$b[($p + 16)..($p + $item - 1)])
            }
        }
        $o += $tam
    }
}

# Certificados oficiais que ainda nao estao na placa (bytes atuais).
function Get-CertsFaltando([byte[]]$oficial, [byte[]]$atual) {
    $tem = @(Get-EslCerts $atual | ForEach-Object Thumbprint)
    Get-EslCerts $oficial | Where-Object { $tem -notcontains $_.Thumbprint } |
        ForEach-Object { $_.GetNameInfo('SimpleName', $false) }
}

# Cria uma PK unica para a placa. A chave privada so existe na memoria e e descartada.
function New-PkAssinada([string]$dir, [string]$hora) {
    Add-Type -AssemblyName System.Security
    $rsa = [Security.Cryptography.RSACng]::new(2048)
    try {
        $req = [Security.Cryptography.X509Certificates.CertificateRequest]::new('CN=Darzek Platform Key', $rsa,
            [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
        $cert = $req.CreateSelfSigned([DateTimeOffset]::UtcNow.AddDays(-1), [DateTimeOffset]::UtcNow.AddYears(20))
        [IO.File]::WriteAllBytes("$dir\PK.cer", $cert.RawData)
        $null = Format-SecureBootUEFI -Name PK -SignatureOwner $GuidMicrosoft -CertificateFilePath "$dir\PK.cer" -FormatWithCert `
            -Time $hora -ContentFilePath "$dir\PK.bin" -SignableFilePath "$dir\PK.assinar"
        $conteudo = [Security.Cryptography.Pkcs.ContentInfo]::new([IO.File]::ReadAllBytes("$dir\PK.assinar"))
        $cms = [Security.Cryptography.Pkcs.SignedCms]::new($conteudo, $true)
        $quem = [Security.Cryptography.Pkcs.CmsSigner]::new($cert)
        $quem.DigestAlgorithm = [Security.Cryptography.Oid]::new('2.16.840.1.101.3.4.2.1')
        $quem.IncludeOption = 'EndCertOnly'
        $cms.ComputeSignature($quem, $true)
        [IO.File]::WriteAllBytes("$dir\PK.p7", $cms.Encode())
    } finally { $rsa.Dispose() }
}

function Test-Admin {
    # Pelo papel, nao pelo nome: no Windows em portugues o grupo se chama Administradores.
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-Var($nome) { try { [byte[]](Get-SecureBootUEFI -Name $nome).Bytes } catch { $null } }

function Get-VolumesProtegidos {
    @(Get-CimInstance -Namespace root/cimv2/Security/MicrosoftVolumeEncryption -ClassName Win32_EncryptableVolume -ErrorAction SilentlyContinue | Where-Object ProtectionStatus -ne 0)
}

# Mudar chaves ou BIOS faz o BitLocker pedir a chave de recuperacao; suspende por 2 boots.
function Suspend-Criptografia {
    foreach ($v in Get-VolumesProtegidos) {
        if ($v.ProtectionStatus -eq 2) { throw "A unidade $($v.DriveLetter) está bloqueada pelo BitLocker. Tenha a chave de recuperação antes de continuar." }
        $r = Invoke-CimMethod -InputObject $v -MethodName DisableKeyProtectors -Arguments @{ DisableCount = [uint32]2 }
        if ($r.ReturnValue -ne 0) { throw "Não consegui suspender o BitLocker em $($v.DriveLetter)." }
        "BitLocker suspenso em $($v.DriveLetter) pelos próximos 2 boots."
    }
}

# Os arquivos da Microsoft que vao para a placa, conferidos na hora: na versao em pasta, alguem poderia ter trocado um deles. Mudou com atualizar_chaves.ps1? Troque aqui tambem.
$HashOficial = @{ db = '82569E1D45FF5FD40AB861E562113421410649E436F6BB0B6445310CF7A8C018'; dbx = '7FBF186E4D045556ED92F449234606943006A105D11D078B9271A794225FD338'; KEK = 'CC3A5DBC7B3AEC3B60C0DA33510BF93F402479BBF445DC360E6111AFA70C6342'; PK = '485ACA0CB5F875572C905E6F19EC0A249CF438B005A3E27257AC4BD3F56777BD' }
function Get-HashBytes([byte[]]$b) { $h = [Security.Cryptography.SHA256]::Create(); try { [BitConverter]::ToString($h.ComputeHash($b)).Replace('-', '') } finally { $h.Dispose() } }
function Read-ChaveOficial([string]$nome) { $b = Read-Bytes "chaves/$nome.bin"; if ((Get-HashBytes $b) -ne $HashOficial[$nome]) { throw "O arquivo da chave $nome não é o original da Microsoft. Nada foi gravado." }; , $b }
# O que ficou diferente do esperado depois de gravar. Vazio = tudo certo.
function Get-ProblemasChaves($of, [byte[]]$pk) {
    $tem = @(Get-EslCerts (Get-Var PK) | ForEach-Object Thumbprint); if (-not $tem -or "$tem" -ne "$(@(Get-EslCerts $pk | ForEach-Object Thumbprint))") { 'PK' }
    foreach ($n in 'KEK', 'db') { $f = @(Get-CertsFaltando $of[$n] (Get-Var $n)); if ($f) { "$n ($($f -join ', '))" } }
}
# As mensagens saem pelo pipeline; o painel mostra no registro. $propria: pergunta se pode criar uma PK so da placa; sem ela, nao cria.
function Install-Chaves($pasta, [scriptblock]$propria) {
    if (-not $PermiteGravar) { throw 'Esta versão só faz diagnóstico.' }
    $of = @{}; foreach ($n in 'db', 'dbx', 'KEK', 'PK') { $of[$n] = Read-ChaveOficial $n }
    foreach ($n in 'PK', 'KEK', 'db', 'dbx') { $b = Get-Var $n; if ($b) { [IO.File]::WriteAllBytes("$pasta\antes_$n.bin", $b) } }
    if ((Get-SecureBootUEFI -Name SetupMode).Bytes[0] -ne 1 -or (Get-Var PK)) { throw 'A placa saiu do Setup Mode. Nada foi gravado.' }
    $hora = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
    $null = Set-SecureBootUEFI -Name db -Content $of.db -Time $hora
    try { $null = Set-SecureBootUEFI -Name dbx -Content $of.dbx -Time $hora }
    catch { "AVISO: a placa recusou a dbx (pode faltar espaço na NVRAM): $($_.Exception.Message)" }
    $null = Set-SecureBootUEFI -Name KEK -Content $of.KEK -Time $hora
    # Confere antes da PK: depois dela a placa sai do Setup Mode.
    if ((Get-CertsFaltando $of.db (Get-Var db)) -or (Get-CertsFaltando $of.KEK (Get-Var KEK))) {
        throw 'A placa não guardou db/KEK completas. A PK NÃO foi gravada; a placa continua em Setup Mode.'
    }
    $pk = $of.PK
    try {
        $null = Set-SecureBootUEFI -Name PK -Content $of.PK -Time $hora
        'PK oficial da Microsoft aceita.'
    } catch {
        if (-not $propria -or -not (& $propria)) { throw 'A placa recusou a chave principal da Microsoft. A PK NÃO foi gravada; a placa continua em Setup Mode.' }
        'A placa exige PK assinada. Gerando uma PK única para ela...'
        New-PkAssinada $pasta $hora
        $null = Set-SecureBootUEFI -Name PK -ContentFilePath "$pasta\PK.bin" -SignedFilePath "$pasta\PK.p7" -Time $hora; $pk = [IO.File]::ReadAllBytes("$pasta\PK.bin")
    }
    if (-not (Get-Var PK)) { throw 'A PK não ficou gravada.' }
    $ruim = @(Get-ProblemasChaves $of $pk); if ($ruim) { throw "A conferência final achou diferença em: $($ruim -join '; '). Não ligue o Secure Boot. Na BIOS, apague as chaves e tente de novo." }
    if ((Get-SecureBootUEFI -Name SetupMode).Bytes[0] -ne 0) { 'AVISO: a placa ainda informa Setup Mode. Reinicie e confira de novo na Área da empresa antes de ligar o Secure Boot.' }
}

# --- Restos de versoes antigas ---
# Saiu algum arquivo de "programa"? Acrescente aqui, e ele e apagado na proxima atualizacao.
$Aposentados = 'textos.json', 'testar_kit.ps1', 'mock_nvram_b450_chinesa.txt', 'extrair_mapa.py', 'iniciar.cs', 'iniciar.manifest', 'icone.ico', 'icone_teste.ico'
# Chamada so depois que a versao nova abriu e leu o PC. Antes disso, a anterior ainda pode ser precisa.
function Remove-Restos([string]$raiz, [string]$kit) {
    $velha = "$raiz\versao_anterior"
    if (Test-Path -LiteralPath "$raiz\$NomePerfil0.exe") { Remove-Item -LiteralPath "$raiz\$NomeAntigo.exe" -Force -ErrorAction SilentlyContinue }   # aberto agora, fica preso: sai na proxima vez
    if (Test-Path -LiteralPath "$velha\painel.ps1") {
        # ate a 0.20, tudo ficava solto na raiz. Sai so o que os pacotes antigos puseram la, nome por nome (restos.txt).
        if ($raiz -eq $kit -or -not (Test-Path -LiteralPath "$kit\config.json")) { return }
        $nomes = @([IO.File]::ReadAllLines("$kit\restos.txt") | Where-Object { $_ } | ForEach-Object { $_.Replace('/', '\') }) + 'config.json'
        foreach ($n in $nomes) { Remove-Item -LiteralPath "$raiz\$n" -Force -ErrorAction SilentlyContinue }
        foreach ($n in $nomes | Where-Object { $_ -match '\\' } | ForEach-Object { $_.Split('\')[0] } | Select-Object -Unique) { Remove-PastasVazias "$raiz\$n" }
        if (Test-Path -LiteralPath "$raiz\logs\atualizacao.txt") { $null = New-Item -ItemType Directory -Force "$kit\logs"; Move-Item -LiteralPath "$raiz\logs\atualizacao.txt" "$kit\logs" -Force -ErrorAction SilentlyContinue; Remove-PastasVazias "$raiz\logs" }
        if ($nomes | Where-Object { Test-Path -LiteralPath "$raiz\$_" }) { return }   # OneDrive segurou algum: a anterior fica, e a proxima abertura tenta de novo
    } elseif (-not (Test-Path -LiteralPath "$velha\programa\painel.ps1")) { return }   # nao houve troca completa: nao mexe em nada
    foreach ($n in $Aposentados) { Remove-Item -LiteralPath "$kit\$n" -Force -ErrorAction SilentlyContinue }
    Remove-Item -LiteralPath $velha -Recurse -Force -ErrorAction SilentlyContinue
}

# --- Sons: cada estilo e uma pasta em sons\ ---
$EstilosSom = [ordered]@{ suave = 'Suave', 'Madeira macia, com um leve eco.'; cristal = 'Cristal', 'Sino de vidro, mais claro.'; discreto = 'Discreto', 'Só um toque curto e seco.'
    bambu = 'Bambu', 'Tubo oco, ar e madeira leve.'; chuva = 'Chuva', 'Gota em folha molhada.'; oficina = 'Oficina', 'Ferramenta pousando na bancada.'; noite = 'Noite', 'Sopro oco e calmo.'; papel = 'Papel', 'Página grossa virando.' }

# --- Ordem dos cartoes ---
$OrdemPadrao = 'jogos', 'xmp', 'virtual', 'cftv'
# O texto salvo pode ter sido editado a mao: fica o que existe, sem repetir, e o que faltar entra no fim.
function Get-Ordem([string]$salva) { @(@("$salva" -split ',' | ForEach-Object { $_.Trim() }) + $OrdemPadrao | Where-Object { $_ -in $OrdemPadrao } | Select-Object -Unique) }
# Troca com o vizinho visivel; pular um cartao oculto pareceria que nada aconteceu.
function Move-Cartao([string[]]$ordem, [string]$qual, [int]$passo, [string[]]$ocultos) {
    $ver = @($ordem | Where-Object { $_ -notin $ocultos }); $i = [Array]::IndexOf($ver, $qual); $j = $i + $passo
    if ($i -lt 0 -or $j -lt 0 -or $j -ge $ver.Count) { return $ordem }
    $a = [Array]::IndexOf($ordem, $qual); $b = [Array]::IndexOf($ordem, $ver[$j]); $nova = [string[]]$ordem.Clone(); $nova[$a] = $ordem[$b]; $nova[$b] = $ordem[$a]; $nova
}
# "Gigabyte Technology Co., Ltd. B550M" vira "Gigabyte B550M". So para o titulo: relatorio e mapas usam o nome completo.
function Get-NomeCurto([string]$nome) {
    $n = $nome -replace '(?i)^Gigabyte Technology', 'Gigabyte' -replace '(?i)^ASUSTeK( COMPUTER)?', 'ASUS' -replace '(?i)^Micro-Star( International)?', 'MSI' -replace '(?i)^Hewlett-Packard', 'HP'
    ($n -replace '(?i)[,\s]+(co|ltd|inc|corp|corporation|limited)\b[.,]*(?=\s|$)', '').Trim()
}

# --- Pasta dos dados: a pessoa escolhe o lugar, e ali o programa cria uma pasta so dele ---
$NomePastaDados = 'Darzek'
$GruposDados = 'backups', 'relatorios', 'logs', 'fundos', 'telinhas'
# Lugar escolhido > pasta do programa dentro dele. Quem escolher a propria pasta de antes nao ganha uma dentro da outra.
function Get-PastaEscolhida([string]$lugar, [string]$nome = $NomePastaDados) { $l = $lugar.TrimEnd('\'); if ((Split-Path $l -Leaf) -in $nome, $nome.Replace($NomePerfil0, $NomeAntigo)) { $l } else { "$l\$nome" } }
function Test-PastaNuvem([string]$pasta) { [bool](@($env:OneDrive, $env:OneDriveConsumer, $env:OneDriveCommercial) | Where-Object { $_ -and "$pasta\".StartsWith("$($_.TrimEnd('\'))\", [StringComparison]::OrdinalIgnoreCase) }) }
# $true se der para criar e apagar um arquivo ali.
function Test-PastaServe([string]$pasta) {
    try { $null = New-Item -ItemType Directory -Force $pasta -ErrorAction Stop; $t = "$pasta\teste_$([Guid]::NewGuid().ToString('N')).tmp"; [IO.File]::WriteAllText($t, 'x'); Remove-Item -LiteralPath $t -Force -ErrorAction Stop; $true } catch { $false }
}
# Codigo da placa: fica em placa.txt, para a pasta poder ter nome normal e ate ser renomeada. Ate a 0.18, vinha no nome.
function Read-IdPlaca([string]$pasta) {
    $m = if (Test-Path -LiteralPath "$pasta\placa.txt") { [regex]::Match([IO.File]::ReadAllText("$pasta\placa.txt"), '(?m)^([0-9A-F]{12})\s*$') } else { [regex]::Match((Split-Path $pasta -Leaf), '_([0-9A-F]{12})$') }
    $m.Groups[1].Value
}
function Find-PastaPlaca([string]$onde, [string]$id) { Get-ChildItem -LiteralPath $onde -Directory -ErrorAction SilentlyContinue | Where-Object { -not $_.LinkType -and (Read-IdPlaca $_.FullName) -eq $id } | Select-Object -First 1 | ForEach-Object FullName }
# O mesmo nome pode ser de outro PC com placa igual: nesse caso, ganha um numero.
function Get-PastaLivre([string]$onde, [string]$nome, [string]$id) {
    $i = 1; $p = "$onde\$nome"; while ((Test-Path -LiteralPath $p) -and (Read-IdPlaca $p) -ne $id) { $i++; $p = "$onde\$nome ($i)" }; $p
}
function Get-NomeLimpo([string]$nome) { ($nome -replace '[\\/:*?"<>|\x00-\x1f]', ' ' -replace '\s+', ' ').Trim(' ', '.') }

# Leva tudo para outra pasta: copia, confere cada arquivo e so entao apaga a origem. Falhou no meio, a origem continua inteira.
# $gravar roda entre a copia e a limpeza: e quando o programa passa a usar a pasta nova.
# Algum pedaco do caminho, de $base para dentro, leva a outro lugar? Rodando como administrador, isso poria ou tiraria arquivo de onde a pessoa nem poderia mexer.
function Test-Desvio([string]$base, [string]$caminho = $base) {
    for ($p = $caminho; $p.Length -ge $base.Length; $p = Split-Path $p) { if ((Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue).LinkType) { return $true } }
    $false
}
function Move-MeusDados([string]$de, [string]$para, [scriptblock]$gravar) {
    $pares = New-Object Collections.ArrayList
    foreach ($g in $GruposDados) {
        if (-not (Test-Path -LiteralPath "$de\$g")) { continue }
        if ((Test-Desvio $de "$de\$g") -or (Test-Desvio $para "$para\$g")) { throw "Há um atalho de pasta em $g ($g). Tire esse atalho e tente de novo. Nada foi movido." }
        foreach ($i in Get-ChildItem -LiteralPath "$de\$g" -Force) {
            if ($g -eq 'logs' -and $i.Name -eq 'atualizacao.txt') { continue }   # e do atualizador, que escreve sempre na pasta do programa
            if ($i.LinkType) { throw "Há um atalho de pasta em $g ($($i.Name)). Tire esse atalho e tente de novo. Nada foi movido." }
            $id = if ($g -eq 'backups' -and $i.PSIsContainer) { Read-IdPlaca $i.FullName }
            $alvo = if ($id) { $ja = Find-PastaPlaca "$para\$g" $id; if ($ja) { $ja } else { Get-PastaLivre "$para\$g" $i.Name $id } } else { "$para\$g\$($i.Name)" }
            if (-not $i.PSIsContainer) { $null = $pares.Add(@($i.FullName, $alvo)); continue }
            $dentro = @(Get-ChildItem -LiteralPath $i.FullName -Recurse -Force); if ($dentro | Where-Object LinkType) { throw "Há um atalho de pasta em $g ($($i.Name)). Tire esse atalho e tente de novo. Nada foi movido." }
            foreach ($f in $dentro | Where-Object { -not $_.PSIsContainer }) { $null = $pares.Add(@($f.FullName, "$alvo$($f.FullName.Substring($i.FullName.Length))")) }
        }
    }
    foreach ($p in $pares) {
        $h = (Get-FileHash -LiteralPath $p[0]).Hash; $destino = $p[1]; $n = 1
        # ja existe outro arquivo com esse nome: os dois ficam
        while ((Test-Path -LiteralPath $destino) -and (Get-FileHash -LiteralPath $destino).Hash -ne $h) { $n++; $destino = "$(Split-Path $p[1])\$([IO.Path]::GetFileNameWithoutExtension($p[1])) ($n)$([IO.Path]::GetExtension($p[1]))" }
        if (Test-Desvio $para $destino) { throw "Há um atalho de pasta em $(Split-Path (Split-Path $destino) -Leaf) ($(Split-Path $destino -Leaf)). Tire esse atalho e tente de novo. Nada foi movido." }
        if (-not (Test-Path -LiteralPath $destino)) { $null = New-Item -ItemType Directory -Force (Split-Path $destino); Copy-Item -LiteralPath $p[0] $destino }
        if ((Get-FileHash -LiteralPath $destino).Hash -ne $h) { throw 'Uma cópia não ficou igual ao original. Nada foi apagado, e a pasta antiga continua valendo.' }
    }
    if ($gravar) { & $gravar }
    foreach ($p in $pares) { Remove-Item -LiteralPath $p[0] -Force -ErrorAction SilentlyContinue }
    foreach ($g in $GruposDados) { Remove-PastasVazias "$de\$g" }
}
function Remove-PastasVazias([string]$raiz) {
    if (-not (Test-Path -LiteralPath $raiz)) { return }
    foreach ($d in @(Get-ChildItem -LiteralPath $raiz -Directory -Recurse -Force | Where-Object { -not $_.LinkType } | Sort-Object { $_.FullName.Length } -Descending | ForEach-Object FullName) + $raiz) {
        if (-not (Get-ChildItem -LiteralPath $d -Force)) { Remove-Item -LiteralPath $d -Force -ErrorAction SilentlyContinue }
    }
}

# --- Dados da pessoa ---
# So entra aqui arquivo com o nome que o proprio programa cria. O que a pessoa guardou na pasta fica.
# $pasta = programa (config.json e registro da atualizacao); $onde = pasta dos dados.
function Get-MeusDados([string]$pasta, [string]$onde = $pasta) {
    # sem curinga no caminho: colchete no nome da pasta faria a busca voltar vazia. Atalho para fora da pasta nao entra.
    $ver = { param($local, $nome, [switch]$Pastas) @(Get-ChildItem -LiteralPath $local -Directory:$Pastas -File:(-not $Pastas) -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $nome -and -not $_.LinkType }) }
    $placas = @(& $ver "$onde\backups" '.' -Pastas | Where-Object { Read-IdPlaca $_.FullName }); $duas = @($pasta, $onde | Select-Object -Unique)
    # backup = pasta com ponto.json, tenha o nome que tiver; ate a 0.18, ficavam dentro de "pontos"
    $pontos = { param($p) foreach ($l in $p, "$p\pontos") { & $ver $l '.' -Pastas | Where-Object { Test-Path -LiteralPath "$($_.FullName)\ponto.json" } } }
    foreach ($g in @(
            @{ Id = 'registros'; Itens = @($duas | ForEach-Object { & $ver "$_\logs" '^(painel_\d{8}_\d{6}_\d+|atualizacao)( \(\d+\))?\.txt$' }) }
            @{ Id = 'relatorios'; Itens = & $ver "$onde\relatorios" '^(diagnostico|nerd)_\d{8}_\d{6}(_opcoes)?( \(\d+\))?\.txt$' }
            @{ Id = 'fundos'; Itens = & $ver "$onde\fundos" '^(aneis|ondas|radar|estrelas)\.mp4$' }
            @{ Id = 'telinhas'; Itens = @(& $ver "$onde\telinhas" '^[0-9a-f]{12}\.json$') + @(& $ver "$onde\telinhas\imagens" '^[0-9a-f]{16}\.(png|jpg|gif)$') }
            @{ Id = 'pecas'; Itens = @(& $ver "$onde\backups" '^inventario_[0-9A-F]{12}( \(\d+\))?\.json$') + @($placas | ForEach-Object { & $ver $_.FullName '^revisao( \(\d+\))?\.txt$' }) }
            @{ Id = 'preferencias'; Itens = & $ver $pasta '^config\.json$' }
            @{ Id = 'backups'; Itens = @($placas | ForEach-Object { & $pontos $_.FullName; & $ver $_.FullName '^tentativa\.json$' }) })) { [pscustomobject]@{ Id = $g.Id; Itens = @($g.Itens); Quantos = @($g.Itens).Count } }
}
# Copia os videos prontos para a pasta da pessoa e devolve o caminho.
function Salvar-Fundos([string]$onde) {
    $null = New-Item -ItemType Directory -Force "$onde\fundos"
    foreach ($f in Get-Recursos 'fundos') { [IO.File]::WriteAllBytes("$onde\$($f.Replace('/', '\'))", (Read-Bytes $f)) }
    "$onde\fundos"
}
# Devolve o que nao deu para apagar.
function Remove-MeusDados([string]$pasta, [string[]]$quais, [string]$onde = $pasta) {
    foreach ($g in Get-MeusDados $pasta $onde | Where-Object { $_.Id -in $quais }) {
        # o modo de teste e do programa, nao da pessoa: continua como estava
        $fica = if ($g.Id -eq 'preferencias' -and $g.Itens) { try { [IO.File]::ReadAllText($g.Itens[0].FullName) | ConvertFrom-Json | Select-Object modo_teste, fonte_teste } catch { } }
        foreach ($i in $g.Itens) { try { Remove-Item -LiteralPath $i.FullName -Recurse -Force -ErrorAction Stop } catch { $i.Name } }
        if ($fica.modo_teste) { [IO.File]::WriteAllText("$pasta\config.json", ($fica | ConvertTo-Json)) }
    }
    # pasta de placa em que so sobrou o codigo dela some; as outras, so vazias
    foreach ($p in Get-ChildItem -LiteralPath "$onde\backups" -Directory -ErrorAction SilentlyContinue | Where-Object { -not $_.LinkType -and (Read-IdPlaca $_.FullName) }) {
        Remove-PastasVazias "$($p.FullName)\pontos"; $s = @(Get-ChildItem -LiteralPath $p.FullName -Force -ErrorAction SilentlyContinue)
        if ($s.Count -eq 1 -and $s[0].Name -eq 'placa.txt') { Remove-Item -LiteralPath $s[0].FullName -Force -ErrorAction SilentlyContinue }
        if (-not (Get-ChildItem -LiteralPath $p.FullName -Force)) { Remove-Item -LiteralPath $p.FullName -Force -ErrorAction SilentlyContinue }
    }
    $vazias = @($pasta, $onde | Select-Object -Unique | ForEach-Object { "$_\backups"; "$_\relatorios"; "$_\logs" }) + "$onde\fundos" + "$onde\telinhas\imagens" + "$onde\telinhas" + @(if ($onde -ne $pasta) { $onde })
    foreach ($v in $vazias) { if ((Test-Path -LiteralPath $v) -and -not (Get-ChildItem -LiteralPath $v -Force)) { Remove-Item -LiteralPath $v -Force -ErrorAction SilentlyContinue } }
}
# Os registros nao crescem para sempre: ficam os das ultimas aberturas.
$MaxRegistros = 30
function Limit-Registros([string]$pasta, [int]$max = $MaxRegistros, [string]$onde = $pasta) {
    (Get-MeusDados $pasta $onde | Where-Object Id -eq 'registros').Itens | Where-Object Name -like 'painel_*' | Sort-Object Name -Descending | Select-Object -Skip $max | Remove-Item -Force -ErrorAction SilentlyContinue
}

# --- Pasta alteravel por outras contas ---
# O programa roda como administrador: quem consegue trocar um arquivo dele ganha esse poder.
function Test-PastaAberta([string]$pasta) {
    $eu = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    # sistema, administradores, dono/criador e instalador do Windows ja mandam no PC
    $ok = $eu, 'S-1-5-18', 'S-1-5-32-544', 'S-1-3-0', 'S-1-3-4', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'
    $escreve = [Security.AccessControl.FileSystemRights]'WriteData, AppendData, Delete, DeleteSubdirectoriesAndFiles, ChangePermissions, TakeOwnership'
    foreach ($a in $pasta, "$pasta\painel.ps1", "$pasta\EXECUTAR_BIOS_TUNER.bat", $(if ($NoExe) { [Tuner.Exe]::Arquivo } else { "$pasta\Darzek.exe" })) {
        if (-not (Test-Path -LiteralPath $a)) { continue }
        try { $regras = (Get-Acl -LiteralPath $a -ErrorAction Stop).GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]) } catch { continue }   # sem conseguir ler, nao acusa
        foreach ($r in $regras) { if ("$($r.AccessControlType)" -eq 'Allow' -and $r.IdentityReference.Value -notin $ok -and ([int]$r.FileSystemRights -band [int]$escreve)) { return $true } }
    }
    $false
}

# Para guardar um caminho em arquivo sem escrever o nome da pessoa. Na tela aparece o caminho de verdade.
function Get-CaminhoCurto([string]$p) { if ($env:USERPROFILE -and $p.StartsWith("$env:USERPROFILE\", [StringComparison]::OrdinalIgnoreCase)) { "%USERPROFILE%$($p.Substring($env:USERPROFILE.Length))" } else { $p } }
# Quantos canais de memoria estao em uso, pelo nome que a placa da aos slots. 0 = o nome nao diz.
function Get-Canais($pentes) {
    $c = @($pentes | ForEach-Object { $m = [regex]::Match("$($_.DeviceLocator) $($_.BankLabel)", '(?i)channel[ _-]?([A-H])\b|DIMM[ _-]?([A-H])\d?\b'); if ($m.Success) { "$($m.Groups[1].Value)$($m.Groups[2].Value)".ToUpper() } })
    if ($c.Count -and $c.Count -eq @($pentes).Count) { @($c | Select-Object -Unique).Count } else { 0 }
}
