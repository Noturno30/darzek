# Saude do PC: le o registro de eventos do Windows e diz, em palavras simples, o que vale investigar.
# So leitura. Um registro e uma pista, nunca uma prova: os textos dizem "suspeito", e nao "culpado".

# Sem eventos ou sem aquele provedor, o Windows devolve erro: isso e "nada", e nao falha. Falha de verdade sobe.
function Get-Eventos([hashtable]$filtro, [int]$max = 2000) {
    try { @(Get-WinEvent -FilterHashtable $filtro -MaxEvents $max -ErrorAction Stop) }
    catch { if ($_.FullyQualifiedErrorId -match '^(NoMatchingEventsFound|NoMatchingProvidersFound|LogsAndProvidersDontOverlap)' -or $_.Exception.Message -match 'provider|provedor|proveedor|0x80070057|Par.metro incorreto|parameter is incorrect') { return }; throw }
}
# Cada queda de energia ou travamento: quando o PC voltou, ate quando o Windows estava vivo e se ja estava desligando.
function Get-Quedas([datetime]$desde) {
    $vivo = @(Get-Eventos @{ LogName = 'System'; ProviderName = 'EventLog'; Id = 6008; StartTime = $desde } | ForEach-Object {
            $b = $_.Properties | Where-Object { $_.Value -is [byte[]] } | Select-Object -First 1 | ForEach-Object Value
            # os 16 primeiros bytes sao a hora local em que o Windows foi visto pela ultima vez
            if ($b.Length -ge 16) { try { [pscustomobject]@{ Volta = $_.TimeCreated; Vivo = [datetime]::new([BitConverter]::ToUInt16($b, 0), [BitConverter]::ToUInt16($b, 2), [BitConverter]::ToUInt16($b, 6), [BitConverter]::ToUInt16($b, 8), [BitConverter]::ToUInt16($b, 10), [BitConverter]::ToUInt16($b, 12)) } } catch { } } })
    $pedidos = @(Get-Eventos @{ LogName = 'System'; ProviderName = 'User32'; Id = 1074; StartTime = $desde.AddMinutes(-15) } | ForEach-Object TimeCreated); $ligou = @(Get-Eventos @{ LogName = 'System'; ProviderName = 'EventLog'; Id = 6005; StartTime = $desde.AddMinutes(-15) } | ForEach-Object TimeCreated)
    foreach ($e in Get-Eventos @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $desde }) {
        $x = @{}; foreach ($n in ([xml]$e.ToXml()).Event.EventData.Data) { $x[$n.Name] = $n.'#text' }
        # o aviso do mesmo inicio do Windows: no maximo um minuto de diferenca
        $v = $vivo | Where-Object { [math]::Abs(($_.Volta - $e.TimeCreated).TotalSeconds) -le 60 } | Sort-Object { [math]::Abs(($_.Volta - $e.TimeCreated).TotalSeconds) } | Select-Object -First 1 | ForEach-Object Vivo
        # pedido de desligar que ficou pela metade: sem o Windows ter ligado de novo entre o pedido e a queda
        $ped = if ($v) { $pedidos | Where-Object { $_ -le $v.AddMinutes(1) -and $_ -ge $v.AddMinutes(-10) } | Sort-Object -Descending | Select-Object -First 1 }; if ($ped -and ($ligou | Where-Object { $_ -gt $ped -and $_ -le $v.AddMinutes(1) })) { $ped = $null }
        $tipo = if ([uint64]"0$($x.BugcheckCode)") { 'azul' } elseif ([uint64]"0$($x.PowerButtonTimestamp)" -or $x.LongPowerButtonPressDetected -eq 'true') { 'botao' } elseif ([uint64]"0$($x.SleepInProgress)") { 'sono' } elseif ($ped) { 'desligando' } else { 'queda' }
        [pscustomobject]@{ Quando = $(if ($v) { $v } else { $e.TimeCreated }); Tipo = $tipo; Codigo = [uint32]"0$($x.BugcheckCode)"; Cedo = [bool]($v -and ($ligou | Where-Object { $_ -le $v.AddMinutes(1) -and $_ -ge $v.AddMinutes(-2) })) }   # Cedo: caiu nos primeiros minutos depois de ligar
    }
}
# Eventos por tema: provedor, numeros e o que contar.
$TemasSaude = [ordered]@{
    disco    = @(@{ P = 'disk'; I = 7, 11, 51, 153 }, @{ P = 'storahci'; I = , 129 }, @{ P = 'stornvme'; I = 11, 129 }, @{ P = 'Ntfs'; I = , 55 }, @{ P = 'Microsoft-Windows-Ntfs'; I = , 55 })
    placa    = @(, @{ P = 'Microsoft-Windows-WHEA-Logger'; I = 1, 17, 18, 19, 20, 46, 47 })
    video    = @(@{ P = 'Display'; I = , 4101 }, @{ P = 'nvlddmkm'; I = 13, 14, 153 })
    memoria  = @(, @{ P = 'Microsoft-Windows-MemoryDiagnostics-Results'; I = 1102, 1202 })
    cheia    = @(, @{ P = 'Microsoft-Windows-Resource-Exhaustion-Detector'; I = , 2004 })
    calor    = @(, @{ P = 'Microsoft-Windows-Kernel-Processor-Power'; I = , 37 })
}
$NomeTema = @{ disco = 'discos'; placa = 'hardware'; video = 'placa de vídeo'; memoria = 'teste de memória'; cheia = 'memória cheia'; calor = 'limite do processador' }
# $conta: a pessoa disse que resolveu as quedas nesta data; as de antes nao entram. O resto (disco, hardware...) continua valendo
function Get-Saude([int]$dias = 30, [string]$conta) {
    $desde = (Get-Date).AddDays(-$dias); $corte = $desde; $c = [datetime]::MinValue; if ([datetime]::TryParse($conta, [Globalization.CultureInfo]::InvariantCulture, 'RoundtripKind', [ref]$c) -and $c -gt $desde) { $corte = $c } $r = [ordered]@{ Dias = $dias; Leu = $true; Faltou = @(); Desde = $corte; Quedas = @(); Temas = [ordered]@{}; Programas = @() }
    try { $velho = (Get-WinEvent -LogName System -Oldest -MaxEvents 1 -ErrorAction Stop).TimeCreated; if ($velho -gt $desde) { $r.Dias = [math]::Max(1, [int]((Get-Date) - $velho).TotalDays) } } catch { Write-Verbose $_.Exception.Message }   # sem a data mais antiga, vale o prazo pedido
    # cada parte por si: uma que falha nao esconde as outras
    try { $r.Quedas = @(Get-Quedas $corte) } catch { $r.Leu = $false; $r.Faltou += 'desligamentos e tela azul' }
    foreach ($t in $TemasSaude.Keys) { try { $r.Temas[$t] = @(foreach ($f in $TemasSaude[$t]) { Get-Eventos @{ LogName = 'System'; ProviderName = $f.P; Id = $f.I; StartTime = $desde } | ForEach-Object { [pscustomobject]@{ Quando = $_.TimeCreated; Id = $_.Id } } }) } catch { $r.Leu = $false; $r.Faltou += $NomeTema[$t] } }
    try { $r.Programas = @(Get-Eventos @{ LogName = 'Application'; ProviderName = 'Application Error'; Id = 1000; StartTime = $desde } 300 | Group-Object { "$($_.Properties[0].Value)" } | Where-Object { $_.Name -and $_.Count -ge 3 } | Sort-Object Count -Descending | Select-Object -First 5 | ForEach-Object { [pscustomobject]@{ Nome = $_.Name; Vezes = $_.Count } })
    } catch { $r.Leu = $false; $r.Faltou += 'programas que fecham' }
    [pscustomobject]$r
}
# Codigo de tela azul para o suspeito mais comum. Nomes oficiais da Microsoft; o resto cai em "outro".
$TelaAzul = @{
    0x1A = 'MEMORY_MANAGEMENT', 'memoria'; 0x50 = 'PAGE_FAULT_IN_NONPAGED_AREA', 'memoria'; 0x12B = 'FAULTY_HARDWARE_CORRUPTED_PAGE', 'memoria'; 0x4E = 'PFN_LIST_CORRUPT', 'memoria'
    0x124 = 'WHEA_UNCORRECTABLE_ERROR', 'peca'; 0x101 = 'CLOCK_WATCHDOG_TIMEOUT', 'peca'; 0x9C = 'MACHINE_CHECK_EXCEPTION', 'peca'
    0x116 = 'VIDEO_TDR_FAILURE', 'video'; 0x117 = 'VIDEO_TDR_TIMEOUT_DETECTED', 'video'; 0x119 = 'VIDEO_SCHEDULER_INTERNAL_ERROR', 'video'
    0x24 = 'NTFS_FILE_SYSTEM', 'disco'; 0x77 = 'KERNEL_STACK_INPAGE_ERROR', 'disco'; 0x7A = 'KERNEL_DATA_INPAGE_ERROR', 'disco'; 0x7B = 'INACCESSIBLE_BOOT_DEVICE', 'disco'; 0xF4 = 'CRITICAL_OBJECT_TERMINATION', 'disco'
    0x0A = 'IRQL_NOT_LESS_OR_EQUAL', 'driver'; 0xD1 = 'DRIVER_IRQL_NOT_LESS_OR_EQUAL', 'driver'; 0x3B = 'SYSTEM_SERVICE_EXCEPTION', 'driver'; 0x1E = 'KMODE_EXCEPTION_NOT_HANDLED', 'driver'; 0x7E = 'SYSTEM_THREAD_EXCEPTION_NOT_HANDLED', 'driver'; 0x9F = 'DRIVER_POWER_STATE_FAILURE', 'driver'; 0x133 = 'DPC_WATCHDOG_VIOLATION', 'driver'; 0x139 = 'KERNEL_SECURITY_CHECK_FAILURE', 'driver'; 0xEF = 'CRITICAL_PROCESS_DIED', 'driver'
}
$DizSuspeito = @{ memoria = 'memória'; peca = 'processador, memória ou energia'; video = 'placa de vídeo ou o driver dela'; disco = 'disco'; driver = 'driver'; outro = 'ainda não dá para dizer' }

# Mesmo formato dos itens de Get-Problemas, para aparecer na mesma tela.
function Get-ProblemasSaude($h, $d) {
    if (-not $h) { return }
    $novo = { param($id, $titulo) [pscustomobject]@{ Id = $id; Titulo = $titulo; Estado = 'muda'; Causa = ''; Itens = @(); Extras = @(); Infos = @(); Notas = @(); Passos = @(); Nao = @(); Links = [ordered]@{}; Abrir = ''; Acao = $null; Grupo = 'registro' } }
    if (-not $h.Leu) { $p0 = & $novo 'registro' 'Registros do Windows'; $p0.Estado = 'nao'; $p0.Causa = 'Não consegui ler o registro de eventos do Windows.'; $p0.Passos = @('Feche o programa e abra de novo, aceitando o pedido de administrador.'); if (-not $h.Faltou -or $h.Faltou.Count -gt $TemasSaude.Count) { return $p0 }; $p0.Causa = 'Não consegui ler uma parte dos registros do Windows. O que consegui ler está nesta lista.'; $p0.Infos = @(@{ N = 'Faltou ler'; V = (@($h.Faltou | ForEach-Object { T $_ }) -join ', ') }) }
    $dia = { param($x) $x.ToString('dd/MM HH:mm') }; $lista = @(); $guarde = 'Guarde uma cópia dos seus arquivos importantes antes de testar.'
    $quando = { param($l) $l = @($l | Sort-Object Quando -Descending); @{ N = 'Últimas vezes'; V = (@($l | Select-Object -First 8 | ForEach-Object { & $dia $_.Quando }) -join ', ') + $(if ($l.Count -gt 8) { ' ...' }) } }

    # --- quedas repentinas: sem tela azul, sem botao e sem pedido de desligar
    $q = @($h.Quedas | Where-Object Tipo -eq 'queda'); $fim = @($h.Quedas | Where-Object Tipo -eq 'desligando')
    $dq = if ($h.Desde) { [math]::Max(1, [math]::Min($h.Dias, [int][math]::Ceiling(((Get-Date) - $h.Desde).TotalDays))) } else { $h.Dias }
    if ($q) {
        $p = & $novo 'desliga' 'O PC desliga ou reinicia sozinho'; $meio = @($q | Where-Object { -not $_.Cedo }); $sete = @($meio | Where-Object { $_.Quando -gt (Get-Date).AddDays(-7) }).Count; $cedo = $q.Count - $meio.Count
        $p.Estado = if ($sete -or $meio.Count -ge 3 -or $cedo -ge 5) { 'muda' } else { 'info' }
        $p.Causa = if ($dq -eq 1 -and $q.Count -eq 1) { 'No último dia, o PC apagou de repente uma vez, sem dar tempo de o Windows anotar o motivo.' } elseif ($dq -eq 1) { "No último dia, o PC apagou de repente $($q.Count) vezes, sem dar tempo de o Windows anotar o motivo." } elseif ($q.Count -eq 1) { "Nos últimos $dq dias, o PC apagou de repente uma vez, sem dar tempo de o Windows anotar o motivo." } else { "Nos últimos $dq dias, o PC apagou de repente $($q.Count) vezes, sem dar tempo de o Windows anotar o motivo." }
        $p.Notas = @('Quando nem tela azul aparece, o mais comum é faltar energia: tomada, filtro de linha, cabo ou a fonte. Depois vêm calor demais e memória ou processador acelerado além do que aguenta.', 'Se foi queda de luz, ou se você tirou da tomada ou limpou o CMOS nesses dias, pode ignorar.')
        $p.Infos = @((& $quando $q), @{ N = 'Nos últimos 7 dias, com o PC já em uso'; V = "$sete" }) + @(if ($cedo) { @{ N = 'Logo depois de ligar'; V = "$cedo" } })
        if ($cedo) { $p.Notas += 'As que vieram logo depois de ligar podem ser você: desligar no botão ou entrar na BIOS também conta. Se não foi, desconfie de fonte ou memória.' }
        if ($d.Notebook) { $p.Notas += 'Em notebook, veja primeiro se a bateria acabou nessas horas ou se o carregador estava solto.' }
        if ($sete -eq 0) { $p.Notas += 'Não aconteceu nos últimos 7 dias. Se você trocou uma peça, pode ter resolvido.' }
        if ($h.Temas.placa) { $p.Notas += 'A placa também registrou erros de hardware. Veja o item Erros de hardware nesta lista.' }
        $p.Passos = @('Ligue o PC direto em outra tomada, sem filtro de linha, extensão ou nobreak.', 'Com o PC fora da tomada, confira se os cabos da fonte estão firmes: o maior, da placa-mãe, o do processador e o da placa de vídeo.', 'Veja quando acontece. Se for só em jogo pesado, desconfie da fonte ou do calor. Se for a qualquer hora, até parado, desconfie da fonte, de um cabo ou da tomada.', 'Limpe a poeira e confira se todas as ventoinhas giram.', 'Desligue o XMP na BIOS por alguns dias. Se parar de acontecer, era a memória acelerada.', 'Se continuar, teste com outra fonte, de potência certa e boa marca. É o teste que mais resolve.')
        $p.Nao = @('Não abra a fonte de energia: ela guarda carga mesmo fora da tomada.', 'Não continue usando se sentir cheiro de queimado ou ouvir estalos. Tire da tomada.')
        $p.Acao = @{ T = 'Já resolvi: contar a partir de agora'; F = 'saude' }; $p.Links['Página da Microsoft'] = 'https://learn.microsoft.com/troubleshoot/windows-client/performance/event-id-41-restart'; $lista += $p
    }
    if ($fim) {
        $p = & $novo 'desligando' 'A energia acabou antes de o Windows terminar'; $p.Estado = 'info'
        $p.Causa = 'O Windows já estava desligando ou reiniciando quando ficou sem energia. Em geral, alguém desligou o filtro de linha ou segurou o botão cedo demais.'
        $p.Infos = @(& $quando $fim); $p.Passos = @('Espere as luzes e as ventoinhas pararem antes de desligar a tomada.', 'Se o PC demora muito para desligar, atualize o Windows e os drivers.', 'Se você não cortou a energia, trate como desligamento repentino: confira tomada, cabos e fonte.')
        $lista += $p
    }
    if ($z = @($h.Quedas | Where-Object Tipo -eq 'sono')) {
        $p = & $novo 'sono' 'O PC não acordou da suspensão'; $p.Estado = 'info'; $p.Causa = "O PC perdeu a energia ou travou enquanto dormia, $($z.Count) vez(es). Em notebook, em geral é só a bateria que acabou."; $p.Infos = @(& $quando $z)
        $p.Passos = @('Em notebook, carregue antes de deixar suspenso por muito tempo.', 'Atualize o driver da placa de vídeo pelo site da fabricante.', 'Procure uma BIOS mais nova para a sua placa e revisão exatas.', 'Se incomodar, troque a suspensão por desligar ou hibernar.'); $lista += $p
    }
    # --- segurou o botao: travou
    if ($b = @($h.Quedas | Where-Object Tipo -eq 'botao')) {
        $p = & $novo 'travou' 'O PC trava e só volta no botão'; $p.Estado = if ($b.Count -ge 2) { 'muda' } else { 'info' }
        $p.Causa = "O PC foi desligado segurando o botão $($b.Count) vez(es) nos últimos $($h.Dias) dias. Isso costuma ser feito quando a tela congela."; $p.Infos = @(& $quando $b)
        $p.Passos = @('Lembre o que estava aberto em cada data. Se é sempre o mesmo programa ou jogo, comece por ele.', 'Atualize o driver da placa de vídeo pelo site da fabricante.', 'Desligue o XMP na BIOS por alguns dias e veja se para.', 'Rode o Diagnóstico de Memória do Windows: abra o menu Iniciar e digite mdsched.'); $lista += $p
    }
    # --- tela azul
    if ($a = @($h.Quedas | Where-Object Tipo -eq 'azul')) {
        $p = & $novo 'azul' 'Tela azul'; $gr = @($a | Group-Object Codigo | Sort-Object Count -Descending); $nome = { param($n) if ([long]$n -le [int]::MaxValue) { $TelaAzul[[int]$n] } }; $c1 = & $nome $gr[0].Name; $s1 = if ($c1) { $c1[1] } else { 'outro' }
        $p.Causa = "O Windows parou com tela azul $($a.Count) vez(es) nos últimos $($h.Dias) dias. Suspeito mais comum: $($DizSuspeito[$s1])."
        $p.Infos = @(foreach ($g in $gr) { $c = & $nome $g.Name; @{ N = ('0x{0:X}' -f [long]$g.Name) + $(if ($c) { " $($c[0])" }); V = "$($g.Count)x" } }) + @(& $quando $a)
        $p.Passos = @($guarde) + $(switch ($s1) {
                'memoria' { 'Rode o Diagnóstico de Memória do Windows: abra o menu Iniciar e digite mdsched.', 'Desligue o XMP na BIOS e use o PC assim por alguns dias.', 'Teste com um pente por vez, no mesmo slot.' }
                'peca' { 'Desligue o XMP e qualquer overclock na BIOS.', 'Confira a temperatura do processador com o HWiNFO.', 'Confira os cabos da fonte. Se puder, teste com outra fonte.' }
                'video' { 'Atualize o driver da placa de vídeo pelo site da fabricante.', 'Confira a temperatura e o cabo de energia da placa de vídeo.', 'Desligue o overclock da placa de vídeo, se houver.' }
                'disco' { 'Veja a saúde do disco em Modo nerd, no grupo Discos.', 'Abra o Prompt de Comando como administrador e rode a verificação:', '> chkdsk C: /scan', 'Confira se o cabo do disco está firme, com o PC fora da tomada.' }
                default { 'Atualize o Windows e os drivers, principalmente os de vídeo, rede e som.', 'Se começou depois de instalar um programa ou peça, desfaça essa mudança e observe.', 'Rode o Diagnóstico de Memória do Windows: abra o menu Iniciar e digite mdsched.' } })
        $p.Nao = @('Não baixe programa que promete corrigir tela azul sozinho.'); $p.Links['Página da Microsoft'] = 'https://learn.microsoft.com/windows-hardware/drivers/debugger/bug-check-code-reference2'; $lista += $p
    }
    # --- os outros temas
    $t = $h.Temas
    if ($t.disco) {
        $p = & $novo 'disco' 'Um disco está dando erro'; $corrompeu = @($t.disco | Where-Object Id -eq 55).Count; $setor = @($t.disco | Where-Object Id -eq 7).Count; $p.Estado = if ($corrompeu -or $t.disco.Count -ge 3) { 'muda' } else { 'info' }; if ($p.Estado -eq 'info') { $p.Notas = @('Foram poucos. Um pendrive ou cartão de memória tirado sem ejetar também causa isso. Se repetir, investigue.') }
        $p.Causa = if ($setor) { "O Windows não conseguiu ler partes de um disco $setor vez(es). Pode ser desgaste do disco, cabo solto ou queda de energia. Copie os seus arquivos primeiro e investigue depois." } elseif ($corrompeu) { 'O Windows achou arquivos do sistema de um disco com defeito. Pode ser o disco, o cabo ou uma queda de energia.' } else { "Um disco demorou demais para responder ou caiu $($t.disco.Count) vez(es). Pode ser cabo, porta, driver ou o próprio disco." }
        $p.Infos = @(& $quando $t.disco); $p.Passos = @('Copie agora os arquivos importantes para outro disco ou para a nuvem.', 'Veja a saúde de cada disco em Modo nerd, no grupo Discos.', 'Com o PC fora da tomada, troque o cabo SATA ou encaixe o SSD M.2 de novo.', 'Abra o Prompt de Comando como administrador e rode a verificação:', '> chkdsk C: /scan', 'Se os erros voltarem, troque o disco.')
        $p.Nao = @('Não formate nem rode programa de reparo antes de copiar os seus arquivos.'); $lista += $p
    }
    if ($t.placa) {
        $p = & $novo 'placa' 'Erros de hardware'; $grave = @($t.placa | Where-Object Id -in 1, 18, 20, 46).Count; $p.Estado = if ($grave -or @($t.placa | Where-Object Id -ne 17).Count -ge 10) { 'muda' } else { 'info' }; $pci = @($t.placa | Where-Object Id -eq 17).Count
        $p.Causa = if ($grave) { "O Windows anotou $grave erro(s) sério(s) de hardware. É uma pista: pode ser processador, memória, energia ou uma placa. Teste antes de trocar qualquer peça." } elseif ($pci -eq $t.placa.Count) { "Uma placa ou SSD teve $pci erro(s) de comunicação, com correção na hora. Em geral, não atrapalha." } else { "O hardware corrigiu $($t.placa.Count) erro(s) sozinho. Poucos são comuns; muitos merecem atenção." }
        $p.Infos = @(& $quando $t.placa); $p.Passos = @('Desligue o XMP e qualquer overclock na BIOS e observe por alguns dias.', 'Confira a temperatura do processador com o HWiNFO.', 'Procure uma BIOS mais nova para a sua placa e revisão exatas.', 'Com o PC fora da tomada, encaixe de novo a placa de vídeo, a memória e o SSD M.2.'); $lista += $p
    }
    if ($t.video) {
        $p = & $novo 'video' 'A placa de vídeo parou de responder'; $p.Estado = if ($t.video.Count -ge 3) { 'muda' } else { 'info' }
        $p.Causa = "O driver de vídeo travou e voltou $($t.video.Count) vez(es). Na tela, costuma ser uma piscada preta ou um jogo que fecha."; $p.Infos = @(& $quando $t.video)
        $p.Passos = @('Atualize o driver da placa de vídeo pelo site da fabricante.', 'Tire o overclock da placa de vídeo, se houver.', 'Veja a temperatura dela no Monitor ao vivo durante o jogo.', 'Confira o cabo de energia da placa de vídeo, com o PC fora da tomada.'); $lista += $p
    }
    if ($t.memoria) { $p = & $novo 'memruim' 'O teste de memória achou erro'; $p.Causa = 'O Diagnóstico de Memória do Windows encontrou falha na memória RAM.'; $p.Infos = @(& $quando $t.memoria); $p.Passos = @($guarde, 'Desligue o XMP na BIOS e repita o teste: abra o menu Iniciar e digite mdsched.', 'Se ainda der erro, teste um pente por vez, no mesmo slot, para achar o ruim.', 'Limpe os contatos do pente com borracha branca macia, sem tocar com os dedos.', 'Se um pente sozinho der erro, troque-o. Memória costuma ter garantia longa.'); $lista += $p }
    if ($t.cheia) { $p = & $novo 'cheia' 'A memória do PC acabou'; $p.Estado = 'info'; $p.Causa = "O Windows ficou sem memória $($t.cheia.Count) vez(es). Quando isso acontece, programas fecham sozinhos e o PC fica lento."; $p.Infos = @(& $quando $t.cheia); $p.Passos = @('Feche abas do navegador e programas que não está usando.', 'No Monitor ao vivo, veja quanto está em uso.', 'Deixe o arquivo de paginação no automático, nas configurações avançadas do Windows.', 'Se acontece sempre, vale colocar mais memória.'); $lista += $p }
    if ($t.calor) { $p = & $novo 'calor' 'A BIOS está segurando o processador'; $p.Estado = 'info'; $p.Causa = 'A BIOS avisou ao Windows que limitou a velocidade do processador. Em geral, é calor, plano de energia ou limite do notebook na bateria.'; $p.Infos = @(& $quando $t.calor); $p.Passos = @('Limpe a poeira e confira se a ventoinha do processador gira.', 'Confira a temperatura do processador com o HWiNFO.', 'Em notebook, use o carregador original.'); $lista += $p }
    if ($h.Programas) { $p = & $novo 'programas' 'Programas que fecham sozinhos'; $p.Estado = 'info'; $p.Causa = 'Estes programas fecharam com erro três vezes ou mais. Em geral, o defeito é do programa, e não do PC.'; $p.Infos = @($h.Programas | ForEach-Object { @{ N = $_.Nome; V = "$($_.Vezes)x" } }); $p.Passos = @('Atualize ou reinstale o programa.', 'Se vários programas diferentes fecham, desconfie da memória: rode o mdsched pelo menu Iniciar.'); $lista += $p }

    if (-not $h.Leu) { $lista = @($p0) + $lista } elseif (-not ($lista | Where-Object Id -notin 'desligando', 'sono', 'programas')) {
        $p = & $novo 'registro' 'Registros do Windows'; $p.Estado = 'ok'; $p.Causa = "Nada preocupante nos últimos $($h.Dias) dias."; $p.Notas = @('Procurei desligamento repentino, tela azul, erro de disco, de memória, de vídeo e de hardware.'); $lista = @($p) + $lista
    }
    $lista
}
