<h1 align="center"><img src="imagens/cartao-pt.png" width="860" alt="Darzek: diagnóstico de PC e BIOS para Windows"></h1>
<p align="center"><a href="README.md">English</a> · Português</p>

Mostra, em palavras simples, como estão a BIOS, a memória e a segurança do seu PC, sem entrar na BIOS. Gratuito e de código aberto.

<p align="center"><img src="imagens/tela-pt.png" width="860" alt="Tela principal do Darzek"></p>

| O Darzek faz | O Darzek não faz |
|---|---|
| Lê a BIOS, as peças, a memória e a segurança | Não muda nenhuma opção da BIOS nem grava a BIOS |
| Explica o que achou e o que fazer | Não "otimiza", não limpa o registro e não promete mais FPS |
| Mostra o relatório inteiro antes de enviar | Não tem telemetria, anúncio nem cadastro. O relatório só sai se você clicar em *Enviar* |
| Instala pacotes da Microsoft ou atualiza programas, **se você pedir e confirmar** | Não instala nada sozinho nem usa driver próprio |

> **Versão beta.** Existe um modo de teste, desligado, com ajustes **quase todos sem prova em placa real**: até agora, um ajuste em uma placa. Ele é só para desenvolvimento e pode deixar o PC sem ligar.

Até a versão 0.66, chamava-se BIOS 1-Click Tuner. Quem usa uma versão antiga pode instalar a nova por cima: as preferências continuam.

## O que ele mostra

- **Placa e BIOS:** modelo, versão, data, tamanho do chip e o quanto a revisão da placa é certa.
- **Segurança:** Secure Boot, TPM 2.0 e se as chaves da Microsoft de 2011 e 2023 estão completas.
- **Memória:** avisa quando ela roda abaixo do anunciado, mesmo com o XMP ligado, e diz o que verificar.
- **Resolver um problema:** responde, com o que leu no seu PC, por que o Secure Boot está sem chaves, por que um jogo pede Secure Boot ou TPM e por que a memória está lenta. Diz os passos e o que não fazer. Só orienta.
- **Quatro objetivos:** jogos com anti-cheat, memória no máximo, PC ligado 24 horas e máquinas virtuais. Para cada um, mostra o que já está certo e o que pode ser mudado na BIOS.
- **Slots da memória:** avisa quando os pentes não estão nos slots recomendados e explica por quê.
- **Nota do PC:** quantos itens conferidos estão certos e o que olhar primeiro.
- **Registros do Windows:** lê o registro de eventos e avisa, em palavras simples, sobre desligamento repentino, tela azul, erro de disco, de memória e de vídeo. É uma pista, não uma prova.
- **Perfis e níveis:** gamer, econômico, vigilância 24 horas ou o seu, com mais ou menos detalhes, de Iniciante a Nerd. Só recomenda: não muda nada.
- **Upgrade:** o que mais aperta no PC hoje, quais processadores servem na sua placa e se a sua fonte aguenta o conjunto, com dados das páginas oficiais.
- **Guias:** mais de 30 temas, como Secure Boot, XMP e IOMMU, em poucas linhas e com o estado do seu PC.
- **Entrar na BIOS:** reinicia o PC direto nela, na hora que você escolher, sem apertar tecla. Também abre o menu do Windows para iniciar por um pendrive. Não muda nenhuma opção.
- **Montar um PC:** escolha processador, placa-mãe, placa de vídeo, memória, SSD, cooler, gabinete e fonte, e veja se combinam. O banco tem 341 processadores, 89 placas de vídeo e 347 placas-mãe, com dados das páginas oficiais da AMD, da Intel, da NVIDIA e da ASUS.
- **Peças:** guarda a lista neste PC e avisa quando algo muda.

Em um grupo à parte do menu, **Programas do Windows**, e só se você pedir:

- **Pacotes para jogos:** mostra quais Visual C++, DirectX antigo e .NET faltam ou estão desatualizados, e instala direto da Microsoft, se você confirmar.
- **Atualizar programas:** lista os programas do PC com versão nova no `winget` e atualiza os que você marcar.

Doze idiomas: português, espanhol e inglês, com as variantes de Portugal, da América Latina e do Reino Unido, mais chinês simplificado e tradicional, japonês, russo, alemão e francês. Os níveis, de Iniciante a Nerd, mudam o quanto a tela mostra; *Modo nerd* lista tudo o que o programa consegue ler, com busca; *Guias*, no menu, explica os termos.

## Como usar

1. Na página de versões, escolha um dos três. Os três fazem a mesma coisa:
   - **Portátil:** `Darzek_portatil.exe`. Um arquivo só, sem instalar, bom para o pendrive. Os seus dados ficam em uma pasta ao lado dele.
   - **Instalador:** `Darzek_v…_instalador.exe`. Cria o atalho e o desinstalador.
   - **Pasta:** o `.zip`, com o código aberto em arquivos de texto. **Extraia tudo** antes de abrir.
2. Abra e aceite o pedido de administrador. O Windows só deixa ler a BIOS assim. Na pasta, `programa\EXECUTAR_BIOS_TUNER.bat` faz o mesmo que o `.exe`.
3. O Windows pode mostrar um aviso azul do SmartScreen, porque os arquivos ainda não têm assinatura digital. Antes de continuar, confira o arquivo no PowerShell e compare com o `SHA256SUMS.txt` da mesma página:

   ```
   Get-FileHash .\Darzek_portatil.exe
   ```

   Se for igual, clique em *Mais informações* e em *Executar assim mesmo*. Se for diferente, não use. Não desligue o antivírus.

Para ver a tela com uma BIOS simulada, baixe o código deste repositório e rode `programa\EXECUTAR_BIOS_TUNER.bat -Demo`. A simulação não vai no pacote.

**Feito para** Windows 11 com BIOS UEFI, em PC com processador Intel ou AMD, aberto como administrador. Ainda não foi testado no Windows 10 nem em notebook. Em boot antigo (Legacy), parte das informações não aparece.

## Leitura completa e leitura básica

A **leitura básica** não depende da placa: mostra peças, boot, TPM, Secure Boot e chaves. Para ler as **opções da BIOS**, o programa precisa de um **mapa**, feito para uma placa com uma versão de BIOS.

| Placa | BIOS | Leitura das opções | Gravação |
|---|---|---|---|
| Gigabyte B550M AORUS ELITE rev. 1.3 | FHe | testada | um ajuste (IOMMU); **restaurar backup não testado** |

O mapa só é aceito se fabricante, modelo, versão, data, tamanho do chip e valores baterem. Se algo não bater, o programa não o usa.

### Ajude a incluir a sua placa

1. No alto da tela, clique em **Enviar relatório** e leia o texto. Ele não tem número de série nem nome de usuário.
2. Escreva um comentário, se quiser, e clique em **Enviar**. Só quem faz o programa recebe.

Os relatórios também ficam na pasta que você escolheu na primeira abertura (menu, *Onde ficam meus arquivos*). Não publique as pastas `backups\` e `logs\`, nem o relatório do CPU-Z, que tem números de série.

## Revisão da placa

O Windows quase nunca informa a revisão. O programa deduz pela BIOS instalada e pelo tamanho do chip, e pede que você digite o que está **impresso na placa** antes de abrir a página de uma revisão específica. BIOS da revisão errada pode deixar a placa sem ligar.

## Memória com o CPU-Z

O Windows não lê os dados gravados no pente. Em *Peças do PC*, clique em *Ler com o CPU-Z*. O painel usa o que já está instalado ou oferece instalar.

## Privacidade e segurança

Sem telemetria, cadastro ou servidor próprio. O que ele lê, o que guarda e quando usa a internet está em [PRIVACY.md](PRIVACY.md). Os limites de segurança estão em [SECURITY.md](SECURITY.md).

## Acrescentar um idioma

1. Copie `programa\lang\en.json` com o código do idioma, como `it.json`.
2. Troque `nome`, `cultura` (como `fr-FR`) e `bandeira`: formas de um desenho de 30 por 20, cada uma com cor e contorno.
3. Em `frases`, traduza só o lado direito. Mantenha `{0}`, `{1}` e os nomes das opções da BIOS.
4. Abra o programa: o idioma aparece sozinho na lista. No portátil e no instalado, crie uma pasta `lang` ao lado do `.exe` e ponha o arquivo nela. O que faltar sai em inglês.

Variante de um idioma que já existe, como `pt-PT.json` ou `es-419.json`, só precisa das frases que mudam. O resto vem do idioma de origem.

## Para quem mantém ou quer contribuir

O código fica em `programa\`, e as telas em `programa\telas\`. No pacote, estes textos vão para `documentos\`.

| Arquivo | Função |
|---|---|
| `Darzek.exe` | Só no pacote: abre o painel, sem janela preta |
| `iniciar.cs`, `iniciar.manifest` | Só no repositório: código do `.exe` da pasta |
| `exe.cs`, `gerar_exe.ps1` | Só no repositório: portátil, com todas as partes em um arquivo |
| `instalador.iss`, `instalador\`, `gerar_termos.ps1` | Só no repositório: instalador e desinstalador (Inno Setup 6), as imagens e os termos dele |
| `nativo.cs` | Chamadas do Windows que o PowerShell não tem |
| `EXECUTAR_BIOS_TUNER.bat` | Abre o painel sem usar o `.exe` |
| `painel.ps1`, `telas\*.xaml` | Telas |
| `monitor.cs` | Monitor ao vivo: só leitura, pelo que o Windows informa, sem driver |
| `restos.txt` | Arquivos que as versões até a 0.20 deixavam soltos, para a atualização limpar |
| `tuner_core.ps1` | Diagnóstico, regras, leitura das opções e relatório |
| `funcoes.ps1` | Chaves do Secure Boot e BitLocker |
| `backup.ps1` | Pontos de backup, no modo de teste |
| `componentes.ps1` | Lista de peças e relatório do CPU-Z |
| `idiomas.ps1`, `lang\*.json` | Um arquivo por idioma |
| `atualizar.ps1` | Troca de versão, com volta automática |
| `nerd.ps1` | Modo nerd |
| `resolvedor.ps1` | Resolver um problema |
| `guias.ps1` | Textos dos Guias |
| `saude.ps1` | Leitura do registro de eventos do Windows |
| `fontes\` | Letra Figtree e a licença dela |
| `empresa.ps1` | Área da empresa: verificação das chaves do Secure Boot e relatório por placa |
| `sozinha.ps1` | Telinha que volta sozinha quando o Windows liga, se você marcar: a cópia protegida, a tarefa do Windows e o ícone perto do relógio |
| `visor.cs`, `telinha.cs`, `telinhas.ps1` | Criador de telinhas: envia a imagem ao visor do water cooler pela porta USB dele, desenha as peças e guarda as telinhas |
| `perfis.ps1` | Perfis de uso, níveis e o que é recomendado em cada um |
| `upgrade.ps1` e `banco.json` | Janela de upgrade e o banco de peças, com link oficial e data da conferência |
| `pacotes.ps1` | Pacotes para jogos e atualização de programas, pelo `winget` e pelo site da Microsoft |
| `abertura.cs` | Tela de abertura |
| `sons\` | Sons do programa, criados para o projeto |
| `fundos\` | Vídeos para o visor do water cooler, criados para o projeto |
| `atualizar_chaves.ps1` | Só no repositório: baixa de novo as chaves oficiais, do GitHub da Microsoft |
| `gerar_pacote.ps1` | Só no repositório: monta o zip pela lista fechada e procura dados pessoais; com `-Exe`, também o portátil e o instalador |
| `extrair_mapa.py` | Só no repositório: cria um mapa a partir do arquivo da BIOS (Python 3.8+) |
| `testar_kit.ps1`, `mock_nvram_b450_chinesa.txt` | Só no repositório: testes e BIOS simulada; não mudam o PC |

```
python extrair_mapa.py BIOS.rom "Fabricante" "Produto" "Versao da BIOS" "AAAA-MM-DD"
```

Os quatro textos estão no relatório, em *Identificação para o mapa*. Uma cópia lida do chip com gravador contém serial e MAC: não a publique.

O **modo de teste** (`"modo_teste": true` em `config.json`) libera ajustes na BIOS que **ainda não foram provados em placas reais**. É só para desenvolvimento, em um PC que você saiba recuperar limpando o CMOS.

## Licença

[GPL-3.0](LICENSE). Copyright (C) 2026 Brendon ([Noturno30](https://github.com/Noturno30)). Sem garantia, nos termos da licença. Resumo em [TERMOS.md](TERMOS.md). Itens de terceiros em [TERCEIROS.md](TERCEIROS.md).

## Apoio de IA

Este projeto teve apoio de ferramentas de IA na escrita do código e dos textos, com revisão e testes do autor.
