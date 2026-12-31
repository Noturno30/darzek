# Guias: textos curtos que explicam cada termo. Gerado a partir dos textos nos tres idiomas; so informacao, sem regra de codigo.
# Id, Regra (opcao da BIOS que o guia ensina a mudar), Grupo, Titulo e Partes: titulo da parte + texto, ou lista de passos.
$Guias = @(
    [pscustomobject]@{ Id = 'entrar'; Regra = ''; Grupo = 'Primeiros passos'; Titulo = 'Entrar na BIOS'; Busca = 'setup delete f2 abrir bios acessar'; Partes = @(
            @{ T = ''; X = 'É a tela de configuração da placa-mãe, que existe antes do Windows. É lá que se mudam as opções que este programa mostra.' }
            @{ T = 'O que fazer'; X = @('Clique em Entrar na BIOS, no menu. O programa pede ao Windows para reiniciar direto nela. Nem toda placa aceita.', 'Se a sua placa não aceitar, reinicie e aperte Delete ou F2 várias vezes, assim que a tela acender.', 'Para sair sem mudar nada, escolha a opção de sair sem salvar.') }
            @{ T = 'Cuidado'; X = 'Entrar e olhar não muda nada. Só mude o que você entende, e uma coisa por vez.' }
            @{ T = 'Dúvidas comuns'; X = @('Entrei e a tela é toda em inglês. E agora?', 'Procure um botão de idioma no topo da tela. Os nomes das opções continuam em inglês em quase toda placa, e por isso os guias usam esses nomes.', 'Posso estragar algo só de olhar?', 'Só de olhar, não. As opções comuns só valem depois de salvar. Mas alguns botões agem na hora, como atualizar a BIOS, apagar as chaves ou limpar o TPM. Se aparecer um aviso que você não pediu, cancele.') }
        ) }
    [pscustomobject]@{ Id = 'atualizar'; Regra = ''; Grupo = 'Primeiros passos'; Titulo = 'Atualizar a BIOS'; Busca = 'versao flash q-flash m-flash ez agesa'; Partes = @(
            @{ T = ''; X = 'É trocar o programa interno da placa-mãe por uma versão mais nova da fabricante. É opcional e tem risco: se der errado, o PC pode não ligar mais. Siga sempre o manual da sua placa.' }
            @{ T = 'Quando mudar'; X = 'Se está tudo funcionando, pode deixar como está. Vale a pena por falha de segurança, processador novo ou um problema que a fabricante diz ter corrigido. As notas costumam citar o AGESA, que é a base que a AMD entrega às fabricantes.' }
            @{ T = 'Cuidado'; X = 'Use só o arquivo do modelo e da revisão exatos, e não faça com risco de faltar energia. As opções podem voltar ao padrão, então anote as suas antes.' }
            @{ T = 'Antes de começar'; X = @('Anote a versão atual, que aparece na tela principal.', 'Tire fotos das telas da BIOS com as suas opções.', 'Guarde a chave do BitLocker, se ele estiver ligado.', 'Use a ferramenta da própria BIOS, como Q-Flash, EZ Flash ou M-Flash. É mais segura que a do Windows.') }
            @{ T = 'Dúvidas comuns'; X = @('Quanto tempo demora?', 'De 2 a 10 minutos. O PC pode reiniciar mais de uma vez e ficar com a tela preta. Espere, mesmo que pareça travado.', 'Deu errado. Perdi a placa?', 'Nem sempre. Algumas placas têm um botão atrás, como Q-Flash Plus ou Flash BIOS Button, que grava a BIOS de um pendrive mesmo sem ligar. Veja no manual, antes de atualizar, se a sua tem. Sem ele, o conserto pode precisar de assistência técnica.') }
        ) }
    [pscustomobject]@{ Id = 'cmos'; Regra = ''; Grupo = 'Primeiros passos'; Titulo = 'Limpar o CMOS'; Busca = 'resetar bios padrao bateria jumper'; Partes = @(
            @{ T = ''; X = 'CMOS é a memória onde a placa guarda as configurações da BIOS. Limpar faz tudo voltar ao padrão de fábrica. Os seus arquivos não são tocados.' }
            @{ T = 'Quando mudar'; X = 'Quando o PC não liga mais depois de uma mudança na BIOS.' }
            @{ T = 'Antes de começar'; X = @('Se o PC ainda liga, guarde a chave do BitLocker: o Windows pode pedir depois.', 'Anote se você usa RAID, Secure Boot ou modo antigo de boot. Tudo isso volta ao padrão, e o Windows pode não iniciar até você refazer.') }
            @{ T = 'O que fazer'; X = @('Desligue o PC e tire o cabo da tomada.', 'Procure no manual da placa por Clear CMOS. Algumas têm um botão atrás; outras, dois pinos.', 'Ligue de novo, entre na BIOS e refaça o que você usava, como o XMP.') }
            @{ T = 'Dúvidas comuns'; X = @('Vou perder fotos, jogos ou o Windows?', 'Não. Só as opções da BIOS voltam ao padrão.', 'Serve tirar a bateria?', 'Depende da placa. O jeito certo é o do manual: os pinos ou o botão Clear CMOS. Em muitos PCs de mesa, tirar a bateria redonda por alguns minutos, fora da tomada, também funciona. Se ela não sair fácil, não force.') }
        ) }
    [pscustomobject]@{ Id = 'revisao'; Regra = ''; Grupo = 'Primeiros passos'; Titulo = 'Achar a revisão da placa'; Busca = 'rev modelo placa numero'; Partes = @(
            @{ T = ''; X = 'O mesmo modelo de placa pode ter versões diferentes por dentro. A revisão diz qual é a sua, e algumas marcas fazem uma BIOS para cada uma.' }
            @{ T = 'O que fazer'; X = @('Desligue o PC, tire o cabo da tomada e abra a tampa lateral.', 'Procure por REV e um número com ponto, como REV: 1.3. Costuma ficar perto de um canto ou da borda.', 'Use a lanterna do celular ou tire uma foto e dê zoom. Pode estar embaixo da placa de vídeo.', 'Se você tem a caixa, veja a etiqueta do lado de fora.') }
            @{ T = 'Cuidado'; X = 'Sem ter certeza, não baixe BIOS. A de outra revisão pode deixar a placa sem ligar.' }
            @{ T = 'Dúvidas comuns'; X = @('Posso confiar no que o programa mostra?', 'Quase sempre. Ele deduz pela BIOS instalada. Mas, se alguém já gravou a BIOS errada, a dedução também erra. Por isso ele pede para você olhar.') }
        ) }
    [pscustomobject]@{ Id = 'boot'; Regra = ''; Grupo = 'Primeiros passos'; Titulo = 'Escolher por onde iniciar (pendrive)'; Busca = 'pendrive usb formatar instalar windows ordem de boot menu tecla f12 f11 f8 teclado 60 arrancar'; Partes = @(
            @{ T = ''; X = 'É dizer ao PC para iniciar por outro lugar só desta vez, como um pendrive com o instalador do Windows. Isso não muda a ordem de sempre: na próxima vez, ele volta ao normal.' }
            @{ T = 'Sem apertar tecla'; X = 'Ideal para teclado 60%, que não tem a fileira de F1 a F12, e para quem nunca acerta o momento. O programa pede ao Windows para reiniciar no menu dele. Lá, escolha Usar um dispositivo e clique no pendrive. Se essa opção não aparecer, use a tecla da sua marca, logo abaixo.' }
            @{ T = '@teclas'; X = '' }
            @{ T = 'Dúvidas comuns'; X = @('O pendrive não aparece. E agora?', 'Use uma porta USB de trás do PC. Se foi feito no Rufus, refaça com o esquema GPT e destino UEFI. Em alguns notebooks, é preciso ligar o F12 Boot Menu na BIOS antes.', 'Preciso desligar o Secure Boot?', 'Para o instalador do Windows e os Linux mais conhecidos, não. Se uma ferramenta pedir para desligar, pare e confirme de onde ela veio. Programa desconhecido que pede isso é motivo para desconfiar.') }
        ) }
    [pscustomobject]@{ Id = 'registros'; Regra = ''; Grupo = 'Primeiros passos'; Titulo = 'PC que desliga, trava ou dá tela azul'; Busca = 'desliga sozinho reinicia trava congela tela azul bsod fonte logs eventos erro apaga pantalla azul'; Partes = @(
            @{ T = ''; X = 'O Windows anota quase tudo o que dá errado em um diário chamado registro de eventos. O programa lê por você e mostra só o que importa, em Resolver um problema. O que aparece é uma pista, e não uma prova.' }
            @{ T = 'Como pensar'; X = @('Apaga de repente, sem tela azul: comece por energia. Tomada, filtro de linha, cabos e fonte.', 'Só em jogo pesado: fonte fraca, calor ou placa de vídeo.', 'Tela azul: o código dela aponta o suspeito. O programa traduz.', 'Congela e só volta no botão: driver de vídeo, memória acelerada ou disco.') }
            @{ T = 'A regra de ouro'; X = 'Mude uma coisa por vez e espere alguns dias. Se trocar tudo junto, você não descobre qual era o problema, e pode gastar com peça boa.' }
            @{ T = 'Dúvidas comuns'; X = @('Isso prova qual peça está ruim?', 'Não. É uma pista, como a de um detetive. Só o teste confirma, e o melhor é trocar a peça suspeita por uma emprestada antes de comprar.', 'O programa envia esses registros?', 'Não. Ele só lê e mostra na tela.') }
        ) }
    [pscustomobject]@{ Id = 'csm'; Regra = 'csm'; Grupo = 'Segurança e boot'; Titulo = 'UEFI e modo antigo (CSM)'; Busca = 'legacy uefi boot antigo'; Partes = @(
            @{ T = ''; X = 'UEFI é a forma atual de o PC iniciar. O CSM é um modo de compatibilidade para sistemas e placas de vídeo antigos.' }
            @{ T = 'Quando mudar'; X = 'Desligado é o certo para Windows 11 e Secure Boot. Ligue só se precisar iniciar um sistema antigo.' }
            @{ T = 'Cuidado'; X = 'Se o Windows foi instalado no modo antigo, desligar o CSM faz com que ele pare de iniciar. Confira antes se o disco está em GPT.' }
            @{ T = 'Dúvidas comuns'; X = @('Como sei se o meu Windows é UEFI?', 'O quadro No seu PC, no alto deste guia, já diz. Se aparecer Legacy, não desligue o CSM ainda.', 'A tela ficou preta depois de desligar. O que faço?', 'A placa de vídeo pode ser antiga demais para UEFI. Limpe o CMOS: em muitas placas, a imagem volta. Se não voltar, siga o manual da placa.') }
        ) }
    [pscustomobject]@{ Id = 'gpt'; Regra = ''; Grupo = 'Segurança e boot'; Titulo = 'GPT e MBR'; Busca = 'mbr particao disco converter'; Partes = @(
            @{ T = ''; X = 'São duas formas de organizar o disco. GPT é a atual e trabalha com UEFI. MBR é a antiga.' }
            @{ T = 'Quando mudar'; X = 'Só se o disco do Windows ainda estiver em MBR e você quiser usar Secure Boot. O Resolver um problema mostra os passos.' }
            @{ T = 'Cuidado'; X = 'Copie os seus arquivos antes. A conversão não tem volta simples.' }
            @{ T = 'Dúvidas comuns'; X = @('O meu PC fica mais rápido em GPT?', 'Não. O ganho é poder usar UEFI, Secure Boot e discos maiores que 2 TB.') }
        ) }
    [pscustomobject]@{ Id = 'secureboot'; Regra = 'secureboot'; Grupo = 'Segurança e boot'; Titulo = 'Secure Boot e as chaves'; Busca = 'chaves setup mode pk kek db'; Partes = @(
            @{ T = ''; X = 'É uma trava que só deixa iniciar programas de boot assinados. Isso ajuda a impedir que um vírus entre antes do Windows.' }
            @{ T = 'As chaves'; X = 'PK, KEK e db são as listas de confiança gravadas na placa. Sem a principal, a placa fica em Setup Mode e a trava não funciona. Os certificados de 2023 substituem os de 2011.' }
            @{ T = 'Quando mudar'; X = 'Deixe ligado. Desligue só para iniciar um sistema sem assinatura, sabendo que vários jogos deixam de abrir.' }
            @{ T = 'Cuidado'; X = 'Não apague as chaves nem instale chaves baixadas da internet.' }
            @{ T = 'Dúvidas comuns'; X = @('Liguei e o PC não inicia. E agora?', 'Volte à BIOS e deixe como estava. Os seus arquivos continuam no disco, mas o Windows pode pedir a chave do BitLocker: guarde-a antes de mexer. Em geral, a causa é o Windows no modo antigo ou a placa sem as chaves de fábrica.', 'O Linux funciona com ele ligado?', 'Os mais conhecidos, como Ubuntu e Fedora, sim.') }
        ) }
    [pscustomobject]@{ Id = 'tpm'; Regra = 'tpm'; Grupo = 'Segurança e boot'; Titulo = 'TPM 2.0'; Busca = 'ftpm ptt windows 11'; Partes = @(
            @{ T = ''; X = 'É um cofre de segurança, em geral dentro do processador. Guarda chaves que o Windows usa, como as do BitLocker e as da entrada por PIN.' }
            @{ T = 'Quando mudar'; X = 'Deixe ligado. O Windows 11 e vários jogos pedem. Na AMD aparece como fTPM; na Intel, como PTT.' }
            @{ T = 'Cuidado'; X = 'Não use Clear TPM. Isso apaga as chaves guardadas, e o Windows pode pedir a chave do BitLocker.' }
            @{ T = 'Dúvidas comuns'; X = @('Preciso comprar um módulo?', 'Quase nunca. Processadores de 2018 para cá já trazem um dentro. Basta ligar na BIOS.', 'O jogo diz que não tenho, mas está ligado.', 'Reinicie pelo menu Iniciar, em Reiniciar. Se continuar, aperte Windows e R, digite tpm.msc e veja se diz que está pronto para uso.') }
        ) }
    [pscustomobject]@{ Id = 'bitlocker'; Regra = ''; Grupo = 'Segurança e boot'; Titulo = 'BitLocker'; Busca = 'chave recuperacao criptografia 48'; Partes = @(
            @{ T = ''; X = 'É a criptografia do Windows: sem a chave, ninguém lê o disco. Em muitos PCs novos, ela já vem ligada.' }
            @{ T = 'Por que importa aqui'; X = 'Mudar a BIOS, o Secure Boot ou o TPM pode fazer o Windows pedir uma chave de 48 números ao iniciar.' }
            @{ T = 'O que fazer'; X = @('Abra account.microsoft.com/devices/recoverykey no celular e veja se a chave deste PC está lá.', 'Antes de mexer na BIOS, suspenda a proteção no Painel de Controle.') }
            @{ T = 'Como suspender por um tempo'; X = @('Abra o menu Iniciar e digite Gerenciar BitLocker.', 'Na unidade C:, clique em Suspender proteção.', 'Mexa na BIOS, volte ao Windows e clique em Retomar proteção.') }
            @{ T = 'Dúvidas comuns'; X = @('Não acho a minha chave. O que faço?', 'Enquanto o Windows ainda abre, dá para salvar outra: em Gerenciar BitLocker, clique em Fazer backup da chave de recuperação. Faça isso hoje, antes de mexer em qualquer coisa.', 'Suspender deixa o disco desprotegido?', 'Sim, até você retomar. Os arquivos não são apagados nem mudam, mas quem pegar o disco nesse tempo consegue ler. Retome assim que terminar.') }
        ) }
    [pscustomobject]@{ Id = 'vbs'; Regra = ''; Grupo = 'Segurança e boot'; Titulo = 'VBS e integridade da memória (HVCI)'; Busca = 'integridade nucleo isolamento valorant van restriction'; Partes = @(
            @{ T = ''; X = 'VBS é uma área isolada que o Windows cria com a virtualização. A integridade da memória, ou HVCI, usa essa área para impedir que um driver malicioso altere a parte mais protegida do sistema.' }
            @{ T = 'Quando mudar'; X = 'Ligue se um jogo pedir ou se quiser mais proteção. Em alguns PCs, pode reduzir um pouco o desempenho.' }
            @{ T = 'Cuidado'; X = 'Um driver antigo pode ser bloqueado. O Windows costuma mostrar quais são antes de ligar, mas pode não achar todos.' }
            @{ T = 'Dúvidas comuns'; X = @('Perco FPS?', 'Em processadores novos, quase nada. Nos mais antigos, pode chegar a cerca de 5 a 10 por cento em alguns jogos. Teste no seu.', 'Onde ligo?', 'Na Segurança do Windows, em Segurança do dispositivo, Isolamento de núcleo. Resolver um problema abre essa tela para você.') }
        ) }
    [pscustomobject]@{ Id = 'anticheat'; Regra = ''; Grupo = 'Segurança e boot'; Titulo = 'Jogos e anti-cheat'; Busca = 'valorant fortnite cod warzone faceit jogo nao abre'; Partes = @(
            @{ T = ''; X = 'Anti-cheat é o programa que o jogo usa contra trapaça. Alguns conferem se o PC iniciou de forma segura, e por isso pedem opções da BIOS.' }
            @{ T = '@jogos'; X = '' }
            @{ T = 'Cuidado'; X = 'As regras mudam sem aviso. Na dúvida, vale a página oficial do jogo, em Resolver um problema.' }
            @{ T = 'Dúvidas comuns'; X = @('O programa ajuda a burlar o anti-cheat?', 'Não, e nunca vai ajudar. Ele só mostra se o PC atende ao que o jogo pede.', 'Está tudo certo aqui, mas o jogo não abre.', 'Repare o anti-cheat pelo próprio jogo, atualize o Windows e reinicie. Depois, procure o código do erro na página oficial.') }
        ) }
    [pscustomobject]@{ Id = 'xmp'; Regra = 'xmp'; Grupo = 'Memória'; Titulo = 'XMP, DOCP e EXPO'; Busca = 'ram memoria lenta 3200 overclock expo docp'; Partes = @(
            @{ T = ''; X = 'É um perfil gravado no pente com a velocidade anunciada na caixa. Sem ele ligado, a memória roda mais devagar, em um padrão básico. Em DDR5 da AMD, chama-se EXPO.' }
            @{ T = 'Quando mudar'; X = 'Ligue se a memória roda abaixo do anunciado. Desligue se o PC ficar instável ou reiniciar sozinho.' }
            @{ T = 'Cuidado'; X = 'Se o PC não ligar, espere alguns minutos: algumas placas tentam de novo sozinhas. Se a tela continuar preta, siga o manual para limpar o CMOS.' }
            @{ T = 'Dúvidas comuns'; X = @('XMP é overclock? Perco a garantia?', 'É a velocidade que a fabricante da memória testou e vende. As fabricantes de processador chamam de overclock, mas o uso é comum. Na dúvida, leia a garantia do seu.', 'Quanto ganho?', 'Varia muito. Só como exemplo: alguns jogos que dependem do processador ganham de 5 a 15 por cento, e outros não ganham nada. Em vídeo integrado, pode ser mais.', 'Tem dois perfis. Qual escolho?', 'O Profile 1, que é o da caixa. O segundo costuma ser um pouco mais lento e serve quando o primeiro não fica estável.') }
        ) }
    [pscustomobject]@{ Id = 'slots'; Regra = ''; Grupo = 'Memória'; Titulo = 'Slots e dual channel'; Busca = 'pente ram encaixe a2 b2 posicao'; Partes = @(
            @{ T = ''; X = 'O processador conversa com a memória por dois caminhos, os canais A e B. Com um pente em cada canal, os dois trabalham juntos, e isso se chama dual channel.' }
            @{ T = '@slots'; X = '' }
            @{ T = 'Por que 2 e 4?'; X = 'Em quase toda placa com 4 slots, o manual manda usar o 2 e o 4 quando há dois pentes. É a posição que a fabricante testou, e a que costuma aguentar velocidades mais altas.' }
            @{ T = 'Outras montagens'; X = @('Um pente: em geral, slot 2.', 'Slots 1 e 2, ou 3 e 4: os dois pentes ficam no mesmo canal, e a memória rende bem menos.', 'Três pentes: funciona, mas um canal fica com o dobro do outro, e parte da memória roda mais devagar. É melhor usar dois ou quatro iguais.', 'Quatro pentes: tudo ocupado e certo. A velocidade máxima costuma ser um pouco menor.') }
            @{ T = 'Se um slot tem defeito'; X = 'Use um pente em cada canal com os slots que funcionam, como 1 e 3. Você mantém o dual channel. Se o PC está estável na velocidade anunciada, pode deixar assim. Se um dia começar a travar ou reiniciar, desconfie primeiro dos slots.' }
            @{ T = 'Cuidado'; X = 'A contagem começa no slot mais perto do processador, mas algumas placas mudam a ordem. Confira no manual, e só troque os pentes com o PC fora da tomada.' }
        ) }
    [pscustomobject]@{ Id = 'velocidade'; Regra = ''; Grupo = 'Memória'; Titulo = 'MT/s, MHz e latência'; Busca = 'mhz cl latencia ram'; Partes = @(
            @{ T = ''; X = 'MT/s são milhões de transferências por segundo: a velocidade da memória. MHz é outra medida, a do relógio dela, e vale a metade: 3200 MT/s são 1600 MHz. As caixas costumam misturar os nomes e escrever 3200 MHz.' }
            @{ T = 'Os números, como 16-20-20-38'; X = 'São as latências: quanto a memória demora para responder. Na mesma velocidade, números menores são melhores. Eles ficam gravados no SPD, uma pequena memória dentro do pente.' }
            @{ T = 'Dúvidas comuns'; X = @('Comprei 3200 e o Windows mostra 1600. Fui enganado?', 'Não. Alguns programas mostram metade, porque a memória DDR transfere duas vezes por ciclo. Multiplique por dois.', 'Posso misturar pentes diferentes?', 'Pode funcionar, mas todos andam no ritmo do mais lento, e o XMP pode falhar. Kit vendido junto é mais seguro.') }
        ) }
    [pscustomobject]@{ Id = 'rebar'; Regra = 'above4g'; Grupo = 'Vídeo e virtualização'; Titulo = 'Above 4G e Resizable BAR'; Busca = 'fps placa de video sam smart access'; Partes = @(
            @{ T = ''; X = 'Deixam o processador acessar toda a memória da placa de vídeo de uma vez, em vez de pedaços pequenos.' }
            @{ T = 'Quando mudar'; X = 'Ligue os dois se a placa de vídeo aceitar. Alguns jogos ganham desempenho; outros ficam iguais.' }
            @{ T = 'Cuidado'; X = 'Precisa do CSM desligado. Em placa de vídeo antiga, deixe como está.' }
            @{ T = 'Dúvidas comuns'; X = @('Quais placas de vídeo aceitam?', 'AMD RX 5000 em diante, NVIDIA RTX 3000 em diante e Intel Arc. Nas Intel Arc, faz muita diferença.') }
        ) }
    [pscustomobject]@{ Id = 'svm'; Regra = 'svm'; Grupo = 'Vídeo e virtualização'; Titulo = 'Virtualização (SVM e VT-x)'; Busca = 'emulador android virtualbox docker wsl hyper-v bluestacks'; Partes = @(
            @{ T = ''; X = 'Permite que o processador rode outro sistema dentro do Windows com bom desempenho.' }
            @{ T = 'Quando mudar'; X = 'Ligue para usar máquina virtual, Docker, WSL2, emulador de Android ou integridade da memória. Desligar não acelera o PC no uso comum.' }
            @{ T = 'Cuidado'; X = 'Se desligar, esses programas param de funcionar, e jogos que pedem HVCI também.' }
            @{ T = 'Dúvidas comuns'; X = @('Liguei e o emulador continua lento.', 'Reinicie e veja no Gerenciador de Tarefas, em Desempenho, CPU, se diz Virtualização: Habilitado. Alguns emuladores também pedem para desligar o Hyper-V.') }
        ) }
    [pscustomobject]@{ Id = 'iommu'; Regra = 'iommu'; Grupo = 'Vídeo e virtualização'; Titulo = 'IOMMU e VT-d'; Busca = 'vt-d passthrough'; Partes = @(
            @{ T = ''; X = 'Controla quais partes da memória cada dispositivo pode acessar. Também permite entregar uma placa de vídeo ou USB direto para uma máquina virtual.' }
            @{ T = 'Quando mudar'; X = 'Ligue se um jogo pedir ou se você usa máquina virtual com dispositivo físico. Se nada disso é o seu caso, pode ficar em Auto.' }
            @{ T = 'Cuidado'; X = 'Desligar pode impedir jogos com Vanguard ou FACEIT de abrir em algumas contas.' }
            @{ T = 'Dúvidas comuns'; X = @('Auto quer dizer ligado?', 'Depende da placa. Se um jogo pedir, troque de Auto para Enabled para ter certeza.') }
        ) }
    [pscustomobject]@{ Id = 'visor'; Regra = ''; Grupo = 'Vídeo e virtualização'; Titulo = 'Visor do water cooler e telinhas'; Busca = 'lcd tela telinha gif video fundo papel de parede aio lian li nzxt corsair pcyes vision turing 480 pantalla display'; Partes = @(
            @{ T = ''; X = 'Alguns water coolers têm um visor que mostra a temperatura e uma imagem de fundo. Em uns, ele aparece no Windows como um monitor. Em outros, só o programa da fabricante consegue mandar a imagem.' }
            @{ T = 'Se aparece como monitor'; X = 'Abra o Monitor ao vivo e clique em Usar em outra tela. Para sair, aperte Esc.' }
            @{ T = 'Criar a sua própria telinha'; X = 'O programa tem um criador: escolha o fundo, adicione a hora e os números do PC e arraste para onde quiser. Por enquanto, ele envia só para o visor redondo de 2,1 polegadas que testamos, o do PCYes Vision.' }
            @{ T = 'Se tem um programa próprio'; X = @('Salve os vídeos prontos com o botão no fim deste guia.', 'Abra o programa do seu water cooler e procure a opção de trocar o fundo.', 'Escolha primeiro um tema que já mostre a temperatura e a hora. Alguns temas são só imagem, e trocar o fundo deles não acrescenta os números.', 'Troque o fundo por um dos vídeos. Quem desenha a temperatura e a hora é o programa do water cooler, e não o vídeo.') }
            @{ T = 'Os vídeos prontos'; X = 'São quatro: anéis, ondas, radar e estrelas. Duram 5 segundos, repetem sem emenda e têm o centro escuro para os números aparecerem. O tamanho é 480 x 480, de visor redondo de 2,1 polegadas. Em outro tamanho, a imagem pode ficar cortada ou não abrir.' }
            @{ T = 'Dúvidas comuns'; X = @('Serve em qualquer water cooler?', 'Não. Ele precisa ter tela, e o programa dele precisa aceitar vídeo MP4. Modelo só com luzes ou só com números não mostra fundo. Testamos em um único modelo, com visor redondo de 2,1 polegadas. Nos outros, pode funcionar, mas ainda não conferimos.', 'Posso usar GIF ou foto?', 'Depende do programa do seu water cooler. No que testamos, o vídeo MP4 rodou liso, o GIF travou um pouco e a foto não abriu.', 'O programa troca o fundo sozinho?', 'Não. Ele só salva os vídeos na sua pasta. Quem troca o fundo é você.') }
        ) }
    [pscustomobject]@{ Id = 'nucleos'; Regra = ''; Grupo = 'Vídeo e virtualização'; Titulo = 'Núcleos do processador e msconfig'; Busca = 'ativar nucleos liberar cores threads processador msconfig numproc smt hyper-threading desbloquear unlock activar'; Partes = @(
            @{ T = ''; X = 'Núcleos são os trabalhadores do processador. Threads são as tarefas que cada um consegue fazer ao mesmo tempo. Um processador de 6 núcleos e 12 threads aparece no Windows como 12 processadores.' }
            @{ T = 'A caixa do msconfig ativa núcleos?'; X = 'Não. Muitos vídeos ensinam a marcar Número de processadores para ganhar desempenho, mas essa opção só serve para limitar o Windows em testes. Com a caixa desmarcada, ele já usa todos. Marcar o número máximo não acelera nada e pode atrapalhar se um dia você trocar de processador.' }
            @{ T = 'Como deixar certo'; X = @('Aperte Windows e R, digite msconfig e confirme.', 'Na aba Inicialização do Sistema, abra Opções avançadas.', 'Desmarque Número de processadores e Memória máxima. Confirme e reinicie.') }
            @{ T = 'Dúvidas comuns'; X = @('E se faltar núcleo no Gerenciador de Tarefas?', 'Primeiro veja o msconfig. Se lá estiver tudo desmarcado, a BIOS pode ter desligado núcleos: procure por Core Control, Downcore ou Active Cores e deixe em Auto.', 'Desligar SMT ou Hyper-Threading ajuda em jogo?', 'Em poucos jogos antigos, um pouco. Na maioria, piora. Deixe ligado.') }
        ) }
    [pscustomobject]@{ Id = 'energia'; Regra = 'energia'; Grupo = 'PC ligado 24 horas'; Titulo = 'Energia no Windows'; Busca = 'suspender hibernar dormir'; Partes = @(
            @{ T = ''; X = 'É o Windows que decide se o PC suspende ou hiberna depois de um tempo parado. Não é uma opção da BIOS.' }
            @{ T = 'Quando mudar'; X = 'Para câmeras, servidor ou caixa de loja, deixe a suspensão em Nunca. Em um PC comum, ligue de novo para economizar energia.' }
            @{ T = 'Dúvidas comuns'; X = @('Deixar sempre ligado estraga o PC?', 'Pouco. O que mais sofre são ventoinhas, disco rígido e fonte. Em PC de loja ou câmera, limpe a poeira com mais frequência e use um nobreak.') }
        ) }
    [pscustomobject]@{ Id = 'acloss'; Regra = 'acloss'; Grupo = 'PC ligado 24 horas'; Titulo = 'Ligar quando a energia voltar'; Busca = 'queda de luz ligar sozinho'; Partes = @(
            @{ T = ''; X = 'Depois de uma queda de luz, o PC liga sozinho. Na BIOS, costuma se chamar AC Power Loss ou AC Back.' }
            @{ T = 'Quando mudar'; X = 'Ligue em PC que não pode parar. Em casa, prefira desligado: a luz pode voltar oscilando.' }
            @{ T = 'Dúvidas comuns'; X = @('Liguei e não funciona.', 'Desligue o ErP, que corta a energia da placa. Alguns filtros de linha com botão também atrapalham.') }
        ) }
    [pscustomobject]@{ Id = 'erp'; Regra = 'erp'; Grupo = 'PC ligado 24 horas'; Titulo = 'ErP'; Busca = 'luz teclado usb aceso'; Partes = @(
            @{ T = ''; X = 'É uma economia de energia com o PC desligado. Ligada, corta quase tudo, inclusive a porta de rede e as luzes USB.' }
            @{ T = 'Quando mudar'; X = 'Ligue para gastar menos e apagar as luzes do teclado e do mouse. Desligue se você liga o PC pela rede.' }
            @{ T = 'Dúvidas comuns'; X = @('O teclado fica aceso com o PC desligado. É defeito?', 'Não. A placa deixa energia nas portas USB para carregar o celular ou acordar o PC. O ErP desliga isso.') }
        ) }
    [pscustomobject]@{ Id = 'wol'; Regra = 'wol'; Grupo = 'PC ligado 24 horas'; Titulo = 'Wake-on-LAN'; Busca = 'ligar pela rede remoto'; Partes = @(
            @{ T = ''; X = 'Permite ligar o PC por um comando enviado pela rede local, de outro computador ou do celular.' }
            @{ T = 'Quando mudar'; X = 'Ligue só se for usar. Precisa de cabo de rede e do ErP desligado.' }
            @{ T = 'Dúvidas comuns'; X = @('Funciona pelo Wi-Fi?', 'Em poucos PCs. Conte só com o cabo de rede.', 'E de fora de casa?', 'Só com configuração no roteador ou uma VPN. Não abra portas do roteador sem saber o que está fazendo.') }
        ) }
    [pscustomobject]@{ Id = 'leitura'; Regra = ''; Grupo = 'Sobre este programa'; Titulo = 'Por que ele só lê?'; Busca = 'mudar opcoes seguro'; Partes = @(
            @{ T = ''; X = 'Uma opção errada na BIOS pode deixar o PC sem ligar, e cada placa guarda as opções de um jeito. Enquanto os ajustes não forem provados em várias placas, o programa mostra e explica, e quem muda é você.' }
            @{ T = 'O que ele lê'; X = 'Placa, BIOS, processador, memória, vídeo, discos, Secure Boot, TPM e energia. Não lê seus arquivos, fotos, senhas nem histórico.' }
            @{ T = 'E quando ele vai mudar opções?'; X = 'Quando cada ajuste for testado em placas de verdade, de várias marcas, com cópia antes e um caminho de volta já testado. Mesmo assim, risco zero não existe em BIOS. Até lá, o programa explica cada opção, mostra o valor atual nas placas que conhece e ajuda você a abrir a BIOS.' }
            @{ T = 'Dúvidas comuns'; X = @('Então ele não mexe em nada mesmo?', 'Na BIOS e nas configurações do Windows, não. Ele cria os próprios arquivos na pasta que você escolheu. O resto só acontece se você pedir: um atalho, um reinício, instalar um pacote ou atualizar um programa.') }
        ) }
    [pscustomobject]@{ Id = 'admin'; Regra = ''; Grupo = 'Sobre este programa'; Titulo = 'Por que pede administrador?'; Busca = 'uac permissao virus editor desconhecido'; Partes = @(
            @{ T = ''; X = 'O Windows só deixa ler a BIOS, o TPM e as chaves do Secure Boot com essa permissão. Sem ela, o programa mostraria só metade.' }
            @{ T = 'O que ele faz com essa permissão'; X = @('Lê as variáveis da BIOS e os certificados do Secure Boot.', 'Pergunta ao Windows sobre o TPM, o BitLocker e os registros de erro.', 'Vê a temperatura e o desgaste dos discos, no Modo nerd.', 'Roda o CPU-Z, só se você pedir.', 'Instala pacotes e atualiza programas, só se você confirmar.') }
            @{ T = 'O que ele não faz'; X = 'Não instala driver próprio, não desliga o antivírus, não cria usuário e não fica rodando depois que você fecha. Se você marcar um reinício para depois, quem conta o tempo é o Windows. O CPU-Z, se você usar, é outro programa e tem o driver dele.' }
            @{ T = 'Como desconfiar de qualquer programa'; X = 'Dar permissão de administrador é entregar a chave da casa. Só dê a quem você confia, baixe da página oficial e pergunte por que ele precisa. O código deste aqui é aberto justamente para qualquer pessoa conferir.' }
            @{ T = 'Dúvidas comuns'; X = @('O aviso do Windows diz editor desconhecido. É vírus?', 'Não quer dizer isso. Significa que o arquivo ainda não tem assinatura digital, que é paga e está nos planos. Confira se você baixou da página oficial do projeto.') }
        ) }
    [pscustomobject]@{ Id = 'dados'; Regra = ''; Grupo = 'Sobre este programa'; Titulo = 'Seus dados e a internet'; Busca = 'telemetria privacidade internet virus'; Partes = @(
            @{ T = ''; X = 'Sem telemetria quer dizer que o programa não avisa ninguém que você o usa, nem envia o que leu. Tudo fica no seu PC.' }
            @{ T = 'Quando usa a internet'; X = 'Só para ver se há versão nova, se você deixar, e quando você pede para abrir uma página, instalar um pacote ou atualizar programas.' }
            @{ T = 'O que fica guardado no seu PC'; X = @('A lista de peças, para avisar se uma mudar.', 'Um registro do que o programa fez, das últimas 30 aberturas.', 'Os relatórios que você salvar.', 'As suas preferências: idioma, sons e aparência.') }
            @{ T = 'Onde fica'; X = @('Instalado: as preferências ficam na sua conta do Windows, e o resto na pasta que você escolheu.', 'Portátil: tudo fica em uma pasta ao lado do programa. Se não der para gravar ali, vai para a sua conta do Windows.', 'Em pasta (.zip): as preferências ficam dentro dela, e o resto na pasta que você escolheu.') }
            @{ T = 'O que ele nunca pega'; X = 'Senhas, fotos, documentos, histórico do navegador, conversas, localização, câmera ou microfone. O relatório também não leva número de série, nome do PC nem o seu nome.' }
            @{ T = 'Quem vê o quê'; X = 'Quando você abre uma página ou procura versão nova, aquele site vê o seu endereço IP, como em qualquer visita. O autor do programa não recebe nada: não existe servidor do outro lado.' }
            @{ T = 'Você manda'; X = 'No menu, Apagar meus dados remove tudo, por partes ou de uma vez. Ao desinstalar, ele pergunta de novo.' }
            @{ T = 'Dúvidas comuns'; X = @('Posso usar sem internet?', 'Pode. Tudo funciona, menos abrir páginas e procurar versão nova.', 'Como eu confiro que é verdade?', 'O código é aberto. Quem entende pode ler, e quem não entende pode pedir para alguém de confiança olhar.') }
        ) }
    [pscustomobject]@{ Id = 'licenca'; Regra = ''; Grupo = 'Sobre este programa'; Titulo = 'GPL-3.0 e código aberto'; Busca = 'gpl codigo aberto vender copiar original'; Partes = @(
            @{ T = ''; X = 'GPL-3.0 é a licença do programa. Qualquer pessoa pode usar de graça, ler o código, copiar e melhorar.' }
            @{ T = 'A condição'; X = 'Quem distribuir uma versão modificada precisa manter a mesma licença, dar o crédito e entregar o código também.' }
            @{ T = 'Dúvidas comuns'; X = @('Posso instalar no PC da empresa ou da loja?', 'Pode, de graça e em quantos quiser.', 'Alguém pode copiar e vender?', 'A licença permite cobrar, mas obriga a entregar o código, manter a licença e dar o crédito. Quem esconde isso está errado.', 'Como sei que o meu é o original?', 'Baixe só da página oficial. Em Verificar atualização, o programa também compara o seu arquivo com o publicado. Isso acha um arquivo alterado, mas não prova sozinho: um programa falso pode mentir. Na dúvida, baixe de novo da página oficial.') }
        ) }
    [pscustomobject]@{ Id = 'peso'; Regra = ''; Grupo = 'Sobre este programa'; Titulo = 'Quanto o programa pesa'; Busca = 'memoria ram lento pesado'; Partes = @(
            @{ T = ''; X = 'O arquivo é pequeno porque usa partes que já vêm no Windows: o PowerShell e o sistema que desenha as janelas. Quando o programa abre, essas partes vão para a memória, e são elas que ocupam a maior parte.' }
            @{ T = 'No uso'; X = 'Parado, quase não usa o processador. Ao fechar, tudo sai da memória: nada fica rodando nem abre com o Windows.' }
            @{ T = 'Dúvidas comuns'; X = @('Posso deixar aberto jogando?', 'Pode. Se a memória estiver no limite, feche: ele não precisa ficar aberto para nada.') }
        ) }
)
