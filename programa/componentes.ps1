# Inventario salvo do PC e leitura do SPD (dados gravados no pente) por um relatorio do CPU-Z.
# O programa nao inclui nem baixa o CPU-Z: o usuario pega no site oficial e escolhe o arquivo.

function ConvertFrom-CpuZ([string[]]$linhas) {
    $pentes = @(); $p = $null; $x = $null; $bloco = ''; $gpus = @()
    foreach ($l in $linhas) {
        if ($l -match '^Memory SPD\s*$') { $bloco = 'spd'; continue }
        if ($l -match '^Display Adapters\s*$') { $bloco = 'gpu'; continue }
        if ($bloco -eq 'gpu') {
            if ($l -match '^Display adapter \d') { $gpus += [pscustomobject]@{ Nome = ''; Marca = '' } }
            elseif ($gpus -and $l -match '^\s+Name\s+(.+?)\s*$' -and -not $gpus[-1].Nome) { $gpus[-1].Nome = $Matches[1] }
            elseif ($gpus -and $l -match '^\s+Board Manufacturer\s+(.+?)\s*$') { $gpus[-1].Marca = $Matches[1] }
            continue
        }
        if ($bloco -ne 'spd') { continue }
        if ($l -match '^DIMM #\s+(\d+)') {
            $p = [pscustomobject]@{ Slot = [int]$Matches[1]; Tipo = ''; Fabricante = ''; Chip = ''; Peca = ''; GB = 0; Jedec = 0; Xmp = @() }; $pentes += $p; $x = $null; continue
        }
        if (-not $p) { continue }
        switch -Regex ($l) {
            '^(Monitoring|Dump of|DMI)\b' { $bloco = ''; break }
            '^\s+Memory type\s+(\S+)' { $p.Tipo = $Matches[1]; break }
            '^\s+(?:Module )?Manufacturer ?\(ID\)\s+(.+?)(?:\s+\((?:0x)?[0-9A-F]+\))?\s*$' { $p.Fabricante = $Matches[1]; break }
            '^\s+SDRAM Manufacturer ?\(ID\)\s+(.+?)(?:\s+\((?:0x)?[0-9A-F]+\))?\s*$' { $p.Chip = $Matches[1]; break }
            '^\s+Size\s+(\d+) MBytes' { $p.GB = [int]$Matches[1] / 1024; break }
            '^\s+Max (?:bandwidth|JEDEC)\s+.*\((\d+) MHz\)' { $p.Jedec = 2 * [int]$Matches[1]; break }   # 'Max JEDEC' vem depois e e o valor certo no CPU-Z 3
            '^\s+Part number\s+(.+?)\s*$' { $p.Peca = $Matches[1]; break }
            '^(?:XMP|EXPO) profile\s+(?:XMP|EXPO)-(\d+)' { $x = [pscustomobject]@{ MTs = [int]$Matches[1]; Volts = ''; CL = ''; Tempos = '' }; $p.Xmp += $x; break }
            '^\s+(?:VDD )?[Vv]oltage(?: level)?\s+([\d.]+) Volts' { if ($x) { $x.Volts = $Matches[1] }; break }
            '^\s+Max CL\s+(\d+)' { if ($x) { $x.CL = $Matches[1] }; break }
            '^\s+(?:XMP|EXPO) #?\d+\s+(\d+)\.\d+-(\d+)-(\d+)-(\d+)-.* @ (\d+) MHz' {
                # a tabela repete o perfil em varias velocidades; vale a linha do CL do perfil na velocidade cheia
                if ($x -and $Matches[1] -eq $x.CL -and 2 * [int]$Matches[5] -ge $x.MTs - 4) { $x.Tempos = "$($Matches[1])-$($Matches[2])-$($Matches[3])-$($Matches[4])" }; break
            }
        }
    }
    # o despejo bruto no fim repete "DIMM #" sem os campos
    [pscustomobject]@{ Pentes = @($pentes | Where-Object GB); Gpus = @($gpus | Where-Object Nome) }
}

# Anti-cheat que so roda com o jogo aberto. Com o GameGuard ativo, o CPU-Z abriu o driver e nao terminou (31/12/2026).
function Get-JogoProtegido([string[]]$nomes = (Get-Process).ProcessName) { @($nomes | Where-Object { $_ -match '^(GameMon|EasyAntiCheat|BEService|xhunter)' })[0] }
# Quanto mostrar em $s segundos, se da ultima vez levou $costuma. Desacelera perto do fim e nunca promete 100 antes da hora.
function Get-Andamento([double]$s, [int]$costuma) { if ($costuma -lt 3) { $costuma = 20 }; [math]::Min(95, 95 * (1 - [math]::Exp(-2.2 * $s / $costuma))) }
# Aceita .txt (relatorio pronto), .zip ou cpuz_x64.exe. Roda numa pasta temporaria e apaga tudo que criou.
# $enquanto roda durante a espera, para a tela de quem chama nao congelar.
function Get-DadosCpuZ([string]$arquivo, [scriptblock]$enquanto) {
    if ($arquivo -match '\.txt$') { $l = [IO.File]::ReadAllLines($arquivo, [Text.Encoding]::Default) }
    else {
        # ele roda como administrador: na pasta temporaria da pessoa, outro programa poderia trocar o arquivo ou por uma DLL ao lado
        $tmp = "$(if (Test-Admin) { "$env:SystemRoot\Temp" } else { $env:TEMP })\tuner_cpuz_$([Guid]::NewGuid().ToString('N'))"
        if (Test-Admin) { $ac = New-Object Security.AccessControl.DirectorySecurity; $ac.SetSecurityDescriptorSddlForm('O:BAG:BAD:P(A;OICI;FA;;;BA)(A;OICI;FA;;;SY)'); $null = [IO.Directory]::CreateDirectory($tmp, $ac) } else { $null = New-Item -ItemType Directory $tmp }
        try {
            if ($arquivo -match '\.zip$') { Expand-Archive -LiteralPath $arquivo $tmp } else { Copy-Item -LiteralPath $arquivo $tmp }
            $exe = Get-ChildItem $tmp -Recurse -Filter 'cpuz*.exe' | Sort-Object { $_.Name -notmatch 'x64' } | Select-Object -First 1
            if (-not $exe) { throw 'Não achei o CPU-Z nesse arquivo. Use a versão ZIP do site oficial, não o instalador.' }
            $a = Get-AuthenticodeSignature -LiteralPath $exe.FullName
            if ($a.Status -ne 'Valid' -or $a.SignerCertificate.GetNameInfo('SimpleName', $false) -notmatch '^CPUID') { throw 'Este CPU-Z não tem a assinatura digital da CPUID. Baixe de novo em cpuid.com.' }
            # -txt aceita so o nome: com um caminho, o CPU-Z termina sem erro e nao grava nada. O arquivo sai ao lado do exe.
            $rel = "$($exe.DirectoryName)\relatorio.txt"; $proc = Start-Process $exe.FullName -ArgumentList '-txt=relatorio' -PassThru
            $prazo = (Get-Date).AddSeconds(90); while (-not $proc.WaitForExit(40) -and (Get-Date) -lt $prazo) { if ($enquanto) { & $enquanto } }
            if (-not $proc.HasExited) { $proc.Kill(); throw 'O CPU-Z demorou demais e foi fechado. O driver dele pode ter ficado aberto: feche os jogos e reinicie o PC antes de tentar de novo.' }
            if (-not (Test-Path -LiteralPath $rel)) { throw 'O CPU-Z não gerou o relatório. Tente de novo ou use Escolher relatório .txt.' }
            $l = [IO.File]::ReadAllLines($rel, [Text.Encoding]::Default)
        } finally {
            foreach ($i in 1..5) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue; if (-not (Test-Path $tmp)) { break }; Start-Sleep -Milliseconds 500 }
        }
    }
    $r = ConvertFrom-CpuZ $l
    if (-not $r.Pentes) { throw 'O relatório não traz os dados dos pentes (seção Memory SPD).' }
    $r
}

# O winget da Microsoft, pelo caminho da instalacao. Pelo nome, o Windows acharia antes um falso na pasta da pessoa.
function Find-Winget { Get-AppxPackage Microsoft.DesktopAppInstaller -ErrorAction SilentlyContinue | Where-Object PublisherId -eq '8wekyb3d8bbwe' | ForEach-Object { "$($_.InstallLocation)\winget.exe" } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -Last 1 }
# CPU-Z ja instalado neste PC, ou $null.
function Find-CpuZ([string[]]$pastas) {
    if (-not $pastas) {
        $reg = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
        $pastas = @(Get-ItemProperty $reg -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like '*CPU-Z*' -and $_.InstallLocation } | ForEach-Object InstallLocation) + "$env:ProgramFiles\CPUID\CPU-Z"
    }
    $pastas | Where-Object { Test-Path -LiteralPath $_ } | ForEach-Object { Get-ChildItem -LiteralPath $_ -Filter 'cpuz*.exe' -File } | Select-Object -First 1 | ForEach-Object FullName
}

# --- Discos e rede direto do Windows ---
# Get-Disk, Get-PhysicalDisk e Get-NetAdapter fazem o mesmo, mas carregam modulos que somam uns 140 MB de memoria.
function Get-Cru($o, [string]$nome) { $o.CimInstanceProperties[$nome].Value }   # numero, mesmo se outro modulo tiver trocado por texto
$NomeBarramento = @{ 1 = 'SCSI'; 3 = 'ATA'; 6 = 'Fibre Channel'; 7 = 'USB'; 8 = 'RAID'; 9 = 'iSCSI'; 10 = 'SAS'; 11 = 'SATA'; 12 = 'SD'; 13 = 'MMC'; 15 = 'Virtual'; 16 = 'Espaços de Armazenamento'; 17 = 'NVMe'; 18 = 'SCM'; 19 = 'UFS' }
function Get-Discos {
    Get-CimInstance -Namespace root/Microsoft/Windows/Storage -ClassName MSFT_PhysicalDisk | Sort-Object { [int]$_.DeviceId } | ForEach-Object {
        [pscustomobject]@{ Id = $_.DeviceId; Nome = "$($_.FriendlyName)".Trim(); Gb = [math]::Round($_.Size / 1GB); Tipo = $(switch ([int](Get-Cru $_ 'MediaType')) { 3 { 'HDD' } 4 { 'SSD' } 5 { 'SCM' } default { '' } }); Liga = "$($NomeBarramento[[int](Get-Cru $_ 'BusType')])"; Saude = [int](Get-Cru $_ 'HealthStatus'); Cim = $_ }
    }
}
function Get-DiscoBoot { Get-CimInstance -Namespace root/Microsoft/Windows/Storage -ClassName MSFT_Disk -ErrorAction SilentlyContinue | Where-Object IsBoot | Select-Object -First 1 | ForEach-Object { [pscustomobject]@{ Particao = $(switch ([int](Get-Cru $_ 'PartitionStyle')) { 1 { 'MBR' } 2 { 'GPT' } default { 'RAW' } }) } } }
function Get-Redes { Get-CimInstance -Namespace root/StandardCimv2 -ClassName MSFT_NetAdapter | Where-Object { $_.HardwareInterface -and -not $_.Virtual } | Sort-Object InterfaceDescription }

# IP deste PC dentro da rede de casa, so quando a pessoa pede: fica fora de $d, do relatorio, do registro e do Modo nerd. Nao consulta a internet.
# So conta placa ligada e com roteador: as virtuais, de VPN ou maquina virtual, em geral nao tem.
function Get-MeuIp {
    [Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces() | Where-Object { $_.OperationalStatus -eq 'Up' -and $_.NetworkInterfaceType -notin 'Loopback', 'Tunnel' } | Sort-Object { switch ("$($_.NetworkInterfaceType)") { 'Ethernet' { 0 } 'Wireless80211' { 1 } default { 2 } } } | ForEach-Object {
        $p = $_.GetIPProperties(); if ($p.GatewayAddresses | Where-Object { "$($_.Address)" -notin '0.0.0.0', '::' }) { $p.UnicastAddresses | Where-Object { $_.Address.AddressFamily -eq 'InterNetwork' } | ForEach-Object { "$($_.Address)" } } } | Select-Object -First 1
}

# --- Pecas para a tela: { Icone; Nome; Linhas }. Sem numero de serie, endereco de rede nem nome de volume. ---
function Get-Pecas($d) {
    $um = { param([scriptblock]$b) try { @(& $b | ForEach-Object { "$_".Trim() } | Where-Object { $_ }) } catch { @() } }   # uma peca que nao responde nao esconde as outras
    $lista = [ordered]@{
        'Placa-mãe'      = 0xE950, { Get-NomeCurto $d.PlacaNome; if ($d.Rev -and $d.Rev.Nivel -ne 'modelo') { "Revisão: $(Get-TextoRevisao $d)" } }
        'BIOS'           = 0xE943, { $d.Bios; if ($d.RomMb) { "Chip de $($d.RomMb) MB" } }
        'Processador'    = 0xE9D9, { $d.Cpu; $c = Get-CimInstance Win32_Processor -Property NumberOfCores, NumberOfLogicalProcessors, SocketDesignation | Select-Object -First 1; "$($c.NumberOfCores) núcleos e $($c.NumberOfLogicalProcessors) threads, soquete $($c.SocketDesignation)" }
        'Memória'        = 0xE945, { foreach ($g in $d.Pentes | Group-Object) { "$($g.Count)x $($g.Name)" }; if ($d.MemSlots) { "Slots usados: $($d.MemSlots)" } }
        'Placa de vídeo' = 0xE7F4, { $cv = @(Get-ChavesVideo); foreach ($v in Get-CimInstance Win32_VideoController | Where-Object PNPDeviceID -like 'PCI*') { Get-NomeGpu $v $cv; "Driver $($v.DriverVersion)$(if ($v.DriverDate) { ", de $($v.DriverDate.ToString('dd/MM/yyyy'))" })" } }
        'Armazenamento'  = 0xEDA2, { foreach ($p in Get-Discos | Where-Object Liga -ne 'USB') { "$($p.Nome), $($p.Gb) GB, $("$($p.Tipo) $($p.Liga)".Trim())" } }
        'Rede'           = 0xE839, { Get-Redes | ForEach-Object InterfaceDescription }
        'Som'            = 0xE767, { Get-CimInstance Win32_SoundDevice | Where-Object PNPDeviceID -notlike 'BTH*' | ForEach-Object Name | Select-Object -Unique }   # fone Bluetooth costuma levar o nome do dono
        'Monitor'        = 0xE7F8, { $txt = { param($v) (-join ($v | Where-Object { $_ } | ForEach-Object { [char]$_ })).Trim() }; Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorID | ForEach-Object { "$(& $txt $_.ManufacturerName) $(& $txt $_.UserFriendlyName)" } }
        'Windows'        = 0xE770, { $o = Get-CimInstance Win32_OperatingSystem; $v = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'; $o.Caption -replace '^Microsoft '; "Versão $($v.DisplayVersion), compilação $($v.CurrentBuild).$($v.UBR)" }
    }
    foreach ($k in $lista.Keys) { $l = & $um $lista[$k][1]; if ($l) { [pscustomobject]@{ Icone = $lista[$k][0]; Nome = $k; Linhas = @($l) } } }
}

# --- Inventario ---
function Get-ArquivoInventario {
    $b = Get-CimInstance Win32_BaseBoard   # so a placa-mae: trocar pecas nao pode mudar o nome do arquivo
    $txt = "$($b.Manufacturer)|$($b.Product)|$($b.SerialNumber)|$((Get-CimInstance Win32_ComputerSystemProduct).UUID)"
    $h = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($txt))).Replace('-', '').Substring(0, 12)
    "$Dados\backups\inventario_$h.json"
}
function Read-Inventario([string]$arquivo) { if (Test-Path -LiteralPath $arquivo) { Get-Content -LiteralPath $arquivo -Raw -Encoding UTF8 | ConvertFrom-Json } }
function Save-Inventario([string]$arquivo, $d, $spd, $manual) {
    $o = [ordered]@{ Data = (Get-Date -Format 'dd/MM/yyyy HH:mm'); Cpu = $d.Cpu; Memoria = $d.PentesId; Gpu = $d.Gpu; Bios = $d.Bios; Spd = $spd; Manual = $manual }
    $null = New-Item -ItemType Directory -Force (Split-Path $arquivo)
    [IO.File]::WriteAllText($arquivo, (ConvertTo-Json $o -Depth 6))
}
# O que mudou desde o ultimo inventario.
function Compare-Inventario($inv, $d) {
    if (-not $inv) { return }
    foreach ($c in @('Processador', $inv.Cpu, $d.Cpu), @('Memória', $inv.Memoria, $d.PentesId), @('Placa de vídeo', $inv.Gpu, $d.Gpu), @('BIOS', ("$($inv.Bios)" -replace ' \(.*'), ($d.Bios -replace ' \(.*'))) {
        if ($c[1] -ne $c[2]) { [pscustomobject]@{ Peca = $c[0]; Antes = $c[1]; Agora = $c[2] } }
    }
}
# Apelido curto das pecas, para notar troca: so os modelos entram na conta, e nenhum aparece.
function Get-MarcaPecas($d) { [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes("$($d.Id[0..1] -join '|')|$($d.Cpu)|$($d.PentesId)|$($d.Gpu)"))).Replace('-', '').Substring(0, 12) }
# O que perguntar ao fechar: nada, o primeiro relatorio, ou um novo porque as pecas mudaram. relatorio_pedido e das versoes ate a 0.65.
function Get-PedidoRelatorio($c, [string]$marca) { if ($c.relatorio_pecas) { if ($c.relatorio_pecas -ne $marca) { 'mudou' } } elseif (-not $c.relatorio_pedido) { 'primeiro' } }
# Completa o diagnostico com o SPD ou com o que o usuario informou, se a memoria ainda for a mesma.
function Add-DadosMemoria($d, $inv) {
    if ($inv.Manual.Placa) { $d.PlacaNome = $inv.Manual.Placa }
    if (-not $inv -or $inv.Memoria -ne $d.PentesId) { return }
    if ($inv.Manual) { $d.Manual = $inv.Manual }
    if ($inv.Spd) {
        $d.Spd = $inv.Spd
        $vel = @($inv.Spd.Pentes | ForEach-Object { if ($_.Xmp) { $_.Xmp[0].MTs } else { $_.Jedec } })
        $d.MemAnunciada = ($vel | Measure-Object -Minimum).Minimum; $d.MemFonte = 'lido do pente'
        $q = $inv.Spd.Pentes | Where-Object Xmp | Sort-Object { $_.Xmp[0].MTs } | Select-Object -First 1
        $d.SemXmp = [bool]($inv.Spd.Pentes | Where-Object { -not $_.Xmp })
        if ($q) {
            $d.MemPerfil = (@("$($q.Xmp[0].MTs) MT/s", $q.Xmp[0].Tempos, $(if ($q.Xmp[0].Volts) { "$($q.Xmp[0].Volts) V" })) | Where-Object { $_ }) -join ', '
            if (@($q.Xmp).Count -gt 1 -and $q.Xmp[1].MTs -lt $q.Xmp[0].MTs) { $d.MemPerfil2 = $q.Xmp[1].MTs }
        }
    } elseif ($inv.Manual.Velocidade) { $d.MemAnunciada = [int]$inv.Manual.Velocidade; $d.MemFonte = 'informado por você' }
}
