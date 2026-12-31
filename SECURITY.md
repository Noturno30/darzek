# Segurança

## Avisar sobre uma falha

Não abra uma issue pública. Use **Security > Report a vulnerability** neste repositório, no GitHub. É preciso ter conta no GitHub, que é gratuita; por enquanto, não há outro canal. Conte o que acontece, como repetir e a versão do programa. Não envie senhas, seriais nem a pasta `backups\`.

Este é um projeto pessoal e gratuito. Falhas de segurança são a prioridade, mas não há prazo garantido de resposta.

## Versões com correção

As correções saem só na versão mais nova. Se a sua é antiga, atualize e veja se o problema continua antes de relatar. A sua versão aparece no rodapé da tela e em *Sobre*.

## Se uma versão publicada tiver problema

Se um zip for trocado, a conta for invadida ou uma falha puser alguém em risco, faremos isto, nesta ordem:

1. Tirar a versão do ar.
2. Avisar no topo da página de versões e do README, com a versão afetada, o SHA-256 do arquivo ruim e o que fazer.
3. Publicar um aviso em **Security > Advisories** e uma versão corrigida.

O programa não coleta dados nem contatos, então **não temos como avisar cada pessoa**. Quem permite o aviso de versão nova fica sabendo da versão corrigida ao abrir o programa e escolhe se atualiza. Até lá, compare o SHA-256 do seu zip com o da página da versão.

## O que o programa faz para proteger você

- **Só lê, na configuração padrão.** Não muda a BIOS, as chaves do Secure Boot nem a energia do Windows. A trava está nos botões e também nas funções que gravam. O modo de teste, descrito abaixo, tira essa trava.
- **Instala só o que você confirma.** *Pacotes para jogos* e *Atualizar programas* mostram a lista antes. Os pacotes vêm pelo `winget`, que confere o SHA-256 de cada arquivo. O DirectX de 2010 vem do site da Microsoft para uma pasta que só administradores alteram, e só abre se tiver a assinatura digital dela. A pasta é apagada no fim.
- **Visor do water cooler só quando você pede.** O criador de telinhas acende o visor e só envia imagem e brilho, pela porta USB do modelo que ele reconhece, depois que você clica em *Mostrar no visor*. Não grava nada no visor nem mexe no firmware dele.
- **Abre sozinho só se você marcar.** *Voltar sozinha quando o Windows ligar*, no criador de telinhas, vem desligado. Ligado, guarda uma cópia do programa em `Arquivos de Programas\Darzek Telinha`, onde só administradores alteram, e cria a tarefa `Darzek Telinha` no Agendador do Windows. A tarefa roda essa cópia como administrador, por causa da temperatura do processador, e nunca os arquivos da sua pasta. Só mostra a telinha e um ícone perto do relógio. Se o PCYES também abrir junto com o Windows, o programa avisa e desliga a tarefa que faz isso, porque só um usa o visor por vez. Desmarcar ou desinstalar apaga a cópia e a tarefa, e liga de novo a do PCYES. Na desinstalação sem janelas, a do PCYES fica desligada. Se você só apagar a pasta do programa, a tarefa sai na próxima vez que o PC ligar, e a cópia pode ser apagada à mão.
- **Abrir junto com o Windows, só se você marcar.** Em *Ajustes*, vem desligado. No instalado, a tarefa `Darzek Inicio` abre o programa como administrador, sem perguntar, porque só administradores alteram a pasta dele. No portátil e na pasta do zip, o Windows pergunta a cada vez. Desmarcar apaga a tarefa.
- **Área da empresa: ler é livre, instalar é só no modo de teste.** A verificação das chaves do Secure Boot não muda nada. Instalar as chaves da Microsoft só é possível no modo de teste, em placa sem a chave principal e com a leitura completa. Para atualizar certificados, o programa usa o caminho documentado pela Microsoft, e quem escreve na placa é o Windows.
- **Relatório só sai com o seu clique.** *Enviar* manda exatamente o que está na tela para um formulário do Google. O endereço está no código, em `tuner_core.ps1`, e o programa não aceita outro formulário.
- **Temperatura do processador sem driver.** Em placa Gigabyte já conferida, o programa pergunta à BIOS pela função de leitura que a fabricante oferece ao Windows. Ele chama só essa função, e nenhuma das que gravam.
- **Links com lista fechada.** O programa só abre sites `https` de uma lista que está no código, mesmo que um arquivo de idioma ou outra leitura traga outro endereço.
- **Confere se é o original.** No portátil e no instalado, *Verificar atualização* compara o seu arquivo com o publicado.
- **Reinicia só se você pedir.** *Entrar na BIOS* usa o `shutdown.exe` do Windows, com o pedido oficial para abrir a BIOS. Mostra a hora, deixa cancelar e não muda nenhuma opção.
- **Atualização com volta.** Baixa só deste repositório, confere se o arquivo chegou inteiro (SHA-256), guarda a versão anterior, volta a ela se a troca falhar e só a apaga depois que a nova abre.
- **Terceiros à vista.** Não inclui driver, gravador de BIOS nem programa de fabricante. Inclui certificados da Microsoft, listados em `TERCEIROS.md`, e pode usar o CPU-Z, se você confirmar. Ele é da CPUID, vem do site oficial ou do `winget`, e roda como administrador, com um driver próprio.
- **Pacote com lista fechada.** O zip é montado por `gerar_pacote.ps1`, que está no repositório: só leva os arquivos previstos e procura padrões conhecidos de dado pessoal. Isso reduz o risco, mas não substitui a conferência manual.

## Limites que você deve conhecer

- O programa pede permissão de administrador. Quem muda os arquivos da pasta muda o que roda com essa permissão. O programa avisa quando outras contas do PC podem fazer isso, mas não protege contra um programa malicioso que já rode na sua própria conta.
- **Quem altera o programa também pode tirar as travas dele.** A lista de sites e a conferência do original protegem contra engano, não contra uma cópia falsa. A proteção de verdade é baixar da página oficial e, no futuro, a assinatura digital.
- **O SHA-256 não prova quem fez o arquivo.** Ele vem do mesmo GitHub que guarda o zip. Pega download corrompido ou trocado no caminho, mas não protege se a conta do projeto for invadida.
- **O portátil e o instalado têm o mesmo código dentro de um arquivo.** Eles são montados por `gerar_exe.ps1` e `instalador.iss`, e não gravam código no disco para rodar. O instalado fica na pasta de programas do Windows, que só administradores alteram; por isso é a opção mais protegida.
- **Guarde o portátil em uma pasta só sua.** Um programa malicioso que já rode na sua conta pode pôr arquivos ao lado dele, e o Windows os carregaria com o poder de administrador. Em PC dividido, prefira o instalado.
- **No instalado, o modo de teste não existe.** Ele fica sempre só de leitura.
- **Na pasta do zip, o `.exe` roda o `programa\painel.ps1`.** Ele usa o motor do PowerShell que já vem no Windows, dentro do próprio processo, e o que roda são os arquivos `.ps1` à vista na pasta. O código dele é o `programa\iniciar.cs`, aberto neste repositório. Como não tem assinatura, algum antivírus pode desconfiar. Não desligue o antivírus por causa disso: confira o SHA-256 ou use o `programa\EXECUTAR_BIOS_TUNER.bat`, que abre o mesmo painel em texto aberto.
- Os arquivos não têm assinatura digital, então o Windows mostra um alerta. Para conferir o arquivo, abra o PowerShell na pasta onde ele está, cole o comando abaixo com o nome do seu arquivo e compare o resultado com o `SHA256SUMS.txt` da página da versão. Se for diferente, não use:

```
Get-FileHash .\arquivo.zip
```

- Existe um modo de teste, desligado por padrão, que libera ajustes ainda não provados em placas reais. Ele pode deixar o PC sem ligar. Não ligue se não souber recuperar a placa.
