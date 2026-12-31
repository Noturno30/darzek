# Resolvedor: parte do que o programa leu neste PC, diz a causa em uma frase e os passos seguros. So orienta, nunca grava.
# Regra que nao pode quebrar: nunca mandar desligar o CSM sem Windows em UEFI e disco GPT, senao o PC nao inicia.

# Como cada fabricante chama as opcoes, conforme as paginas oficiais em "fonte". Quando ha mapa da placa, vale o nome do mapa.
$NomesSetup = [ordered]@{
    '^giga-?byte'       = @{ csm = 'CSM Support', 'Disabled'; secureboot = 'Secure Boot', 'Enabled'; amd = 'AMD CPU fTPM', 'Enabled'; intel = 'Intel Platform Trust Technology (PTT)', 'Enabled'; xmp = 'Extreme Memory Profile (X.M.P.)', 'Profile 1'; onde = 'Boot > Secure Boot'; chaves = 'Restore Factory Keys'; fonte = 'https://www.gigabyte.com/Support/Consumer/FAQ/4395' }
    '^asus'             = @{ csm = 'Launch CSM', 'Disabled'; secureboot = 'OS Type', 'Windows UEFI mode'; amd = 'TPM Device Selection', 'Firmware TPM'; intel = 'PTT', 'Enable'; xmp = 'Ai Overclock Tuner', 'XMP I, DOCP ou EXPO I'; onde = 'Boot > Secure Boot'; chaves = 'Key Management > Install Default Secure Boot Keys'; fonte = 'https://www.asus.com/support/FAQ/1050047' }
    '^(micro-star|msi\b)' = @{ csm = 'BIOS CSM/UEFI Mode', 'UEFI'; secureboot = 'Secure Boot', 'Enabled'; amd = 'AMD fTPM switch', 'AMD CPU fTPM'; intel = 'Security Device Support', 'Enabled'; xmp = 'A-XMP Profile', 'Profile 1'; onde = 'Secure Boot'; chaves = 'Key Management > Enroll all Factory Default Keys'; fonte = 'https://sg.msi.com/blog/how-to-enable-secure-boot-and-tpm-2.0-on-msi-am4-motherboards' }
    '^asrock'           = @{ csm = 'CSM', 'Disabled'; secureboot = 'Secure Boot', 'Enabled'; amd = 'AMD fTPM Switch', 'AMD CPU fTPM'; intel = 'Intel Platform Trust Technology', 'Enabled'; xmp = 'Load XMP Setting', 'Profile 1'; onde = 'Security > Secure Boot'; chaves = 'Install Default Secure Boot Keys'; fonte = 'https://www.asrock.com/support/faq.asp?id=531' }
    '.'                 = @{ csm = 'CSM', 'Disabled'; secureboot = 'Secure Boot', 'Enabled'; amd = 'fTPM', 'Enabled'; intel = 'PTT', 'Enabled'; xmp = 'XMP, DOCP ou EXPO', 'Profile 1'; onde = 'Secure Boot'; chaves = 'Restore Factory Keys ou Install Default Secure Boot Keys'; fonte = '' }
}
$PaginaGpt = 'https://learn.microsoft.com/windows/deployment/mbr-to-gpt'
# Quem pede Secure Boot, TPM 2.0 ou os dois, conforme a pagina oficial de cada um. Conferido em 26/12/2026.
$JogosPor = [ordered]@{ 'Riot' = 'Valorant, League of Legends'; 'Activision' = 'Call of Duty (Black Ops 7, Warzone, Modern Warfare 4)'; 'EA' = 'Battlefield 6, Battlefield 2042, EA SPORTS FC'; 'Ubisoft' = 'Rainbow Six Siege (Divisão Lenda)'; 'FACEIT' = 'Counter-Strike 2'; 'Gamers Club' = 'Counter-Strike 2'; 'Epic' = 'Fortnite (torneios)'; 'Facepunch' = 'Rust (servidores Secure)'; 'TiMi' = 'Delta Force (quando o jogo pedir)' }
# O que cada um pede, para o guia. A pagina oficial de cada um esta logo abaixo.
$JogosPedem = @(
    'Valorant: TPM 2.0 e Secure Boot no Windows 11. No Windows 10, a partir do elo Ascendente.'
    'League of Legends: TPM 2.0 no Windows 11.'
    'Call of Duty: TPM 2.0 e Secure Boot nos modos online do Modern Warfare 4 e do Warzone. No Black Ops 7, só em alguns modos.'
    'Battlefield 6: TPM 2.0 e Secure Boot. Battlefield 2042 e EA SPORTS FC: Secure Boot.'
    'Rainbow Six Siege: TPM 2.0, Secure Boot e integridade da memória, só na Divisão Lenda.'
    'Counter-Strike 2, na FACEIT: TPM 2.0 e Secure Boot. IOMMU e VBS são pedidos aos poucos.'
    'Counter-Strike 2, na Gamers Club: Secure Boot e integridade da memória. TPM 2.0 e IOMMU, conforme o aviso que aparecer.'
    'Fortnite: TPM 2.0 e Secure Boot em torneios. Algumas competições também pedem IOMMU.'
    'Rust: TPM 2.0 e Secure Boot, só nos servidores marcados como Secure.'
    'Delta Force: Secure Boot e TPM 2.0, quando o jogo avisar.'
    'Dark and Darker: TPM 2.0, Secure Boot e integridade da memória, só nos modos High-Roller e Arena.'
    'Arena Breakout Infinite: IOMMU, nas contas que o jogo marcar.'
    'ROB RUN: TPM 2.0 e Secure Boot, só nos servidores restritos.'
    '2XKO: TPM 2.0.'
    'Marvel Rivals: ensina a ligar a integridade da memória e o IOMMU, mas não diz que é obrigatório.'
    'NARAKA BLADEPOINT: é o contrário. Pede a integridade da memória e o VBS desligados.'
    'Apex Legends e Dead by Daylight: as empresas dizem que não é preciso ligar o Secure Boot.')
$PaginasJogo = [ordered]@{
    'Riot'       = 'https://support.riotgames.com/en-us/riot/performance/vanguard-security-requirements'; 'Activision' = 'https://support.activision.com/articles/trusted-platform-module-and-secure-boot'
    'EA'         = 'https://help.ea.com/en/articles/technical-issues/secure-boot/'; 'Gamers Club' = 'https://help.gamersclub.com.br/pt_br/anti-cheat-requisitos-de-seguranca-Hye6a8OiWl'; 'Dark and Darker' = 'https://steamcommunity.com/games/2016590/announcements/detail/494974956983026704'; 'Arena Breakout Infinite' = 'https://steamcommunity.com/games/2073620/announcements/detail/669498320818800326'; 'Ubisoft' = 'https://www.ubisoft.com/en-us/help/rainbow-six-siege/purchases-and-rewards/article/security-requirements-for-rainbow-six-siege/000117272'; 'Facepunch' = 'https://rust.facepunch.com/news/shipshape'; 'TiMi' = 'https://store.steampowered.com/news/app/2507950/view/506222544634776087'; 'FACEIT' = 'https://support.faceit.com/hc/en-us/articles/23117181142556'
    'Epic'       = 'https://www.epicgames.com/help/fortnite-battle-royale-c-202300000001636/competitive-c-202300000001722/why-do-i-need-to-enable-tpm-and-secure-boot-on-a-windows-pc-a202300000014544'
}

# Um item por problema: Id, Titulo, Estado (ok, muda, nao), Causa, Itens (requisitos), Passos, Nao, Links.
# Passo que comeca com "> " e um comando para copiar.
function Get-Problemas($d, $perguntas, $c) {
    $f = $null; foreach ($k in $NomesSetup.Keys) { if ("$($d.Id[0])" -match "(?i)$k") { $f = $NomesSetup[$k]; break } }; if (-not $f) { $f = $NomesSetup['.'] }
    $fTpm = if ($d.Cpu -match '(?i)intel') { $f.intel } else { $f.amd }
    # nome e valor da opcao: do mapa desta placa, se houver. Feito = o mapa diz que ja esta como deve.
    $opcao = { param([string]$regra, $padrao)
        $s = if ($perguntas) { Get-Situacao $perguntas $regra }
        if ($s -and $s.Mudancas) { @{ Nome = $s.Mudancas[0].Nome; Valor = $s.Mudancas[0].Para.Texto; Feito = $false } } else { @{ Nome = $padrao[0]; Valor = $padrao[1]; Feito = [bool]($s -and $s.Estado -eq 'Ativo') } } }
    $mudar = { param($o) "Procure por $($o.Nome) e deixe em $($o.Valor)." }
    $entrar = 'Reinicie e aperte Delete ou F2 várias vezes até abrir a BIOS. Se houver um modo avançado, abra (em geral F7 ou F2).'
    $salvar = 'Salve com F10, deixe o Windows abrir e clique em Analisar de novo aqui.'
    # os nomes vem do mapa quando ha mapa; sem ele, e nos menus de chaves, sao so referencia
    $nota = 'Os nomes das opções são referência: podem mudar conforme o modelo, a versão e o idioma da BIOS. Se não achar, confira no manual da placa.'
    $talvez = @(if (-not $perguntas) { $nota })
    $bit = 'Antes de tudo, guarde a chave de recuperação do BitLocker, se ele estiver ligado: account.microsoft.com/devices/recoverykey.', 'Se o BitLocker estiver ligado, suspenda a proteção no Painel de Controle.'
    $religa = 'No fim, confira no Painel de Controle se a proteção do BitLocker voltou a ficar ligada.'
    $reqs = @(@{ N = 'Windows em modo UEFI'; Ok = $c.Uefi }, @{ N = 'Disco do Windows em GPT'; Ok = $c.Gpt }, @{ N = 'TPM 2.0 ativo'; Ok = $c.Tpm2 }, @{ N = 'Secure Boot ativo'; Ok = $c.Ligado }, @{ N = 'Chaves do Secure Boot completas'; Ok = $(if ($c.ChavesLidas) { -not $c.SetupMode -and -not $c.Faltando }) })
    $novo = { param($id, $titulo) [pscustomobject]@{ Id = $id; Titulo = $titulo; Estado = 'muda'; Causa = ''; Itens = @(); Extras = @(); Infos = @(); Notas = @(); Passos = @(); Nao = @(); Links = [ordered]@{}; Abrir = ''; Acao = $null; Grupo = '' } }
    $porChaves = @("Abra $($f.onde).", 'Mude Secure Boot Mode para Custom.', "Escolha $($f.chaves) e confirme.", 'Se perguntar se quer reiniciar sem salvar, siga o que a tela da sua placa indicar.')
    $legado = @('Veja no manual ou no site se a sua placa-mãe e a sua placa de vídeo aceitam UEFI. Se uma delas não aceitar, pare aqui: depois da conversão, o PC não iniciaria.') + $bit + @('Copie seus arquivos importantes para outro disco. A conversão não tem volta.', 'Abra o Prompt de Comando como administrador e rode só a verificação:', '> mbr2gpt /validate /allowFullOS', 'Se a verificação falhar, pare aqui e peça ajuda. Nada foi mudado.', 'Se passar, converta:', '> mbr2gpt /convert /allowFullOS', "Só depois da conversão, entre na BIOS, procure por $($f.csm[0]) e deixe em $($f.csm[1]).") + $talvez + @($salvar, $religa)
    $naoCsm = 'Não desligue o CSM antes de converter o disco: o Windows deixa de iniciar.'
    $antigo = -not $c.Uefi -and -not $c.Gpt   # Legacy com GPT nao fecha: nao orientar conversao
    $confuso = 'A leitura não bate: o Windows parece estar em modo antigo, mas o disco está em GPT. Sem essa certeza, não mude o modo de boot.'

    # So informacao: a maioria dos jogos nao pede, e a regra muda por conta e por mensagem de erro
    $q = @($perguntas | Where-Object { $_.Nome -match $Regras.iommu.nomes }); $v = if ($q.Count -eq 1) { "$(($q[0].Opcoes | Where-Object Ativa | Select-Object -First 1).Texto)" }
    $iommu = if ($v -match '^Enabled?$') { 'ligado na BIOS' } elseif ($v -match '^Disabled?$') { 'desligado na BIOS' } elseif ($v -eq 'Auto') { 'automático na BIOS, sem confirmar se está ativo' } else { 'não deu para ler nesta placa' }
    $extras = @(@{ N = 'IOMMU'; V = $iommu }, @{ N = 'Segurança por virtualização (VBS)'; V = $(if ($d.Vbs) { $d.Vbs } else { 'não deu para ler' }) }, @{ N = 'Integridade da memória (HVCI)'; V = $(if ($d.Hvci) { $d.Hvci } else { 'não deu para ler' }) })

    # --- 1. chaves
    $p = & $novo 'chaves' 'Meu Secure Boot não tem chaves'
    if (-not $c.Uefi -and -not $antigo) { $p.Estado = 'nao'; $p.Causa = $confuso; $p.Passos = @('Exporte o relatório e peça ajuda antes de mexer na BIOS.'); $p.Nao = @($naoCsm) }
    elseif (-not $c.Uefi) {
        $p.Causa = 'O Windows está no modo antigo (Legacy), e nele o Secure Boot não funciona. Primeiro é preciso passar para UEFI.'; $p.Passos = $legado; $p.Nao = @($naoCsm); $p.Links['Página da Microsoft'] = $PaginaGpt
    } elseif (-not $c.ChavesLidas) { $p.Estado = 'nao'; $p.Causa = 'Não consegui ler as chaves desta placa.'; $p.Passos = @('Feche o programa e abra de novo, aceitando o pedido de administrador.', 'Se continuar assim, exporte o relatório e envie: a placa pode não ter Secure Boot.') }
    elseif ($c.SetupMode) {
        $p.Causa = 'A placa está sem a chave principal (Setup Mode). Sem ela, o Secure Boot não tem como funcionar.'
        $p.Passos = $bit + @($entrar, $nota) + $porChaves + @($salvar, $religa, 'Se a sua BIOS não tiver essa opção, exporte o relatório e envie com o modelo da placa.')
        $p.Nao = 'Não use Clear ou Delete nas chaves: isso apaga as que existem.', 'Não instale chaves baixadas de sites ou vídeos. As de fábrica já estão na sua placa.'
    } elseif ($c.Faltando) {
        $p.Causa = "A placa tem chaves, mas faltam certificados da Microsoft: $($c.Faltando -join ', ')."
        $p.Passos = @('Instale todas as atualizações do Windows e reinicie: a Microsoft entrega esses certificados por ali.', 'Clique em Analisar de novo.', 'Se ainda faltarem, veja se há uma BIOS mais nova para a sua placa e revisão exatas.') + $bit + @($entrar, $nota) + $porChaves + @($salvar, $religa); $p.Nao = @('Não grave BIOS de outro modelo ou de outra revisão.')
    } elseif ($d.PkTeste) {
        $p.Causa = 'As chaves estão completas, mas a principal é uma chave de teste que a fabricante deixou por engano (falha conhecida como PKfail).'
        $p.Passos = 'Procure uma BIOS mais nova para a sua placa e revisão exatas: a correção vem da fabricante.', 'O Secure Boot continua funcionando, mas protege menos, e algum anti-cheat pode não aceitar.'; $p.Nao = @('Não grave BIOS de outro modelo ou de outra revisão.')
    } else { $p.Estado = 'ok'; $p.Causa = 'As chaves da Microsoft de 2011 e 2023 estão completas. Não há nada para instalar.' }
    if ($c.Uefi -and $p.Estado -eq 'muda' -and $f.fonte) { $p.Links['Página da fabricante'] = $f.fonte }
    $p.Infos = @(foreach ($x in $d.Certs) { @{ N = "$($x.Nome) ($($x.Onde))"; V = $(if ($x.Ate -lt (Get-Date)) { "venceu em $($x.Ate.ToString('dd/MM/yyyy'))" } else { "vale até $($x.Ate.ToString('dd/MM/yyyy'))" }); Ok = $x.Ate -ge (Get-Date) } })
    if ($p.Estado -eq 'ok' -and ($p.Infos | Where-Object { -not $_.Ok })) { $p.Notas = @('Certificado de 2011 vencido não impede o PC de ligar nem o Secure Boot de funcionar. Os de 2023 continuam o trabalho, e a sua placa já tem todos.') }
    $chaves = $p

    # --- 2. jogo
    $p = & $novo 'jogo' 'Um jogo pede Secure Boot ou TPM e não abre'; $p.Itens = $reqs; $p.Extras = $extras
    if (-not $c.Uefi -and -not $antigo) { $p.Estado = 'nao'; $p.Causa = $confuso; $p.Passos = @('Exporte o relatório e peça ajuda antes de mexer na BIOS.'); $p.Nao = @($naoCsm) }
    elseif (-not $c.Uefi) { $p.Causa = 'O Windows está no modo antigo (Legacy). Secure Boot só funciona em UEFI, com o disco em GPT.'; $p.Passos = $legado; $p.Nao = @($naoCsm); $p.Links['Página da Microsoft'] = $PaginaGpt }
    elseif (-not $c.Gpt) { $p.Estado = 'nao'; $p.Causa = 'Não consegui confirmar que o disco do Windows está em GPT. Sem essa certeza, não mude o modo de boot.'; $p.Passos = @('Clique com o botão direito no Iniciar, abra Gerenciamento de Disco e veja as propriedades do disco do Windows, na aba Volumes.'); $p.Nao = @($naoCsm) }
    elseif ($c.SetupMode -or (-not $c.Tpm2) -or (-not $c.Ligado)) {
        $falta = @($(if (-not $c.Tpm2) { 'TPM 2.0' }), $(if (-not $c.Ligado) { 'Secure Boot' }) | Where-Object { $_ })
        $p.Causa = if ($c.SetupMode) { 'A placa está sem chaves, e por isso o Secure Boot não liga.' } else { "Falta ligar na BIOS: $($falta -join ' e ')." }
        $p.Passos = $bit + @($entrar) + $(if ($c.SetupMode) { @($nota) } else { $talvez })
        if (-not $c.Tpm2) { $o = & $opcao 'tpm' $fTpm; if ($o.Feito) { $o = & $opcao 'seguranca' @('Security Device Support', 'Enabled') }; $p.Passos += & $mudar $o; $p.Nao += 'Não limpe o TPM (Clear TPM): isso apaga chaves do BitLocker e a entrada por PIN.' }
        if (-not $c.Ligado) {
            $o = & $opcao 'csm' $f.csm; if (-not $o.Feito) { $p.Passos += (& $mudar $o), 'Em algumas placas, o Secure Boot só aparece depois de salvar e entrar na BIOS de novo.'; $p.Nao += 'Se a sua placa de vídeo é muito antiga, a tela pode ficar preta com o CSM desligado. Nesse caso, limpe o CMOS.' }
            if ($c.SetupMode) { $p.Passos += $porChaves }
            $p.Passos += & $mudar (& $opcao 'secureboot' $f.secureboot)
        }
        $p.Passos += $salvar, $religa; if ($f.fonte) { $p.Links['Página da fabricante'] = $f.fonte }
    } elseif ($c.Faltando) { $p.Causa = 'TPM e Secure Boot estão ligados, mas faltam certificados da Microsoft. Veja o problema das chaves.'; $p.Passos = $chaves.Passos; $p.Nao = $chaves.Nao }
    else {
        $p.Estado = 'ok'; $p.Causa = 'Os requisitos de BIOS que o programa confere estão atendidos. Se o jogo não abre, a causa provavelmente é outra: a conta, um driver, o próprio anti-cheat ou uma exigência extra do jogo.'
        $p.Passos = 'Veja se a mensagem do jogo fala em IOMMU, VBS ou HVCI, e compare com a lista acima.', 'Reinicie o PC pelo menu Iniciar, em Reiniciar. Desligar e ligar pode não bastar.', 'Atualize o Windows e o jogo.', 'Repare ou reinstale o anti-cheat pelo próprio jogo.', 'Procure o código do erro na página oficial do jogo.'
    }
    foreach ($k in $PaginasJogo.Keys) { $p.Links[$k] = $PaginasJogo[$k] }
    $jogo = $p

    # --- 3. memoria
    $p = & $novo 'memoria' 'Minha memória roda abaixo do anunciado'
    if (-not $c.MemAtual -or -not $c.MemAnunciada) { $p.Estado = 'nao'; $p.Causa = 'Não sei qual é a velocidade anunciada da sua memória, então não dá para comparar.'; $p.Passos = @('No menu, abra Peças do PC e clique em Ler com o CPU-Z.', 'Ou veja a velocidade na etiqueta do pente e escreva ali.') }
    elseif (-not (Test-MemoriaAbaixo $c.MemAtual $c.MemAnunciada)) { $p.Estado = 'ok'; $p.Causa = "A memória já roda na velocidade anunciada: $($c.MemAtual) MT/s." }
    elseif ($c.SemXmp) { $p.Estado = 'nao'; $p.Causa = 'Pelo menos um pente não tem perfil XMP gravado. Ligar o XMP não muda a velocidade dele.'; $p.Passos = @('Para chegar à velocidade maior, todos os pentes precisam ter o perfil. O ideal é um kit vendido junto.') }
    else {
        $o = & $opcao 'xmp' $f.xmp
        if ($o.Feito) { $a = @((Get-Plano $perguntas 'xmp' $c).Avisos); $p.Causa = $a[0]; $p.Passos = @($a | Select-Object -Skip 1) }
        else {
            $p.Causa = "A memória roda a $($c.MemAtual), e o anunciado é $($c.MemAnunciada) MT/s. " + $(if ($perguntas) { 'O perfil de velocidade (XMP) está desligado na BIOS.' } else { 'O perfil de velocidade (XMP) pode estar desligado na BIOS.' })
            $p.Passos = @($entrar) + $talvez + @((& $mudar $o), $salvar, 'Se o PC não ligar, espere alguns minutos: a placa costuma tentar de novo sozinha. Se não voltar, limpe o CMOS, como explica o manual da placa.')
        }
        $p.Nao = @('Não aumente voltagens à mão. O perfil já traz os valores certos para o seu pente.')
    }
    $p.Infos = @(@(@{ N = 'Velocidade agora'; V = $(if ($c.MemAtual) { "$($c.MemAtual) MT/s" }) }, @{ N = 'Velocidade anunciada'; V = $(if ($c.MemAnunciada) { "$($c.MemAnunciada) MT/s, $($d.MemFonte)" }) }, @{ N = 'Perfil gravado no pente'; V = $d.MemPerfil }, @{ N = 'Slots usados'; V = $d.MemSlots }, @{ N = 'Canais'; V = $(switch ($d.MemCanais) { 1 { 'um (single channel): dois pentes iguais rendem mais' } 2 { 'dois (dual channel)' } }) }, @{ N = 'Máximo da placa'; V = $(if ($d.MemMax) { "$($d.MemMax) GB" }) }) + @($d.Pentes | ForEach-Object { @{ N = 'Pente'; V = $_ } }) | Where-Object { $_.V })
    if ($p.Estado -eq 'ok') { $p.Notas = @('Limpar o CMOS ou atualizar a BIOS costuma devolver a memória à velocidade básica. Se isso acontecer, este item avisa.') }
    $memoria = $p
    $slots = $null
    if ($sl = $d.Slots) {
        $p = & $novo 'slots' 'Meus pentes estão nos slots certos?'; $p.Estado = $sl.Estado
        $p.Causa = if ($sl.Estado -eq 'ok') { 'Sim. Os pentes estão nos slots recomendados.' } elseif ($sl.Estado -eq 'muda') { "Os dois pentes estão nos slots $(Get-TextoSlots $sl.Lista), no mesmo canal. A memória rende bem menos assim." } elseif ($sl.Quantos -eq 3) { 'Com três pentes, um canal fica com o dobro do outro, e parte da memória roda mais devagar. Funciona, mas dois ou quatro iguais rendem mais.' } elseif ($sl.Quantos -eq 1) { "O pente está no slot $(Get-TextoSlots $sl.Lista). Funciona, mas o recomendado costuma ser o 2." } else { "Os pentes estão nos slots $(Get-TextoSlots $sl.Lista). O dual channel funciona, mas o recomendado costuma ser 2 e 4, que aguentam velocidades mais altas." }
        $p.Infos = @(@{ N = 'Slots usados'; V = "$($d.MemSlots) ($(Get-TextoSlots $sl.Lista))" }) + @($d.Pentes | ForEach-Object { @{ N = 'Pente'; V = $_ } })
        if ($sl.Melhor) {
            $p.Passos = @('Veja no manual da placa a ordem dos slots. A contagem costuma começar perto do processador.', 'Desligue o PC, tire o cabo da tomada e aperte o botão de ligar para gastar a energia que sobrou.', "Passe a memória para $(if ($sl.Quantos -eq 1) { 'o slot 2' } else { 'os slots 2 e 4' }), até ouvir o clique das travas.", 'Ligue o PC. A primeira vez pode demorar alguns minutos.', 'Abra o programa de novo e confira se a velocidade continua certa.')
            $p.Notas = @(if ($sl.Estado -eq 'info') { 'Se um dos slots recomendados não funciona, ou se está tudo estável na velocidade certa, pode deixar como está.' })
            $p.Nao = @('Não troque os pentes com o PC ligado na tomada: pode queimar a memória ou a placa.')
        }
        if ($sl.Estado -eq 'info' -and $sl.Quantos -eq 2) { $p.Acao = @{ T = 'Está certo assim para mim'; F = 'slots' } }
        $slots = $p
    }

    # --- 4. BIOS nova: so informa, nunca pede atencao
    $p = & $novo 'bios' 'Preciso atualizar a BIOS?'; $p.Estado = 'info'
    $p.Causa = 'Se está tudo funcionando, não é obrigatório. Vale a pena por falha de segurança, processador novo ou um problema que a fabricante diz ter corrigido.'
    $anos = if ($d.DataBios) { [math]::Floor(((Get-Date) - $d.DataBios).TotalDays / 365.25) }
    $p.Infos = @(@{ N = 'Placa'; V = "$($d.Id[1])" }, @{ N = 'Versão instalada'; V = "$($d.Id[2])" }, @{ N = 'Data dela'; V = $(if ($d.DataBios) { "$($d.DataBios.ToString('dd/MM/yyyy'))" }) }, @{ N = 'Idade'; V = $(if ($null -ne $anos) { if ($anos -lt 1) { 'menos de um ano' } elseif ($anos -eq 1) { 'um ano' } else { "$anos anos" } }) }, @{ N = 'Revisão da placa'; V = $(if ($d.Rev) { Get-TextoRevisao $d }) }) | Where-Object { $_.V }
    $p.Passos = @('No menu, abra Procurar BIOS nova e compare a versão da página com a sua.', 'Leia o que mudou em cada versão. Se nada ali serve para você, pode ficar como está.', 'Se decidir atualizar, guarde antes a chave de recuperação do BitLocker, se ele estiver ligado.', 'Siga só o método que a página da fabricante ensina, com o arquivo do modelo exato.')
    $p.Nao = 'Não use arquivo de outro modelo ou de outra revisão: a placa pode não ligar mais.', 'Não desligue o PC durante a gravação, nem faça com risco de faltar energia.'
    $bios = $p

    # --- 5. integridade da memoria: so quando o jogo pede, porque um driver incompativel pode derrubar o Windows
    $p = & $novo 'integridade' 'Um jogo pede integridade da memória'; $on = $d.Hvci -eq 'ativa'; $p.Estado = if ($on) { 'ok' } else { 'info' }
    $p.Causa = if ($on) { 'A integridade da memória está ativa. É ela que a Riot confere no erro VAN: RESTRICTION: 5, do Valorant e do League of Legends.' } elseif ($d.Hvci -eq 'ligada, mas não rodando') { 'Ela está ligada no Windows, mas não está rodando. Em geral, falta reiniciar o PC ou ligar a virtualização na BIOS.' } elseif ($d.Hvci) { 'A integridade da memória está desligada. Nem todo PC precisa dela para jogar: ligue se o jogo pedir, como no erro VAN: RESTRICTION: 5, do Valorant.' } else { 'Não consegui ler a integridade da memória neste PC. Dá para conferir na Segurança do Windows.' }
    $p.Notas = @('É uma proteção do Windows, também chamada de HVCI. Ela impede que um driver malicioso altere a parte mais protegida do sistema. Em alguns PCs, principalmente com processador antigo, pode reduzir um pouco o desempenho.')
    $p.Itens = @(@{ N = 'Virtualização ligada na BIOS'; Ok = $d.Virt }, @{ N = 'Segurança por virtualização (VBS) rodando'; Ok = $(if ($d.Vbs) { $d.Vbs -eq 'ativa' }) }, @{ N = 'Integridade da memória rodando'; Ok = $(if ($d.Hvci) { $on }) }, @{ N = 'Secure Boot ativo'; Ok = $c.Ligado }, @{ N = 'TPM 2.0 ativo'; Ok = $c.Tpm2 })
    if ($on) { $p.Passos = 'Reinicie o PC pelo menu Iniciar, em Reiniciar, e abra o jogo de novo.', 'Atualize o Windows, o jogo e o Riot Vanguard.', 'Se o número do erro for outro, procure por ele na página da Riot: cada número pede uma coisa diferente.' }
    else {
        if ($d.Virt -eq $false) { $sv = if ($d.Cpu -match '(?i)intel') { 'Intel Virtualization Technology (VT-x)', 'Enabled' } else { 'SVM Mode', 'Enabled' }; $p.Passos = $bit + @($entrar) + $talvez + @((& $mudar (& $opcao 'svm' $sv)), $salvar, $religa) }
        $p.Passos += 'Atualize o Windows e os drivers do PC, e feche o que estiver aberto.', 'Abra a Segurança do Windows, entre em Segurança do dispositivo e em Detalhes do isolamento de núcleo.', 'Se o Windows mostrar drivers incompatíveis, anote o nome. Atualize pelo site da fabricante ou desinstale o programa que você não usa mais.', 'Ligue Integridade da memória e reinicie o PC.', 'Abra este programa de novo: aqui deve aparecer que ela está rodando.'
        $p.Nao = 'Não apague arquivos de driver à mão: o Windows pode não iniciar.', 'Não baixe programa que promete ligar isso sozinho. O caminho é só pelo Windows.', 'Não ligue sem saber voltar: um driver incompatível pode causar tela azul. A página da Microsoft mostra como desfazer, então deixe-a aberta no celular.'
        $p.Abrir = 'windowsdefender://coreisolation'
    }
    $p.Links['Página da Riot'] = 'https://support.riotgames.com/en-us/riot/support-tools/enable-memory-integrity'; $p.Links['Página da Microsoft'] = 'https://learn.microsoft.com/windows/security/hardware-security/enable-virtualization-based-protection-of-code-integrity'
    $integridade = $p

    # --- 6 e 7. duvidas de quem mexeu na BIOS: so orientacao
    $p = & $novo 'bitlocker' 'O Windows pediu a chave do BitLocker'; $p.Estado = 'info'
    $p.Causa = 'É normal depois de mudar a BIOS, o Secure Boot ou o TPM. O Windows quer ter certeza de que é você.'
    $p.Passos = 'Na tela azul da chave, anote os primeiros números do identificador que aparece.', 'Em outro aparelho, abra account.microsoft.com/devices/recoverykey e entre com a mesma conta usada no PC.', 'Digite a chave de 48 números que tem o mesmo identificador.', 'Se o PC é da empresa ou da escola, peça a chave a quem cuida dele.', 'Da próxima vez, suspenda a proteção no Painel de Controle antes de mexer na BIOS.'
    $p.Nao = 'Não formate o PC antes de procurar a chave: sem ela, os arquivos do disco se perdem.', 'Não passe essa chave para ninguém. A Microsoft não liga nem escreve pedindo.'
    $bitl = $p
    $p = & $novo 'naoliga' 'O PC não liga depois de mudar a BIOS'; $p.Estado = 'info'
    $p.Causa = 'Quase sempre tem volta. A placa pode estar tentando sozinha, ou a opção nova não serviu para este PC. Vale salvar estes passos no celular.'
    $p.Passos = 'Espere alguns minutos sem desligar: depois de mudar a memória, a placa pode reiniciar várias vezes sozinha.', 'Se nada mudar, desligue, tire o cabo da tomada e aperte o botão de ligar por 10 segundos. Ligue de novo.', 'Se ainda não ligar, limpe o CMOS como explica o manual da placa. Isso devolve a BIOS inteira ao padrão.', 'Teste com um pente de memória só, no slot que o manual indica.', 'Quando ligar, entre na BIOS e confira a data, o modo UEFI e o RAID, se você usa.'
    $p.Nao = 'Não abra a fonte de energia: ela guarda carga mesmo fora da tomada.', 'Não grave outra BIOS para tentar resolver. Primeiro, limpe o CMOS.'
    $naoliga = $p; $nuc = $null
    if ($d.Threads) {
        $p = & $novo 'nucleos' 'O Windows usa todos os núcleos?'; $lim = [int]$d.Limite.Processadores; $p.Estado = 'ok'
        $p.Infos = @(@{ N = 'Núcleos ativos'; V = "$($d.NucleosAtivos) de $($d.Nucleos)" }, @{ N = 'Threads'; V = "$($d.Threads)" }) + @(if ($lim) { @{ N = 'Limite no msconfig'; V = "$lim" } })
        if ($lim -and $lim -lt $d.Threads) { $p.Estado = 'muda'; $p.Causa = "O msconfig está limitando o Windows a $lim processadores, e o seu tem $($d.Threads)." }
        elseif ($d.Limite.Memoria) { $p.Estado = 'muda'; $p.Causa = 'O msconfig está limitando a memória que o Windows pode usar.' }
        elseif ($d.NucleosAtivos -and $d.NucleosAtivos -lt $d.Nucleos) { $p.Estado = 'info'; $p.Causa = "A BIOS deixou só $($d.NucleosAtivos) de $($d.Nucleos) núcleos ligados."; $p.Passos = @($entrar, 'Procure por Core Control, Downcore ou Active Cores e deixe em Auto.', $salvar) }
        elseif ($lim) { $p.Estado = 'info'; $p.Causa = 'Sim, usa todos. Mas a caixa Número de processadores está marcada no msconfig, e ela não serve para ativar núcleos. O melhor é desmarcar.' }
        else { $p.Causa = 'Sim. Nada está limitando o processador nem a memória no msconfig.' }
        if ($lim -or $d.Limite.Memoria) { $p.Passos = @('Aperte Windows e R, digite msconfig e confirme.', 'Na aba Inicialização do Sistema, abra Opções avançadas.', 'Desmarque Número de processadores e Memória máxima. Confirme e reinicie.') }
        $nuc = $p
    }
    $tela = $null
    if ($d.Telas) {
        $p = & $novo 'tela' 'Meu monitor usa a frequência máxima?'; $k = 0; $p.Infos = @(foreach ($t in $d.Telas) { $k++; @{ N = $(if (@($d.Telas).Count -gt 1) { "Tela $k" } else { 'Tela' }); V = (Get-TextoTela $t) } }); $b = @($d.Telas | Where-Object Baixo)[0]
        if ($b) {
            $p.Estado = 'info'; $p.Causa = "O seu monitor aceita até $($b.Max) Hz, mas o Windows está usando $($b.Hz) Hz. Com mais Hz, o movimento fica mais suave."; $p.Abrir = 'ms-settings:display-advanced'; $p.Acao = @{ T = 'Está certo assim para mim'; F = 'tela' }
            $p.Passos = 'Clique em Abrir no Windows, aqui embaixo. O caminho é: Configurações > Sistema > Tela > Exibição avançada.', "Em Escolha uma taxa de atualização, selecione $($b.Max) Hz.", 'Se a tela ficar preta, espere uns 15 segundos sem mexer: o Windows volta sozinho para a frequência anterior.', 'Se piscar ou não segurar, troque o cabo por um que aguente essa frequência, ligado na placa de vídeo, e não na placa-mãe.', 'No jogo, veja também as opções de vídeo: alguns têm um limite próprio.', 'Clique em Analisar de novo.'
            $p.Nao = , 'Não baixe programa que promete mais Hz do que o monitor aceita.'
        } else { $p.Estado = 'ok'; $p.Causa = 'Sim. O Windows usa a maior frequência que aceita nesta resolução.' }
        $tela = $p
    }
    # --- driver: o que o Windows aponta sem driver ou com erro
    $driver = $null; if ($d.DriverLido) {
        $p = & $novo 'driver' 'Falta algum driver?'; $basico = "$($d.Gpu)" -match 'Basic (Display|Render)|V.deo B.sico'; $n = @($d.SemDriver).Count; $mc = @(Get-MarcasDriver $d)
        if ($n -or $basico) {
            $p.Estado = 'muda'; $p.Causa = if ($basico) { 'O Windows está usando o vídeo básico: falta o driver da placa de vídeo.' } elseif ($n -eq 1) { 'O Windows aponta 1 peça sem driver ou com erro.' } else { "O Windows aponta $n peças sem driver ou com erro." }
            $p.Infos = @($d.SemDriver | Select-Object -First 8 | ForEach-Object { @{ N = $_.Nome; V = $(if ($_.Codigo -eq 28) { 'sem driver' } else { "erro $($_.Codigo)" }) } })
            $p.Passos = @('Com a internet ligada, abra o Windows Update e instale tudo, inclusive o que estiver em Atualizações opcionais.') + @($mc | ForEach-Object { "No menu, abra Atualizar programas e use o botão da $_, que leva aos drivers da própria fabricante." }) + @('Se ainda faltar algo, baixe o driver de chipset na página da sua placa-mãe ou do seu notebook.', 'Reinicie o PC e clique em Analisar de novo.')
            $p.Nao = , 'Não use programa que promete achar todos os drivers: costuma trazer propaganda ou o driver errado.'
        } else { $p.Estado = 'ok'; $p.Causa = 'Não. O Windows não aponta nenhuma peça sem driver.' }
        $p.Notas = @(if ($p.Estado -ne 'ok') { 'A fabricante da placa-mãe também costuma ter um programa próprio, como GIGABYTE Control Center, MSI Center, Armoury Crate ou ASRock Live Update. Ele ajuda, mas pode oferecer extras já marcados, como antivírus e navegador: desmarque o que você não pediu.' }; if ("$($d.Gpu)" -match 'Intel') { 'Em PC com vídeo da Intel, o som que sai pelo HDMI vem junto com o driver de vídeo. Se a imagem aparece e o som não, comece por ele.' })
        $driver = $p
    }
    @($chaves, $jogo, $memoria, $slots, $nuc, $tela, $driver, $bios, $integridade, $bitl, $naoliga) | Where-Object { $_ }
}
