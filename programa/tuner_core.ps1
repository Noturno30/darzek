# Le as opcoes da BIOS pelo Windows, com um mapa da placa, e define os perfis do painel.
. "$PSScriptRoot\funcoes.ps1"
. "$PSScriptRoot\componentes.ps1"
. "$PSScriptRoot\backup.ps1"
. "$PSScriptRoot\nerd.ps1"
. "$PSScriptRoot\resolvedor.ps1"
. "$PSScriptRoot\guias.ps1"
. "$PSScriptRoot\saude.ps1"
. "$PSScriptRoot\perfis.ps1"
. "$PSScriptRoot\telinhas.ps1"
. "$PSScriptRoot\sozinha.ps1"
. "$PSScriptRoot\empresa.ps1"
. "$PSScriptRoot\upgrade.ps1"
. "$PSScriptRoot\pacotes.ps1"
$Versao = '0.75 (beta)'
$PermiteGravar = $false   # so o painel em modo de teste liga; sem isso nenhuma funcao grava na placa
$Repositorio = 'Noturno30/darzek'   # onde o botao de atualizacao procura versoes novas
$Latin1 = [Text.Encoding]::GetEncoding(28591)   # codificacao da BIOS simulada (mock)

# nomes = como as fabricantes chamam a opcao; alvo = texto da escolha desejada.
$Regras = [ordered]@{
    csm        = @{ titulo = 'CSM desligado'; nomes = '^(CSM|CSM Support|Launch CSM|Compatibility Support Module|CSM Configuration Support)$'; alvo = '^(Disabled?|Never)$' }
    seguranca  = @{ titulo = 'Suporte a TPM'; nomes = '^Security Device Support$'; alvo = '^Enabled?$' }
    tpm        = @{ titulo = 'TPM 2.0 do processador'; nomes = '^(TPM Device Selection|AMD fTPM (switch|configuration)|AMD CPU fTPM|fTPM|Firmware TPM|Intel Platform Trust Technology( \(PTT\))?|Intel PTT|PTT)$'; alvo = '^(AMD CPU fTPM|Firmware TPM|fTPM|Intel PTT|PTT|Enable Firmware TPM|Enabled?)$' }
    above4g    = @{ titulo = 'Above 4G Decoding'; nomes = '^Above 4G (Decoding|Memory.*)$'; alvo = '^Enabled?$' }
    rebar      = @{ titulo = 'Resizable BAR'; nomes = '^(Re-?Size(able)? BAR( Support)?|Resizable BAR( Support)?)$'; alvo = '^(Auto|Enabled?)$' }
    secureboot = @{ titulo = 'Secure Boot'; nomes = '^(Secure Boot|Secure Boot Enable|Secure Boot Control|Attempt Secure Boot)$'; alvo = '^Enabled?$' }
    xmp        = @{ titulo = 'XMP / DOCP'; unico = $true; nomes = '^((Load )?XMP( Settings?| Mode| Profile)?|A-?XMP( Mode)?|D\.?O\.?C\.?P\.?|EXPO|Extreme Memory Profile.*|Memory Profile)$'; alvo = '^((XMP |DOCP |D\.O\.C\.P\.? |EXPO |XMP2\.0 )?Profile ?1\b.*|Enabled?)$' }
    # basta = uma ja certa resolve. A Gigabyte mostra AC BACK e deixa escondida a da AMD, que fica sempre em Disabled.
    acloss     = @{ basta = $true; titulo = 'Religar após queda de energia'; nomes = '^(Restore (on )?AC Power Loss|AC Power Loss|State After G3|AC Back|After Power Loss|PWRON After PWR-Fail|Restore After AC Power Loss|AC Loss Control)$'; alvo = '^(Power On|Always On|S0 State|On)$' }
    erp        = @{ titulo = 'ErP / Deep Sleep desligado'; nomes = '^(ErP|ErP Ready|ErP Support|Deep Sleep|Deep Sx|EuP Ready)$'; alvo = '^Disabled?$' }
    wol        = @{ titulo = 'Wake-on-LAN'; nomes = '^(Wake[- ]on[- ]LAN( Enable| Support)?|Power On By PCI-?E.*|PCIE Devices Power On|Resume By LAN)$'; alvo = '^Enabled?$' }
    svm        = @{ titulo = 'Virtualização (SVM / VT-x)'; nomes = '^(SVM Mode|SVM|SVM Support|Intel (\(VMX\) )?Virtualization Technology|VMX|VT-x)$'; alvo = '^Enabled?$' }
    iommu      = @{ titulo = 'IOMMU / VT-d'; nomes = '^(IOMMU|VT-d|Intel VT for Directed I/O( \(VT-d\))?)$'; alvo = '^Enabled?$' }
}
$Perfis = [ordered]@{
    jogos  = 'csm', 'seguranca', 'tpm', 'above4g', 'rebar', 'secureboot'
    xmp    = @('xmp')
    cftv   = 'acloss', 'erp', 'wol'
    virtual = 'svm', 'iommu'
}

function ConvertFrom-ListaBios([string[]]$linhas) {
    $q = $null; $emOpcoes = $false
    for ($i = 0; $i -lt $linhas.Count; $i++) {
        $l = $linhas[$i]
        if ($l -match '^Setup Question\s*=\s*(.*?)\s*$') {
            if ($q) { $q }
            $q = [pscustomobject]@{ Nome = $Matches[1]; Opcoes = @() }; $emOpcoes = $false; continue
        }
        if (-not $q) { continue }
        if ($l -match '^Options\s*=') { $emOpcoes = $true }
        if ($emOpcoes) {
            if ($l -match '^(?:Options\s*=)?\s*(\*?)\s*\[([0-9A-Fa-f]+)\](.*?)\s*(?://.*)?$') {
                $q.Opcoes += [pscustomobject]@{ Linha = $i; Ativa = $Matches[1] -eq '*'; Codigo = $Matches[2]; Texto = $Matches[3].Trim() }
            } else { $emOpcoes = $false }
        }
    }
    if ($q) { $q }
}

# Situacao de uma regra: Ativo, Disponivel, Ambiguo ou Ausente; Mudancas = o que trocar.
function Get-Situacao($perguntas, [string]$regra) {
    $r = $Regras[$regra]
    if (-not $r.nomes) { throw "Regra desconhecida: $regra" }
    $ok = 0
    $mud = @(foreach ($q in $perguntas) {
            if ($q.Nome -notmatch $r.nomes) { continue }
            $de = @($q.Opcoes | Where-Object Ativa); $para = $q.Opcoes | Where-Object { $_.Texto -match $r.alvo } | Select-Object -First 1
            if ($de.Count -ne 1 -or -not $para) { continue }
            if ($de[0].Texto -match $r.alvo) { $ok++; continue }
            [pscustomobject]@{ Titulo = $r.titulo; Nome = $q.Nome; De = $de[0]; Para = $para; Pergunta = $q }
        })
    $estado = if ($r.unico -and $mud.Count + $ok -gt 1) { 'Ambiguo' } elseif ($mud) { 'Disponivel' } elseif ($ok) { 'Ativo' } else { 'Ausente' }
    if ($r.basta -and $ok) { $estado = 'Ativo'; $mud = @() }
    if ($estado -eq 'Ambiguo') { $mud = @() }
    [pscustomobject]@{ Regra = $regra; Titulo = $r.titulo; Estado = $estado; Mudancas = $mud }
}

# Velocidade anunciada, deduzida do codigo da peca. $null = nao deu para saber.
# So vale enquanto nao houver leitura do SPD (componentes.ps1).
function Get-VelocidadeAnunciada([string]$peca) {
    if ($peca -match '(?i)^A[DX][45][US](\d{4})') { return [int]$Matches[1] }                  # ADATA AX4U320038G16A
    if ($peca -match '(?i)^(?:KF|HX)[345](\d\d)[CS]|^BL\d+G(\d\d)C') {                         # Kingston KF432C16, Crucial BL8G32C16
        $x = [int]"$($Matches[1])$($Matches[2])"; $exato = @{ 21 = 2133; 26 = 2666; 29 = 2933; 37 = 3733 }
        return $(if ($exato[$x]) { $exato[$x] } else { $x * 100 })
    }
    if ($peca -match '(?<!\d)(2133|2400|2666|2800|2933|3000|3200|3333|3466|3600|3733|3800|4000|4133|4266|4400|4600|4800|5200|5600|6000|6200|6400|6600|6800|7200|7600|8000)(?!\d)') { return [int]$Matches[1] }
}

# Dois pentes no primeiro slot de cada canal, numa placa de 4 slots (A1+B1). O recomendado costuma ser A2+B2.
function Test-SlotsRuins($pentes, $slots) {
    $p = @($pentes); $slots -eq 4 -and $p.Count -eq 2 -and -not ($p | Where-Object { "$($_.DeviceLocator)" -notmatch '(?i)(^DIMM ?0$|[AB]_?1$|[AB]-DIMM_?0$)' })
}

# Onde esta cada pente: A1, A2, B1, B2. Vazio se a placa nao diz de um jeito conhecido.
function Get-Slots($pentes) {
    $l = @(foreach ($p in $pentes) {
            $d = "$($p.DeviceLocator)"; $t = "$d $($p.BankLabel)"
            $c = if ($t -match '(?i)controller ?([01])') { 'AB'[[int]$Matches[1]] } elseif ($t -match '(?i)channel[ _-]?([AB])\b|channel([AB])-|DIMM[ _-]?([AB])[ _-]?\d|^([AB])[ _-]?\d') { "$($Matches[1])$($Matches[2])$($Matches[3])$($Matches[4])".ToUpper() }
            $n = if ($d -match '(?i)DIMM[ _-]?[AB][ _-]?([12])\b|^[AB][ _-]?([12])\b') { [int]"$($Matches[1])$($Matches[2])" } elseif ($d -match '(?i)DIMM[ _-]?([01])$') { [int]$Matches[1] + 1 }
            if ($c -and $n) { "$c$n" } })
    if ($l.Count -eq @($pentes).Count -and @($l | Select-Object -Unique).Count -eq $l.Count) { $l | Sort-Object }
}
$NumeroSlot = @{ A1 = 1; A2 = 2; B1 = 3; B2 = 4 }   # contando do processador; e a ordem mais comum
function Get-TextoSlots($l) { $n = @($l | ForEach-Object { $NumeroSlot[$_] }); if ($n.Count -gt 1) { "$($n[0..($n.Count - 2)] -join ', ') $(T 'e') $($n[-1])" } else { "$n" } }
# ok, info (funciona, mas ha lugar melhor) ou muda (os dois no mesmo canal). $null = placa sem 4 slots ou sem como saber.
# Melhor e Lista sao nomes de slot; quem mostra passa por Get-TextoSlots, no idioma da hora
function Get-SituacaoSlots($l, [int]$total) {
    $l = @($l | Where-Object { $_ }); if ($total -ne 4 -or -not $l.Count) { return }
    $canais = @($l | ForEach-Object { $_[0] } | Select-Object -Unique).Count
    $par = 'A2', 'B2'; $e = 'ok'; $r = @()
    switch ($l.Count) {
        1 { if ($l[0] -ne 'A2') { $e = 'info'; $r = @('A2') } }
        2 { if ($canais -eq 1) { $e = 'muda'; $r = $par } elseif (($l -join ',') -ne 'A2,B2') { $e = 'info'; $r = $par } }
        3 { $e = 'info' }
    }
    [pscustomobject]@{ Estado = $e; Melhor = $r; Quantos = $l.Count; Lista = $l }
}

# Nome para mostrar. A revisao so entra se a fabricante preencheu de verdade ("x.x" e "Default string" sao enfeite).
function Get-NomePlaca($b) {
    $v = "$($b.Version)".Trim() -replace '(?i)^rev\.? ?', ''
    "$($b.Manufacturer) $($b.Product)".Trim() + $(if ($v -match '^\d+\.\d+\w*$') { " rev. $v" })
}

# O XMP pode estar marcado na BIOS e nao ter entrado. A folga cobre arredondamento (3200 x 3199).
function Test-MemoriaAbaixo($atual, $anunciada) { [bool]($atual -and $anunciada -and $atual -lt $anunciada - 20) }

# Decide o que o perfil faz. $ctx: Uefi, Gpt, SetupMode, Faltando, Tpm2, TemMotor.
function Get-Plano($perguntas, [string]$perfil, $ctx) {
    $p = [pscustomobject]@{ Bloqueio = $null; Chaves = $false; Mudancas = @(); Avisos = @() }
    if ($perfil -eq 'jogos') {
        if (-not $ctx.Uefi -or -not $ctx.Gpt) {
            $p.Bloqueio = 'Seu Windows está instalado no modo antigo (MBR/Legacy). Converta o disco para GPT antes de usar este perfil, senão o PC não dará boot.'; return $p
        }
        if ($ctx.SetupMode) { $p.Chaves = $true }
        elseif ($ctx.Faltando) {
            $p.Bloqueio = 'A placa já tem chaves, mas faltam certificados e elas estão travadas. Na BIOS, abra Secure Boot > Key Management, use "Reset To Setup Mode" e rode de novo.'; return $p
        }
        if (-not $ctx.TemMotor) { $p.Avisos += 'Placa sem mapa: só as chaves serão instaladas. CSM, TPM e Secure Boot precisam ser ajustados na BIOS.' }
    } elseif (-not $ctx.TemMotor) { $p.Bloqueio = 'Esta placa, com esta BIOS, ainda não tem mapa. Exporte o relatório e envie com o arquivo da BIOS.'; return $p }
    if ($perfil -eq 'xmp') { $p.Avisos += 'Se a memória não aguentar o XMP, o PC pode não ligar. A saída é limpar o CMOS (jumper ou bateria).' }
    foreach ($r in $Perfis[$perfil]) {
        if ($r -in 'tpm', 'seguranca' -and $ctx.Tpm2) { continue }   # trocar um TPM que ja funciona perde as chaves do BitLocker
        $s = Get-Situacao $perguntas $r
        if ($r -eq 'csm' -and $s.Mudancas) { $p.Avisos += 'Placa de vídeo muito antiga (sem UEFI/GOP) pode ficar sem imagem com o CSM desligado.' }
        $p.Mudancas += $s.Mudancas
        if ($r -eq 'xmp' -and $ctx.SemXmp) {
            $p.Mudancas = @(); $p.Avisos = @('Pelo menos um pente não tem perfil XMP gravado. Ligar o XMP não muda a velocidade dele.')
        } elseif ($r -eq 'xmp' -and $s.Estado -eq 'Ativo' -and (Test-MemoriaAbaixo $ctx.MemAtual $ctx.MemAnunciada)) {
            $alvo = if ($ctx.MemPerfil) { $ctx.MemPerfil } else { "$($ctx.MemAnunciada) MT/s e 1,35 V, comum em DDR4" }
            $p.Avisos = @("O XMP está ligado na BIOS, mas não entrou: a memória roda a $($ctx.MemAtual) e o anunciado é $($ctx.MemAnunciada) MT/s. Em geral a placa tentou, não ficou estável e voltou ao padrão.")
            $p.Avisos += 'Na BIOS, veja se o multiplicador da memória (System Memory Multiplier ou DRAM Frequency) está em Auto. Um valor fixo pode segurar a velocidade mesmo com o XMP ligado.'
            if ($ctx.SlotsRuins) { $p.Avisos += 'Os dois pentes parecem estar nos slots 1 e 3 (A1 e B1). Para dois pentes, o recomendado costuma ser 2 e 4 (A2 e B2), contando a partir do processador. Confira no manual e troque com o PC desligado da tomada.' }
            $p.Avisos += '1) Na BIOS, desligue o XMP, salve e deixe o Windows abrir.',
                "2) Volte à BIOS, ligue o Profile 1 e confira antes de salvar: $alvo.",
                $(if ($ctx.MemPerfil2) { "3) Se voltar ao padrão de novo, tente o Profile 2 ($($ctx.MemPerfil2) MT/s) e teste um pente por vez." } else { '3) Se voltar ao padrão de novo, teste um pente por vez e uma velocidade um degrau abaixo.' })
        }
        if ($s.Estado -eq 'Ausente' -and $ctx.TemMotor) { $p.Avisos += "$($s.Titulo): opção não encontrada nesta placa." }
        if ($s.Estado -eq 'Ambiguo') { $p.Avisos += "$($s.Titulo): há mais de uma opção parecida; por segurança, não vou mexer." }
    }
    $p
}

# --- Motor nativo: o proprio Windows le e grava as variaveis da BIOS, sem driver. ---
# O mapa (mapas\*.json, gerado por extrair_mapa.py) diz o que cada byte significa em UMA versao de BIOS.
if (-not ('FirmwareVar' -as [type])) { Add-Type -TypeDefinition (Read-Texto 'nativo.cs') }
$GuidSetup = 'EC87D643-EBA4-4BB5-A1E5-3F3E36B20DA9'
function Read-VarFw([string]$nome, [string]$guid) {
    $a = [uint32]0; $b = [FirmwareVar]::Ler($nome, $guid, [ref]$a)
    if ($null -ne $b) { [pscustomobject]@{ Nome = $nome; Guid = $guid; Atributos = $a; Bytes = $b } }
}
function Write-VarFw($v) { if (-not $PermiteGravar) { throw 'Esta versão só faz diagnóstico.' }; [FirmwareVar]::Gravar($v.Nome, $v.Guid, $v.Atributos, $v.Bytes) }
function Get-Valor([byte[]]$b, [int]$offset, [int]$n) { $x = [uint64]0; for ($i = $n - 1; $i -ge 0; $i--) { $x = $x * 256 + $b[$offset + $i] }; $x }

# Le as opcoes com o mapa desta placa + versao de BIOS. $null = nao ha mapa que sirva.
function Get-Nativo([string]$fabricante, [string]$produto, [string]$bios, [string]$data, [string]$pasta, [int]$romMb) {   # $pasta: so nos testes
    $generica = $fabricante -match $NomesGenericos -or $produto -match $NomesGenericos
    $mapas = if ($pasta) { Get-ChildItem -LiteralPath $pasta -Filter *.json -ErrorAction SilentlyContinue | ForEach-Object FullName } else { Get-Recursos 'mapas' }
    foreach ($arq in $mapas) {
        $m = $(if ($pasta) { [IO.File]::ReadAllText($arq) } else { Read-Texto $arq }) | ConvertFrom-Json
        if ($m.fabricante -cne $fabricante.Trim() -or $m.produto -cne $produto.Trim() -or $m.bios -cne $bios.Trim()) { continue }
        if ($m.data -and $m.data -ne $data) { continue }
        if ($m.rom_mb -and $romMb -and $m.rom_mb -ne $romMb) { continue }   # chip de outro tamanho = outra revisao da placa
        if ($generica -and -not $m.data) { continue }   # nome generico sem a data da BIOS nao identifica a placa
        $vars = @{}
        foreach ($p in $m.variaveis.PSObject.Properties) {
            $v = Read-VarFw $p.Name $p.Value.guid
            if ($v -and $v.Bytes.Length -eq $p.Value.tamanho) { $vars[$p.Name] = $v }
        }
        if (-not $vars.ContainsKey('Setup')) { continue }
        if ($generica -and $vars.Count -ne @($m.variaveis.PSObject.Properties).Count) { continue }   # e exige todas as variaveis, no tamanho exato
        $confere = $true; $ruins = @{}
        $perguntas = @(foreach ($q in $m.perguntas) {
                if (-not $vars.ContainsKey($q.var)) { continue }
                $atual = Get-Valor $vars[$q.var].Bytes $q.offset $q.bytes
                $ops = @(foreach ($o in $q.opcoes) { [pscustomobject]@{ Ativa = $o[0] -eq $atual; Codigo = $o[0]; Texto = $o[1] } })
                # Um unico valor fora da lista indica mapa de outra BIOS. Na Setup recusa o mapa inteiro; nas outras, a variavel toda.
                if (-not ($ops | Where-Object Ativa)) { if ($q.var -eq 'Setup') { $confere = $false; break } else { $ruins[$q.var] = 1; continue } }
                [pscustomobject]@{ Nome = $q.nome; Var = $q.var; Offset = $q.offset; Bytes = $q.bytes; Opcoes = $ops }
            })
        $perguntas = @($perguntas | Where-Object { -not $ruins[$_.Var] }); foreach ($r in $ruins.Keys) { $vars.Remove($r) }
        if ($generica -and $ruins.Count) { continue }
        if ($confere -and $perguntas) { return [pscustomobject]@{ Arquivo = Split-Path $arq -Leaf; Vars = $vars; Perguntas = $perguntas; Revisao = $m.revisao; Pagina = $m.pagina } }
    }
}

function Save-Nativo($nativo, [string]$arquivo) {
    $l = @($nativo.Vars.Values | ForEach-Object { [ordered]@{ Nome = $_.Nome; Guid = $_.Guid; Atributos = $_.Atributos; Dados = [Convert]::ToBase64String($_.Bytes) } })
    [IO.File]::WriteAllText($arquivo, (ConvertTo-Json $l))
}

# Grava e LE DE NOVO. Devolve $null se deu certo, ou o motivo.
function Set-VarConferida($v) {
    if (($v.Atributos -band 6) -ne 6) { return "$($v.Nome): a placa não permite acesso pelo Windows" }
    $erro = Write-VarFw $v
    $lido = Read-VarFw $v.Nome $v.Guid
    if ($erro) { return "$($v.Nome): a placa recusou a gravação (erro $erro)" }
    if (-not $lido -or [Convert]::ToBase64String($lido.Bytes) -ne [Convert]::ToBase64String($v.Bytes)) { return "$($v.Nome): o valor não ficou gravado" }
}

function Set-Nativo($mudancas) {
    foreach ($g in $mudancas | Group-Object { $_.Pergunta.Var }) {
        $antes = $S.Nativo.Vars[$g.Name]
        $v = Read-VarFw $antes.Nome $antes.Guid
        if (-not $v -or [Convert]::ToBase64String($v.Bytes) -ne [Convert]::ToBase64String($antes.Bytes)) { "$($g.Name): mudou desde a análise; analise de novo"; continue }
        foreach ($m in $g.Group) {
            $x = [uint64]$m.Para.Codigo
            for ($i = 0; $i -lt $m.Pergunta.Bytes; $i++) { $v.Bytes[$m.Pergunta.Offset + $i] = [byte](($x -shr (8 * $i)) -band 255) }
        }
        Set-VarConferida $v
    }
}

function Restore-Nativo([string]$arquivo) {
    foreach ($o in (Get-Content -LiteralPath $arquivo -Raw | ConvertFrom-Json)) {
        $b = [Convert]::FromBase64String($o.Dados); $v = Read-VarFw $o.Nome $o.Guid
        if (-not $v -or $v.Bytes.Length -ne $b.Length) { "$($o.Nome): formato diferente do backup"; continue }
        if ([Convert]::ToBase64String($v.Bytes) -eq $o.Dados) { continue }
        $v.Bytes = $b; Set-VarConferida $v
    }
}

# Pasta por computador: o programa pode rodar de um pendrive em varios PCs e um backup nao pode ir para outro.
# Cria se faltar, e da nome legivel a que a 0.18 criou.
function Get-PastaPc([string]$raiz = "$Dados\backups") {
    $mac = (Get-CimInstance Win32_NetworkAdapter -Filter "PhysicalAdapter=TRUE AND PNPDeviceID LIKE 'PCI%'" | Where-Object MACAddress | Sort-Object MACAddress | Select-Object -First 1).MACAddress
    $b = Get-CimInstance Win32_BaseBoard
    $txt = "$($b.Manufacturer)|$($b.Product)|$($b.SerialNumber)|$((Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion)|$((Get-CimInstance Win32_ComputerSystemProduct).UUID)|$mac"
    $h = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($txt))).Replace('-', '').Substring(0, 12)
    $nome = Get-NomeLimpo "$($b.Product) (BIOS $((Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion))"; $p = Find-PastaPlaca $raiz $h
    if ($p -and -not (Test-Path -LiteralPath "$p\placa.txt")) {
        # OneDrive aberto pode segurar a pasta: nesse caso fica o nome antigo, que continua valendo
        try { $n = Get-PastaLivre $raiz $nome $h; if ($n -ne $p) { Rename-Item -LiteralPath $p (Split-Path $n -Leaf) -ErrorAction Stop; $p = $n } } catch { return $p }
    }
    if (-not $p) { $p = Get-PastaLivre $raiz $nome $h; $null = New-Item -ItemType Directory -Force $p }
    if (-not (Test-Path -LiteralPath "$p\placa.txt")) { [IO.File]::WriteAllText("$p\placa.txt", "Código desta placa. É por ele que o programa reconhece a pasta, mesmo que você mude o nome dela. Não apague.`r`n`r`n$h`r`n", [Text.UTF8Encoding]::new($true)) }
    Rename-Antigos $p
    $p
}

# Memoria da placa de video, em GB; 0 = nao deu para saber. AdapterRAM, do Windows, nao passa de 4 GB: placa de 8 GB aparece com 4. O driver grava o valor certo no registro.
function Get-ChavesVideo { Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}' -ErrorAction SilentlyContinue | Where-Object PSChildName -match '^\d{4}$' | ForEach-Object { Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue } }
function Get-VramGb($v, $chaves) {
    $id = [regex]::Match("$($v.PNPDeviceID)", 'VEN_\w+&DEV_\w+').Value; if (-not $id) { return 0 }
    $q = [double]($chaves | Where-Object { "$($_.MatchingDeviceId)" -match "$id(&|$)" -and $_.'HardwareInformation.qwMemorySize' } | Select-Object -First 1).'HardwareInformation.qwMemorySize'
    if (-not $q -and $v.AdapterRAM -lt 4GB - 4MB) { $q = [double]$v.AdapterRAM }
    [math]::Round($q / 1GB, 1)
}
# "AMD Radeon RX 5500 XT, 8 GB". Video integrado reserva so um pedaco da memoria do PC: menos de 1 GB nao entra, para nao confundir.
function Get-NomeGpu($v, $chaves) { $g = Get-VramGb $v $chaves; "$($v.Name)$(if ($g -ge 1 -and $v.Name -notmatch '\d ?GB') { ", $($g.ToString('0.#', [Globalization.CultureInfo]::CurrentCulture)) GB" })" }

# Uma por tela. Baixo = o monitor aceita bem mais do que o Windows esta usando; 143 e 144, ou 59 e 60, sao a mesma coisa.
function ConvertTo-Tela([uint32[]]$t) { [pscustomobject]@{ Larg = $t[0]; Alt = $t[1]; Hz = $t[2]; Max = $t[3]; Baixo = $t[3] -ge $t[2] + 10 } }
function Get-Telas { if ('Tuner.Telas' -as [type]) { try { foreach ($t in [Tuner.Telas]::Ler()) { ConvertTo-Tela $t } } catch { Write-Verbose $_.Exception.Message } } }
function Get-TextoTela($t) { "$($t.Larg) x $($t.Alt), $($t.Hz) Hz$(if ($t.Baixo) { " (aceita até $($t.Max) Hz)" })" }

# Dados reais do PC. Funciona sem Administrador (com menos detalhe das chaves).
function Get-Diagnostico {
    $b = Get-CimInstance Win32_BaseBoard; $bios = Get-CimInstance Win32_BIOS
    $mem = @(Get-CimInstance Win32_PhysicalMemory)
    # so estes campos: pedir todos faz o Windows medir o uso do processador, e isso leva 1 segundo
    $sis = Get-CimInstance Win32_ComputerSystem
    $cpu = Get-CimInstance Win32_Processor -Property Name, VirtualizationFirmwareEnabled, NumberOfCores, NumberOfEnabledCore, NumberOfLogicalProcessors, ThreadCount | Select-Object -First 1
    $dataBios = if ($bios.ReleaseDate) { $bios.ReleaseDate.ToUniversalTime() }   # vem em UTC; no fuso local viraria o dia anterior
    $slots = (Get-CimInstance Win32_PhysicalMemoryArray | Measure-Object MemoryDevices -Sum).Sum
    $rapidas = @($mem | ForEach-Object { Get-VelocidadeAnunciada "$($_.PartNumber)".Trim() })
    $anunciada = if ($mem -and $rapidas.Count -eq $mem.Count) { ($rapidas | Measure-Object -Minimum).Minimum }   # o pente mais lento manda
    $videos = @(Get-CimInstance Win32_VideoController | Where-Object PNPDeviceID -like 'PCI*'); $gpu = @($videos | ForEach-Object Name); $cv = @(Get-ChavesVideo)
    $disco = Get-DiscoBoot
    $d = [ordered]@{
        Placa      = "$($b.Manufacturer) $($b.Product)".Trim()
        RomMb      = Get-RomMb (Get-CimInstance -Namespace root/wmi MSSmBios_RawSMBiosTables -ErrorAction SilentlyContinue).SMBiosData
        PlacaNome  = Get-NomePlaca $b
        Rev        = $null
        Id         = @("$($b.Manufacturer)".Trim(), "$($b.Product)".Trim(), "$($bios.SMBIOSBIOSVersion)".Trim(), $(if ($dataBios) { $dataBios.ToString('yyyy-MM-dd') } else { '' }))
        Bios       = "$($bios.SMBIOSBIOSVersion)$(if ($dataBios) { " ($($dataBios.ToString('dd/MM/yyyy')))" })"
        Cpu        = "$($cpu.Name)".Trim()
        Nucleos    = [int]$cpu.NumberOfCores; NucleosAtivos = [int]$cpu.NumberOfEnabledCore; Threads = [math]::Max([int]$cpu.ThreadCount, [int]$cpu.NumberOfLogicalProcessors); Limite = $null; Marca = "$($sis.Manufacturer)".Trim(); Notebook = $sis.PCSystemType -eq 2
        Memoria    = "$([math]::Round(($mem | Measure-Object Capacity -Sum).Sum / 1GB)) GB em $($mem.Count) pente(s) a $(($mem | ForEach-Object ConfiguredClockSpeed | Sort-Object -Unique) -join '/') MT/s"
        MemAtual   = ($mem | Measure-Object ConfiguredClockSpeed -Minimum).Minimum
        MemAnunciada = $anunciada
        MemSlots   = "$($mem.Count) de $slots"; Slots = (Get-SituacaoSlots (Get-Slots $mem) $slots); MemCanais = (Get-Canais $mem); MemMax = [math]::Round((Get-CimInstance Win32_PhysicalMemoryArray | Measure-Object MaxCapacityEx -Sum).Sum / 1MB)
        MemFonte   = 'pelo código da peça'; MemPerfil = ''; MemPerfil2 = 0; SlotsRuins = (Test-SlotsRuins $mem $slots); SemXmp = $false; Spd = $null; Manual = $null
        PentesId   = @($mem | ForEach-Object { "$("$($_.Manufacturer)".Trim()) $("$($_.PartNumber)".Trim()) $([math]::Round($_.Capacity / 1GB)) GB" }) -join ' + '
        Pentes     = @($mem | ForEach-Object { "$("$($_.Manufacturer)".Trim()) $("$($_.PartNumber)".Trim()), $([math]::Round($_.Capacity / 1GB)) GB, $($_.ConfiguredClockSpeed) MT/s, $($_.ConfiguredVoltage) mV" })
        Gpu        = if ($gpu) { $gpu -join ' + ' } else { 'não identificada' }   # so o nome: e por ele que se nota a troca da peca
        GpuTexto   = if ($gpu) { @($videos | ForEach-Object { Get-NomeGpu $_ $cv }) -join ' + ' } else { 'não identificada' }
        Telas      = @(Get-Telas)
        Windows    = (Get-CimInstance Win32_OperatingSystem).Caption
        Uefi       = $env:firmware_type -eq 'UEFI'
        Particao   = if ($disco) { $disco.Particao } else { 'desconhecido' }
        Tpm2       = $false; Tpm = $null; Kb = $null
        SbLigado   = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' -ErrorAction SilentlyContinue).UEFISecureBootEnabled -eq 1
        Vbs = ''; Hvci = ''; Virt = $null; Certs = @(); DataBios = $dataBios; ChavesLidas = $false; SetupMode = $false; Faltando = @(); PkTeste = $false; ChavesNaPlaca = @(); Setup = 'abra como administrador para ler'
    }
    if (Test-Admin) {
        $d.Limite = Get-LimiteBoot
        $v = Read-VarFw 'Setup' $GuidSetup
        $d.Setup = if ($v) { "acessível pelo Windows ($($v.Bytes.Length) bytes, atributos $($v.Atributos))" } else { 'não acessível pelo Windows' }
        $t = Get-CimInstance -Namespace root/cimv2/Security/MicrosoftTpm -ClassName Win32_Tpm -ErrorAction SilentlyContinue
        $d.Tpm2 = "$($t.SpecVersion)" -like '2.0*' -and $t.IsEnabled_InitialValue -and $t.IsActivated_InitialValue
        if ($t) { $d.Tpm = @{ Fabricante = "$("$($t.ManufacturerIdTxt)".Trim([char]0, ' ')) $($t.ManufacturerVersion)"; Espec = "$($t.SpecVersion)" } }   # o Modo nerd aproveita: esta consulta pode levar 5 segundos
        try {
            $d.SetupMode = (Get-SecureBootUEFI -Name SetupMode).Bytes[0] -eq 1; $d.Uefi = $true; $d.ChavesLidas = $true
            $d.Faltando = @(Get-CertsFaltando (Read-Bytes 'chaves/db.bin') (Get-Var db)) + @(Get-CertsFaltando (Read-Bytes 'chaves/KEK.bin') (Get-Var KEK))
            $d.Certs = @(foreach ($n in 'KEK', 'db') { Get-EslCerts (Get-Var $n) | ForEach-Object { [pscustomobject]@{ Onde = $n; Nome = $_.GetNameInfo('SimpleName', $false); Ate = $_.NotAfter } } })
            $d.ChavesNaPlaca = @('PK', 'KEK', 'db', 'dbx' | Where-Object { Get-Var $_ })
            $d.PkTeste = [bool](Get-EslCerts (Get-Var PK) | Where-Object Subject -match 'DO NOT (TRUST|SHIP)')
        } catch { $d.ChavesLidas = $false }
    } else {
        # MSFT0101 e o identificador ACPI do TPM 2.0
        $d.Tpm2 = [bool](Get-CimInstance Win32_PnPEntity -Filter "PNPDeviceID LIKE 'ACPI\\MSFT0101%'" | Where-Object Status -eq 'OK')
    }
    $g = Get-CimInstance -Namespace root/Microsoft/Windows/DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction SilentlyContinue
    if ($g) { $d.Vbs = switch ([int]$g.VirtualizationBasedSecurityStatus) { 2 { 'ativa' } 1 { 'ligada, mas não rodando' } default { 'desativada' } }; $d.Hvci = if ($g.SecurityServicesRunning -contains 2) { 'ativa' } elseif ($g.SecurityServicesConfigured -contains 2) { 'ligada, mas não rodando' } else { 'desativada' } }
    # Pecas que o Windows aponta sem driver ou com erro. So as de verdade: ficam fora as virtuais, as de Bluetooth (o nome pode ser o de uma pessoa) e as que a pessoa desativou (22) ou tirou (45).
    $d.SemDriver = @(try { Get-CimInstance -Query 'SELECT Name, ConfigManagerErrorCode, PNPDeviceID FROM Win32_PnPEntity WHERE ConfigManagerErrorCode <> 0' -ErrorAction Stop | Where-Object { $_.PNPDeviceID -match '^(PCI|ACPI|USB|HDAUDIO)\\' -and $_.ConfigManagerErrorCode -notin 22, 24, 45, 47 } | ForEach-Object { [pscustomobject]@{ Nome = $(if ($_.Name) { $_.Name } else { 'Dispositivo desconhecido' }); Codigo = [int]$_.ConfigManagerErrorCode } } } catch { $d.DriverLido = $false }); if ($d.DriverLido -ne $false) { $d.DriverLido = $true }
    # com o hipervisor rodando, o processador deixa de informar a virtualizacao
    $d.Virt = [bool]($sis.HypervisorPresent -or $cpu.VirtualizationFirmwareEnabled)
    [pscustomobject]$d
}

# O que o msconfig deixou limitado: { Processadores; Memoria }. Os nomes numproc e truncatememory sao iguais em qualquer idioma.
function ConvertFrom-Bcd([string[]]$linhas) {
    $n = 0; $m = $false; foreach ($l in $linhas) { if ($l -match '^\s*numproc\s+(\d+)') { $n = [int]$Matches[1] } elseif ($l -match '^\s*(truncatememory|removememory)\s+\S') { $m = $true } }
    [pscustomobject]@{ Processadores = $n; Memoria = $m }
}
function Get-LimiteBoot { try { $x = & "$env:SystemRoot\System32\bcdedit.exe" /enum '{current}' 2>$null; if ($LASTEXITCODE -eq 0) { ConvertFrom-Bcd $x } } catch { } }
# Tamanho do chip da BIOS em MB, pela tabela SMBIOS tipo 0. 0 = a placa nao informa.
function Get-RomMb([byte[]]$b) {
    $i = 0
    while ($b -and $i + 4 -lt $b.Length) {
        $tam = $b[$i + 1]; if ($tam -lt 4) { return 0 }
        if ($b[$i] -eq 0 -and $tam -gt 9) {
            if ($b[$i + 9] -ne 255) { return [int](($b[$i + 9] + 1) / 16) }
            if ($tam -lt 0x1A) { return 0 }
            $e = [BitConverter]::ToUInt16($b, $i + 0x18); return $(if ($e -band 0xC000) { 1024 * ($e -band 0x3FFF) } else { $e })
        }
        $i += $tam; while ($i + 1 -lt $b.Length -and ($b[$i] -or $b[$i + 1])) { $i++ }; $i += 2
    }
    0
}

# Quem separa BIOS por revisao impressa. As outras grandes separam pelo nome do modelo, e cobrar um numero ali so confunde.
$UsaRevisao = '(?i)^(giga-?byte|biostar)'
$UsaModelo = '(?i)^(asus|micro-star|msi\b|asrock|acer|dell|hp\b|hewlett|lenovo)'
$SemRevisao = 'sem'   # a pessoa olhou, e a placa nao tem numero
# O Windows raramente sabe a revisao. Junta as pistas e diz o quanto da para confiar.
# $doMapa: revisao a que pertence a BIOS instalada. $impressa: o que a pessoa leu na placa.
function Get-Revisao([string]$nome, [string]$doMapa, [string]$impressa, [string]$fabricante) {
    $dita = [regex]::Match($nome, '(?i) rev\.? ([\w.]+)$').Groups[1].Value; $naoTem = $impressa -eq $SemRevisao; if ($naoTem) { $impressa = '' }
    # os dois numeros vieram da pessoa e discordam: vale o que contraria a BIOS, porque errar aqui pode inutilizar a placa
    $briga = $impressa -and $dita -and $impressa -ne $dita
    $lida = if ($briga -and $impressa -eq $doMapa) { $dita } elseif ($impressa) { $impressa } else { $dita }
    $nivel = if ($briga -and -not $doMapa) { 'desconhecida' } elseif ($lida -and $doMapa -and $lida -ne $doMapa) { 'conflito' } elseif ($impressa -and $doMapa) { 'certa' } elseif ($naoTem -and -not $lida) { 'ausente' } elseif ($doMapa) { 'provavel' } elseif ($lida) { 'informada' } elseif ($fabricante -match $UsaModelo) { 'modelo' } else { 'desconhecida' }
    [pscustomobject]@{ Numero = $(if ($lida) { $lida } else { $doMapa }); DaBios = $doMapa; Nivel = $nivel; Alerta = $nivel -eq 'conflito' -or ($nivel -in 'provavel', 'desconhecida' -and ($doMapa -or $briga -or $fabricante -match $UsaRevisao)) }
}
function Get-TextoRevisao($d) {
    $n = $d.Rev.Numero
    switch ($d.Rev.Nivel) {
        'certa' { "$n, conferida na placa e pela BIOS instalada" }
        'provavel' { "$n, pela BIOS instalada (falta conferir na placa)" }
        'informada' { "$n, sem como confirmar pelo programa" }
        'conflito' { "não bate (placa: $n, BIOS instalada: $($d.Rev.DaBios))" }
        'ausente' { 'a placa não tem esse número, segundo você' }
        'modelo' { 'não precisa: esta marca separa pelo nome do modelo' }
        default { if ($d.Rev.Alerta) { 'falta informar (o Windows não diz)' } else { 'não informada (nem toda placa tem)' } }
    }
}
# "REV: 1.3" vira "1.3". Vazio = nao parece uma revisao.
function ConvertTo-Revisao([string]$texto) { [regex]::Match($texto.Trim(), '^(?i)(?:(?:rev|ver|r|v)\.?\s*:?\s*)?(\d{1,2}\.\d{1,2}[a-z]?)$').Groups[1].Value }

# Sites oficiais, so para montar a busca. Marca fora da lista = provavelmente sem pagina propria.
$Fabricantes = [ordered]@{
    '^giga-?byte' = 'gigabyte.com'; '^asus' = 'asus.com'; '^(micro-star|msi\b)' = 'msi.com'; '^asrock' = 'asrock.com'; '^biostar' = 'biostar.com.tw'; '^acer' = 'acer.com'
    '^dell' = 'dell.com'; '^(hp\b|hewlett)' = 'hp.com'; '^lenovo' = 'lenovo.com'; '^huanan' = 'huananzhi.com'; '^maxsun' = 'maxsun.com.cn'; '^colorful' = 'colorful.cn'; '^onda' = 'onda.cn'
}
# --- Enderecos: o programa so abre site desta lista. Um arquivo de idioma ou uma leitura estranha nao leva ninguem para outro lugar ---
$SitesConfiaveis = @($Fabricantes.Values) + @('github.com', 'microsoft.com', 'aka.ms', 'cpuid.com', 'google.com', 'riotgames.com', 'activision.com', 'ea.com', 'ubisoft.com', 'faceit.com', 'epicgames.com', 'facepunch.com', 'gamersclub.com.br', 'steampowered.com', 'steamcommunity.com', 'amd.com', 'nvidia.com', 'intel.com') | Select-Object -Unique
# https simples, sem usuario, porta, aspas ou letra parecida de outro alfabeto no endereco
function Test-EnderecoLimpo([string]$url) { $u = $null; [Uri]::TryCreate($url, 'Absolute', [ref]$u) -and $u.Scheme -eq 'https' -and -not $u.UserInfo -and $u.IsDefaultPort -and $u.Host -eq $u.IdnHost -and $url -notmatch '["\s]' }
function Test-SiteConfiavel([string]$url) {
    if ($url -in 'ms-settings:powersleep', 'ms-settings:display-advanced', 'ms-settings:windowsupdate', 'ms-windows-store://downloadsandupdates', 'windowsdefender://coreisolation') { return $true }
    if (-not (Test-EnderecoLimpo $url)) { return $false }; $u = [Uri]$url
    # sites em que qualquer pessoa publica: so a parte que o programa usa
    if ($Formulario.Url -and $url.StartsWith("$($Formulario.Url)/viewform?", [StringComparison]::Ordinal)) { return $true }   # so o formulario do programa, e nenhum outro
    if ($u.IdnHost -eq 'github.com') { return $u.AbsolutePath -match '^/Noturno30(/|$)' }; if ($u.IdnHost -match '(^|\.)google\.com$') { return $u.IdnHost -eq 'www.google.com' -and $u.AbsolutePath -eq '/search' }; if ($u.IdnHost -match 'steamcommunity\.com$') { return $u.AbsolutePath -like '/games/*' }
    [bool]($SitesConfiaveis | Where-Object { $u.IdnHost -eq $_ -or $u.IdnHost.EndsWith(".$_", [StringComparison]::OrdinalIgnoreCase) })
}

# Onde procurar BIOS nova. $null = marca sem site conhecido.
# Exata: veio do mapa, conferida. Montada: segue o padrao de endereco do site (MSI e ASRock); o modelo pode nao existir la. Sem nenhuma das duas, busca.
# Os sites recusam consulta por programa: quem confirma que abriu a placa certa e a pessoa, e Busca e a saida se nao for.
# A Gigabyte junta revisoes no endereco (rev-1x, rev-10-11-12), entao ele nao se adivinha. Conferidos em 31/12/2026; fora daqui, a busca no site.
$PaginasGigabyte = 'B450M-DS3H-rev-1x', 'B450M-DS3H-V2-rev-1x', 'B450M-DS3H-WIFI-rev-14', 'B450M-DS3H-WIFI-rev-15', 'B450M-AORUS-ELITE-rev-1x', 'B450M-S2H-rev-1x', 'GA-A320M-S2H-rev-1x', 'GA-A320M-S2H-V2-rev-1x', 'A520M-DS3H-rev-1x', 'B550M-DS3H-rev-10-11-12-13', 'B550M-AORUS-ELITE-rev-13', 'B550M-AORUS-ELITE-AX-rev-13', 'B550M-AORUS-ELITE-AX-rev-14',
'B550-AORUS-ELITE-V2-rev-10-11', 'B550-AORUS-ELITE-V2-rev-12', 'B550-AORUS-ELITE-AX-V2-rev-10', 'B550-AORUS-ELITE-AX-V2-rev-11', 'B550-AORUS-ELITE-AX-V2-rev-12-13', 'B560M-DS3H-rev-10', 'B660M-DS3H-DDR4-rev-10', 'B760M-DS3H-DDR4-rev-1x', 'H510M-H-rev-13-16', 'H610M-H-DDR4-rev-11-13', 'B650M-AORUS-ELITE-AX-rev-10-11', 'B650M-AORUS-ELITE-AX-rev-13', 'B650M-DS3H-rev-10-11-12', 'B650M-DS3H-rev-13', 'B650-AORUS-ELITE-AX-rev-12', 'A620M-DS3H-rev-10'
function Get-PaginaGigabyte([string]$modelo, [string]$rev) {
    $m = ($modelo -replace '-CF$' -replace '^GA-' -replace '\s+', '-'); $r = $rev -replace '\.'; if ($r -notmatch '^\d\d$') { return }
    foreach ($p in $PaginasGigabyte) { if ($p -match '^(?:GA-)?(.+)-rev-([\dx-]+)$' -and $Matches[1] -eq $m) { $v = $Matches[2] -split '-'; if ($r -in $v -or "$($r[0])x" -in $v) { return "https://www.gigabyte.com/Motherboard/$p/support" } } }
}
function Get-PaginaBios($id, [string]$pagina, [string]$cpu, [string]$rev) {
    $site = foreach ($k in $Fabricantes.Keys) { if ($id[0] -match "(?i)$k") { $Fabricantes[$k]; break } }
    $modelo = ("$($id[1])" -replace '\s*\(MS-\w+\)\s*$', '').Trim(); $temModelo = $modelo -notmatch $NomesGenericos
    $busca = if ($site -and $temModelo) { 'https://www.google.com/search?q=' + [Uri]::EscapeDataString("site:$site `"$modelo`"$(if ($rev) { " rev $rev" }) BIOS") }
    $montada = if ($temModelo -and $modelo -match '^[A-Za-z0-9 +_./()-]+$') {
        if ($site -eq 'gigabyte.com') { Get-PaginaGigabyte $modelo $rev }
        elseif ($site -eq 'msi.com') { "https://www.msi.com/Motherboard/$([Uri]::EscapeDataString(($modelo -replace '\s+', '-')))/support" }
        elseif ($site -eq 'asrock.com' -and $cpu -match '(?i)\b(amd|intel)') { "https://www.asrock.com/mb/$($Matches[1].ToLower())/$([Uri]::EscapeDataString(($modelo -replace '/', '')))/bios.html" }
        # o endereco de suporte da ASUS aceita o nome de qualquer placa dela (conferido em 31/12/2026 com TUF, PRIME, ROG e ProArt)
        elseif ($site -eq 'asus.com' -and $modelo -match '(?i)^(TUF|PRIME|ROG|PROART)\b') { "https://www.asus.com/supportonly/$([Uri]::EscapeDataString(($modelo.ToLower() -replace '/', '-')))/helpdesk_bios/" }
    }
    if ($pagina -match '^https://') { return [pscustomobject]@{ Url = $pagina; Exata = $true; Montada = $false; Site = ([Uri]$pagina).Host; Busca = $busca; Modelo = $modelo } }
    if ($busca) { [pscustomobject]@{ Url = $(if ($montada) { $montada } else { $busca }); Exata = $false; Montada = [bool]$montada; Site = $site; Busca = $busca; Modelo = $modelo } }
}

# Nota do PC: cada item conferido, certo ou nao. Sem leitura, o item fica de fora: nao conta contra nem a favor.
function Get-Nota($d, $c, $prob, [string]$aceitos, [string]$telaOk) {
    $tem = { param([string[]]$ids) $x = $prob | Where-Object { $_.Id -in $ids -and $_.Estado -eq 'muda' } | Select-Object -First 1; if ($x) { $x.Id } }; $leu = [bool]($prob | Where-Object Grupo -eq 'registro') -and -not ($prob | Where-Object { $_.Id -eq 'registro' -and $_.Estado -eq 'nao' })
    $slots = if ($d.Slots) { $d.Slots.Estado -eq 'ok' -or $aceitos -eq ($d.Slots.Lista -join ',') }; $nuc = $prob | Where-Object Id -eq 'nucleos'; $tela = $prob | Where-Object Id -eq 'tela'; $drv = $prob | Where-Object Id -eq 'driver'
    $l = @(
        @('UEFI e GPT', [bool]($c.Uefi -and $c.Gpt), 'jogo'), @('Secure Boot', [bool]$c.Ligado, 'jogo'), @('Chaves', $(if ($c.ChavesLidas) { -not $c.SetupMode -and -not $c.Faltando }), 'chaves'), @('TPM 2.0', [bool]$c.Tpm2, 'jogo')
        @('Velocidade da memória', $(if ($c.MemAtual -and $c.MemAnunciada) { -not (Test-MemoriaAbaixo $c.MemAtual $c.MemAnunciada) }), 'memoria'), @('Slots da memória', $slots, 'slots'), @('Núcleos', $(if ($nuc) { $nuc.Estado -eq 'ok' }), 'nucleos'), @('Frequência do monitor', $(if ($tela) { $tela.Estado -eq 'ok' -or $telaOk -eq ($d.Telas.Max -join ',') }), 'tela'), @('Drivers', $(if ($drv) { $drv.Estado -eq 'ok' }), 'driver'))
    foreach ($t in @('Estabilidade', @('desliga', 'travou', 'azul')), @('Discos', @('disco')), @('Peças', @('placa', 'video', 'memruim'))) { $x = & $tem $t[1]; $l += , @($t[0], $(if ($x) { $false } elseif ($leu) { $true }), $(if ($x) { $x } else { 'registro' })) }
    foreach ($i in $l) { [pscustomobject]@{ Nome = $i[0]; Ok = $i[1]; Id = $i[2] } }
}
# Tecla da BIOS e do menu de boot. Conferido em manuais e paginas oficiais em 26/12/2026; o modelo pode fugir da regra.
$TeclasMarca = @(
    @{ N = 'Gigabyte e AORUS'; R = 'giga-?byte'; B = 'Delete'; M = 'F12' }, @{ N = 'ASUS'; R = 'asus'; B = 'F2 / Delete'; M = 'F8' }, @{ N = 'MSI'; R = 'micro-star|^msi\b'; B = 'Delete'; M = 'F11' }
    @{ N = 'ASRock'; R = 'asrock'; B = 'F2 / Delete'; M = 'F11' }, @{ N = 'Biostar'; R = 'biostar'; B = 'Delete'; M = 'F9' }, @{ N = 'Intel NUC'; R = '^intel'; B = 'F2'; M = 'F10' }
    @{ N = 'Acer'; R = 'acer|gateway'; B = 'F2'; M = 'F12'; P = $true }, @{ N = 'ASUS, notebook'; R = 'asus'; B = 'F2'; M = 'Esc'; P = $true }, @{ N = 'Dell e Alienware'; R = 'dell|alienware'; B = 'F2'; M = 'F12'; P = $true }
    @{ N = 'HP'; R = '^hp\b|hewlett'; B = 'Esc, F10'; M = 'Esc, F9'; P = $true }, @{ N = 'Huawei'; R = 'huawei'; B = 'F2'; M = 'F12'; P = $true }, @{ N = 'Lenovo'; R = 'lenovo'; B = 'F2 / F1 (ThinkPad)'; M = 'F12'; P = $true }
    @{ N = 'LG'; R = '^lg'; B = 'F2'; M = 'F10'; P = $true }, @{ N = 'MSI, notebook'; R = 'micro-star|^msi\b'; B = 'Delete'; M = 'F11'; P = $true }, @{ N = 'Positivo'; R = 'positivo'; B = 'F2 / Delete'; M = 'F11 / F12'; P = $true }
    @{ N = 'Razer'; R = 'razer'; B = 'F1 / Delete'; M = 'F12'; P = $true }, @{ N = 'Samsung'; R = 'samsung'; B = 'F2'; M = 'F10'; P = $true }, @{ N = 'Toshiba e Dynabook'; R = 'toshiba|dynabook'; B = 'F2'; M = 'F12'; P = $true })
function Get-Tecla($d) { $q = "$($d.Marca)"; if (-not $q -or $q -match $NomesGenericos) { $q = "$($d.Id[0])" }; $TeclasMarca | Where-Object { $q -match "(?i)$($_.R)" -and (-not $_.P -or $d.Notebook -or $_.R -notmatch 'asus|micro') } | Sort-Object { [int]([bool]$_.P -ne [bool]$d.Notebook) } | Select-Object -First 1 }
function Get-TextoMemoria($d) { "$($d.Memoria)$(if (Test-MemoriaAbaixo $d.MemAtual $d.MemAnunciada) { " (anunciada: $($d.MemAnunciada), $($d.MemFonte))" })" }

function Get-TextoSpd($d) {
    $l = @()
    if ($d.Spd) {
        foreach ($p in $d.Spd.Pentes) { $l += "Pente $($p.Slot), lido do pente: $($p.Fabricante) $($p.Peca) $($p.GB) GB $($p.Tipo), padrão $($p.Jedec) MT/s, " + $(if ($p.Xmp) { 'XMP ' + (($p.Xmp | ForEach-Object { "$($_.MTs) ($($_.Tempos), $($_.Volts) V)" }) -join ' / ') } else { 'sem XMP' }) }
        foreach ($g in $d.Spd.Gpus) { $l += "Placa de vídeo: $($g.Nome)$(if ($g.Marca) { ", marca $($g.Marca)" })" }
    } else { $l += 'Dados gravados no pente: não lidos (use "Peças do PC" com o CPU-Z)' }
    if ($d.Manual.Memoria -or $d.Manual.Velocidade) { $l += "Informado pelo usuário: $(@($d.Manual.Memoria, $(if ($d.Manual.Velocidade) { "$($d.Manual.Velocidade) MT/s" }) | Where-Object { $_ }) -join '; ')" }
    $l -join "`r`n"
}

# As quatro chaves do Secure Boot que estao gravadas na placa. Sem a PK, ele nao liga; e o caso comum nas placas sem marca.
function Get-TextoNaPlaca($d) {
    if (-not $d.Uefi) { return 'indisponíveis no boot Legacy' }; if (-not $d.ChavesLidas) { return 'abra como administrador para ler' }
    $tem = @($d.ChavesNaPlaca); $nao = @('PK', 'KEK', 'db', 'dbx' | Where-Object { $_ -notin $tem })
    if (-not $nao) { 'tem todas (PK, KEK, db, dbx)' } elseif (-not $tem) { 'não tem nenhuma' } else { "não tem $($nao -join ', ')" }
}
# TPM desligado e uma coisa; processador que nao tem e outra. Ryzen e Core da 8a geracao em diante trazem um dentro.
# Os Xeon E5 e os Core X das placas X99 e X79 nao trazem: conferido em 11 BIOS dessas placas, e nenhuma tem a opcao.
function Get-TextoTpm($d) {
    if ($d.Tpm2) { return 'ativo' }; $c = "$($d.Cpu)" -replace '\((R|TM)\)'
    if ($c -match '(?i)Xeon.*E5-|i7-(39|49|58|59|68|69)\d\d[KX]') { 'este processador não tem. Só com um módulo TPM encaixado na placa' }
    elseif ($c -match '(?i)Ryzen') { 'desligado. O processador tem: na BIOS, ligue o fTPM' }
    elseif ($c -match '(?i)Core Ultra|Core [3579] \d{3}|i[3579]-([89]\d{3}|1\d{4})|\bN(95|97|100|150|200|305)\b') { 'desligado. O processador tem: na BIOS, ligue o PTT' }
    else { 'inativo ou ausente' }
}
function Get-TextoChaves($d) {
    if (-not $d.Uefi) { 'indisponíveis no boot Legacy' }
    elseif (-not $d.ChavesLidas) { 'abra como administrador para ler' }
    elseif ($d.SetupMode) { 'placa sem chaves (Setup Mode)' }
    elseif ($d.Faltando) { "faltam: $($d.Faltando -join ', ')" }
    elseif ($d.PkTeste) { 'completas, mas com PK de teste da AMI (falha PKfail)' }
    else { 'Microsoft 2011 e 2023 completas' }
}

# Relatorio para compartilhar: sem serial, UUID, MAC, nome do PC ou de usuario.
function New-Relatorio($d, $perguntas, [bool]$simulado, [string]$motor = 'nenhum') {
    $sim = if ($simulado) { ' (SIMULAÇÃO, não são deste PC)' }
    $l = @('=== DARZEK: DIAGNÓSTICO ===', "Versão: $Versao", "Data: $(Get-Date -Format 'dd/MM/yyyy HH:mm')", '',
        # o essencial vem primeiro: comentario de rede social corta o fim
        '[SUPORTE]', ('Identificação para o mapa: "' + ($d.Id -join '" "') + '"'), "Leitura das opções: $motor", "Variável Setup: $($d.Setup)", "Chip da BIOS: $(if ($d.RomMb) { "$($d.RomMb) MB" } else { 'não informado' })", '',
        "[OPÇÕES DOS PERFIS]$sim")
    if (-not $perguntas) { $l += 'Não lidas: esta placa com esta BIOS ainda não tem mapa.' }
    else {
        $nomes = @{ Ativo = 'já ativo'; Disponivel = 'pode ser ativado'; Ambiguo = 'opção duplicada'; Ausente = 'não encontrado' }
        foreach ($r in $Regras.Keys) { $s = Get-Situacao $perguntas $r; $l += "$($s.Titulo): $($nomes[$s.Estado])" }
    }
    $l += '', '[HARDWARE]', "Placa-mãe: $($d.PlacaNome)", "Revisão da placa: $(Get-TextoRevisao $d)", "BIOS: $($d.Bios)", "Processador: $($d.Cpu)", "Memória: $(Get-TextoMemoria $d)", "Placa de vídeo: $($d.GpuTexto)", "Windows: $($d.Windows)", '',
        '[SEGURANÇA E BOOT]', "Boot: $(if ($d.Uefi) { 'UEFI' } else { 'Legacy' })", "Disco: $($d.Particao)", "TPM 2.0: $(Get-TextoTpm $d)", "Chaves na placa: $(Get-TextoNaPlaca $d)", "Secure Boot: $(if ($d.SbLigado) { 'ativo' } else { 'desativado' })", "Chaves: $(Get-TextoChaves $d)", '',
        '[PENTES DE MEMÓRIA]', ($d.Pentes -join "`r`n"), (Get-TextoSpd $d)
    $l -join "`r`n"
}

# --- Enviar o relatorio ---
# O formulario do Google que recebe os relatorios: endereco sem /viewform no fim, e o nome interno de cada campo. Vazio = o envio nao aparece.
$Formulario = @{ Url = 'https://docs.google.com/forms/d/e/1FAIpQLSfbkBES4QzWjP9DeNi0ozM-rRtshB7A6_c-aVcN-CjPpxKahw'; Placa = 'entry.1570867596'; Versao = 'entry.2038671349'; Relatorio = 'entry.1760519754'; Comentario = 'entry.379424597' }
function ConvertTo-CamposFormulario($campos) { @(foreach ($k in $campos.Keys) { if ("$($campos[$k])") { "$($Formulario[$k])=$([Net.WebUtility]::UrlEncode("$($campos[$k])"))" } }) -join '&' }
# O Windows corta endereco comprido: no navegador vao so a placa e a versao, e a pessoa cola o relatorio.
function Get-EnderecoFormulario($campos) { "$($Formulario.Url)/viewform?usp=pp_url&$(ConvertTo-CamposFormulario ([ordered]@{ Placa = $campos.Placa; Versao = $campos.Versao }))" }
# So manda o que esta na tela, e so quando a pessoa clica. Se o Google pedir login ou recusar um campo, conta como falha.
function Send-Relatorio($campos) {
    if (-not $Formulario.Url) { throw 'O envio ainda não está ligado.' }; $u = "$($Formulario.Url)/formResponse"; [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
    $r = Invoke-WebRequest $u -Method Post -Body (ConvertTo-CamposFormulario $campos) -ContentType 'application/x-www-form-urlencoded' -UseBasicParsing -TimeoutSec 30
    if ($r.StatusCode -ne 200 -or $r.BaseResponse.ResponseUri.Host -ne ([Uri]$u).Host) { throw 'O formulário não aceitou o envio.' }
}
# Versoes que a pessoa ainda nao leu em Novidades, da mais nova para a mais velha. $ate: a mais nova ja conhecida; $faltam: as que ficaram sem ler.
# Sem registro: quem acabou de chegar ve so a atual; quem ja usava, as cinco ultimas.
function Get-NaoLidas([string[]]$versoes, [string]$ate, [string]$faltam, [bool]$novo) {
    $n = if ($ate) { [array]::IndexOf($versoes, $ate) } elseif ($novo) { 1 } else { 5 }; $novas = @($versoes | Select-Object -First ([math]::Max(0, $n)))
    @($versoes | Where-Object { $_ -in $novas -or $_ -in ($faltam -split ',') })
}
# A lista longa vai em arquivo separado: o resumo cabe num comentario.
function New-ListaOpcoes($d, $perguntas, [bool]$simulado) {
    $sim = if ($simulado) { ' (SIMULAÇÃO, não são deste PC)' }
    $l = @(('Identificação para o mapa: "' + ($d.Id -join '" "') + '"'), '', "[TODAS AS $(@($perguntas).Count) OPÇÕES LIDAS]$sim")
    foreach ($q in $perguntas) { $a = $q.Opcoes | Where-Object Ativa | Select-Object -First 1; if ($a) { $l += "$($q.Nome) = $($a.Texto)" } }
    $l -join "`r`n"
}

# Guarda o que foi pedido, para conferir depois do reinicio: algumas placas aceitam a gravacao e a descartam no boot.
function Get-HoraBoot { (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToString('s') }
function Save-Tentativa([string]$arquivo, $mudancas) {
    $o = [ordered]@{ Boot = Get-HoraBoot; Itens = @($mudancas | ForEach-Object { [ordered]@{ Nome = $_.Nome; Var = "$($_.Pergunta.Var)"; Offset = [int]$_.Pergunta.Offset; Quero = $_.Para.Texto } }) }
    [IO.File]::WriteAllText($arquivo, (ConvertTo-Json $o -Depth 4))
}
# $null = nada a dizer. Reiniciou = $false enquanto o Windows for o mesmo.
function Read-Tentativa([string]$arquivo, $perguntas) {
    if (-not (Test-Path -LiteralPath $arquivo) -or -not $perguntas) { return }
    $o = Get-Content -LiteralPath $arquivo -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($o.Boot -eq (Get-HoraBoot)) { return [pscustomobject]@{ Reiniciou = $false; Ficou = @(); Voltou = @(); SemLeitura = @() } }
    $ficou = @(); $voltou = @(); $sem = @()
    foreach ($i in $o.Itens) {
        $q = $perguntas | Where-Object { $_.Nome -eq $i.Nome -and (-not $i.Var -or ($_.Var -eq $i.Var -and $_.Offset -eq $i.Offset)) }
        $agora = @($q | ForEach-Object { $_.Opcoes | Where-Object Ativa | Select-Object -First 1 } | ForEach-Object Texto)
        if (-not $agora) { $sem += $i.Nome } elseif ($agora -contains $i.Quero) { $ficou += $i.Nome } else { $voltou += $i.Nome }   # sem leitura nao e o mesmo que 'voltou'
    }
    [pscustomobject]@{ Reiniciou = $true; Ficou = $ficou; Voltou = $voltou; SemLeitura = $sem }
}

# o instalador cria o atalho na Area de Trabalho de todos; o programa usa a mesma, para nao ficarem dois
function Get-Mesa { [Environment]::GetFolderPath($(if ($Instalado) { 'CommonDesktopDirectory' } else { 'Desktop' })) }
function Get-NomeAtalho([string]$pasta) { "$pasta\Darzek$(if (-not $Instalado -and (Read-Config).modo_teste -eq $true) { ' (TESTE)' }).lnk" }   # nome proprio: nao troca o atalho da outra instalacao
# A placa aceita o pedido de abrir a BIOS ao reiniciar? Sem conseguir ler, vale tentar.
function Test-EntraNaBios { $v = try { Read-VarFw 'OsIndicationsSupported' '8be4df61-93ca-11d2-aa0d-00e098032b8c' } catch { }; if ($v.Bytes) { [bool]($v.Bytes[0] -band 1) } else { $true } }
# O unico lugar do programa que reinicia o PC. Devolve o codigo do Windows; 0 = aceito.
function Chamar-Reinicio([string[]]$com) { (Start-Process -FilePath "$env:SystemRoot\System32\shutdown.exe" -ArgumentList $com -PassThru -Wait -WindowStyle Hidden).ExitCode }
# $menu: em vez da BIOS, o menu do proprio Windows, onde se escolhe um pendrive
function Marcar-Reinicio([int]$segundos, [switch]$Menu) {
    $com = '/r', $(if ($Menu) { '/o' } else { '/fw' }), '/t', "$segundos"
    $r = Chamar-Reinicio $com; if ($r -eq 203) { $r = Chamar-Reinicio $com }   # algumas placas recusam a primeira vez e aceitam a segunda
    $r
}
function New-AtalhoBios([string]$pasta) {
    $arq = "$pasta\$(T 'Entrar na BIOS').lnk"; $a = (New-Object -ComObject WScript.Shell).CreateShortcut($arq)
    $a.TargetPath = Get-Abridor; $a.Arguments = '-EntrarNaBios'; $a.WorkingDirectory = $Raiz; $a.IconLocation = Get-IconeAtalho $true; $a.Save(); $arq
}
function New-Atalho([string]$pasta) {
    $arq = Get-NomeAtalho $pasta
    $a = (New-Object -ComObject WScript.Shell).CreateShortcut($arq)
    $a.TargetPath = Get-Abridor; $a.WorkingDirectory = $Raiz; $a.IconLocation = Get-IconeAtalho; $a.WindowStyle = $(if ($a.TargetPath -like '*.bat') { 7 } else { 1 }); $a.Save()
    $arq
}
# O .exe nao vai para o repositorio, so para o pacote: quem baixa o codigo abre pelo .bat.
function Get-Abridor { if ($NoExe) { return [Tuner.Exe]::Arquivo }; foreach ($n in "$Raiz\Darzek.exe", "$Kit\EXECUTAR_BIOS_TUNER.bat") { if (Test-Path -LiteralPath $n) { return $n } } }
function Get-IconeAtalho([bool]$bios) { if ($NoExe) { "$([Tuner.Exe]::Arquivo),0" } else { "$Kit\$(if (-not $bios -and -not $Instalado -and (Read-Config).modo_teste -eq $true) { 'darzek_teste.ico' } else { 'darzek.ico' })" } }
# Ate a 0.66, o programa se chamava BIOS 1-Click Tuner. Os atalhos desta instalacao, e so eles, passam a abrir o arquivo novo e ganham o nome novo.
function Get-AbridorAntigo { "$Raiz\$NomeAntigo.exe"; if ($Instalado) { "$(Split-Path $Raiz)\$NomeAntigo\$NomeAntigo.exe" } }
function Trocar-Atalhos([string[]]$onde) {
    $sh = New-Object -ComObject WScript.Shell; $antes = @(Get-AbridorAntigo); $agora = Get-Abridor
    foreach ($l in $onde | Where-Object { $_ } | Select-Object -Unique | ForEach-Object { Get-ChildItem -LiteralPath $_ -Filter *.lnk -File -ErrorAction SilentlyContinue }) {
        try {
            $a = $sh.CreateShortcut($l.FullName); $velho = $l.Name.StartsWith($NomeAntigo, [StringComparison]::OrdinalIgnoreCase); if ($a.TargetPath -notin $antes -and -not ($velho -and $a.TargetPath -eq $agora)) { continue }
            $a.TargetPath = $agora; $a.WorkingDirectory = $Raiz; $a.IconLocation = Get-IconeAtalho ($a.Arguments -eq '-EntrarNaBios'); $a.Save()
            if ($velho) { $n = "$($l.DirectoryName)\$NomePerfil0$($l.Name.Substring($NomeAntigo.Length))"; if (Test-Path -LiteralPath $n) { Remove-Item -LiteralPath $l.FullName -Force } else { Move-Item -LiteralPath $l.FullName $n } }
        } catch { Write-Verbose $_.Exception.Message }
    }
}
function Get-LugaresAtalho { [Environment]::GetFolderPath('Desktop'); [Environment]::GetFolderPath('CommonDesktopDirectory'); "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar" }
# Atalho feito por versao anterior, para esta mesma pasta: acerta o que ele abre e o icone.
function Update-Atalho([string]$pasta) {
    if ($NoExe) { return }   # um arquivo so: o atalho nao fica velho
    $arq = Get-NomeAtalho $pasta; if (-not (Test-Path -LiteralPath $arq)) { return }
    $a = (New-Object -ComObject WScript.Shell).CreateShortcut($arq); if ((Split-Path $a.TargetPath) -notin $Raiz, $Kit) { return }   # e de outra instalacao
    if ($a.TargetPath -ne (Get-Abridor) -or $a.IconLocation -ne "$(Get-IconeAtalho),0") { $null = New-Atalho $pasta }
}
