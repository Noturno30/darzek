# Perfis de uso: compara o que foi lido com o que costuma ser recomendado para cada tipo de PC. So recomenda: nada aqui muda a BIOS ou o Windows.
$Niveis = [ordered]@{ iniciante = 'Iniciante'; curioso = 'Curioso'; avancado = 'Avançado'; nerd = 'Nerd' }
# Regra = opcao da BIOS, em $Regras. Contra = texto da escolha quando o recomendado e o contrario da regra. Par = item que pede o oposto.
$ItensUso = [ordered]@{
    memoria     = @{ T = 'Memória na velocidade anunciada'; Regra = 'xmp'; Bios = 'XMP / DOCP / EXPO'; Guia = 'xmp'; Faca = 'ligar o perfil da memória'; X = 'Sem o perfil ligado, a memória roda mais devagar que o anunciado.' }
    slots       = @{ T = 'Pentes nos melhores slots'; Nota = 'Slots da memória'; Bios = ''; Guia = 'slots'; Faca = 'conferir os slots'; X = 'Com dois pentes, a posição certa mantém o dual channel e ajuda na velocidade.' }
    rebar       = @{ T = 'Acesso total à memória de vídeo'; Regra = 'above4g', 'rebar'; Bios = 'Above 4G Decoding / Resizable BAR'; Guia = 'rebar'; Faca = 'ligar os dois'; X = 'Alguns jogos ganham desempenho, se a placa de vídeo aceitar.' }
    secureboot  = @{ T = 'Início protegido'; Regra = 'secureboot'; Bios = 'Secure Boot'; Guia = 'secureboot'; Faca = 'ligar o Secure Boot'; X = 'Vários anti-cheats e o Windows 11 pedem.' }
    tpm         = @{ T = 'Chip de segurança'; Regra = 'tpm'; Bios = 'fTPM / PTT'; Guia = 'tpm'; Faca = 'ligar o TPM 2.0'; X = 'Vários anti-cheats e o Windows 11 pedem.' }
    svm         = @{ T = 'Máquina virtual e emulador'; Regra = 'svm'; Bios = 'SVM Mode / VT-x'; Guia = 'svm'; Faca = 'ligar a virtualização'; X = 'Para Docker, WSL2, máquina virtual e emulador de Android.' }
    suspende    = @{ T = 'Suspender quando ficar parado'; Bios = ''; Guia = 'energia'; Faca = 'deixar o Windows suspender'; Par = 'acordado'; X = 'Parado e ligado, o PC gasta energia sem necessidade.' }
    acordado    = @{ T = 'Nunca suspender sozinho'; Bios = ''; Guia = 'energia'; Faca = 'desligar a suspensão'; Par = 'suspende'; X = 'Se o PC dormir, a gravação ou o sistema para.' }
    poupa       = @{ T = 'Gastar menos com o PC desligado'; Regra = 'erp'; Contra = '^Enable'; Bios = 'ErP'; Guia = 'erp'; Faca = 'ligar o ErP'; Par = 'energiaminima', 'rede', 'volta'; X = 'Corta a energia da rede e das portas USB. O PC deixa de ligar pela rede.' }
    energiaminima = @{ T = 'Manter energia mínima na placa'; Regra = 'erp'; Bios = 'ErP'; Guia = 'erp'; Faca = 'desligar o ErP'; Par = 'poupa'; X = 'Sem ela, o PC não liga pela rede.' }
    volta       = @{ T = 'Ligar sozinho quando a luz voltar'; Regra = 'acloss'; Bios = 'AC Back / Restore AC Power Loss'; Guia = 'acloss'; Faca = 'ligar'; Par = 'ficadesligado', 'poupa'; X = 'Depois de uma queda de luz, o PC volta sem ninguém por perto.' }
    ficadesligado = @{ T = 'Continuar desligado quando a luz voltar'; Regra = 'acloss'; Contra = '^(Power Off|Always Off|S5 State|Off|Disabled?)$'; Bios = 'AC Back / Restore AC Power Loss'; Guia = 'acloss'; Faca = 'desligar'; Par = 'volta'; X = 'A luz pode voltar oscilando, e o PC não gasta à toa.' }
    rede        = @{ T = 'Ligar o PC pela rede'; Regra = 'wol'; Bios = 'Wake-on-LAN'; Guia = 'wol'; Faca = 'ligar'; Par = 'semrede', 'poupa'; X = 'Ajuda a religar de longe, com cabo de rede.' }
    semrede     = @{ T = 'Não ligar pela rede'; Regra = 'wol'; Contra = '^Disabled?$'; Bios = 'Wake-on-LAN'; Guia = 'wol'; Faca = 'desligar'; Par = 'rede'; X = 'Se você não usa, a placa de rede pode ficar sem energia com o PC desligado.' }
    estavel     = @{ T = 'PC que não desliga sozinho'; Nota = 'Estabilidade'; Bios = ''; Guia = 'registros'; Faca = 'ver em Resolver um problema'; X = 'Vem dos registros do Windows. É uma pista, e não uma prova.' }
    discos      = @{ T = 'Discos sem erro'; Nota = 'Discos'; Bios = ''; Guia = 'registros'; Faca = 'ver em Resolver um problema'; X = 'Quem grava o dia todo depende do disco. Vem dos registros do Windows.' }
}
$Usos = [ordered]@{
    gamer         = @{ T = 'Gamer'; Icone = 0xE7FC; X = 'Memória na velocidade certa e o que os jogos costumam pedir.'; Itens = 'memoria', 'slots', 'rebar', 'secureboot', 'tpm'; Guias = 'xmp', 'slots', 'rebar', 'secureboot', 'tpm', 'anticheat' }
    economico     = @{ T = 'Econômico'; Icone = 0xE945; X = 'Para gastar menos com o PC parado ou desligado.'; Itens = 'suspende', 'poupa', 'ficadesligado', 'semrede'; Guias = 'energia', 'erp', 'acloss', 'wol' }
    vigilancia    = @{ T = 'Vigilância 24 h'; Icone = 0xE714; X = 'Para câmeras, servidor ou caixa de loja: o PC que não pode parar.'; Itens = 'volta', 'acordado', 'energiaminima', 'rede', 'estavel', 'discos'; Guias = 'acloss', 'energia', 'erp', 'wol', 'registros' }
    personalizado = @{ T = 'Personalizado'; Icone = 0xE70F; X = 'Só o que você marcar.'; Itens = @(); Guias = @() }
}
# Nivel minimo de cada guia. Quem nao esta aqui aparece desde o Iniciante.
$NivelGuia = @{ vbs = 'nerd'; iommu = 'nerd'; peso = 'nerd'; atualizar = 'curioso'; cmos = 'curioso'; boot = 'curioso'; revisao = 'curioso'; secureboot = 'curioso'; tpm = 'curioso'; bitlocker = 'curioso'; rebar = 'curioso'; velocidade = 'curioso'; nucleos = 'curioso'; acloss = 'curioso'; admin = 'curioso'; licenca = 'curioso'
    csm = 'avancado'; gpt = 'avancado'; svm = 'avancado'; erp = 'avancado'; wol = 'avancado' }
# Partes que o Iniciante so ve em Ver o guia completo. Aviso de risco nunca entra aqui.
$ParteExtra = 'Dúvidas comuns', 'As chaves', 'Por que 2 e 4?', 'Outras montagens', 'Os números, como 16-20-20-38', 'E quando ele vai mudar opções?', 'Como desconfiar de qualquer programa'
function Test-NoNivel([string]$guia, [string]$nivel) { $o = @($Niveis.Keys); [Array]::IndexOf($o, $nivel) -ge $(if ($NivelGuia[$guia]) { [Array]::IndexOf($o, $NivelGuia[$guia]) } else { 0 }) }

# Itens do perfil; no Personalizado, os que a pessoa marcou.
function Get-ItensUso([string]$uso, [string[]]$meus) { if ($uso -eq 'personalizado') { @($ItensUso.Keys | Where-Object { $_ -in $meus }) } elseif ($Usos.Contains($uso)) { $Usos[$uso].Itens } }
function Get-GuiasUso([string]$uso, [string[]]$meus) { if ($uso -eq 'personalizado') { @(Get-ItensUso $uso $meus | ForEach-Object { $ItensUso[$_].Guia } | Select-Object -Unique) } elseif ($Usos.Contains($uso)) { $Usos[$uso].Guias } }
# Marcar um item desmarca o que pede o contrario.
function Set-ItemUso([string[]]$meus, [string]$id, [bool]$liga) { $r = @($meus | Where-Object { $_ -and $_ -ne $id -and -not ($liga -and $_ -in $ItensUso[$id].Par) }); if ($liga) { $r += $id }; $r }

# O que cada opcao tem escolhido agora na BIOS: nome, valor e onde fica guardada.
function Get-Lidos([string[]]$quais, $perguntas) {
    foreach ($r in $quais | Where-Object { $_ -and $Regras[$_] }) {
        foreach ($q in $perguntas) { if ($q.Nome -match $Regras[$r].nomes) { $a = @($q.Opcoes | Where-Object Ativa); if ($a.Count -eq 1) { [pscustomobject]@{ Nome = $q.Nome; Texto = $a[0].Texto; Onde = $(if ($q.Var) { "$($q.Var) 0x$('{0:X}' -f [int]$q.Offset)" }); Escolhas = (@($q.Opcoes | ForEach-Object Texto) -join ', ') } } } }
    }
}
# O que esta em laranja, uma vez cada: primeiro o que pede atencao, depois os detalhes que tiram ponto da nota.
function Get-PorFazer($prob, $nota) {
    foreach ($id in @(@($prob | Where-Object Estado -eq 'muda') + @($nota | Where-Object { $_.Ok -eq $false }) | ForEach-Object Id | Select-Object -Unique)) { $prob | Where-Object Id -eq $id | Select-Object -First 1 }
}
# Item de perfil que e o mesmo assunto de um problema: no Iniciante, nao aparece duas vezes.
$MesmoAssunto = @{ memoria = @('memoria'); slots = @('slots'); secureboot = 'jogo', 'chaves'; tpm = @('jogo'); estavel = 'desliga', 'travou', 'azul'; discos = @('disco') }

# Ok: $true, $false ou $null (nao deu para ler). Lido: o valor cru, para o nivel Nerd.
# Problema: em vez de "ligue", a pessoa vai antes para este item de Resolver um problema. Ligar direto nao resolveria, ou deixaria o Windows sem abrir.
function Get-EstadoUso([string]$id, $c, $perguntas, $nota) {
    $i = $ItensUso[$id]; $ok = $null; $prob = ''
    $lido = @(Get-Lidos $i.Regra $perguntas)
    if ($i.Contra) { if ($lido) { $ok = -not ($lido | Where-Object Texto -notmatch $i.Contra) } }
    elseif ($i.Regra) { $e = @($i.Regra | ForEach-Object { (Get-Situacao $perguntas $_).Estado }); $ok = if ($e -contains 'Disponivel') { $false } elseif (-not ($e -ne 'Ativo')) { $true } }
    elseif ($i.Nota) { $ok = ($nota | Where-Object Nome -eq $i.Nota).Ok }
    switch ($id) {
        'memoria' {
            $xmp = $ok; if ($c.MemAtual -and $c.MemAnunciada) { $ok = -not (Test-MemoriaAbaixo $c.MemAtual $c.MemAnunciada); $lido = @([pscustomobject]@{ Nome = ''; Texto = "$($c.MemAtual) MT/s" }) }
            if ($ok -eq $false -and ($c.SemXmp -or $xmp)) { $prob = 'memoria' }   # sem XMP no pente, ou ligado e nao entrou: ligar de novo nao resolve
        }
        'secureboot' { $ok = [bool]$c.Ligado; if (-not $ok) { if (-not $c.Uefi -or -not $c.Gpt) { $prob = 'jogo' } elseif ($c.SetupMode -or $c.Faltando) { $prob = 'chaves' } } }
        'rebar' { if ($ok -eq $false -and (-not $c.Uefi -or -not $c.Gpt)) { $prob = 'jogo' } }   # pede CSM desligado
        'tpm' { $ok = [bool]$c.Tpm2 }
        'suspende' { $ok = if ($c.EnergiaLida) { [bool]$c.Sem24h } } 'acordado' { $ok = if ($c.EnergiaLida) { -not $c.Sem24h } }
    }
    [pscustomobject]@{ Id = $id; Item = $i; Ok = $ok; Problema = $prob; Lido = (@($lido | ForEach-Object { if ($_.Nome) { "$($_.Nome): $($_.Texto)" } else { $_.Texto } }) -join '; ') }
}
# Ordem do menu: primeiro o que a pessoa arrumou, na ordem dela; item novo do programa vem depois, na ordem de sempre.
function Get-OrdemMenu([string[]]$nomes, [string[]]$salva) { @($salva | Where-Object { $_ -in $nomes } | Select-Object -Unique) + @($nomes | Where-Object { $_ -notin $salva }) }
