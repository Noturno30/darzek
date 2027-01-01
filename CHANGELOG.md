# Changelog

Generated from `programa/novidades.json`, the same text the program shows. In Portuguese. Up to 0.66, the program was called BIOS 1-Click Tuner; those versions were test builds and were not published here.

## 0.76 (2027-01-01)

**O programa não fecha mais depois de atualizar**

### Corrigido

- Depois de uma atualização, clicar em um botão das Novidades podia fechar o programa com a mensagem "O programa parou".
- Resolver um problema: quando a contagem é de um dia só, o texto agora sai certo.

## 0.75 (2026-12-31)

**Menos pedidos de permissão**

### Melhorado

- Se o programa abre junto com o Windows e pede permissão a cada vez, ele agora pergunta se você quer desligar isso.

## 0.74 (2026-12-31)

**A despedida do visor agora sai sempre**

### Corrigido

- Ao desligar ou reiniciar, o Windows fechava o programa à força depois de 5 segundos, e o visor ficava parado na última imagem. Agora, o programa responde na hora, mostra a despedida e apaga o visor.

## 0.73 (2026-12-31)

**O visor apaga depois da despedida**

### Corrigido

- Ao desligar ou reiniciar o PC, o visor do water cooler podia ficar com uma imagem presa ou com defeito. Agora, ele mostra a despedida e apaga.

## 0.72 (2026-12-31)

**Desinstalação sem sobras**

### Corrigido

- Depois de desinstalar, a pasta do programa podia ficar vazia em Arquivos de Programas. Agora, ela também sai.

## 0.71 (2026-12-31)

**Desinstalação corrigida para quem atualizou**

### Corrigido

- Quem vinha da 0.68 ainda perdia a telinha de outra cópia do programa ao desinstalar. Agora, cada versão segue só as próprias instruções.

## 0.70 (2026-12-31)

**A telinha se despede ao desligar o PC**

### Corrigido

- Ao desligar ou reiniciar o PC, a telinha do water cooler ficava parada na última imagem. Agora, ela mostra a despedida.
- A leitura da memória mostrava um aviso amarelo mesmo com o dual channel funcionando. Agora, ela explica que está tudo certo.

## 0.69 (2026-12-31)

**Instalador em mais idiomas**

O instalador agora pergunta o idioma e mostra os termos em dez opções.

### Novo

- Quem atualiza recebe, uma vez, a oferta de escolher o menu e ver o tutorial.
- Meus pentes estão nos slots certos? mostra um desenho de como está e do recomendado.

### Melhorado

- Pacotes para jogos e Atualizar programas ganharam um grupo próprio no menu: Programas do Windows.
- A leitura com o CPU-Z mostra a porcentagem e o tempo.
- Meu monitor usa a frequência máxima? mostra o caminho exato nas Configurações do Windows.
- Na despedida, a telinha do water cooler mostra o logo e o nome do programa.

### Corrigido

- Desinstalar o programa desligava também a telinha ligada por outra cópia dele neste PC.
- A desinstalação deixava uma pasta vazia, e a tela falava em recomeçar do zero.
- O CPU-Z podia travar com um jogo com anti-cheat aberto. Agora, o programa pede para fechar o jogo antes.

## 0.68 (2026-12-31)

**A telinha volta sozinha de novo**

### Corrigido

- Ao abrir a 0.67, a telinha do water cooler deixava de voltar sozinha com o Windows. Agora ela volta, com o nome novo.

## 0.67 (2026-12-31)

**O programa agora se chama Darzek**

O BIOS 1-Click Tuner virou Darzek: nome, logo e cores novos, com tudo o que você já usava.

### Novo

- Preferências, backups, telinhas e atalhos continuam. Os atalhos já aparecem com o nome novo.

### Melhorado

- O ciano passa a ser a cor do programa. O verde continua a indicar o que está certo, e o amarelo, o que pede atenção.

## 0.66 (2026-12-31)

**Novidades não lidas em verde**

As versões que você ainda não leu aparecem em verde, e um ponto no menu avisa que há novidade.

### Melhorado

- Enviar relatório ganhou lugar fixo: no alto do menu e na tela principal.
- Se as peças do PC mudarem, o programa pede um relatório novo ao fechar.
- Na Área da empresa, cada item explica o que é ao ser clicado, e o relatório da placa aparece antes de ser salvo.

### Corrigido

- O botão Privacidade e licença abria uma pasta de arquivos. Agora, os textos aparecem dentro do programa.

## 0.65 (2026-12-31)

**Enviar o relatório ficou fácil**

A tela do relatório mostra tudo antes, aceita um comentário e envia com um clique para quem faz o programa.

### Melhorado

- Se o envio direto falhar, Abrir no navegador copia o relatório e abre o formulário já com a placa e a versão.
- A Área da empresa mostra como trocar a chave de teste (PKfail), comum em placas sem marca.

## 0.64 (2026-12-31)

**Área da empresa**

Uma janela nova, para quem monta e conserta PC, mostra as chaves do Secure Boot da placa e o próximo passo.

### Novo

- Verificação das chaves uma a uma, com os certificados, a validade e o que o Windows já atualizou.
- Relatório por placa, com uma etiqueta à sua escolha, para guardar ou entregar ao cliente.

## 0.63 (2026-12-31)

**Letra nova: Figtree**

O programa ganhou uma letra própria, mais limpa, em todas as telas. Ela vai junto com ele e não instala nada no Windows.

### Novo

- A tela principal mostra quais chaves do Secure Boot estão gravadas na placa. Placas sem marca costumam vir sem elas.
- Com o TPM desligado, o programa diz se o processador já tem um e o que ligar na BIOS, ou se só um módulo resolve.

### Melhorado

- Em russo, chinês e japonês, continua a letra do Windows, porque a Figtree não tem esses caracteres.

## 0.62 (2026-12-31)

**Perfis e cartões em blocos**

Cada item virou um bloco: o sinal mostra se está certo, e um clique em qualquer ponto dele explica o item.

### Melhorado

- O envio do relatório pelo WhatsApp saiu. O texto continua disponível para copiar ou salvar.

## 0.61 (2026-12-31)

**Relatório pelo WhatsApp, e o programa junto com o Windows**

Melhorias pedidas no primeiro teste em outro PC, com uma placa da ASUS.

### Novo

- Enviar relatório: o resumo abre pronto no WhatsApp, e você escolhe para quem mandar.
- Abrir junto com o Windows: um marcador em Ajustes, que vem desligado.
- Na primeira abertura, você escolhe o que aparece no menu lateral: pelo menos 4 itens, ou a escolha pronta do programa.

### Melhorado

- A página oficial da BIOS abre direto em mais placas: ASUS das linhas TUF, PRIME, ROG e ProArt, e 22 modelos conferidos da Gigabyte.
- Todo o programa usa a mesma letra. Na versão instalada, o ícone perto do relógio abre o programa sem o Windows perguntar de novo.

## 0.60 (2026-12-31)

**A tela apagada continua apagada**

Com a opção de voltar sozinha ligada, o programa lembra se a tela do visor estava apagada.

### Corrigido

- Quem usa Apagar a tela não a vê mais acender sozinha ao ligar o PC ou ao abrir o criador. Para acender, use Acender a tela, no criador ou no ícone perto do relógio.

## 0.59 (2026-12-30)

**A volta sozinha ficou fácil de ligar**

Na primeira vez que a telinha vai para o visor, o programa oferece a opção de voltar sozinha quando o Windows ligar.

### Melhorado

- O programa desliga o início automático do PCYES, se você confirmar, e liga de novo quando você desmarcar a opção.
- O programa tenta acender o visor sozinho, sem precisar do programa da fabricante.

## 0.58 (2026-12-29)

**A telinha volta sozinha, e a foto do seu jeito**

O Criador de telinhas passa a abrir junto com o Windows, se você quiser, e a ajustar a foto do fundo.

### Novo

- Voltar sozinha quando o Windows ligar: a telinha aparece no visor sem abrir o programa. Vem desligado.
- Ajuste da foto: arraste para escolher a parte que aparece e use a roda do mouse para aproximar ou afastar.
- Seis efeitos novos: relógio de ponteiros, pontos dos segundos, ondas, neve, chuva e pétalas.

### Melhorado

- Com foto no fundo, as letras e os anéis ganham contorno escuro, e há nove cores mais vivas.
- Foto grande abre sem travar a janela, e o limite de tamanho aparece ao lado do botão.

## 0.57 (2026-12-29)

**Ajuste fino do visor**

O Criador de telinhas passa a girar a imagem grau por grau e a apagar a luz do visor.

### Novo

- Ângulo: a imagem gira a volta completa, para compensar uma bomba montada torta.
- Apagar a tela: desliga a luz do visor, e Acender a tela traz a telinha de volta.

### Melhorado

- O botão do visor passa a ser Pausar, em amarelo, e Continuar, em verde.
- No Criador de telinhas, cada peça passa a ter uma lixeira ao lado do nome, para tirar com um clique.
- Se tirar uma peça por engano, o botão Desfazer traz ela de volta.

## 0.56 (2026-12-29)

**Tamanho com o mouse**

No Criador de telinhas, cada peça passa a ter uma bolinha para mudar o tamanho direto na prévia.

### Melhorado

- A roda do mouse e as teclas + e - também mudam o tamanho da peça escolhida.
- Os ajustes da peça ficam logo abaixo da lista, antes de Adicionar.

## 0.55 (2026-12-29)

**O nome certo no Gerenciador de Tarefas**

A versão de pasta passa a aparecer como Darzek, e não mais como Windows PowerShell.

### Melhorado

- A versão de pasta passa a aparecer como Darzek, e não mais como Windows PowerShell.
- Logo após esta atualização, feche e abra o programa uma vez para o nome novo aparecer.

## 0.54 (2026-12-29)

**Tudo à vista no Criador de telinhas**

Temperatura, uso e velocidade passam a ter um botão próprio, sem precisar procurar.

### Melhorado

- As peças ficam em três grupos: números do PC, hora e texto, e efeitos.
- Cada peça nova é colocada em um espaço livre, e as estrelas ficam mais afastadas dos textos.

## 0.53 (2026-12-29)

**Desfazer e refazer**

O Criador de telinhas passa a permitir desfazer e refazer cada alteração.

### Novo

- Dois botões ao lado do título, ou os atalhos Ctrl+Z e Ctrl+Y, percorrem as últimas 60 alterações.

## 0.52 (2026-12-29)

**Da novidade direto para a tela**

Cada versão, em Novidades, passa a ter um botão que abre o que ela trouxe.

### Novo

- O botão funciona mesmo que o item esteja escondido do menu, em Personalizar o menu.

### Melhorado

- Criador de telinhas: ao arrastar, a peça se alinha às outras, com linhas de apoio e barras de posição para o ajuste fino.

## 0.51 (2026-12-29)

**Temperatura do processador, sem driver**

O Monitor ao vivo e as telinhas passam a mostrar a temperatura do processador, informada pela própria placa-mãe.

### Novo

- Temperatura do processador no Monitor ao vivo e no criador de telinhas, como número ou anel.
- Por enquanto, funciona na placa Gigabyte B550M AORUS ELITE, a única conferida. Nas outras, o programa informa que não há leitura.

### Corrigido

- A leitura do Monitor podia parar quando a janela era fechada e reaberta rapidamente.

## 0.50 (2026-12-29)

**Crie a sua telinha**

O visor do water cooler ganha um criador próprio, com fundo, hora, números do PC e animações.

### Novo

- Criador de telinhas, em Visor do water cooler: adicione peças, arraste na prévia e ajuste cor, tamanho e velocidade.
- O fundo pode ser uma cor, uma foto ou um GIF, e o programa informa se a animação ficará lisa no visor.
- São cinco modelos prontos para começar, e as suas telinhas são salvas automaticamente.
- Nesta primeira versão, o envio funciona no visor redondo de 2,1 polegadas do PCYes Vision, o único testado.

## 0.49 (2026-12-28)

**Monitor ao vivo com cada núcleo**

O Monitor ao vivo foi redesenhado e apresenta o uso e a velocidade de cada núcleo do processador.

### Novo

- Cada núcleo tem o seu próprio quadro, com uma barra por thread. Nos processadores Intel híbridos, os núcleos de desempenho e de eficiência são identificados.

### Melhorado

- Os gráficos passaram a ter linhas de referência, e cada quadro informa o modelo da peça.

## 0.48 (2026-12-28)

**Nenhum driver esquecido**

O programa avisa quando uma peça está sem driver e leva à ferramenta da própria fabricante.

### Novo

- Falta algum driver?, em Resolver um problema: apresenta as peças que o Windows aponta e orienta como resolver. O resultado também conta na nota do PC.

### Melhorado

- Atualizar programas abre o AMD Install Manager, o NVIDIA App ou o Intel Driver & Support Assistant, quando instalados no PC. Caso contrário, abre a página oficial.
- O que é?, em Atualizar programas, passa a abrir o site do próprio programa, em vez de uma pesquisa no Google.
- Personalizar o menu: a entrada na BIOS e o backup permanecem sempre no menu, assim como Ajustes, por serem essenciais.

## 0.47 (2026-12-28)

**Aviso de versão nova mais claro**

O aviso informa primeiro a versão instalada e, em seguida, a versão disponível.

### Melhorado

- O aviso informa primeiro a versão instalada e, em seguida, a versão disponível.

### Corrigido

- A atualização falhava, sem informar o motivo, quando outra versão era publicada com o aviso aberto.

## 0.46 (2026-12-28)

**Um clique e decola**

Ao instalar e atualizar, um foguete mostra o progresso de verdade.

### Novo

- O astronauta entra, os painéis acendem e a plataforma se afasta, conforme cada programa é concluído.
- Com tudo concluído, o foguete decola e apresenta o que foi feito. Em caso de falha, permanece no solo e o aviso informa o motivo.
- Com as animações desativadas no Windows, são exibidos somente os blocos de progresso.

## 0.45 (2026-12-28)

**Mais claro para escolher as peças**

Memória das placas de vídeo, tamanhos de placa-mãe explicados e atalhos para atualizar o PC todo.

### Novo

- Menu lateral: arraste os itens pelos pontos para definir a ordem de sua preferência, válida em todos os idiomas.
- Atualizar programas passou a ter O que é?, que informa quem desenvolveu cada programa e qual é a sua finalidade.

### Melhorado

- As placas de vídeo mostram quantos GB têm, em Montar um PC e em Pensa em upgrade?
- Montar um PC separa as placas-mãe por marca e explica o que é ATX, Micro-ATX, Mini-ITX e E-ATX.
- Atualizar programas passou a ter botões para o Windows, a Microsoft Store e o driver da placa de vídeo.

### Corrigido

- Um programa podia ser exibido como atualizado sem que a versão tivesse mudado. Agora a lista confere a versão novamente.
- Programas instalados somente para a sua conta, como o Deno, não eram atualizados.

## 0.44 (2026-12-28)

**A montagem ficou completa**

Montar um PC agora tem memória, SSD, gabinete, fonte e modelos de placa-mãe.

### Novo

- São 347 placas-mãe da ASUS. Ao escolher uma, veja quantos SSDs NVMe e discos SATA cabem nela.
- Memória por tipo, tamanho e velocidade, com aviso quando passa do que a placa aceita.
- Gabinete pelo tamanho da placa, e a fonte em verde, amarelo ou vermelho.

## 0.43 (2026-12-28)

**Monte um PC do zero**

Escolha as peças, veja se combinam e qual fonte elas pedem. Agora com Intel.

### Novo

- Montar um PC, em Ferramentas: processador, chipset, placa de vídeo, memória, cooler e fonte, com a lista para copiar.
- O banco passou de 114 para 341 processadores, com a Intel da 6ª geração até o Core Ultra.
- São 89 placas de vídeo da NVIDIA, da AMD e da Intel, com toda a linha Arc.

### Melhorado

- Pensa em upgrade? agora mostra os processadores que servem em placas Intel.

## 0.42 (2026-12-28)

**Processadores com cor na conta da fonte**

Em Pensa em upgrade?, veja na hora quais processadores a sua fonte aguenta.

### Melhorado

- Os processadores ficam verdes, amarelos ou vermelhos conforme a placa de vídeo e a fonte.
- A conta soma pentes de memória a mais e o water cooler.
- O programa agora reconhece 49 placas de vídeo mais antigas, para usar a sua na conta.

## 0.41 (2026-12-28)

**Pacotes para jogos e programas em dia**

Veja o que falta para os jogos abrirem e atualize os programas do PC em um lugar só.

### Novo

- Pacotes para jogos, em Ferramentas: Visual C++, DirectX antigo e .NET. Mostra o que falta e o que está desatualizado.
- Instalar, atualizar, reparar ou reinstalar baixa direto da Microsoft, só depois de você confirmar.
- Atualizar programas, em Ferramentas: lista os programas do PC com versão nova. Você marca quais quer.

### Melhorado

- Os Termos de Uso mudaram, porque agora o programa pode instalar e atualizar quando você pede.

## 0.40 (2026-12-28)

**Pronto para gravar e para jogar**

Esconda os seus dados ao gravar, e veja se o monitor está no máximo.

### Novo

- Modo gravação / live, em Ajustes: esconde pastas, nome de usuário, nome do PC e o IP.
- Monitor: o programa avisa quando ele aceita mais Hz do que o Windows está usando, e mostra como trocar.
- Rede, no nível Nerd e em Peças do PC: o IP fica escondido, com Mostrar e Copiar.
- O IP volta a ser ocultado após 30 segundos e nunca é incluído em relatórios nem em registros.

## 0.39 (2026-12-28)

**Quantos gigas tem a sua placa de vídeo**

A memória da placa de vídeo aparece ao lado do nome, em todos os níveis.

### Melhorado

- Vale também para o relatório e para Peças do PC.
- O valor vem do driver, porque o campo comum do Windows para em 4 GB.

## 0.38 (2026-12-28)

**Agora em japonês**

O programa agora fala doze idiomas.

### Novo

- Japonês em todas as telas, guias e termos. Falta a revisão de quem fala o idioma.

### Melhorado

- Chinês e japonês com o desenho de letra certo em cada idioma.

## 0.37 (2026-12-28)

**O menu do seu jeito**

Deixe à vista só o que você usa.

### Novo

- Personalizar o menu, em Ajustes: escolha os itens ou a categoria inteira. Redefinir mostra tudo de novo.

### Melhorado

- A lista de idiomas e a de ajustes agora deslizam ao abrir e ao fechar, como o menu.

## 0.36 (2026-12-28)

**Textos revisados**

Uma revisão completa da ortografia, da gramática e da pontuação.

### Melhorado

- A lista de idiomas ficou mais limpa, com um nome só em cada linha.

### Corrigido

- Mais de 40 frases corrigidas, com termos padronizados em todo o programa.
- Quantidades no singular ou no plural certo, como 1 pente e 2 pentes.

## 0.35 (2026-12-28)

**Upgrade com a conta feita**

Veja se a sua fonte aguenta a placa de vídeo e o processador juntos.

### Novo

- No upgrade, cada peça aparece em verde, amarelo ou vermelho, conforme os watts da sua fonte.
- Processadores em três grupos: upgrade, downgrade e os que pedem placa-mãe nova. São 114 modelos da tabela oficial da AMD.
- Visor do water cooler no menu, com os vídeos prontos para o fundo.
- Chinês tradicional, separado do simplificado. A lista de idiomas mostra o nome no seu idioma.

### Melhorado

- Nível Nerd: as informações aparecem mais rápido.
- Menu lateral com visual novo e abertura suave. Os textos do perfil estão alinhados e padronizados.
- O Monitor ao vivo abre sem fechar a janela de upgrade.

### Corrigido

- A lista de idiomas não fecha mais quando você tira um print.
- O espanhol da América Latina agora tem bandeira.

## 0.34 (2026-12-28)

**Leitura mais rápida**

O nível Nerd e o Modo nerd abrem bem mais rápido.

### Melhorado

- A leitura completa do PC ficou mais rápida.
- Modo nerd: aproveita o que a tela principal já leu nos últimos 5 minutos.
- O registro guarda quanto cada leitura demorou. Fica só no seu PC.
- Privacidade: o texto explica melhor quando a leitura completa acontece e como tirar dúvidas.

## 0.33 (2026-12-26)

**Guias no seu nível**

O nível escolhido agora vale também para os Guias.

### Novo

- No primeiro nível, só os guias básicos, com o que é, o que fazer e os cuidados. O resto abre com um clique.
- Nos dois últimos níveis, o guia mostra o valor que está na sua BIOS. No Nerd, também o endereço e as escolhas.

### Melhorado

- A aba Todos segue o nível, e a busca continua achando qualquer guia.
- Modo nerd: rolar a lista rápido ficou bem mais leve.
- Em listas compridas, a barra de rolagem ficou maior e mais fácil de segurar.

## 0.32 (2026-12-26)

**Cada nível com a sua cara**

Iniciante, Curioso, Avançado e Nerd agora mostram telas bem diferentes.

### Novo

- No primeiro nível, o quadro O que fazer agora mostra cada ponto que falta, com o botão para resolver.
- Nerd: uma tabela com o nome, o valor e o endereço de cada opção, e tudo o que foi lido do PC na tela principal.

### Melhorado

- Avançado: cada opção mostra o nome e o valor que estão na sua BIOS.
- O botão do rodapé sobe um nível por vez.

### Corrigido

- A frase do topo agora cita todos os pontos que faltam, e não só o primeiro.

## 0.31 (2026-12-26)

**Mais idiomas**

O programa agora fala dez idiomas.

### Novo

- Português de Portugal, inglês britânico, espanhol da América Latina, chinês, russo, alemão e francês.
- Falta a revisão de quem fala cada idioma novo: pode haver alguma frase estranha.

### Corrigido

- Perfis: o programa não diz mais que está tudo certo quando não conseguiu ler tudo.
- Perfis: em Windows antigo ou placa sem chaves, a dica do Secure Boot passa antes pelos passos seguros.

## 0.30 (2026-12-26)

**Pensa em upgrade?**

Descubra o que mais aperta no seu PC e se ele aguenta a peça que você quer.

### Novo

- O que mais aperta hoje: memória, disco e como descobrir se é o vídeo ou o processador.
- Placa de vídeo: diga os watts da sua fonte e veja se ela atende ao que a fabricante pede.
- Processador: os que encaixam no seu soquete e o que conferir antes de comprar.
- Banco de peças só com dados de páginas oficiais, com o link e a data da conferência.

## 0.29 (2026-12-26)

**Seu PC, do seu jeito**

Diga para que você usa o PC e quanto quer ver: a tela se ajusta a você.

### Novo

- Perfis: gamer, econômico, vigilância 24 horas ou personalizado, com o que é recomendado em cada um.
- Níveis: de Iniciante, com um passo por vez, a Nerd, com o valor lido de cada opção.
- Guias com abas por assunto, favoritos e uma lista pronta para cada perfil.

### Melhorado

- Em janelas largas, os Guias mostram outros do mesmo assunto ao lado.

## 0.28 (2026-12-26)

**De cara nova**

Esta janela de cara nova, e vídeos do visor com mais qualidade.

### Novo

- Notas da versão com título, data, resumo e o que é novo, melhorado ou corrigido.

### Melhorado

- Vídeos do visor do water cooler refeitos, com mais nitidez e cores mais limpas.
- O guia do visor explica como manter a temperatura e a hora sobre o vídeo.

## 0.27 (2026-12-26)

**Vídeos para o visor**

Fundos em vídeo para o visor do water cooler e um passeio que apresenta a tela.

### Novo

- Quatro vídeos prontos para o visor do water cooler, e um guia que mostra como usar.

### Melhorado

- O passeio pela tela abre sozinho uma vez, e depois fica em "Como funciona?".

## 0.26 (2026-12-26)

**Guias mais cuidadosos**

Uma revisão completa dos textos, para avisar do risco antes do passo.

### Novo

- Dica para quem tem visor no water cooler com programa próprio.

### Melhorado

- Guias mais cuidadosos: os avisos de risco vêm antes dos passos, e nenhum texto promete o que não dá para garantir.
- Se uma parte dos registros do Windows não puder ser lida, o programa mostra o resto e diz o que faltou.

## 0.25 (2026-12-26)

**A nota do seu PC**

Tela principal nova, com uma nota que resume o estado do PC.

### Novo

- Barra lateral sempre visível e nota do PC: quantos itens estão certos e o que olhar primeiro.
- O programa lê os registros do Windows e avisa sobre desligamento repentino, tela azul e erro de disco.

### Melhorado

- Guias mais completos, com dúvidas comuns, tecla de cada marca e núcleos do processador.
- Links só abrem sites da lista de confiança, e há cinco sons novos.

## 0.24 (2026-12-26)

**Mais rápido e com guias**

Leitura rápida, guias para cada termo e um botão que leva à BIOS.

### Novo

- Guias: cada termo explicado, com o estado do seu PC.
- Entrar na BIOS sem apertar tecla: escolha a hora, e o PC reinicia direto nela.
- Alerta sobre os slots da memória, e mais jogos na lista, como o Rainbow Six Siege.

### Melhorado

- A leitura ficou bem mais rápida, e a tela não trava mais enquanto o programa lê.

## 0.23 (2026-12-26)

**Portátil e instalador**

O programa ganhou instalador, desinstalador e versão de um arquivo só.

### Novo

- Agora também em um arquivo só: portátil, para levar no pendrive, ou com instalador e desinstalador.

### Melhorado

- Desinstalar pergunta antes de apagar os seus dados.
- Privacidade, licença e outros textos abrem pelo Sobre.

## 0.22 (2026-12-26)

**Idiomas em arquivos próprios**

### Novo

- Cada idioma agora fica em um arquivo próprio. Um arquivo novo na pasta lang aparece sozinho na lista de idiomas.
- Botão de idioma no topo, com a bandeira e a lista completa.

### Melhorado

- Arquivos de teste e de desenvolvimento saíram da pasta do programa.
- Monitor ao vivo: os gráficos crescem com a janela.

## 0.21 (2026-12-26)

**Monitor ao vivo**

### Novo

- Monitor ao vivo, no menu: uso de cada núcleo, memória, discos, rede e temperatura da placa de vídeo, sem instalar driver.
- O cartão da memória mostra o uso em tempo real.

### Melhorado

- Texto mais nítido, números que não tremem no monitor e o estado de cada cartão em etiqueta.
- Pasta do programa organizada: o .exe, um LEIA-ME, documentos e programa. Seus arquivos e preferências continuam.

### Corrigido

- Corrigido: quadros quebrados na tela de escolher a pasta, na versão de testes.

## 0.20 (2026-12-26)

**Peças do PC e termos novos**

### Novo

- Resolver um problema ganhou a integridade da memória, que o Valorant pode pedir, a chave do BitLocker e o PC que não liga depois de mudar a BIOS.
- Peças do PC, no menu, mostra também placa-mãe, BIOS, discos, rede, som, monitor e Windows.

### Melhorado

- Boas-vindas com bandeiras nos idiomas e um exemplo da tela principal.
- Termos de uso mais completos e formais. Por isso, o programa pede o aceite de novo.
- Menu, problemas e termos explicados em ordem alfabética, e 13 termos novos em "Como funciona?".
- Depois de apagar tudo, o programa pode abrir de novo sozinho.
- Dizer que a placa não tem número de revisão agora pede confirmação.

## 0.19 (2026-12-26)

**Um programa com ícone**

### Novo

- O programa agora abre por um arquivo .exe com ícone, sem janela preta.

## 0.18.1 (2026-12-25)

**Seus arquivos onde você quiser**

### Novo

- Você escolhe onde guardar seus arquivos. O programa cria uma pasta só dele e leva para lá o que já existia.
- Revisão da placa: um desenho mostra onde procurar, com ajuda para quem não tem a caixa. Marcas que não usam revisão não são mais cobradas.
- Três estilos de som, com prévia, em Escolher os sons.

### Melhorado

- Os backups ganharam nome com data, hora e motivo, no lugar dos códigos.
- Boas-vindas, leitura, "Como funciona?" e Sobre com visual novo. Os termos abrem dentro do programa.
- Procurar BIOS nova abre a página do modelo também na MSI e na ASRock, e pergunta se abriu a placa certa.
- Resolver um problema mostra o que foi lido, como a validade dos certificados e os dados da memória, e ajuda a decidir se vale atualizar a BIOS.

### Corrigido

- Corrigido: Criar atalho agora explica quando o ícone já estava na Área de Trabalho e mostra onde ele está.

## 0.18 (2026-12-25)

**Boas-vindas**

### Novo

- Boas-vindas na primeira abertura: os termos, uma apresentação do programa e o que ele vai conferir. A leitura só começa quando você clica em Começar.
- Apagar tudo e recomeçar do zero: o programa fecha sem gravar mais nada.
- Onde ficam meus arquivos, no menu, mostra o caminho dos backups e abre a pasta.

### Melhorado

- Menu reorganizado, sem o registro técnico, e rodapé com hora, volume e botão de silenciar.
- Sons novos, mais suaves.
- O cartão da memória mostra slots, canais, perfil gravado no pente e uso atual.
- Modo nerd com temperatura e desgaste dos discos, espaço livre, monitor, som e mais.

### Corrigido

- Corrigido: depois de apagar os backups, o próximo era chamado de Original sem ser.
- Corrigido: Criar atalho agora diz quando só atualizou um atalho que já existia.

## 0.17.2 (2026-12-25)

**Textos mais precisos**

### Melhorado

- Termos, segurança e telas dizem com precisão o que o programa muda e quando usa a internet.

## 0.17.1 (2026-12-25)

**Tutorial mais claro**

### Melhorado

- Tutorial com frases mais claras.
- O README conta que o projeto teve apoio de ferramentas de IA e o que já foi provado em placa real.

## 0.17 (2026-12-25)

**Você controla os seus dados**

### Novo

- Apagar meus dados, no menu: escolha entre registros, relatórios, dados das peças, preferências e backups.
- O programa avisa quando outras contas do PC podem trocar os arquivos da pasta dele.

### Melhorado

- Os registros não crescem mais para sempre: ficam os das últimas 30 aberturas.
- Termos de uso em linguagem simples, e como avisamos se uma versão publicada tiver problema.

## 0.16 (2026-12-25)

**Primeiro tutorial**

### Novo

- Tutorial de 4 passos na primeira abertura, com botão de pular. Para rever, abra "Como funciona?".
- Resolver um problema mostra também IOMMU, VBS e HVCI, só como informação.

### Melhorado

- O cartão da memória mostra a velocidade atual.
- Textos mais claros sobre requisitos de jogos, nomes das opções da BIOS e BitLocker.

## 0.15.1 (2026-12-24)

**Ajustes no resolvedor**

### Novo

- O cartão de jogos lista quem pede Secure Boot e TPM, por empresa, com a página oficial de cada uma.

### Melhorado

- Modo nerd: explica os certificados vencidos e esconde opções sem nome.

### Corrigido

- Corrigido: mudar a revisão da placa em um lugar não mudava no outro. Agora vale um número só, e a busca de BIOS avisa quando ele não bate.
- Corrigido: em placas Gigabyte, o programa pedia um ajuste de religar após queda de energia que já estava certo.

## 0.15 (2026-12-24)

**Resolver um problema**

### Novo

- Resolver um problema: escolha o que está acontecendo, e o programa explica a causa, os passos e o que não fazer. Começa por Secure Boot sem chaves, jogo que não abre e memória lenta.
- Uma frase no topo diz se há algo a resolver.

## 0.14 (2026-12-24)

**Modo nerd**

### Novo

- Modo nerd, no menu: tudo o que o programa consegue ler, em uma lista com busca. Dá para copiar e salvar.

### Melhorado

- Ler com o CPU-Z não congela mais a tela e mostra o resultado antes de fechar a janela.
- Sons mais fortes e nítidos: os do Windows eram suaves demais. Ao ligar, o programa toca um exemplo.
- Selos do topo com bordas mais limpas.

## 0.13 (2026-12-24)

**Do seu jeito**

### Novo

- Organizar cartões: grade, lista, compacto ou só o que importa. Você muda a ordem e oculta o que não usa.
- Sons opcionais, desligados por padrão.

### Melhorado

- Visual mais limpo: nome curto da placa, selos de segurança, memória e leitura, e barra de título escura.
- O menu desliza, e as janelas abrem com suavidade. Se as animações do Windows estiverem desligadas, tudo abre direto.
- O modo de teste tem ícones e botões em outra cor.

### Corrigido

- Corrigido: trocar o idioma durante a leitura misturava as línguas na tela.
- Corrigido: Ler com o CPU-Z não funcionava, porque o programa pedia o relatório do jeito errado.

## 0.12 (2026-12-24)

**Limpeza ao atualizar**

### Melhorado

- Depois de atualizar, o programa apaga os próprios arquivos antigos. Seus backups, relatórios e preferências ficam.

## 0.11 (2026-12-24)

**Privacidade em primeiro lugar**

### Melhorado

- Privacidade e segurança reescritas: o que o programa lê, quando usa a internet e quais são os limites.
- O arquivo baixado na atualização agora é apagado no fim.

## 0.10 (2026-12-24)

**Só leitura**

### Novo

- Nesta versão pública, o programa só lê: nada é alterado no PC. Os ajustes voltam depois de provados em placas reais.
- O SCEWIN saiu do programa.
- Licença GPL-3.0, com página de privacidade e de segurança.

### Melhorado

- O modo de teste mostra TESTE no título da janela.

## 0.9 (2026-12-24)

**Revisão da placa conferida**

### Novo

- Revisão da placa: o programa mostra o quanto ela é certa e pede para você conferir o que está impresso na placa.

### Melhorado

- Sem a revisão conferida, a página de BIOS de uma revisão específica não é aberta.
- O tamanho do chip da BIOS agora também precisa bater com o mapa.

## 0.8 (2026-12-24)

**Tela mais simples**

### Novo

- Botão "Ver todos os detalhes" para quem é técnico.
- "Como funciona?", com a explicação de cada termo.
- Prévia do relatório antes de copiar.
- Link para procurar BIOS nova ao lado da versão atual.

### Melhorado

- Tela mais simples: cada objetivo mostra quantos itens estão certos e quantos vão mudar.
- Enquanto lê a BIOS, nenhum botão de ajuste aparece.

## 0.7 (2026-12-24)

**Procurar BIOS nova**

### Novo

- Botão "Procurar BIOS nova": mostra a sua versão e abre a página oficial da placa.

### Melhorado

- Revisão da placa: o programa diz de onde veio a informação e, quando dá, confirma pela BIOS instalada.
- Aviso de que limpar o CMOS devolve toda a BIOS ao padrão.

## 0.6 (2026-12-24)

**Atualização pelo programa**

### Novo

- Atualização pelo próprio programa: ele pergunta, baixa, confere e abre de novo.

### Melhorado

- Backups, relatórios e preferências ficam na atualização. Se algo falhar, a versão anterior volta.

## 0.5 (2026-12-24)

**Relatório para colar**

### Melhorado

- Relatório curto, já copiado para colar no comentário. A lista completa vai em outro arquivo.
- O campo "Outros detalhes" não aparece mais no relatório.

### Corrigido

- Correção: restaurar um backup antes de reiniciar podia gerar um aviso falso.

## 0.4 (2026-12-24)

**Mais proteção nos ajustes**

### Novo

- Depois de reiniciar, o programa avisa se a placa não manteve um ajuste.
- Selo no alto que diz se a placa aceita ajustes ou só diagnóstico.

### Melhorado

- Se um ajuste falhar no meio, a tela mostra o estado real da placa.
- Identificação mais rígida para placas com nome genérico.
- Confirmação mais clara, com o jeito de desfazer e a pergunta sobre a chave do BitLocker.
- Relatório com o mais importante no começo.

### Corrigido

- Correção: a data da BIOS aparecia um dia antes.

## 0.3 (2026-12-24)

**Menu lateral**

### Novo

- Botão para verificar se há versão nova do programa.
- Você pode informar o modelo completo e a revisão da placa-mãe.
- Leitura da memória com um clique, usando o CPU-Z instalado. Se faltar, o painel oferece instalar.
- Aviso ao abrir quando sair uma versão nova, se você permitir.

### Melhorado

- Menu lateral: a tela ficou mais limpa, e as funções foram para o botão no alto, à esquerda.
- O aviso do XMP agora aponta pentes em slots que costumam impedir a velocidade máxima.
- Avisos e confirmações no meio da tela, no idioma escolhido.

## 0.2 (2026-12-24)

**Três idiomas**

### Novo

- Três idiomas: português, espanhol e inglês. A troca é feita pelas bandeiras no alto da tela.
- Na primeira vez, o programa abre no idioma do Windows. Depois, lembra a sua escolha.
- O relatório de diagnóstico e os avisos também saem no idioma escolhido.
- Esta janela, com o que mudou em cada versão.

### Corrigido

- Correção: abrir o programa duas vezes ao mesmo tempo podia causar erro.

## 0.1 (2026-12-24)

**A primeira versão**

### Novo

- Diagnóstico da placa: BIOS, processador, memória, vídeo, boot, TPM, Secure Boot e chaves.
- Quatro perfis: jogos, XMP, 24 horas e virtualização. Os ajustes dependem de haver mapa para a placa.
- Aviso quando o XMP está ligado, mas a memória continua lenta.
- Backup automático antes de cada mudança, com lista para restaurar.
- Lista de componentes, com aviso de peça trocada e leitura da memória pelo CPU-Z.
- Relatório de diagnóstico sem serial, MAC nem nome de usuário.
