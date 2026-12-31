# Pensa em upgrade?: o que mais aperta hoje e o que este PC aguenta. O banco (banco.json) so tem dado de pagina oficial, com o link e a data em que foi conferido.
function Get-Banco { Read-Texto 'banco.json' | ConvertFrom-Json }
# Leitura rapida do uso. Roda em segundo plano.
function Get-UsoAgora {
    $o = Get-CimInstance Win32_OperatingSystem; $m = @(Get-CimInstance Win32_PhysicalMemory -Property Capacity, SMBIOSMemoryType); $pg = @(Get-CimInstance Win32_PageFileUsage -ErrorAction SilentlyContinue)
    $letra = $env:SystemDrive.TrimEnd(':'); $v = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$env:SystemDrive'"; $n = Get-CimInstance -Namespace root/Microsoft/Windows/Storage -ClassName MSFT_Partition -ErrorAction SilentlyContinue | Where-Object { "$($_.DriveLetter)" -eq $letra } | Select-Object -First 1 | ForEach-Object DiskNumber
    [pscustomobject]@{
        MemTotal = $(if ($t = ($m | Measure-Object Capacity -Sum).Sum) { [math]::Round($t / 1GB) } else { [math]::Round($o.TotalVisibleMemorySize / 1MB) }); MemUso = [math]::Round(($o.TotalVisibleMemorySize - $o.FreePhysicalMemory) / 1MB, 1); MemPct = [math]::Round(100 * ($o.TotalVisibleMemorySize - $o.FreePhysicalMemory) / $o.TotalVisibleMemorySize)
        MemTipo = $(switch ([int]($m | Select-Object -First 1).SMBIOSMemoryType) { 24 { 'DDR3' } 26 { 'DDR4' } 34 { 'DDR5' } default { '' } }); PagPico = [math]::Round(($pg | Measure-Object PeakUsage -Sum).Sum / 1KB, 1); Horas = [math]::Max(1, [math]::Round(((Get-Date) - $o.LastBootUpTime).TotalHours))
        DiscoLivre = [math]::Round($v.FreeSpace / 1GB); DiscoTotal = [math]::Round($v.Size / 1GB); DiscoTipo = "$((Get-Discos | Where-Object { "$($_.Id)" -eq "$n" } | Select-Object -First 1).Tipo)"
        # texto livre da placa: "SOCKET 0" ou "U3E1" nao sao nome de soquete
        Soquete = $(if ("$(@(Get-CimInstance -Query 'SELECT SocketDesignation FROM Win32_Processor')[0].SocketDesignation)" -match '(?i)\b(AM\d|FM\d\+?|s?TRX?\d+|LGA ?\d{3,4})\b') { $Matches[1].ToUpper() -replace ' ' })
    }
}
# Tom: muda (vale agir), info (de olho) ou ok. $cheia: vezes em que o Windows anotou falta de memoria.
function Get-ApertoMemoria($u, [int]$cheia, [int]$max) {
    $tom = if ($cheia -or $u.MemPct -ge 85 -or $u.PagPico -ge $u.MemTotal * 0.25 -or $u.MemTotal -le 8) { 'muda' } elseif ($u.MemPct -ge 70 -or $u.PagPico -ge $u.MemTotal * 0.1) { 'info' } else { 'ok' }
    $alvo = foreach ($g in 16, 32, 64, 128) { if ($g -gt $u.MemTotal) { $g; break } }; if ($max -and $alvo -gt $max) { $alvo = 0 }
    [pscustomobject]@{ Tom = $tom; Alvo = [int]$alvo; NoMaximo = [bool]($max -and $u.MemTotal -ge $max) }
}
function Get-ApertoDisco($u) { $p = if ($u.DiscoTotal) { 100 * $u.DiscoLivre / $u.DiscoTotal } else { 100 }; if ($u.DiscoTipo -eq 'HDD' -or ($p -lt 10 -and $u.DiscoLivre -lt 60)) { 'muda' } elseif ($p -lt 20 -and $u.DiscoLivre -lt 150) { 'info' } else { 'ok' } }
# Placa de video, processador e o resto do PC juntos. $null = sem placa de video para somar.
# O processador passa do consumo padrao quando trabalha pesado: nos Ryzen, ate 1,35 vez; na Intel, vale o pico que ela informa. A conta deixa 30% de sobra e nunca pede menos que a fabricante da placa de video.
# Tom: erro (a fonte nao chega la), muda (chega, com menos de 10% alem), ok ou '' (a pessoa ainda nao informou a fonte)
# Extras, com o teto do que as fabricantes informam: 5 W por pente (Crucial) e, no water cooler, bomba de ate 6 W e 3,6 W por ventoinha, com sobra para luzes e tela.
$WattsPente = 5
$Waters = [ordered]@{ nao = @{ T = 'Não uso'; W = 0 }; '120' = @{ T = '120 ou 140 mm'; W = 15; Cpu = 65 }; '240' = @{ T = '240 ou 280 mm'; W = 20; Cpu = 120 }; '360' = @{ T = '360 ou 420 mm'; W = 25; Cpu = 170 } }   # Cpu: ate que consumo padrao ele costuma dar conta
function Get-ContaFonte($placa, $cpu, [int]$watts, [int]$extra = 0) {
    if (-not $placa) { return }
    $c = if ($cpu.pico) { [int]$cpu.pico } elseif ($cpu) { [int][math]::Round($cpu.tdp * 1.35) } else { 0 }; $soma = if ($cpu) { $placa.watts + $c + 75 + $extra } else { 0 }; $pede = [int][math]::Max($placa.fonte, [math]::Ceiling($(if ($soma) { $soma } elseif (-not $placa.fonte) { $placa.watts + 225 }) * 1.3 / 50) * 50)   # sem o processador e sem o minimo da fabricante, conta um processador comum
    [pscustomobject]@{ Cpu = $c; Resto = 75; Soma = $soma; Pede = $pede; Tom = $(if (-not $watts) { '' } elseif ($watts -lt $pede) { 'erro' } elseif (10 * $watts -lt 11 * $pede) { 'muda' } else { 'ok' }) }
}
# Nome para a tela, com a memoria: "GeForce RTX 5060 Ti (8 ou 16 GB)". Ha placas vendidas com dois tamanhos.
function Get-NomeVideo($g) { $q = @("$($g.gb)" -split '/'); "$($g.nome -replace ' \d+ GB$') ($(if ($q.Count -gt 1) { T "$($q[0]) ou $($q[1]) GB" } else { "$($q[0]) GB" }))" }
# A peca do banco que e a mesma do PC. O nome tem de terminar ali: 5600 nao e 5600X, e RTX 3060 nao e RTX 3060 Ti.
function Get-DoBanco($lista, [string]$nome) { $nome = $nome -replace '\((R|TM)\)' -replace '\s+', ' '; $lista | Where-Object { $nome -match "(?i)\b$([regex]::Escape(($_.nome -replace ' \d+ GB$')))(?!\w)(?! (XT|XTX|GRE|Ti|SUPER|Laptop|Mobile)\b)" } | Select-Object -First 1 }
function Get-Chipset([string]$placa) { [regex]::Match($placa, '(?i)(A[356]20|B[3458]50|B650E?|B840|X[345]70|X[68]70E?|H[45678]10|B[45678]60|H[4567]70|Z[45678]90)').Value.ToUpper() }
# 0 = a fabricante diz que nao, 1 = sim, 2 = so com uma BIOS especial, 3 = sim, mas a placa pode precisar de uma BIOS mais nova. Sem saber o chipset, nao esconde nada.
function Get-AceitaCpu($banco, [string]$chipset, $cpu) { if (-not $chipset -or -not $banco.chipsets.$chipset) { 1 } else { [int]$banco.chipsets.$chipset."$($cpu.linha)" } }
# Video proprio, para quem monta sem placa de video. Intel: so os F nao tem. AMD: no AM5, idem; no AM4, so os G.
function Test-TemVideo($c) { if ($c.marca -eq 'Intel') { $c.nome -notmatch 'F( Plus)?$' } elseif ($c.soquete -eq 'AM5') { $c.nome -notmatch 'F$' } else { $c.nome -match 'G(T|E)?$' } }
# Compara com o processador de hoje. So e upgrade o que nao perde em nada: geracao, nucleos e cache.
function Get-Troca($c, $meu) {
    $x3d = $c.l3 -ge 96 -and $meu.l3 -lt 96
    if ($c.geracao -ge $meu.geracao -and (-not $c.p -or ($c.p -ge $meu.p -and $c.ghz -ge $meu.ghz)) -and $c.nucleos -ge $meu.nucleos -and $c.l3 -ge $meu.l3 -and ($c.geracao -gt $meu.geracao -or $c.nucleos -gt $meu.nucleos -or $x3d)) { 'upgrade', "$(if ($x3d) { 'O cache extra (3D V-Cache) costuma aparecer mais nos jogos.' })" }   # sempre dois textos: com um so, [0] viraria a primeira letra
    elseif ($c.geracao -eq $meu.geracao -and $c.nucleos -eq $meu.nucleos -and $c.l3 -eq $meu.l3) { 'downgrade', 'Quase igual ao seu: a diferença costuma ser pequena.' }
    elseif ($c.nucleos -gt $meu.nucleos -or $c.geracao -gt $meu.geracao -or $x3d) { 'downgrade', 'Ganha em uma parte e perde em outra, como geração, núcleos ou cache. Veja testes dos programas que você usa.' }
    else { 'downgrade', 'É mais fraco que o seu.' }
}

# --- Montar um PC: o que cabe e o que nao combina ---
$Tamanhos = 'Mini-ITX', 'Micro-ATX', 'ATX', 'E-ATX'   # do menor para o maior: um gabinete recebe o seu tamanho e os menores
$OpcoesMem = @{ DDR4 = @{ Gb = 8, 16, 32; Vel = 2666, 3200, 3600, 4000; Padrao = 3200; Limite = 3200 }; DDR5 = @{ Gb = 8, 16, 24, 32, 48, 64; Vel = 4800, 5200, 5600, 6000, 6400, 7200, 8000; Padrao = 5600; Limite = 5600 } }   # Limite: acima dele, e memoria com XMP ou EXPO
function Test-Cabe([string]$gabinete, [string]$placa) { [array]::IndexOf($Tamanhos, $gabinete) -ge [array]::IndexOf($Tamanhos, $placa) }
# O que nao combina na montagem, do banco e das escolhas. Cada aviso: tom e texto. $e.Mae vazia = outra marca: vale so o tamanho.
function Get-AvisosMontagem($banco, $e, [string]$tipo, [string]$tamanho) {
    $c = $e.Cpu; $g = $e.Placa; $m = $e.Mae; $wt = $Waters[$e.Water]; $sata = $e.Ssd + $e.Hds; $gb = $e.Pentes * $e.Gb
    if ($c -and $e.Chip) { switch (Get-AceitaCpu $banco $e.Chip $c) { 0 { , @('erro', "O chipset $($e.Chip) não aceita este processador.") } 2 { , @('muda', "Com o chipset $($e.Chip), a AMD diz que ele só funciona com uma BIOS especial, que nem toda placa tem.") } 3 { , @('muda', 'Esta placa pode precisar de uma BIOS mais nova para ligar com este processador. Pergunte na loja se ela já vem atualizada.') } } }
    if ($c -and $e.Marca -eq 'sem' -and -not (Test-TemVideo $c)) { , @('erro', 'Este processador não tem vídeo próprio: sem placa de vídeo, a tela não liga.') }
    if ($m.slots -and $e.Pentes -gt $m.slots) { , @('erro', "Esta placa tem só $($m.slots) slots de memória.") }
    if ($m.max -and $gb -gt $m.max) { , @('erro', "Esta placa aceita até $($m.max) GB de memória, e você escolheu $gb GB.") }
    if ($m -and $e.Nvme -gt $m.m2) { , @('erro', "SSDs NVMe demais: esta placa recebe até $($m.m2).") }
    if ($m -and $sata -gt $m.sata) { , @('erro', "Discos SATA demais: esta placa tem $($m.sata) portas, e você escolheu $sata.") }
    elseif ($m.divide -and ($e.Nvme -ge 2 -or $e.Ssd + $e.Hds -ge 3)) { , @('info', 'Nesta placa, alguns encaixes dividem o mesmo caminho: usar todos os M.2 pode desligar portas SATA ou um slot PCIe. Veja a ficha dela.') }
    if ($e.Gab -and $tamanho -and -not (Test-Cabe $e.Gab $tamanho)) { , @('erro', "Um gabinete $($e.Gab) não recebe uma placa $tamanho.") }
    if (($e.Gab -eq 'Mini-ITX' -and $e.Water -in '240', '360') -or ($e.Gab -eq 'Micro-ATX' -and $e.Water -eq '360')) { , @('muda', 'Radiador grande para um gabinete pequeno: veja na ficha do gabinete qual tamanho ele aceita.') }
    if ($c -and $wt.W -and $c.tdp -gt $wt.Cpu) { , @('muda', "Consumo padrão de $($c.tdp) W. É bastante para um water cooler de $(T $wt.T): veja na página dele quais processadores ele atende.") } elseif ($c -and $c.tdp -ge 105 -and -not $wt.W) { , @('info', "Consumo padrão de $($c.tdp) W. Confira se o cooler escolhido aguenta.") }
    if ($e.Pentes -eq 1) { , @('info', 'Com 1 pente só, a memória fica mais lenta. Prefira dois iguais.') } elseif ($e.Pentes -eq 4) { , @('info', 'Com 4 pentes, a memória costuma aceitar menos velocidade do que com 2.') }
    if ($e.Vel -gt $OpcoesMem[$tipo].Limite) { , @('info', "Memória de $($e.Vel) MT/s só chega lá com o XMP ou o EXPO ligado na BIOS, e nem todo processador aguenta.") }
    if ($g.cabos) { , @('info', "Cabos de energia: $($g.cabos) pinos, segundo a fabricante. Outros modelos da mesma placa podem pedir outro cabo.") }
}
