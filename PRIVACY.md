# Privacidade

O programa **não tem telemetria, cadastro, anúncio nem servidor próprio**. As únicas conexões com a internet estão na tabela mais abaixo. O relatório só fica público se **você** publicar.

## O que ele lê

- **Placa e BIOS:** fabricante, modelo, versão, data, tamanho do chip, chaves do Secure Boot e as variáveis UEFI descritas no mapa da placa.
- **Peças:** processador, memória, placa de vídeo e disco de boot.
- **Windows:** edição, última atualização instalada, tipo de boot, TPM, Secure Boot, segurança por virtualização e plano de energia.
- **Leitura completa:** quando você abre o *Modo nerd* e, no nível Nerd, também sozinha na tela principal. Inclui discos (temperatura, horas de uso e espaço, sem o nome do volume), drivers, modelo do monitor, som, placas de rede (sem o endereço), certificados do Secure Boot, TPM e recursos de segurança do Windows. Fica só na tela, a não ser que você salve ou copie.
- **Endereço IP:** o deste PC, dentro da sua rede, só quando você clica em *Mostrar* ou *Copiar*, em Rede. Some da tela depois de 30 segundos e não entra em relatório, registro nem lista. O IP público, que os sites veem, o programa não consulta.
- **CPU-Z:** procura na lista de programas instalados se ele existe e, se você pedir, lê o relatório dele.
- **Programas instalados:** em *Pacotes para jogos*, só para ver se os da Microsoft estão no PC. Em *Atualizar programas*, o `winget` compara os seus programas com o catálogo dele, que é baixado inteiro: a comparação é feita aqui, sem enviar a lista. Ela fica só na tela; no registro entra o nome do que você mandou instalar ou atualizar.
- **Drivers:** o nome das peças que o Windows aponta sem driver ou com erro, fora as de Bluetooth. Fica só na tela.
- **Registros do Windows:** datas e códigos de desligamento repentino, tela azul e erro de disco, memória, vídeo e hardware, dos últimos 30 dias, e o nome dos programas que fecharam com erro. Fica só na tela.
- **Início do Windows:** se o msconfig está limitando processadores ou memória.
- **Identificadores:** serial da placa, UUID e endereço MAC, só para criar o código explicado abaixo.
- **No modo de teste**, também o estado do BitLocker e a hora em que o Windows iniciou.

## O que fica no seu computador

Na primeira abertura, você escolhe o lugar, e o programa cria ali uma pasta só dele (`Darzek`). Dá para mudar depois, em *Onde ficam meus arquivos*. Se você deixar como está, fica tudo na pasta do programa; no portátil, em `Darzek (dados)`, ao lado do `.exe`. Se o lugar for do OneDrive ou de outra nuvem, **o serviço guarda uma cópia**; o programa avisa quando percebe que é o OneDrive.

| Pasta ou arquivo | O que tem |
|---|---|
| `backups\` | Lista de peças, revisão que você digitou e, no modo de teste, opções da BIOS |
| `logs\` | O que o programa fez, erros, data, hora e quantos segundos cada leitura levou. Ficam os registros das últimas 30 aberturas. Uma mensagem do Windows pode citar uma pasta com o seu nome de usuário |
| `relatorios\` | Os relatórios e as listas do Modo nerd que você salvar |
| `fundos\` | Os vídeos prontos para o visor do water cooler, se você salvar |
| `telinhas\` | As telinhas que você criou e uma cópia das fotos e dos GIFs que escolheu para elas |
| `config.json`: na pasta `programa`; no portátil, em `Darzek (dados)`; no instalado, em `%LOCALAPPDATA%\Darzek` | Idioma, preferências, perfil de uso, guias favoritos, as novidades que você já leu, a ordem e os itens do menu, os watts da fonte que você digitar, o tamanho do water cooler, o caminho da pasta escolhida, a hora de um reinício marcado para a BIOS e o aceite dos termos |

**Código da máquina:** há códigos curtos em `backups\`. O do arquivo `placa.txt` é calculado a partir do serial, do UUID e do MAC; o do nome do arquivo `inventario_`, a partir do modelo da placa, do serial e do UUID. Os números não aparecem, mas cada código é sempre o mesmo neste PC: funcionam como um apelido fixo da máquina. **Não compartilhe `backups\` nem `logs\`.**

**Criador de telinhas:** a imagem vai só para o visor ligado ao seu PC, pela porta USB. Nada vai para a internet. Se você marcar *Voltar sozinha quando o Windows ligar*, o programa guarda em `Arquivos de Programas\Darzek Telinha` uma cópia dele e o endereço da pasta dos seus dados. Desmarcar apaga.

**Enviar relatório:** nada sai sozinho. A tela mostra o texto inteiro, e ele só vai se você clicar em *Enviar*. Vão a placa-mãe, a versão do programa, o relatório e o comentário que você escrever, sem número de série nem nome de usuário. O destino é um formulário do Google, e só quem faz o programa vê as respostas. Como em qualquer site, o Google recebe o endereço IP da conexão, mas o formulário não o mostra. *Abrir no navegador* copia o relatório e abre o mesmo formulário. Não escreva dados pessoais no comentário. Enquanto o programa estiver em teste, ele pergunta ao fechar, uma vez, se você quer mandar, e de novo só se as peças do PC mudarem. Para notar a troca, guarda em `config.json` um código curto feito dos modelos das peças, sem número de série.

**Monitor ao vivo:** mostra uso de processador, memória, vídeo, discos e rede enquanto a janela está aberta. Não grava nem envia nada.

## O relatório

Ele leva modelo da placa, peças, BIOS, estado de segurança, data e hora, e o modelo da placa e da memória que você digitar. Não leva serial, UUID, MAC, nome do PC nem de usuário. Você lê o texto inteiro antes de enviar ou copiar.

Se você publicar em um grupo ou no GitHub, **qualquer pessoa pode ver**, e o conjunto de peças pode identificar um PC incomum. Não podemos apagar cópias feitas por outras pessoas.

## Quando há conexão com a internet

| Quando | Com quem |
|---|---|
| Ao abrir, se você permitir, ou em *Verificar atualização* | GitHub. Só baixa se você confirmar |
| *Enviar relatório*, só quando você clica em *Enviar* | Formulários do Google. Recebe o texto que está na tela, e mais nada |
| *Procurar BIOS nova* | Abre o navegador na página da fabricante ou em uma busca do Google com o modelo e a revisão da placa |
| *GitHub*, *Ver no GitHub*, *Deixar uma estrela* e *Abrir cpuid.com* | Abre o navegador nesses sites |
| *Páginas oficiais*, em *Resolver um problema* | Abre o navegador na página da fabricante, da Microsoft ou da empresa do jogo |
| Instalar o CPU-Z, com a sua confirmação | `winget`, da Microsoft, e o site da CPUID |
| *Procurar versões novas*, *Atualizar programas* e *O que é?* | `winget`, da Microsoft. *Abrir o site do programa* abre o endereço informado no winget, exibido antes. Sem ele, *Pesquisar na internet* abre o Google com o nome do programa |
| Botões *Windows e drivers*, *Microsoft Store* e *Driver da placa de vídeo* | Abrem o Windows Update, a Store, o programa de drivers da fabricante, se estiver instalado, ou a página dela |
| Instalar um pacote ou atualizar programas, com a sua confirmação | Servidores da Microsoft e, para programas, o endereço que o catálogo do `winget` indica para cada empresa |

O site acessado recebe o seu endereço IP, como em qualquer visita, e vale a política de privacidade dele.

## Para apagar

No menu, *Apagar meus dados* deixa escolher entre registros, relatórios, dados das peças, preferências e backups. *Tudo, e recomeçar do zero* apaga também o aceite dos termos e fecha o programa, para ele não gravar nada depois. Fora os registros, o programa guarda tudo até você apagar.

No instalado, o aceite dos termos fica também no registro do Windows (`HKLM\SOFTWARE\Darzek`) e sai com o desinstalador.

**No instalado,** desinstale pelo Windows: o desinstalador pergunta se você quer apagar também os seus dados. Se não quiser, ou se desinstalar sem janelas, eles ficam.

Nos outros, para tirar tudo de uma vez, apague a pasta do programa, a pasta dos seus arquivos e o atalho. **Isso não remove:**

- o CPU-Z, os pacotes e os programas que você instalou ou atualizou (desinstale pelo Windows);
- arquivos temporários de uma atualização interrompida (nomes que começam com `tuner_`), na pasta `%TEMP%`;
- relatórios que você já publicou.

## Dúvidas e pedidos

Pergunte pela página do projeto no [GitHub](https://github.com/Noturno30). É preciso ter conta lá, que é gratuita; por enquanto, não há outro canal. A página é pública: não escreva dados pessoais nem anexe `backups\` ou `logs\`. Falha de segurança segue o caminho do [SECURITY.md](SECURITY.md), que não é público.

Só recebemos os relatórios que as pessoas decidem enviar. Eles não trazem nome nem contato, então não sabemos de quem é cada um. Para pedir que apaguem o seu, informe a placa, a versão do programa e a data e a hora do envio. O resto está só no seu computador, e a seção acima explica como apagar.

## Mudanças

Se isso mudar, este arquivo muda junto, e a mudança aparece em *Novidades*.
