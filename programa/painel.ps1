# Painel de 1 clique. -Demo usa a BIOS de mentira do mock; -Foto salva a tela em PNG e sai (usado no teste).
param([switch]$Demo, [string]$Foto, [string]$Lingua, [switch]$Novidades, [switch]$Desinstalando, [switch]$EntrarNaBios, [switch]$SoTelinha)   # -Novidades: aberto pelo atualizador. -Desinstalando: o desinstalador pergunta dos dados
Add-Type -AssemblyName PresentationFramework, System.Windows.Forms
Add-Type -AssemblyName UIAutomationTypes
. "$PSScriptRoot\idiomas.ps1"
if ($SoTelinha) {   # aberto pelo Windows ao ligar: so a telinha e o icone perto do relogio
. "$PSScriptRoot\telinhas.ps1"
. "$PSScriptRoot\sozinha.ps1"
    Iniciar-Sozinha; return
}
if ($Demo -and ($NoExe -or -not (Test-Path -LiteralPath "$PSScriptRoot\mock_nvram_b450_chinesa.txt"))) { $Demo = $false }   # a simulacao so existe no repositorio
# Sem isto a barra de tarefas mostra o icone do PowerShell.
if (-not ('Tuner.Barra' -as [type])) { Add-Type -LiteralPath "$Aqui\nativo.cs", "$Aqui\abertura.cs" -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml }
# A instalacao de teste tem icone e titulo proprios, para ninguem confundir com a que so le.
$ModoTeste = -not $Instalado -and (Read-Config).modo_teste -eq $true   # o instalado so le: as preferencias dele ficam onde qualquer programa escreve
$BytesIcone = Read-Bytes $(if ($ModoTeste) { 'darzek_teste.ico' } else { 'darzek.ico' })
$null = [Tuner.Barra]::SetCurrentProcessExplicitAppUserModelID("BIOS1ClickTuner$(if ($ModoTeste) { '.Teste' })")
$Icone = New-Object Windows.Media.Imaging.BitmapImage
$Icone.BeginInit(); $Icone.CacheOption = 'OnLoad'; $Icone.StreamSource = New-Object IO.MemoryStream (, $BytesIcone); $Icone.EndInit()
function Get-Logo { ([Windows.Media.Imaging.BitmapDecoder]::Create((New-Object IO.MemoryStream (, $BytesIcone)), 'None', 'OnLoad')).Frames | Sort-Object PixelWidth | Select-Object -Last 1 }

# Tela de abertura: no .exe, ja esta na tela desde antes do PowerShell.
if ($Lingua -and (Get-Idioma $Lingua)) { Set-Idioma $Lingua }
if (-not [Tuner.Abertura]::Aberta -and -not $Desinstalando) { [Tuner.Abertura]::Mostrar((Read-Texto 'telas/carregando.xaml'), $BytesIcone) }
[Tuner.Abertura]::Textos((T 'Abrindo...'), (T 'Nada é alterado no seu PC.'))

. "$PSScriptRoot\tuner_core.ps1"
$Nome = $NomePerfil0
# --- Segundo plano: o que demora nao pode rodar na linha que desenha a tela ---
# Leva as funcoes e os valores do programa. La nao existe tela: nada de $ui, $Win nem $S.
function Iniciar-Fundo([scriptblock]$fazer, [object[]]$com = @()) {
    if (-not $Piscina) {
        $ini = [Management.Automation.Runspaces.InitialSessionState]::CreateDefault2(); $ini.ExecutionPolicy = 'RemoteSigned'
        foreach ($f in Get-ChildItem function: | Where-Object { -not $_.Module }) { $ini.Commands.Add((New-Object Management.Automation.Runspaces.SessionStateFunctionEntry $f.Name, $f.Definition)) }
        $script:Piscina = [RunspaceFactory]::CreateRunspacePool($ini); $null = $Piscina.SetMaxRunspaces(2); $Piscina.Open()
    }
    $v = @{}; foreach ($x in @(Get-Variable -Scope Global) + @(Get-Variable -Scope Script)) { if ("$($x.Options)" -notmatch 'Constant|ReadOnly' -and $x.Value -isnot [Windows.Threading.DispatcherObject] -and $x.Name -notin 'S', 'ui', 'Win', 'Piscina', 'Originais', 'args', 'input', '_', 'this', 'MyInvocation', 'PSBoundParameters', 'PSCmdlet', 'StackTrace', 'Matches') { $v[$x.Name] = $x.Value } }
    $ps = [PowerShell]::Create(); $ps.RunspacePool = $Piscina
    $rel = New-Object Diagnostics.Stopwatch   # quanto a tarefa levou, sem contar a fila
    $null = $ps.AddScript('param($v, $f, $c, $relogioDaTarefa) foreach ($k in $v.Keys) { $ExecutionContext.SessionState.PSVariable.Set("global:$k", $v[$k]) }; $relogioDaTarefa.Start(); & ([scriptblock]::Create($f)) @c; $relogioDaTarefa.Stop()').AddArgument($v).AddArgument("$fazer").AddArgument($com).AddArgument($rel)
    @{ Ps = $ps; H = $ps.BeginInvoke(); Rel = $rel }
}
# Espera com a tela viva.
function Aguardar-Fundo($t) {
    if (-not $t.H.IsCompleted) {
        $t.Q = New-Object Windows.Threading.DispatcherFrame; $r = New-Object Windows.Threading.DispatcherTimer; $r.Interval = [TimeSpan]::FromMilliseconds(30); $r.Tag = $t
        $r.Add_Tick({ param($quem) if ($quem.Tag.H.IsCompleted) { $quem.Stop(); $quem.Tag.Q.Continue = $false } }); $r.Start()
        $S.Ocupado++; try { [Windows.Threading.Dispatcher]::PushFrame($t.Q) } finally { $S.Ocupado-- }
    }
}
# Espera e recebe o resultado. Erro de la vira erro aqui.
function Esperar-Fundo($t) {
    Aguardar-Fundo $t
    try { $t.Ps.EndInvoke($t.H) } catch { throw $(if ($_.Exception.InnerException) { $_.Exception.InnerException.Message } else { $_.Exception.Message }) } finally { $t.Ps.Dispose() }
}
# Sem nada na fila, o segundo plano fecha e devolve a memoria. O proximo pedido abre outro.
function Soltar-Fundo {
    if ($S.Ocupado) { return }   # alguem ja espera por essas mesmas tarefas
    $pp = $S.PecasProntas; if ($pp.T.H.IsCompleted) { $x = $pp.T; $pp.T = $null; try { $pp.Lista = @(Esperar-Fundo $x) } catch { $S.PecasProntas = $null; Write-Verbose $_.Exception.Message } }
    if (-not $Piscina -or $Piscina.GetAvailableRunspaces() -lt $Piscina.GetMaxRunspaces()) { return }
    $p = $Piscina; $script:Piscina = $null; $p.Close(); $p.Dispose(); [GC]::Collect(); [GC]::WaitForPendingFinalizers(); [GC]::Collect()
}
# a leitura comeca ja, enquanto as telas sao montadas
$Adiantado = if (-not $Desinstalando -and -not $EntrarNaBios) { Iniciar-Fundo { Get-Diagnostico } }; $AdiantadoSaude = if ($Adiantado -and -not $Demo) { Iniciar-Fundo { param($c) Get-Saude 30 $c } "$((Read-Config).saude_desde)" }
$Kb = @{ Pronto = $false; Valor = '' }; if ($Adiantado) { $null = Iniciar-Fundo { param($k) try { $k.Valor = Get-UltimaAtualizacao } finally { $k.Pronto = $true } } $Kb }

$tx = Read-Texto "telas/painel.xaml"; if (-not [Windows.SystemParameters]::ClientAreaAnimation) { $tx = $tx -replace '(?s)<Border\.Triggers>.*?</Border\.Triggers>' }   # "Efeitos de animacao" desligado no Windows: a barra fica parada
$Win = [Windows.Markup.XamlReader]::Parse($tx)
$Win.Icon = $Icone; $Originais.Clear(); Add-Tela $Win
$Win.Height = [math]::Min($Win.Height, [Windows.SystemParameters]::WorkArea.Height)   # telas de notebook
$ui = @{}
foreach ($n in 'Placa', 'Agora', 'Ficha', 'BtUpgrade', 'PainelUso', 'CorpoUso', 'TxTituloLendo', 'Redes', 'Selos', 'Grade', 'Organizar', 'Ocultos', 'TxOcultos', 'Folha', 'GiroMenu', 'NomeMenu', 'LogoMenu', 'PeMenu', 'RolaMenu', 'BtAjustes', 'ListaAjustes', 'ItensAjustes', 'Nota', 'Anel', 'TxNota', 'BtOrganizar', 'BtMudo', 'TxMudo', 'Volume', 'Relogio', 'BtResolverMenu', 'BtPasta', 'BtNerd', 'BtVisor', 'BtMontar', 'BtPacotes', 'BtProgramas', 'BtPersonalizar', 'BtEmpresa', 'BtRelatorio3', 'CxInicio', 'BtGravacao', 'BtGravando', 'BtApagarDados', 'AvisoPasta', 'BtPastaOk', 'Semaforo', 'TxSemaforo', 'BtResolver', 'Cabecalho', 'Tutorial', 'Sombra', 'Moldura', 'Balao', 'TutConta', 'TutTitulo', 'TutTexto', 'TutPular', 'TutVoltar', 'TutProximo', 'BtPronto', 'BtGrade', 'BtLista', 'BtCompacto', 'BtFoco', 'BtPadrao', 'CartaoJogos', 'CartaoXmp', 'CartaoVirtual', 'CartaoCftv', 'OrdJogos', 'OrdXmp', 'OrdVirtual', 'OrdCftv', 'Hardware', 'Seguranca', 'Alerta', 'TxAlerta', 'TxLendo', 'TxGrupoBackup', 'BtRelatorio2', 'BtBackup', 'BtRestaurar', 'BtAnalisar', 'BtRelatorio', 'BtComponentes', 'BtAtalho', 'BtSobre', 'BtNovidades', 'BtAtualizar', 'BtBios', 'BtComo', 'BtModo', 'Lendo', 'Etapas', 'Barra', 'Colunas', 'TxCalma', 'BtSons', 'BtMonitor', 'BtGuias', 'BtEntrar', 'Cartoes', 'BtMenu', 'Ponto', 'Status', 'Itens', 'BtIdioma', 'ListaIdiomas', 'Idiomas', 'BtJogos', 'BtXmp', 'BtCftv', 'BtVirtual', 'TxJogos', 'TxXmp', 'TxCftv', 'TxVirtual') { $ui[$n] = $Win.FindName($n) }
# registrado antes das acoes: a lista de ajustes fecha primeiro, e so depois a acao roda
foreach ($b in $ui.ItensAjustes.Children) { $b.Add_Click({ Fechar-Lista 'ListaAjustes' -Ja }) }
$Cards = [ordered]@{ jogos = 'Jogos'; xmp = 'Xmp'; cftv = 'Cftv'; virtual = 'Virtual' }
$NomeCartao = @{ jogos = 'Jogos'; xmp = 'Memória'; cftv = 'CFTV e servidor'; virtual = 'Máquinas virtuais' }
$NomePerfil = @{ jogos = 'modo jogos'; xmp = 'XMP'; cftv = 'modo 24 horas'; virtual = 'virtualização' }
# "dados" em config.json: pasta que a pessoa escolheu; "." = a do programa; vazio = ainda nao escolheu.
$EscolhaDados = if (-not $Demo -and -not $Foto) { [Environment]::ExpandEnvironmentVariables("$((Read-Config).dados)") }; $PastaSumida = ''
if ($EscolhaDados -and $EscolhaDados -ne '.') { if (Test-PastaServe $EscolhaDados) { $Dados = $EscolhaDados } else { $PastaSumida = $EscolhaDados } }   # disco desligado: esta sessao usa a do programa
if (-not $Desinstalando -and $Dados -ne $Padrao -and ((Test-Path -LiteralPath "$Padrao\backups") -or (Test-Path -LiteralPath "$Padrao\relatorios"))) { try { Move-MeusDados $Padrao $Dados } catch { Write-Verbose $_.Exception.Message } }   # o que uma sessao dessas deixou para tras
$ArqLog = "$Dados\logs\painel_$(Get-Date -Format yyyyMMdd_HHmmss)_$PID.txt"
$S = @{ Ctx = $null; Diag = $null; Perguntas = @(); Pasta = $null; Motor = 'nenhum'; Nativo = $null; Inv = $null; ArqInv = $null; Mudou = @(); Passos = @(); Mudei = $false }
# A versao publica so le. Ajustes existem apenas com "modo_teste": true em config.json, ate serem provados em placas reais.
$S.Ajustes = $Demo -or $ModoTeste; $PermiteGravar = $S.Ajustes -and -not $Demo
# Troca um texto fixo da tela tambem no original, para a troca de idioma nao desfazer.
function Trocar-Fixo($obj, [string]$prop, [string]$pt) { foreach ($o in $Originais) { if ($o.Obj -eq $obj -and $o.Prop -eq $prop) { $o.Pt = $pt } }; $obj.$prop = T $pt }
$ui.LogoMenu.Source = Get-Logo
$PastaPropria = "$NomePastaDados$(if ($ModoTeste) { ' (TESTE)' })"   # uma pasta para cada instalacao
if ($ModoTeste) { Trocar-Fixo $Win 'Title' "$Nome (TESTE)" }
if (-not $S.Ajustes) {
    foreach ($e in 'TxGrupoBackup', 'BtBackup', 'BtRestaurar') { $ui[$e].Visibility = 'Collapsed' }
    Trocar-Fixo $ui.TxLendo 'Text' 'Esta versão só lê e mostra. Ela não muda nada na sua BIOS.'
}
# aparencia: a foto do teste usa sempre o padrao
$ap = if ($Foto) { [pscustomobject]@{} } else { Read-Config }
$S.Layout = if ($ap.layout -in 'grade', 'lista', 'compacto', 'foco') { $ap.layout } else { 'grade' }
# "modo" e de antes da 0.29: tecnico vira Avancado
$S.Nivel = if ($Foto) { 'avancado' } elseif ($Niveis.Contains("$($ap.nivel)")) { "$($ap.nivel)" } elseif ($ap.modo -eq 'tecnico') { 'avancado' } else { 'curioso' }; $S.Tecnico = $S.Nivel -in 'avancado', 'nerd'
$S.Uso = if ($Usos.Contains("$($ap.uso)")) { "$($ap.uso)" } else { '' }; $S.MeusItens = @("$($ap.uso_itens)" -split ',' | Where-Object { $_ -and $ItensUso.Contains($_) }); $S.Favoritos = @("$($ap.favoritos)" -split ',' | Where-Object { $_ })
$S.Ordem = Get-Ordem $ap.ordem; $S.Ocultos = @("$($ap.ocultos)" -split ',' | Where-Object { $_ -in $OrdemPadrao }); $S.Certos = @(); $S.Som = $ap.som -eq $true; $S.Estilo = if ($EstilosSom.Contains("$($ap.estilo_som)")) { "$($ap.estilo_som)" } else { 'suave' }; $S.Volume = if ($ap.volume -is [int] -and $ap.volume -ge 0 -and $ap.volume -le 100) { $ap.volume } else { 60 }

# Frase de cada card para quem nao e tecnico, e se convem ler antes de aplicar.
$Para = @{
    jogos   = 'Mostra se o PC tem o que estes jogos costumam pedir: Secure Boot, TPM 2.0 ou os dois. As regras mudam, então confirme na página oficial, em Resolver um problema.'
    xmp     = 'A memória costuma rodar abaixo da velocidade da caixa até alguém ligar o XMP. Se ela não aguentar, o PC pode não ligar até você limpar o CMOS.'
    cftv    = 'Para PC que não pode parar: câmeras, servidor, caixa de loja. Se você quer economizar energia, este não é para você.'
    virtual = 'Para quem usa Docker, WSL2, emulador de Android ou máquina virtual. Se você não usa nada disso e nenhum jogo seu pede IOMMU, pode ignorar.'
}
$LerAntes = 'jogos', 'xmp'
$Glossario = @{
    'AGESA'         = 'Base de código que a AMD entrega às fabricantes para montar a BIOS. Costuma aparecer nas notas de versão.'
    'Anti-cheat'    = 'Programa que o jogo usa contra trapaça. Alguns conferem o Secure Boot, o TPM e outras proteções.'
    'BIOS'          = 'Programa interno da placa-mãe que liga o PC e guarda configurações, como boot e memória.'
    'BitLocker'     = 'Criptografia do Windows para o disco. Pode pedir uma chave de 48 números depois de mudanças na BIOS.'
    'CMOS'          = 'Memória das configurações da BIOS. Limpar o CMOS devolve tudo ao padrão, inclusive RAID.'
    'CSM'           = 'Modo de boot antigo. Ligado, costuma impedir o Secure Boot.'
    'Dual channel'  = 'Dois canais de memória trabalhando juntos. Dois pentes iguais nos slots certos rendem mais que um.'
    'ErP'           = 'Economia de energia com o PC desligado. Ligada, pode impedir o PC de ser ligado pela rede.'
    'GPT / MBR'     = 'Formas de organizar o disco. O boot em UEFI, exigido pelo Secure Boot, usa GPT.'
    'HVCI'          = 'Integridade da memória. Impede que um driver malicioso altere a parte mais protegida do Windows.'
    'IOMMU / VT-d'  = 'Controla quais partes da memória cada dispositivo acessa. Serve a máquinas virtuais, e alguns anti-cheats pedem.'
    'MT/s'          = 'Milhões de transferências por segundo: a velocidade da memória. Costuma aparecer escrita como MHz.'
    'PK, KEK e db'  = 'Chaves e listas de confiança do Secure Boot, gravadas na placa.'
    'Resizable BAR' = 'Deixa o processador acessar toda a memória da placa de vídeo de uma vez. Pode melhorar alguns jogos.'
    'Secure Boot'   = 'Trava que só deixa iniciar programas de boot assinados, para um malware não entrar antes do Windows.'
    'Setup Mode'    = 'Estado da placa sem a chave principal do Secure Boot. Nele, a proteção não funciona.'
    'SPD'           = 'Pequena memória dentro do pente, com fabricante, velocidades e perfis.'
    'SVM / VT-x'    = 'Virtualização do processador. Usada por máquinas virtuais, WSL2, emuladores e pela integridade da memória.'
    'TPM 2.0'       = 'Módulo de segurança, em geral dentro do processador. O Windows 11 e vários anti-cheats pedem.'
    'UEFI'          = 'Forma atual de BIOS e de boot, no lugar do modo antigo, chamado Legacy.'
    'VBS'           = 'Área isolada que o Windows cria com a virtualização para guardar partes sensíveis do sistema.'
    'Wake-on-LAN'   = 'Ligar o PC por um comando enviado pela rede local.'
    'XMP / DOCP'    = 'Perfil gravado no pente de memória com a velocidade anunciada na caixa. Em DDR5 da AMD, chama-se EXPO.'
}
$GuiaDa = @{ chaves = 'secureboot'; csm = 'csm'; tpm = 'tpm'; above4g = 'rebar'; secureboot = 'secureboot'; xmp = 'xmp'; acloss = 'acloss'; erp = 'erp'; wol = 'wol'; energia = 'energia'; svm = 'svm'; iommu = 'iommu' }
$TermoDe = @{ chaves = 'Secure Boot'; csm = 'CSM'; tpm = 'TPM 2.0'; above4g = 'Resizable BAR'; secureboot = 'Secure Boot'; xmp = 'XMP / DOCP'; erp = 'ErP'; wol = 'Wake-on-LAN'; iommu = 'IOMMU / VT-d' }

# Textos dos cards: regras do tuner_core que cada item resume + explicacao para leigos.
$Textos = @{
    jogos   = @(
        @{ t = 'Chaves Microsoft (2011 + 2023)'; r = 'chaves'; d = 'Certificados oficiais que o Windows 11 e os anti-cheats usam para validar a inicialização.' }
        @{ t = 'CSM desligado'; r = 'csm'; d = 'Desliga o modo de compatibilidade antigo. O PC passa a iniciar só em UEFI, exigência do Secure Boot.' }
        @{ t = 'TPM 2.0 (fTPM / PTT)'; r = 'tpm'; d = 'Módulo de segurança dentro do processador, exigido pelo Windows 11 e por jogos competitivos.' }
        @{ t = 'Above 4G + Resizable BAR'; r = 'above4g', 'rebar'; d = 'Deixa o processador acessar toda a memória da placa de vídeo de uma vez. Pode aumentar o FPS.' }
        @{ t = 'Secure Boot ligado'; r = 'secureboot'; d = 'Impede que programas maliciosos carreguem antes do Windows.' })
    xmp     = @(
        @{ t = 'Perfil XMP / DOCP (Profile 1)'; r = 'xmp'; d = 'Extreme Memory Profile: usa a velocidade anunciada na caixa da memória, em vez do padrão básico (2133/2666 MT/s). Voltagem e latência vêm gravadas no próprio pente.' })
    cftv    = @(
        @{ t = 'Ligar quando a energia voltar'; r = 'acloss'; d = 'AC Power Loss = Power On: o PC liga sozinho depois de uma queda de luz.' }
        @{ t = 'ErP / Deep Sleep desligado'; r = 'erp'; d = 'Mantém uma energia mínima na placa para o PC poder ser religado pela rede.' }
        @{ t = 'Wake-on-LAN'; r = 'wol'; d = 'Permite ligar o PC à distância pela rede local.' }
        @{ t = 'Energia 24/7 no Windows'; r = 'energia'; d = 'O Windows não suspende nem hiberna, para não parar gravações e sistemas.' })
    virtual = @(
        @{ t = 'Virtualização (AMD SVM / Intel VT-x)'; r = 'svm'; d = 'Aceleração do processador para VirtualBox, VMware, Docker, WSL2 e emuladores Android.' }
        @{ t = 'IOMMU / Intel VT-d'; r = 'iommu'; d = 'Permite entregar um dispositivo físico (vídeo, rede, USB) direto para a máquina virtual. Alguns anti-cheats também pedem.' })
}
$Cor = @{ ok = '#5FD08A'; muda = '#F2B84B'; nao = '#93A0AB'; info = '#7FB8E6'; erro = '#F0787A' }

function Novo-Texto($t, $cor = '#B4BEC7', $peso = 'Normal') {
    $x = New-Object Windows.Controls.TextBlock; $x.Text = T $t; $x.Foreground = $cor; $x.FontWeight = $peso; $x.TextWrapping = 'Wrap'; $x.LineHeight = 21; $x
}
function Novo-Par($rotulo, $valor, $cor = '#E8ECEF') {
    $x = Novo-Texto '' '#93A0AB'; $x.Text = "$(T $rotulo): "
    $v = New-Object Windows.Documents.Run (T $valor); $v.Foreground = $cor; $x.Inlines.Add($v); $x
}
# Resultado de um item do card: texto e cor.
function Get-EstadoItem($itens) {
    $c = $S.Ctx
    if ($itens -eq 'chaves') {
        if (-not $c.ChavesLidas) { return 'Precisa de administrador', 'nao' }
        if ($c.SetupMode) { return $(if ($S.Ajustes) { 'Será instalado' } else { 'Placa sem chaves' }), 'muda' }
        if ($c.Faltando) { return 'Incompletas e travadas', 'nao' }
        return 'Já ativo', 'ok'
    }
    if (($itens -eq 'tpm' -and $c.Tpm2) -or ($itens -eq 'secureboot' -and $c.Ligado)) { return 'Já ativo', 'ok' }
    if (-not $c.TemMotor) { return 'Placa ainda sem mapa', 'nao' }
    $muda = if ($S.Ajustes) { 'Será ajustado' } else { 'Pode ser ajustado' }
    if ($itens -eq 'energia') { if ($c.Sem24h) { return $muda, 'muda' } else { return 'Já ativo', 'ok' } }
    $e = @($itens | ForEach-Object { (Get-Situacao $S.Perguntas $_).Estado })
    if ($itens -eq 'xmp' -and $c.SemXmp) { 'O pente não tem XMP', 'nao' } elseif ($e -contains 'Disponivel') { $muda, 'muda' } elseif ($itens -eq 'xmp' -and $e -contains 'Ativo' -and (Test-MemoriaAbaixo $c.MemAtual $c.MemAnunciada)) { "Ligado, mas não entrou ($($c.MemAtual) de $($c.MemAnunciada))", 'muda' }
    elseif ($e -contains 'Ativo') { 'Já ativo', 'ok' }
    elseif ($e -contains 'Ambiguo') { 'Opção duplicada, não mexo', 'nao' } else { 'Não existe nesta placa', 'nao' }
}

# So no arquivo de registro deste PC: nao aparece na tela e nada sai daqui.
function Anotar([string]$l) { if (-not $S.SemRastro) { $null = New-Item -ItemType Directory -Force "$Dados\logs"; Add-Content -LiteralPath $ArqLog "$(Get-Date -Format HH:mm:ss)  $l" -Encoding UTF8 } }
function Anotar-Tempos($seg) { Anotar "$(T 'Tempo das leituras'): $(@($seg.GetEnumerator() | Where-Object Value -ge 0.05 | Sort-Object Value -Descending | ForEach-Object { "$(T $_.Key) $($_.Value.ToString('0.0')) s" }) -join '; ')" }
function Registrar($t) {
    $ui.Status.Text = T $t   # a tela mostra so a frase; hora e historico ficam no arquivo
    Anotar (T $t)
    $Win.Dispatcher.Invoke([Action] {}, 'Background')   # redesenha a tela entre as etapas
}
# --- Movimento e som. Respeitam o Windows: "Efeitos de animacao" desligado abre tudo direto. ---
$Anima = [Windows.SystemParameters]::ClientAreaAnimation -and -not $Foto
function Novo-Movimento([double]$de, [double]$para, [int]$ms = 180) {
    $a = New-Object Windows.Media.Animation.DoubleAnimation $de, $para, (New-Object Windows.Duration ([TimeSpan]::FromMilliseconds($ms)))
    $a.EasingFunction = New-Object Windows.Media.Animation.CubicEase; $a.FillBehavior = 'Stop'; $a   # Stop: no fim vale o valor de verdade da tela
}
# Ordem alfabetica como a pessoa le, no idioma da tela.
function Get-EmOrdem($itens, [scriptblock]$rotulo) { $itens | Sort-Object -Culture $(if ($c = Get-Idioma $Idioma) { $c.Cultura } else { 'pt-BR' }) -Property $rotulo }
# Menu: cada categoria em ordem. O que vem antes do primeiro titulo fica no topo.
function Ordenar-Menu {
    $grupos = New-Object Collections.ArrayList; $atual = New-Object Collections.ArrayList; $null = $grupos.Add($atual)
    foreach ($x in @($ui.Itens.Children)) { if ($x -is [Windows.Controls.TextBlock]) { $atual = New-Object Collections.ArrayList; $null = $grupos.Add($atual) }; $null = $atual.Add($x) }
    $ui.Itens.Children.Clear()
    $aj = @(Get-EmOrdem @($ui.ItensAjustes.Children) { "$($_.Content)" }); $ui.ItensAjustes.Children.Clear(); foreach ($x in $aj) { $null = $ui.ItensAjustes.Children.Add($x) }
    foreach ($g in $grupos) { $bt = @(Get-EmOrdem @($g | Where-Object { $_ -is [Windows.Controls.Button] }) { "$($_.Content)" } | Where-Object { $_ }); foreach ($x in @($g | Where-Object { $_ -is [Windows.Controls.TextBlock] }) + @(Get-OrdemMenu @($bt | ForEach-Object Name) $S.MenuOrdem | ForEach-Object { $n = $_; $bt | Where-Object Name -eq $n })) { if ($x) { $null = $ui.Itens.Children.Add($x) } } }
}
# Barra de titulo escura do proprio Windows (encaixe e atalhos continuam) e entrada suave.
function Vestir($w) {
    [Windows.Documents.Typography]::SetNumeralAlignment($w, 'Tabular')   # algarismos da mesma largura: o numero que muda a cada segundo nao treme
    $w.Add_SourceInitialized({ param($quem) $v = 1; $h = (New-Object Windows.Interop.WindowInteropHelper $quem).Handle; $null = [Tuner.Barra]::DwmSetWindowAttribute($h, 20, [ref]$v, 4)
            $v = 0x1D1814; $null = [Tuner.Barra]::DwmSetWindowAttribute($h, 35, [ref]$v, 4) })   # barra de titulo da cor do fundo (Windows 11; o 10 ignora)
    if ($Anima) { $w.Add_Loaded({ param($quem) $quem.Content.BeginAnimation([Windows.UIElement]::OpacityProperty, (Novo-Movimento 0 1 150)) }) }
}
# Janela que estiver na frente: a proxima abre por cima dela.
function Get-Dono { $x = if ($S.JanelaBv) { $S.JanelaBv } else { $Win }; if (-not $x.IsLoaded) { return }; while ($o = @($x.OwnedWindows | Where-Object IsVisible)[-1]) { $x = $o }; $x }
# Janela secundaria: tema, idioma e icone. Fora de $Originais, porque ela fecha antes de o idioma mudar.
# -Solta: sem dona, para ficar aberta ao lado do programa.
# O mesmo ideograma tem desenho diferente em chines e em japones: o Windows escolhe a letra pelo idioma da janela.
function Marcar-Letra($w) { if ($i = Get-Idioma $Idioma) { $w.Language = [Windows.Markup.XmlLanguage]::GetLanguage($i.Cultura) } }
function Nova-Janela([string]$arquivo, [switch]$Solta) {
    $w = [Windows.Markup.XamlReader]::Parse((Read-Texto "telas/$arquivo.xaml")); $w.Resources.MergedDictionaries.Add($Win.Resources); if (-not $Solta -and ($dn = Get-Dono)) { $w.Owner = $dn } else { $w.WindowStartupLocation = 'CenterScreen' }; $w.Icon = $Icone; if ($w.Height -gt [Windows.SystemParameters]::WorkArea.Height) { $w.Height = [Windows.SystemParameters]::WorkArea.Height }   # telas de notebook
    Marcar-Letra $w; $guarda = @($Originais); Add-Tela $w; $Originais.Clear(); foreach ($o in $guarda) { $null = $Originais.Add($o) }; Vestir $w; $w
}
# Icone em um circulo da cor do programa.
function Novo-Icone([int]$g, [double]$tam = 42) {
    $c = New-Object Windows.Controls.Grid; $c.Width = $tam; $c.Height = $tam; $c.VerticalAlignment = 'Top'
    $e = New-Object Windows.Shapes.Ellipse; $e.SetResourceReference([Windows.Shapes.Shape]::FillProperty, 'Destaque'); $e.Opacity = 0.16
    $i = New-Object Windows.Controls.TextBlock; $i.Text = [string][char]$g; $i.FontFamily = 'Segoe MDL2 Assets'; $i.FontSize = $tam * 0.45; $i.HorizontalAlignment = 'Center'; $i.VerticalAlignment = 'Center'; $i.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'Destaque')
    $null = $c.Children.Add($e); $null = $c.Children.Add($i); $c
}
function Novo-Cartao([int]$g, $titulo, $texto, $corTitulo = '#E8ECEF') {
    $c = New-Object Windows.Controls.Border; $c.Background = '#1D232A'; $c.CornerRadius = 10; $c.Padding = '16,14'; $c.Margin = '0,0,10,10'; $l = New-Object Windows.Controls.DockPanel
    $i = Novo-Icone $g; $i.Margin = '0,0,14,0'; $null = $l.Children.Add($i); $sp = New-Object Windows.Controls.StackPanel
    $a = Novo-Texto $titulo $corTitulo 'SemiBold'; $a.FontSize = 15; $null = $sp.Children.Add($a); $x = Novo-Texto $texto; $x.Margin = '0,2,0,0'; $null = $sp.Children.Add($x); $null = $l.Children.Add($sp); $c.Child = $l; $c
}

# Sons proprios, em sons\*.wav. O volume e aplicado nas amostras: assim vale so para o programa, sem mexer no do Windows.
$Sons = @{}
function Get-Som([string]$tipo) {
    if (-not $Sons[$tipo]) {
        $b = Read-Bytes "sons/$($S.Estilo)/$tipo.wav"; [Tuner.Barra]::Volume($b, $S.Volume / 100)
        $s1 = New-Object Media.SoundPlayer (New-Object IO.MemoryStream (, $b)); $s1.Load(); $Sons[$tipo] = $s1
    }
    $Sons[$tipo]
}
function Tocar([string]$tipo) {
    if (-not $S.Som -or -not $S.Volume) { return }
    $q = switch ($tipo) { 'atencao' { 'aviso' } 'info' { 'pronto' } default { $tipo } }
    try { (Get-Som $q).Play() } catch { }   # PC sem saida de som nao pode virar erro na tela
}

# Aviso no meio da tela, com o visual do programa. Devolve $true para Sim/OK.
function Mostrar-Aviso([string]$texto, [string]$tipo, [bool]$pergunta, [string]$txSim = 'Sim', [string]$txNao = 'Não', [string]$Titulo) {
    $w = [Windows.Markup.XamlReader]::Parse((Read-Texto "telas/aviso.xaml")); $w.Resources.MergedDictionaries.Add($Win.Resources)
    $dono = Get-Dono; if ($dono) { $w.Owner = $dono } else { $w.WindowStartupLocation = 'CenterScreen'; $w.ShowInTaskbar = $true; $w.Icon = $Icone }; if ($Titulo) { $tt = $w.FindName('Titulo'); $tt.Text = T $Titulo; $tt.Visibility = 'Visible' }
    $simbolo, $corIcone = switch ($tipo) { 'erro' { 0xEA39, '#F0787A' } 'atencao' { 0xE7BA, $Cor.muda } 'pergunta' { 0xE9CE, '#7FB8E6' } default { 0xE946, $Cor.ok } }
    $w.FindName('Icone').Text = [string][char]$simbolo; $w.FindName('Icone').Foreground = $corIcone; $w.FindName('Texto').Text = T $texto; $w.Title = $Nome
    $sim = $w.FindName('BtSim'); $nao = $w.FindName('BtNao')
    if ($pergunta) { $sim.Content = T $txSim; $nao.Content = T $txNao } else { $sim.Content = 'OK'; $nao.Visibility = 'Collapsed' }
    # o que muda o PC comeca no Nao: um Enter distraido nao aplica nada
    $padrao = if ($pergunta -and $tipo -eq 'atencao') { $nao } else { $sim }
    $sim.Add_Click({ $w.DialogResult = $true }); $nao.Add_Click({ $w.DialogResult = $false })
    $w.Add_ContentRendered({ $null = $padrao.Focus() }); $w.Add_KeyDown({ if ($_.Key -eq 'Escape') { $w.DialogResult = $false } })
    if ($tipo -eq 'atencao' -and $pergunta) { $sim.Background = '#2C343D'; $sim.Foreground = '#E8ECEF' }   # sem cor chamando para o Sim
    Vestir $w; if (-not $pergunta) { Tocar $tipo }   # confirmacao fica em silencio
    if (-not $dono) { return [bool]$w.ShowDialog() }
    $antes = $dono.Content.Opacity; $dono.Content.Opacity = 0.35
    try { [bool]$w.ShowDialog() } finally { $dono.Content.Opacity = $antes }
}
# $grau, e nao $icone: Mostrar-Aviso enxergaria este no lugar do $Icone do programa
function Avisar($t, $grau = 'Information', [string]$Titulo) { $null = Mostrar-Aviso $t $(switch ($grau) { 'Error' { 'erro' } 'Stop' { 'erro' } 'Warning' { 'atencao' } default { 'info' } }) $false -Titulo $Titulo }
# $txSim, e nunca $s: para o PowerShell $s e $S sao o mesmo nome, e com a pergunta aberta todo o programa veria o texto do botao no lugar do $S
function Confirmar($t, $txSim = 'Sim', $txNao = 'Não', [string]$Titulo) { Mostrar-Aviso $t 'atencao' $true $txSim $txNao -Titulo $Titulo }   # muda algo no PC
function Perguntar($t, $txSim = 'Sim', $txNao = 'Não', [string]$Titulo) { Mostrar-Aviso $t 'pergunta' $true $txSim $txNao -Titulo $Titulo }

# O que for rapido roda aqui mesmo; o demorado vai por Iniciar-Fundo.
function Executar([scriptblock]$acao) {
    $Win.Cursor = 'Wait'; $Win.Content.IsEnabled = $false
    try { & $acao } catch { Registrar "ERRO: $($_.Exception.Message)"; Avisar $_.Exception.Message 'Error' }
    finally { $Win.Cursor = $null; $Win.Content.IsEnabled = $true; Mostrar-Rodape }
}
# Parado, o rodape diz o que interessa; o passo a passo fica no registro.
function Mostrar-Rodape {
    if (-not $S.Ctx) { return }
    $ui.Status.Text = @("Versão $Versao", $(if ($Demo) { 'Simulação: nada é gravado' } elseif (-not $S.Ajustes) { 'Só leitura: a BIOS não é alterada' } elseif ($S.Original -and $S.Motor -ne 'nenhum') { 'Primeiro backup salvo' }), $(if (-not $Demo -and $S.Ajustes) { if ($S.Mudei) { 'Ajuste enviado: reinicie o PC' } else { 'Nada foi alterado nesta sessão' } }) | Where-Object { $_ } | ForEach-Object { T $_ }) -join '  ·  '
}
# Memoria em uso, lida na hora. Leve o bastante para rodar a cada segundo.
Add-Type -AssemblyName Microsoft.VisualBasic; $Ram = New-Object Microsoft.VisualBasic.Devices.ComputerInfo
function Format-Gb([double]$b) { ($b / 1GB).ToString('0.0', [Globalization.CultureInfo]::CurrentCulture) }
function Get-TextoRam { $tt = $Ram.TotalPhysicalMemory; $u = $tt - $Ram.AvailablePhysicalMemory; "$([math]::Round(100 * $u / $tt))% ($(Format-Gb $u) de $(Format-Gb $tt) GB)" }
# Arco que gira enquanto algo e lido.
function Novo-Girando([double]$tam = 16) {
    $p = New-Object Windows.Shapes.Path; $p.Data = [Windows.Media.Geometry]::Parse('M8,1 A7,7 0 1 1 1,8'); $p.Width = 16; $p.Height = 16; $p.StrokeThickness = 2; $p.StrokeStartLineCap = 'Round'; $p.StrokeEndLineCap = 'Round'; $p.SetResourceReference([Windows.Shapes.Shape]::StrokeProperty, 'Destaque')
    $p.HorizontalAlignment = 'Left'; $p.VerticalAlignment = 'Center'; $p.Margin = '0,0,14,0'; $p.RenderTransformOrigin = '0.5,0.5'; $p.RenderTransform = New-Object Windows.Media.RotateTransform
    $a = New-Object Windows.Media.Animation.DoubleAnimation 0, 360, (New-Object Windows.Duration ([TimeSpan]::FromMilliseconds(900))); $a.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; if ([Windows.SystemParameters]::ClientAreaAnimation) { $p.RenderTransform.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, $a) }; $p
}
# Etapas da primeira leitura.
function Mostrar-Passos {
    $plano = @('Placa, memória e segurança', 'Opções da BIOS') + @(if ($S.Ajustes -and -not $Demo) { 'Primeiro backup' }); $u = $S.Passos.Count - 1
    $ui.Etapas.Children.Clear(); $u = [math]::Max(0, $u)
    foreach ($x in $plano) {
        $i = [Array]::IndexOf([object[]]$S.Passos, $x); $est = if ($i -lt 0) { 'na fila' } elseif ($i -lt $u) { 'pronto' } else { 'lendo...' }
        $l = New-Object Windows.Controls.DockPanel; $l.Margin = '0,0,0,8'; $m = Novo-Texto $est $(if ($est -eq 'pronto') { $Cor.ok } else { '#93A0AB' }); [Windows.Controls.DockPanel]::SetDock($m, 'Right')
        $g = New-Object Windows.Controls.TextBlock; $g.FontFamily = 'Segoe MDL2 Assets'; $g.FontSize = 16; $g.Width = 30; $g.VerticalAlignment = 'Center'; $g.Text = [string][char]$(switch ($est) { 'pronto' { 0xE73E } 'lendo...' { 0xE72A } default { 0xE823 } }); if ($est -eq 'na fila') { $g.Foreground = '#46515C' } else { $g.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'Destaque') }
        if ($est -eq 'lendo...') { $g = Novo-Girando }
        $n = Novo-Texto $x $(if ($est -eq 'na fila') { '#93A0AB' } else { '#E8ECEF' }) $(if ($est -eq 'lendo...') { 'SemiBold' } else { 'Normal' }); $n.FontSize = 15; foreach ($e in $m, $g, $n) { $null = $l.Children.Add($e) }; $null = $ui.Etapas.Children.Add($l)
    }
}
function Passo($t) {
    $S.Passos += $t; Mostrar-Passos
    $Win.Dispatcher.Invoke([Action] {}, 'Background')
}

function Clicar($b) { $b.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) }
# Frase solta na tela comeca com maiuscula, em qualquer idioma. Endereco de site fica como e.
function Maiuscula([string]$t) { [regex]::Replace($t, '^[¿¡]?\p{Ll}(?!\S*\.\S)', { param($m) $m.Value.ToUpperInvariant() }) }
function Novo-Link($t, [scriptblock]$acao) { $l = New-Object Windows.Documents.Hyperlink (New-Object Windows.Documents.Run (Maiuscula (T $t))); $l.Foreground = '#7FB8E6'; $l.Add_Click($acao); $l }
# O que a pessoa leu impresso na placa fica na pasta deste PC com esta BIOS: BIOS nova, pergunta de novo.
function Definir-Revisao {
    $f = "$($S.Pasta)\revisao.txt"; $lida = if (Test-Path -LiteralPath $f) { [IO.File]::ReadAllText($f).Trim() }
    $S.Diag.Rev = Get-Revisao $S.Diag.PlacaNome "$($S.Nativo.Revisao)" $lida $S.Diag.Id[0]
    # o nome mostra a revisao so quando nao ha duvida sobre ela
    $S.Diag.PlacaNome = $S.Diag.PlacaNome -replace '(?i) rev\.? [\w.]+$'; if ($S.Diag.Rev.Numero -and $S.Diag.Rev.Nivel -notin 'conflito', 'desconhecida', 'ausente') { $S.Diag.PlacaNome += " rev. $($S.Diag.Rev.Numero)" }
    foreach ($x in $S.Detalhes | Where-Object Item -eq 'Revisão da placa') { $x.Valor = Get-TextoRevisao $S.Diag }
    Mostrar-Cabecalho
}
# A revisao fica em dois lugares (pasta desta BIOS e nome digitado): os dois mudam sempre juntos.
function Guardar-Revisao([string]$n) {
    [IO.File]::WriteAllText("$($S.Pasta)\revisao.txt", $n); $m = $S.Inv.Manual
    if ($n -ne $SemRevisao -and $m.Placa -match '(?i) rev\.? [\w.]+$') { $m.Placa = $m.Placa -replace '(?i) rev\.? [\w.]+$', " rev. $n"; Save-Inventario $S.ArqInv $S.Diag $S.Inv.Spd $m; $S.Inv = Read-Inventario $S.ArqInv }
    Registrar $(if ($n -eq $SemRevisao) { 'Você informou que a placa não tem número de revisão.' } else { "Revisão lida na placa: $n." })
}
function Avisar-Conflito([string]$n) {
    $b = "$($S.Nativo.Revisao)"; if (-not $b -or $b -eq $n) { return }
    Avisar "Você leu $n, mas a BIOS instalada é da revisão $b.`n`nOlhe de novo na placa. Se for mesmo $n, não atualize a BIOS antes de falar com a fabricante." 'Warning'
}
# A pessoa digita o que leu na placa, sem o programa sugerir a resposta. Devolve 'certa', 'outra' (respondeu, mas sem confirmar) ou ''.
function Confirmar-Revisao {
    $w = Nova-Janela 'revisao'; $campo = $w.FindName('Campo'); $ok = $w.FindName('BtConfirmar'); $sem = $w.FindName('BtSemNumero'); $dica = $w.FindName('TxDica'); $r = @{ N = '' }
    $w.FindName('Explica').Text = T $(if ($S.Diag.Id[0] -match $UsaRevisao) { 'Esta marca faz uma BIOS para cada revisão, e o arquivo errado pode deixar a placa sem ligar. O Windows não informa o número.' } else { 'Algumas placas têm uma BIOS para cada revisão. O Windows não informa o número.' })
    foreach ($i in @(0xE950, 'Na própria placa', 'Letras pequenas, perto de um canto ou da borda. Desligue o PC e use a lanterna do celular, ou tire uma foto e dê zoom.'),
        @(0xE7B8, 'Na caixa, se você tiver', 'A etiqueta do lado de fora costuma trazer o modelo e a revisão.'),
        @(0xE774, 'Sem caixa e sem abrir o PC', "O site oficial pode dar uma pista: quando há revisões, cada uma tem a sua lista de BIOS. A sua versão é a $($S.Diag.Id[2]). Só a placa dá certeza.")) { $c = Novo-Cartao $i[0] $i[1] $i[2]; $c.Margin = '0,0,0,8'; $null = $w.FindName('Dicas').Children.Add($c) }
    $w.FindName('BtNaoSei').Add_Click({ Abrir-Guias 'revisao' })
    $campo.Add_TextChanged({ $v = ConvertTo-Revisao $campo.Text; $ok.IsEnabled = [bool]$v; $dica.Text = T $(if ($v) { "Vou guardar: $v" } elseif ($campo.Text.Trim()) { 'Falta algo. O número tem um ponto no meio, como 1.0' } else { 'Digite igual ao que está impresso, com o ponto. Exemplo: 1.0' }); $dica.Foreground = if ($v) { $Cor.ok } elseif ($campo.Text.Trim()) { $Cor.muda } else { '#B4BEC7' } })
    $ok.Add_Click({ $r.N = ConvertTo-Revisao $campo.Text; $w.DialogResult = $true }); $sem.Add_Click({
            if (Confirmar "Muitas placas têm o número em letras bem pequenas, às vezes embaixo da placa de vídeo ou de um dissipador.`n`nSem ele, o programa não consegue conferir a revisão. Se ela existir e você usar a BIOS de outra revisão, a placa pode não ligar mais.`n`nAo continuar, você confirma que olhou a placa e está ciente disso." 'Estou ciente' 'Vou olhar de novo' -Titulo 'Tem certeza de que não tem número?') { $r.N = $SemRevisao; $w.DialogResult = $true } })
    $w.Add_ContentRendered({ $null = $campo.Focus() }); $null = $w.ShowDialog(); if (-not $r.N -or $Demo) { return '' }
    Guardar-Revisao $r.N; if ($r.N -ne $SemRevisao) { $S.Diag.PlacaNome = $S.Diag.PlacaNome -replace '(?i) rev\.? [\w.]+$' }; Definir-Revisao; if ($r.N -ne $SemRevisao) { Avisar-Conflito $r.N }
    if ($S.Diag.Rev.Nivel -eq 'certa') { 'certa' } else { 'outra' }
}

function Mostrar-Cabecalho {
    $d = $S.Diag
    $ui.Placa.Text = Get-NomeCurto $d.PlacaNome; $ui.Placa.ToolTip = $d.PlacaNome; $ui.Colunas.Visibility = 'Visible'; $ui.Hardware.Children.Clear(); $ui.Seguranca.Children.Clear()
    $simples = $S.Nivel -eq 'iniciante'; $ui.Seguranca.Parent.Visibility = if ($simples) { 'Collapsed' } else { 'Visible' }   # so as pecas, sem termos tecnicos
    foreach ($p in @('BIOS', $d.Bios), @('Processador', $d.Cpu), @('Memória', (Get-TextoMemoria $d)), @('Placa de vídeo', $d.GpuTexto)) {
        if ($simples -and $p[0] -eq 'BIOS') { continue }
        $null = $ui.Hardware.Children.Add((Novo-Par $p[0] $p[1] $(if ($p[0] -eq 'Memória' -and (Test-MemoriaAbaixo $d.MemAtual $d.MemAnunciada)) { $Cor.muda } else { '#E8ECEF' })))
    }
    if (-not $simples) { $b1 = $ui.Hardware.Children[0]; $b1.Inlines.Add('   '); $b1.Inlines.Add((Novo-Link 'procurar nova' { Clicar $ui.BtBios })) }
    if ($S.Nivel -eq 'nerd') { $ui.Hardware.Children.Clear(); $ui.Colunas.Visibility = if ($d.Rev.Alerta) { 'Visible' } else { 'Collapsed' }; $simples = $true; $ui.Seguranca.Parent.Visibility = 'Collapsed' }   # a leitura completa ja traz tudo isto logo abaixo
    if ($d.Rev -and (-not $simples -or $d.Rev.Alerta)) {
        $x = Novo-Par 'Revisão da placa' (Get-TextoRevisao $d) $(if ($d.Rev.Nivel -eq 'certa') { $Cor.ok } elseif ($d.Rev.Alerta) { $Cor.muda } else { '#E8ECEF' })
        if (-not $Demo -and $d.Rev.Nivel -ne 'modelo') { $x.Inlines.Add('   '); $x.Inlines.Add((Novo-Link $(if ($d.Rev.Nivel -in 'certa', 'informada', 'ausente') { 'mudar' } elseif ($d.Rev.Nivel -eq 'desconhecida') { 'informar' } else { 'conferir' }) { Executar { $null = Confirmar-Revisao } })) }
        $ui.Hardware.Children.Insert(0, $x)
    }
    $bom = { param($x) if ($x) { $Cor.ok } else { $Cor.muda } }
    $null = $ui.Seguranca.Children.Add((Novo-Par 'Boot e disco' "$(if ($d.Uefi) { 'UEFI' } else { 'Legacy' }), $($d.Particao)" (& $bom ($d.Uefi -and $d.Particao -eq 'GPT'))))
    $null = $ui.Seguranca.Children.Add((Novo-Par 'TPM 2.0' (Get-TextoTpm $d) (& $bom $d.Tpm2)))
    $null = $ui.Seguranca.Children.Add((Novo-Par 'Secure Boot' $(if ($d.SbLigado) { 'ativo' } elseif ($d.SetupMode) { 'desativado (Setup Mode)' } else { 'desativado' }) (& $bom $d.SbLigado)))
    $null = $ui.Seguranca.Children.Add((Novo-Par 'Chaves na placa' (Get-TextoNaPlaca $d) (& $bom ($d.ChavesLidas -and @($d.ChavesNaPlaca).Count -eq 4))))
    $null = $ui.Seguranca.Children.Add((Novo-Par 'Chaves' (Get-TextoChaves $d) (& $bom ($d.ChavesLidas -and -not $d.SetupMode -and -not $d.Faltando))))
}

# Tudo que o perfil vai fazer, uma linha por ajuste. O card conta e a confirmacao mostra a mesma lista.
function Get-ListaAjustes([string]$perfil, $plano) {
    if ($plano.Chaves) { 'Instalar as chaves oficiais do Secure Boot' }
    foreach ($m in $plano.Mudancas) { "$($m.Titulo)`n     $($m.Nome): $($m.De.Texto) > $($m.Para.Texto)" }
    if ($perfil -eq 'cftv' -and $S.Ctx.Sem24h) { 'Windows: nunca suspender na tomada' }
}

# Nota do PC e um selo por item conferido. O selo leva a explicacao.
function Mostrar-Selos {
    $ui.Selos.Children.Clear(); $S.Nota = @(Get-Nota $S.Diag $S.Ctx $S.Problemas "$((Read-Config).slots_ok)" "$((Read-Config).tela_ok)"); $vale = @($S.Nota | Where-Object { $null -ne $_.Ok }); $bons = @($vale | Where-Object Ok).Count
    if ($vale) {
        $cn = if ($bons -eq $vale.Count) { $Cor.ok } else { $Cor.muda }; $ui.TxNota.Text = "$bons/$($vale.Count)"; $ui.Anel.Stroke = $cn; $volta = [math]::PI * (104 - 9) / 9   # o tracejado conta em espessuras
        $ui.Anel.StrokeDashArray = New-Object Windows.Media.DoubleCollection (, [double[]]([math]::Max(0.01, $volta * $bons / $vale.Count - $(if ($bons -lt $vale.Count) { 1 } else { 0 })), 1000)); $ui.Nota.Visibility = 'Visible'; $ui.Nota.ToolTip = T "$bons de $($vale.Count) itens conferidos estão certos"
    } else { $ui.Nota.Visibility = 'Collapsed' }
    $ui.Selos.Visibility = if ($S.Nivel -eq 'iniciante') { 'Collapsed' } else { 'Visible' }   # no Iniciante, o quadro O que fazer agora diz o mesmo com calma
    $extra = @(if (-not $S.Ctx.TemMotor) { [pscustomobject]@{ Nome = 'Leitura básica'; Ok = $null; Id = 'mapa' } }) + @(if ($Demo) { [pscustomobject]@{ Nome = 'Simulação'; Ok = $null; Id = 'mapa' } }) + @(if ($ModoTeste) { [pscustomobject]@{ Nome = 'Modo de teste'; Ok = $null; Id = 'leitura' } })
    foreach ($i in $extra + @($S.Nota | Sort-Object { if ($_.Ok -eq $false) { 0 } elseif ($null -eq $_.Ok) { 2 } else { 1 } })) {
        $tom = if ($null -eq $i.Ok) { $Cor.nao } elseif ($i.Ok) { $Cor.ok } else { $Cor.muda }; $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = "$(if ($null -eq $i.Ok) { '?' } elseif ($i.Ok) { [char]0x2713 } else { '!' })  $(T $i.Nome)"; $b.FontSize = 13; $b.Padding = '10,3'; $b.Margin = '0,0,6,6'; $b.Foreground = $tom; $b.Background = $tom -replace '^#', '#1A'; $b.Tag = $i.Id
        [Windows.Automation.AutomationProperties]::SetName($b, "$(T $i.Nome): $(T $(if ($null -eq $i.Ok) { 'não deu para ler' } elseif ($i.Ok) { 'certo' } else { 'pede atenção' }))")
        $b.Add_Click({ param($quem) if ($quem.Tag -eq 'leitura') { Abrir-Guias 'leitura' } elseif ($quem.Tag -eq 'mapa') { Exportar-Relatorio } else { $S.Qual = $quem.Tag; Executar { Abrir-Resolvedor $S.Qual } } }); $null = $ui.Selos.Children.Add($b)
    }
}

# Uma frase que diz se ha algo a resolver. Fala so do que o programa confere: nunca promete que um jogo abre.
function Mostrar-Semaforo {
    $S.Problemas = @(Get-ProblemasSaude $S.Saude $S.Diag) + @(Get-Problemas $S.Diag $S.Perguntas $S.Ctx); $nomes = @{ chaves = 'chaves do Secure Boot'; jogo = 'requisitos de jogos'; memoria = 'velocidade da memória'; slots = 'slots da memória'; nucleos = 'núcleos limitados'; desliga = 'o PC apaga sozinho'; travou = 'o PC trava'; azul = 'tela azul'; disco = 'erro em um disco'; placa = 'erros de hardware'; video = 'placa de vídeo parou de responder'; memruim = 'erro na memória'; registro = 'registros do Windows' }
    $a = @($S.Problemas | Where-Object Estado -eq 'muda'); $n = @($S.Problemas | Where-Object Estado -eq 'nao'); $junta = { param($l) ($l | ForEach-Object { T $nomes[$_.Id] }) -join '; ' }
    $ui.TxSemaforo.Text = T $(if ($a.Count -eq 1) { "1 ponto pede atenção: $(& $junta $a)." } elseif ($a) { "$($a.Count) pontos pedem atenção: $(& $junta $a)." } elseif ($n) { "Não consegui conferir: $(& $junta $n)." } else { 'Nada a resolver em Secure Boot, TPM e memória.' })
    $ui.TxSemaforo.Foreground = if ($a) { $Cor.muda } elseif ($n) { $Cor.nao } else { $Cor.ok }; $ui.Semaforo.Visibility = 'Visible'
}

# Sem nada grave, a frase fala do detalhe que falta para a nota cheia.
function Mostrar-Frase {
    if ($S.Problemas | Where-Object Estado -in 'muda', 'nao') { return }; $f = @($S.Nota | Where-Object Ok -eq $false)
    if ($f) { $q = ($f | ForEach-Object { T $_.Nome }) -join '; '; $ui.TxSemaforo.Text = T $(if ($f.Count -eq 1) { "Falta um detalhe: $q." } else { "Faltam $($f.Count) detalhes: $q." }); $ui.TxSemaforo.Foreground = $Cor.muda } else { $ui.TxSemaforo.Text = T $(if ($S.Nota | Where-Object { $null -eq $_.Ok }) { 'O que deu para ler está certo. Nem tudo foi lido neste PC.' } else { 'Tudo certo no que o programa confere.' }) }
}
function Mostrar-Cards {
    $c = $S.Ctx
    $ui.BtModo.Visibility = 'Visible'
    $ui.BtModo.Content = T $(if ($S.Nivel -eq 'nerd') { 'Ver só o essencial' } else { 'Ver mais detalhes' })
    Mostrar-Semaforo; Mostrar-Selos; Mostrar-Frase; Mostrar-Uso; $S.Certos = @(); $curto = $S.Layout -eq 'compacto' -and -not $S.Tecnico
    $ui.Alerta.Visibility = if ($c.TemMotor) { 'Collapsed' } else { 'Visible' }
    $ui.TxAlerta.Text = T $(if ($S.Ajustes) { 'Esta placa ainda não está cadastrada, por isso os ajustes estão desligados. O diagnóstico funciona. Exporte o relatório e envie com o link da BIOS: assim ela pode entrar na próxima versão.' } else { 'Esta placa ainda não está cadastrada, por isso as opções da BIOS não aparecem. O resto do diagnóstico funciona. Exporte o relatório e envie com o link da BIOS: assim ela pode entrar na próxima versão.' })
    foreach ($k in $Cards.Keys) {
        if ($ui.Lendo.IsVisible) { $Win.Dispatcher.Invoke([Action] {}, 'Background') }   # a animacao da leitura respira entre um cartao e outro
        $painel = $ui["Tx$($Cards[$k])"]; $painel.Children.Clear()
        $itens = @(foreach ($i in $Textos[$k]) { $txt, $tom = Get-EstadoItem $i.r; [pscustomobject]@{ I = $i; Texto = $txt; Tom = $tom } })
        $certos = @($itens | Where-Object Tom -eq 'ok').Count
        $pode = $c.TemMotor -or ($k -eq 'jogos' -and $c.SetupMode)   # nao ler do botao: a tela esta travada durante a analise
        $pl = if ($pode) { Get-Plano $S.Perguntas $k $c }; $n = if ($pl -and -not $pl.Bloqueio) { @(Get-ListaAjustes $k $pl).Count } else { 0 }
        $lento = $k -eq 'xmp' -and $pode -and -not $n -and (Test-MemoriaAbaixo $c.MemAtual $c.MemAnunciada)

        $rotulo = if (-not $S.Ajustes) { if ($lento) { 'Ver como resolver' } } elseif (-not $pode) { $null } elseif ($pl.Bloqueio) { 'Ver por quê' } elseif ($lento) { 'Ver como resolver' } elseif (-not $n) { $null } elseif ($k -eq 'xmp') { 'Ativar XMP' } elseif ($n -eq 1) { 'Aplicar 1 ajuste' } else { "Aplicar $n ajustes" }
        $falta = $itens.Count - $certos
        $feito = if ($k -eq 'jogos') { 'Requisitos de BIOS atendidos' } elseif ($k -eq 'xmp' -and $c.MemAtual) { "A memória roda a $($c.MemAtual) MT/s"; if ($c.MemAnunciada) { 'é a velocidade anunciada' } } else { 'Tudo certo, nada a fazer' }
        $partes = @(if (-not $S.Ajustes -and -not $lento) {
                if (-not $c.TemMotor) { 'Leitura básica nesta placa' } elseif (-not $falta) { $feito } else { "$certos de $($itens.Count) já certos"; if ($itens | Where-Object Tom -eq 'muda') { 'o resto pode ser mudado na BIOS' } }
            } elseif (-not $pode) { 'Só diagnóstico nesta placa' } elseif ($pl.Bloqueio) { 'Bloqueado neste PC' } elseif ($lento) { "A memória roda a $($c.MemAtual), e o anunciado é $($c.MemAnunciada)" } elseif (-not $n) { if ($certos -eq $itens.Count) { $feito } else { 'Nada para ajustar' } }
            else { "$certos de $($itens.Count) já certos"; $(if ($n -eq 1) { '1 ajuste' } else { "$n ajustes" }); 'precisa reiniciar'; if ($k -in $LerAntes) { 'leia antes de aplicar' } })
        $bom = if ($S.Ajustes) { $pode -and -not $rotulo } else { $c.TemMotor -and -not $falta }
        if ($bom) { $S.Certos += $k }
        $r = Novo-Texto '' $(if ($bom) { $Cor.ok } elseif ($rotulo -or (-not $S.Ajustes -and $c.TemMotor)) { $Cor.muda } else { $Cor.nao }) 'SemiBold'; $r.Text = "$(if ($bom) { "$([char]0x2713)  " })$(($partes | ForEach-Object { T $_ }) -join '  ·  ')"; $r.LineHeight = 19; $r.FontSize = 13
        $et = New-Object Windows.Controls.Border; $et.Child = $r; $et.CornerRadius = 8; $et.Padding = '11,4'; $et.Margin = '0,2,0,10'; $et.HorizontalAlignment = 'Left'; $et.Background = "$($r.Foreground)" -replace '^#FF', '#1F'; $null = $painel.Children.Add($et)
        if (-not $curto) { $f = Novo-Texto $Para[$k]; $f.Margin = '0,0,0,10'; $null = $painel.Children.Add($f)
            if ($k -eq 'jogos') { foreach ($e in $JogosPor.Keys) { $j1 = Novo-Par $e $JogosPor[$e]; $j1.FontSize = 13; $null = $painel.Children.Add($j1) }; if ($S.Diag.Hvci) { $j1 = Novo-Par 'Integridade da memória (HVCI)' $S.Diag.Hvci; $j1.FontSize = 13; $null = $painel.Children.Add($j1) }; $j1 = Novo-Texto ''; $j1.FontSize = 13; $j1.Inlines.Add((Novo-Link 'ver todos os jogos e o que cada um pede' { Abrir-Guias 'anticheat' })); $null = $painel.Children.Add($j1); $j1.Margin = '0,4,0,10' } }
        if ($k -eq 'xmp' -and -not $curto -and $S.Diag) {
            $d1 = $S.Diag
            $sl = $d1.Slots; $lm = [ordered]@{ 'Slots usados' = "$($d1.MemSlots)$(if ($sl) { " ($(Get-TextoSlots $sl.Lista))" })"; 'Canais' = $(switch ($d1.MemCanais) { 0 { '' } 1 { 'um (single channel): dois pentes iguais rendem mais' } 2 { 'dois (dual channel)' } default { "$_" } })
                'Perfil gravado no pente' = $(if ($d1.MemPerfil) { $d1.MemPerfil } elseif ($d1.SemXmp) { 'sem XMP' } else { 'não lido. No menu, use Peças do PC com o CPU-Z' }); 'Máximo da placa' = $(if ($d1.MemMax) { "$($d1.MemMax) GB" })
                'Em uso agora' = (Get-TextoRam) }
            foreach ($e in $lm.Keys) { if ($lm[$e]) { $j1 = Novo-Par $e $lm[$e]; $j1.FontSize = 13; $null = $painel.Children.Add($j1); if ($e -eq 'Slots usados' -and $sl -and $sl.Estado -ne 'ok') { $rs = New-Object Windows.Documents.Run ("   $(T $(if ($sl.Estado -eq 'muda') { 'mesmo canal: rende menos' } elseif ($sl.Melhor) { "recomendado: $(Get-TextoSlots $sl.Melhor)" } else { 'melhor com 2 ou 4 pentes' }))   "); $rs.Foreground = $Cor.muda; $j1.Inlines.Add($rs); $j1.Inlines.Add((Novo-Link 'por quê?' { Abrir-Guias 'slots' })) }; if ($e -eq 'Em uso agora') { $S.TxRam = $j1.Inlines.LastInline; $S.TxRam.FontFamily = $Letra; $S.TxRam.FontSize = 13; $j1.Inlines.Add('   '); $j1.Inlines.Add((Novo-Link 'ver ao vivo' { Abrir-Monitor })) } } }; if ($j1) { $j1.Margin = '0,0,0,10' }
        }
        foreach ($t in $itens) {
            # no modo simples so aparece o que pede atencao; sem mapa, seria a mesma frase repetida
            if ($curto -or (-not $S.Tecnico -and ($t.Tom -eq 'ok' -or -not $pode -or $t.Texto -eq 'Placa ainda sem mapa'))) { continue }
            $gi = $GuiaDa[@($t.I.r)[0]]; $b = Novo-Bloco $(if ($t.Tom -in 'ok', 'muda') { $t.Tom } else { 'nao' }) $t.I.t (Maiuscula (T $t.Texto)) (T $t.I.d) $(if ($gi) { { param($quem) Abrir-Guias $quem.Tag } }) $gi; $b.Margin = '0,0,0,8'
            if ($g = $TermoDe[@($t.I.r)[0]]) { $b.ToolTip = "${g}: $(T $Glossario[$g])" }
            if ($S.Tecnico) { $dentro = $(if ($gi) { $b.Content } else { $b.Child }).Children | Where-Object { $_ -is [Windows.Controls.StackPanel] }; foreach ($l in @(Get-Lidos $t.I.r $S.Perguntas | Sort-Object Nome, Texto -Unique)) { $null = $dentro.Children.Add((Novo-Lido $l)) } }   # o que esta escolhido na BIOS, dentro do bloco dele
            $null = $painel.Children.Add($b)
        }
        $bt = $ui["Bt$($Cards[$k])"]; $bt.Visibility = if ($rotulo) { 'Visible' } else { 'Collapsed' }; $bt.IsEnabled = [bool]$rotulo
        if ($rotulo) { $bt.Content = T $rotulo; [Windows.Automation.AutomationProperties]::SetName($bt, "$(T $rotulo). $(T $NomePerfil[$k])") }
    }
    $ui.BtComponentes.IsEnabled = -not $Demo; $ui.Ponto.Visibility = if ($S.Mudou) { 'Visible' } else { 'Collapsed' }
    $ui.BtComponentes.Content = T $(if ($S.Mudou) { 'Componente novo detectado' } else { 'Peças do PC' })
    $ui.Lendo.Visibility = 'Collapsed'; $ui.Cartoes.Visibility = 'Visible'
    Ordenar-Menu   # o nome acima pode ter mudado
    $ui.BtBackup.IsEnabled = -not $Demo; $ui.BtRestaurar.IsEnabled = -not $Demo
    Arrumar-Cartoes
}

# --- Organizar cartoes ---
function Salvar-Aparencia { if (-not $Demo) { Save-Config 'layout' $S.Layout; Save-Config 'ordem' ($S.Ordem -join ','); Save-Config 'ocultos' ($S.Ocultos -join ',') } }
# Poe cada cartao no lugar, conforme o formato, a ordem e o que a pessoa ocultou.
function Arrumar-Cartoes {
    $org = $ui.Organizar.Visibility -eq 'Visible'; $uma = $S.Layout -eq 'lista'
    $certos = @(if ($S.Layout -eq 'foco' -and -not $org) { $S.Ordem | Where-Object { $_ -in $S.Certos -and $_ -notin $S.Ocultos } })
    $ver = @($S.Ordem | Where-Object { $_ -notin $S.Ocultos -and $_ -notin $certos })
    $ui.Grade.ColumnDefinitions[1].Width = New-Object Windows.GridLength $(if ($uma) { 0 } else { 1 }), 'Star'
    foreach ($k in $OrdemPadrao) {
        $b = $ui["Cartao$($Cards[$k])"]; $i = [Array]::IndexOf($ver, $k); $b.Visibility = if ($i -ge 0) { 'Visible' } else { 'Collapsed' }; if ($i -lt 0) { continue }
        [Windows.Controls.Grid]::SetRow($b, $(if ($uma) { $i } else { [math]::Floor($i / 2) })); [Windows.Controls.Grid]::SetColumn($b, $(if ($uma) { 0 } else { $i % 2 }))
        [Windows.Controls.Grid]::SetColumnSpan($b, $(if (-not $uma -and $i -eq $ver.Count - 1 -and $i % 2 -eq 0) { 2 } else { 1 }))
        $o = $ui["Ord$($Cards[$k])"]; $o.Visibility = if ($org) { 'Visible' } else { 'Collapsed' }
        $o.Children[0].IsEnabled = $i -gt 0; $o.Children[1].IsEnabled = $i -lt $ver.Count - 1
        $dica = "Mover $($NomeCartao[$k]) para cima", "Mover $($NomeCartao[$k]) para baixo", "Ocultar $($NomeCartao[$k])"
        foreach ($n in 0..2) { $o.Children[$n].ToolTip = T $dica[$n]; [Windows.Automation.AutomationProperties]::SetName($o.Children[$n], (T $dica[$n])) }
    }
    foreach ($x in 'Grade', 'Lista', 'Compacto', 'Foco') { if ($x -eq $S.Layout) { $ui["Bt$x"].SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') } else { $ui["Bt$x"].BorderBrush = 'Transparent' } }
    $ui.Ocultos.Children.Clear()
    foreach ($k in $S.Ocultos) {
        $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = T "Mostrar $($NomeCartao[$k])"; $b.Margin = '0,0,8,4'; $b.Tag = $k
        $b.Add_Click({ param($quem) $S.Ocultos = @($S.Ocultos | Where-Object { $_ -ne $quem.Tag }); Salvar-Aparencia; Arrumar-Cartoes; $null = $ui.BtPronto.Focus() }); $null = $ui.Ocultos.Children.Add($b)
    }
    $nomes = { param($l) ($l | ForEach-Object { T $NomeCartao[$_] }) -join '; ' }
    $t = @(if ($certos) { T "Já certos, fora da tela: $(& $nomes $certos)." }; if ($S.Ocultos -and -not $org) { T "Ocultos por você: $(& $nomes $S.Ocultos). Para mostrar, use o menu, Organizar cartões." })
    $tela = if ($org) { 'Grade' } elseif ($S.Nivel -eq 'iniciante') { 'Agora' } elseif ($S.Nivel -eq 'nerd') { 'Ficha' } else { 'Grade' }
    foreach ($x in 'Agora', 'Ficha', 'Grade') { $ui[$x].Visibility = if ($x -eq $tela) { 'Visible' } else { 'Collapsed' } }; if ($tela -ne 'Grade') { $t = @() }
    if ($tela -eq 'Agora') { Mostrar-Agora } elseif ($tela -eq 'Ficha') { Mostrar-Ficha }
    $ui.TxOcultos.Text = $t -join "`n"; $ui.TxOcultos.Visibility = if ($t) { 'Visible' } else { 'Collapsed' }
}
# --- O que cada nivel mostra: Iniciante, o que fazer; Curioso, cartoes com o que falta; Avancado, cartoes com cada opcao; Nerd, tabela e leitura completa ---
# valor lido da BIOS, como esta escrito nela
function Novo-Lido($l) {
    $x = Novo-Texto '' '#93A0AB'; $x.FontSize = 13; $x.Text = "$(T 'Na BIOS'): "; $r = New-Object Windows.Documents.Run "$($l.Nome) = $($l.Texto)"; $r.Foreground = '#C9D2DA'; $r.FontFamily = $Letra; $r.FontSize = 13; $x.Inlines.Add($r); $x
}
# IP com trava: escondido ate a pessoa clicar, e some sozinho depois de 30 segundos. Copiar funciona sem mostrar.
$IpEscondido = "$([char]0x2022)" * 9
function Esconder-Ip($e) { $e.Relogio.Stop(); $e.Valor.Text = $IpEscondido; $e.Ver.Inlines.FirstInline.Text = T 'Mostrar' }
function Por-MeuIp($x) {
    $e = @{ Valor = New-Object Windows.Documents.Run $IpEscondido; Relogio = New-Object Windows.Threading.DispatcherTimer }; $e.Valor.Foreground = '#E8ECEF'; $x.ToolTip = T 'É o endereço deste PC dentro da sua rede. Some depois de 30 segundos e não entra no relatório.'
    $e.Ver = Novo-Link 'Mostrar' { param($quem) $e = $quem.Tag; if ($e.Relogio.IsEnabled) { Esconder-Ip $e; return }; if ($Gravando) { $e.Valor.Text = T 'escondido no modo gravação / live'; return }; $ip = Get-MeuIp; $e.Valor.Text = if ($ip) { $ip } else { T 'sem rede agora' }; $quem.Inlines.FirstInline.Text = T 'Esconder'; $e.Relogio.Start() }
    $e.Copiar = Novo-Link 'Copiar' { param($quem) $ip = Get-MeuIp; $quem.Inlines.FirstInline.Text = T $(if (-not $ip) { 'Sem rede agora' } elseif (Copiar-Texto $ip) { 'Copiado' } else { 'Não consegui copiar' }) }
    $e.Relogio.Interval = [TimeSpan]::FromSeconds(30); $e.Relogio.Tag = $e; $e.Relogio.Add_Tick({ param($quem) Esconder-Ip $quem.Tag })
    $x.Inlines.Add($e.Valor); foreach ($l in $e.Ver, $e.Copiar) { $l.Tag = $e; $l.FontFamily = $Win.FontFamily; $l.FontSize = 13; $x.Inlines.Add('   '); $x.Inlines.Add($l) }
}
function Mostrar-Agora {
    $a = $ui.Agora; $a.Children.Clear(); $fila = @(Get-PorFazer $S.Problemas $S.Nota)
    $x = Novo-Texto 'O que fazer agora' '#E8ECEF' 'SemiBold'; $x.FontSize = 20; $x.LineHeight = 28; $x.Margin = '12,14,12,4'; $null = $a.Children.Add($x)
    if (-not $fila) {
        $tudo = -not ($S.Problemas | Where-Object Estado -eq 'nao') -and -not ($S.Nota | Where-Object { $null -eq $_.Ok })
        $c = Novo-Cartao $(if ($tudo) { 0xE73E } else { 0xE946 }) $(if ($tudo) { 'Nada para fazer agora' } else { 'O que deu para ler está certo. Nem tudo foi lido neste PC.' }) 'Se quiser entender melhor o seu PC, os Guias explicam cada assunto com calma.'
        $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = T 'Guias';
        $b.Add_Click({ Abrir-Guias }); Por-NoCartao $c $b; $null = $a.Children.Add($c)
    }
    foreach ($p in $fila) {
        $grave = $p.Estado -eq 'muda'; $c = Novo-Cartao $(if ($grave) { 0xE7BA } else { 0xE946 }) $p.Titulo $p.Causa
        $ic = $c.Child.Children[0].Children; $ic[0].Fill = $ic[1].Foreground = if ($grave) { $Cor.muda } else { $Cor.info }; $sp = $c.Child.Children[1]; $sp.Children[0].FontSize = 17
        $r = Novo-Texto $(if ($grave) { 'Pede atenção' } else { 'Sem pressa' }) $(if ($grave) { $Cor.muda } else { $Cor.info }) 'SemiBold'; $r.FontSize = 13; $sp.Children.Insert(0, $r)
        $b = New-Object Windows.Controls.Button; $b.Content = T 'Ver como resolver'; $b.Tag = $p.Id; [Windows.Automation.AutomationProperties]::SetName($b, "$(T 'Ver como resolver'). $(T $p.Titulo)")
        $b.Add_Click({ param($quem) $S.Qual = $quem.Tag; Executar { Abrir-Resolvedor $S.Qual } }); Por-NoCartao $c $b; $null = $a.Children.Add($c)
    }
}
function Por-NoCartao($c, $b) { $c.Margin = '8,6'; $c.Padding = '20,16'; $b.Margin = '16,0,0,0'; $b.VerticalAlignment = 'Center'; [Windows.Controls.DockPanel]::SetDock($b, 'Right'); $c.Child.Children.Insert(1, $b) }
# Linha de colunas proporcionais. $cel: texto, cor e se vai em letra de codigo.
function Novo-Linha([double[]]$larg, $cel) {
    $g = New-Object Windows.Controls.Grid; $g.Margin = '0,2,0,2'; $n = 0
    foreach ($w1 in $larg) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = New-Object Windows.GridLength $w1, 'Star'; $g.ColumnDefinitions.Add($c) }
    foreach ($i in $cel) { $x = Novo-Texto '' $i[1]; $x.Text = $i[0]; $x.FontSize = 13; $x.LineHeight = 19; $x.Margin = '0,0,14,0'; $x.LineStackingStrategy = 'BlockLineHeight'; if ($i[2]) { $x.FontFamily = $Letra; $x.FontSize = 13 }; [Windows.Controls.Grid]::SetColumn($x, $n++); $null = $g.Children.Add($x) }
    $g
}
function Novo-Quadro([string]$titulo) { $b = New-Object Windows.Controls.Border; $b.Style = $Win.Resources['Card']; $sp = New-Object Windows.Controls.StackPanel; $b.Child = $sp; $x = Novo-Texto $titulo '#7FB8E6' 'SemiBold'; $x.Margin = '0,0,0,6'; $null = $sp.Children.Add($x); $b }
function Mostrar-Ficha {
    $f = $ui.Ficha; $f.Children.Clear(); $cinza = '#93A0AB'; $larg = 3, 3, 2, 2, 2
    $q = Novo-Quadro 'Opções que o programa confere'; $null = $q.Child.Children.Add((Novo-Linha $larg @(@((T 'Opção'), $cinza), @((T 'Nome na BIOS'), $cinza), @((T 'Valor lido'), $cinza), @((T 'Onde fica'), $cinza), @((T 'Situação'), $cinza))))
    foreach ($k in $Cards.Keys) { foreach ($i in $Textos[$k]) {
            $txt, $tom = Get-EstadoItem $i.r; $lidos = @(Get-Lidos $i.r $S.Perguntas); if (-not $lidos) { $lidos = @([pscustomobject]@{ Nome = '-'; Texto = '-'; Onde = '-' }) }; $um = $true
            foreach ($l in $lidos) { $ln = Novo-Linha $larg @(@($(if ($um) { T $i.t } else { '' }), '#E8ECEF'), @($l.Nome, '#C9D2DA', 1), @($l.Texto, '#E8ECEF', 1), @("$($l.Onde)", $cinza, 1), @($(if ($um) { T $txt } else { '' }), $Cor[$tom])); $um = $false; $null = $q.Child.Children.Add($ln) } } }
    $null = $f.Children.Add($q)
    if ($S.Detalhes) { Mostrar-Lidos $f; return }
    $l = New-Object Windows.Controls.StackPanel; $l.Orientation = 'Horizontal'; $l.Margin = '20,12'; $null = $l.Children.Add((Novo-Girando)); $null = $l.Children.Add((Novo-Texto 'Lendo tudo, aguarde...')); $null = $f.Children.Add($l)
    if ($S.LendoFicha) { return }
    # a tela segue livre enquanto le: quem troca de nivel ou analisa de novo nao espera por isto
    $r = New-Object Windows.Threading.DispatcherTimer; $r.Interval = [TimeSpan]::FromMilliseconds(150); $r.Tag = Iniciar-Detalhes
    $r.Add_Tick({ param($quem) if ($quem.Tag.T.H.IsCompleted) { $quem.Stop(); Receber-Detalhes $quem.Tag } }); $r.Start()
}
# A leitura completa e uma so: a tela principal e a janela do Modo nerd esperam pela mesma.
function Iniciar-Detalhes {
    if (-not $S.LendoFicha) { $s1 = @{}; $S.LendoFicha = @{ De = $S.Ctx; Tempos = $s1; T = (Iniciar-Fundo { param($d, $p, $m, $s1) Get-Detalhes $d $p $m -tempos $s1 } @($S.Diag, $S.Perguntas, $S.Motor, $s1)) } }
    $S.LendoFicha
}
function Receber-Detalhes($t) {
    if (-not [object]::ReferenceEquals($t, $S.LendoFicha)) { return }   # a outra tela ja recebeu
    $S.LendoFicha = $null; $quando = Get-Date
    $lido = try { @(Esperar-Fundo $t.T) } catch { $quando = [datetime]::MinValue; @([pscustomobject]@{ Grupo = 'Leitura'; Item = 'Leitura'; Valor = 'não consegui ler esta parte' }) }
    if ([object]::ReferenceEquals($t.De, $S.Ctx)) { $S.Detalhes = $lido; $S.LidoEm = $quando; if ($t.Tempos.Count) { Anotar-Tempos $t.Tempos } }   # analisou de novo no meio: esta leitura ja nao vale
    if ($ui.Ficha.Visibility -eq 'Visible') { Mostrar-Ficha }
}
# Tudo o que foi lido, em duas colunas equilibradas pela quantidade de linhas.
function Mostrar-Lidos($f) {
    $g = New-Object Windows.Controls.Grid; $lados = foreach ($n in 0, 1) { $g.ColumnDefinitions.Add((New-Object Windows.Controls.ColumnDefinition)); $sp = New-Object Windows.Controls.StackPanel; [Windows.Controls.Grid]::SetColumn($sp, $n); $null = $g.Children.Add($sp); $sp }; $alt = 0, 0
    foreach ($gr in $S.Detalhes | Where-Object Item -notin 'Memória em uso agora', 'Clock agora', 'Ligado há' | Group-Object Grupo) {   # os tres mudam a cada segundo: ficam no Monitor e no Modo nerd
        $b = Novo-Quadro $gr.Name
        if ($gr.Name -eq 'Opções da BIOS' -and $gr.Count -gt 1) {   # centenas de linhas: com busca, na janela propria
            $null = $b.Child.Children.Add((Novo-Texto "$($gr.Count) opções lidas, com nome, valor e endereço.")); $bt = New-Object Windows.Controls.Button; $bt.Style = $Win.Resources['Neutro']; $bt.Content = T 'Procurar em todas as opções'; $bt.HorizontalAlignment = 'Left'; $bt.Margin = '0,8,0,4'; $bt.Add_Click({ Clicar $ui.BtNerd }); $null = $b.Child.Children.Add($bt); $peso = 4
        } else { foreach ($i in $gr.Group) { $null = $b.Child.Children.Add((Novo-Linha @(2, 3) @(@((T $i.Item), '#93A0AB'), @((T $i.Valor), '#E8ECEF', 1)))) }; $peso = $gr.Count + 2 }
        if ($gr.Name -eq 'Rede') { $ln = Novo-Linha @(2, 3) @(@((T 'Seu IP nesta rede'), '#93A0AB'), @('', '#E8ECEF', 1)); Por-MeuIp $ln.Children[1]; $null = $b.Child.Children.Add($ln); $peso++ }
        $n = [int]($alt[1] -lt $alt[0]); $alt[$n] += $peso; $null = $lados[$n].Children.Add($b)
    }
    $null = $f.Children.Add($g)
}
# --- Perfil de uso e nivel ---
# O nivel e um so no programa inteiro: vale na tela principal e nos Guias.
function Mudar-Nivel([string]$qual) {
    $S.Nivel = $qual; $S.Tecnico = $qual -in 'avancado', 'nerd'; if (-not $Demo) { Save-Config 'nivel' $qual }
    if ($S.Tecnico -and $S.Layout -eq 'compacto') { $S.Layout = 'grade'; Salvar-Aparencia }
    if ($S.Ctx) { Mostrar-Cabecalho; Mostrar-Cards }; if ($S.AoNivel) { & $S.AoNivel } elseif ($ui.CorpoUso.IsKeyboardFocusWithin -or -not $ui.BtModo.IsKeyboardFocused) { if ($ui.CorpoUso.Children.Count) { Focar-Escolha $ui.CorpoUso.Children[0] $qual } }
}
function Mudar-Uso([string]$qual) { $S.Uso = $qual; $S.MarcandoUso = $qual -eq 'personalizado' -and -not $S.MeusItens; if (-not $Demo) { Save-Config 'uso' $qual }; Mostrar-Uso; if ($S.Ctx) { Arrumar-Cartoes; Focar-Escolha $ui.CorpoUso.Children[0] $qual } }
# Botoes lado a lado em que um fica escolhido. $itens: id, texto e icone.
function Novo-Escolha([string]$rotulo, $itens, [string]$atual, [scriptblock]$ao) {
    $sp = New-Object Windows.Controls.StackPanel; $sp.Margin = '0,0,28,8'; $x = Novo-Texto $rotulo '#93A0AB'; $x.FontSize = 13; $x.Margin = '0,0,0,6'; $null = $sp.Children.Add($x); $wp = New-Object Windows.Controls.WrapPanel; $null = $sp.Children.Add($wp)
    foreach ($i in $itens) {
        $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Padding = '12,7'; $b.Margin = '0,0,6,6'; $b.Tag = $i[0]; $l = New-Object Windows.Controls.StackPanel; $l.Orientation = 'Horizontal'
        if ($i[2]) { $y = New-Object Windows.Controls.TextBlock; $y.Text = [string][char]$i[2]; $y.FontFamily = 'Segoe MDL2 Assets'; $y.FontSize = 15; $y.VerticalAlignment = 'Center'; $y.Margin = '0,0,8,0'; $null = $l.Children.Add($y) }
        $x = New-Object Windows.Controls.TextBlock; $x.Text = T $i[1]; $null = $l.Children.Add($x); $b.Content = $l; $eu = $i[0] -eq $atual
        if ($eu) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') } else { $b.BorderBrush = 'Transparent' }
        [Windows.Automation.AutomationProperties]::SetName($b, "$(T $i[1])$(if ($eu) { " ($(T 'escolhido'))" })"); $b.Add_Click($ao); $null = $wp.Children.Add($b)
    }
    $sp
}
# a tela e refeita a cada escolha: o foco do teclado volta para o botao escolhido
function Focar-Escolha($painel, [string]$id) { foreach ($g in $painel.Children) { foreach ($b in $g.Children[1].Children) { if ($b.Tag -eq $id) { $null = $b.Focus() } } } }
function Novo-EscolhaNivel { Novo-Escolha 'Quanto você quer ver?' @($Niveis.Keys | ForEach-Object { , @($_, $Niveis[$_], 0) }) $S.Nivel { param($quem) Mudar-Nivel $quem.Tag } }
# Bloco: sinal em um circulo, nome e situacao. O bloco inteiro e o botao; sem acao, e so leitura.
function Novo-Bloco([string]$tom, [string]$nome, [string]$diz, [string]$extra, [scriptblock]$ao, $marca) {
    $dk = New-Object Windows.Controls.DockPanel; $c = New-Object Windows.Controls.Border; $c.Width = 32; $c.Height = 32; $c.CornerRadius = 16; $c.Background = "$($Cor[$tom])" -replace '^#(FF)?(?=[0-9A-Fa-f]{6}$)', '#26'; $c.Margin = '0,0,12,0'; $c.VerticalAlignment = 'Top'
    $y = New-Object Windows.Controls.TextBlock; $y.Text = [string][char]@{ ok = 0xE73E; muda = 0xE7BA; nao = 0xE9CE }[$tom]; $y.FontFamily = 'Segoe MDL2 Assets'; $y.FontSize = 15; $y.Foreground = $Cor[$tom]; $y.HorizontalAlignment = 'Center'; $y.VerticalAlignment = 'Center'; $c.Child = $y; $null = $dk.Children.Add($c)
    if ($ao) { $y = New-Object Windows.Controls.TextBlock; $y.Text = [string][char]0xE76C; $y.FontFamily = 'Segoe MDL2 Assets'; $y.FontSize = 11; $y.Foreground = '#93A0AB'; $y.VerticalAlignment = 'Center'; $y.Margin = '10,0,0,0'; [Windows.Controls.DockPanel]::SetDock($y, 'Right'); $null = $dk.Children.Add($y) }
    $sp = New-Object Windows.Controls.StackPanel; $sp.VerticalAlignment = 'Center'; $null = $dk.Children.Add($sp); $null = $sp.Children.Add((Novo-Texto $nome '#E8ECEF' 'SemiBold'))
    foreach ($p in @($diz, $(if ($tom -eq 'ok') { '#93A0AB' } else { $Cor[$tom] })), @($extra, '#93A0AB')) { if ($p[0]) { $x = Novo-Texto '' $p[1]; $x.Text = $p[0]; $x.FontSize = 13; $x.LineHeight = 19; $null = $sp.Children.Add($x) } }
    if (-not $ao) { $b = New-Object Windows.Controls.Border; $b.Background = '#262E37'; $b.CornerRadius = 10; $b.Padding = '14,12'; $b.Child = $dk; return $b }
    $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Bloco']; $b.Content = $dk; $b.Tag = $marca; $b.ToolTip = T 'Entender este item'; $b.Add_Click($ao)
    [Windows.Automation.AutomationProperties]::SetName($b, "$(T $nome). $(T @{ ok = 'certo'; muda = 'pede atenção'; nao = 'não deu para ler' }[$tom]). $diz"); $b
}
function Get-DetalheUso($e) { if ($e.Id -eq 'memoria' -and $S.Ctx.MemAtual) { "$($S.Ctx.MemAtual) MT/s" } elseif ($e.Id -eq 'slots' -and $S.Diag.Slots) { "$(T 'Slots usados'): $(Get-TextoSlots $S.Diag.Slots.Lista)" } elseif ($e.Item.Bios) { $e.Item.Bios } else { 'certo' } }
function Abrir-ItemUso($e) { if ($e.Problema) { Executar { Abrir-Resolvedor $e.Problema } } else { Abrir-Guias $e.Item.Guia } }
function Mostrar-Uso {
    if (-not $S.Ctx) { return }
    $c = $ui.CorpoUso; $c.Children.Clear(); $por = { param($x) $null = $c.Children.Add($x) }
    $wp = New-Object Windows.Controls.WrapPanel; $null = $wp.Children.Add((Novo-Escolha 'Para que você usa este PC?' @($Usos.Keys | ForEach-Object { , @($_, $Usos[$_].T, $Usos[$_].Icone) }) $S.Uso { param($quem) Mudar-Uso $quem.Tag })); $null = $wp.Children.Add((Novo-EscolhaNivel)); & $por $wp
    if (-not $S.Uso) { & $por (Novo-Texto 'Escolha um perfil para comparar este PC com o que costuma ser recomendado para aquele uso. Nada é mudado.' '#93A0AB'); return }
    $u = $Usos[$S.Uso]; $itens = @(Get-ItensUso $S.Uso $S.MeusItens | ForEach-Object { Get-EstadoUso $_ $S.Ctx $S.Perguntas $S.Nota }); $lidos = @($itens | Where-Object { $null -ne $_.Ok }); $bons = @($lidos | Where-Object Ok); $faltam = @($lidos | Where-Object { -not $_.Ok })
    if ($S.MarcandoUso) {   # Personalizado: a pessoa marca o que importa
        & $por (Novo-Texto 'Marque só o que importa para você. Marcar um item desmarca o que pede o contrário.' '#B4BEC7'); $g = New-Object Windows.Controls.Primitives.UniformGrid; $g.Columns = 2; $g.Margin = '0,6,0,6'
        foreach ($k in $ItensUso.Keys) { $x = New-Object Windows.Controls.CheckBox; $x.Content = T $ItensUso[$k].T; $x.Foreground = '#E8ECEF'; $x.Margin = '0,5,12,5'; $x.Tag = $k; $x.IsChecked = $k -in $S.MeusItens; $x.ToolTip = T $ItensUso[$k].X
            $x.Add_Click({ param($quem) $S.MeusItens = @(Set-ItemUso $S.MeusItens $quem.Tag ([bool]$quem.IsChecked)); if (-not $Demo) { Save-Config 'uso_itens' ($S.MeusItens -join ',') }; foreach ($o in $quem.Parent.Children) { $o.IsChecked = $o.Tag -in $S.MeusItens } }); $null = $g.Children.Add($x) }
        & $por $g; $b = New-Object Windows.Controls.Button; $b.Content = T 'Pronto'; $b.HorizontalAlignment = 'Left'; $b.Add_Click({ $S.MarcandoUso = $false; Mostrar-Uso; Focar-Escolha $ui.CorpoUso.Children[0] 'personalizado' }); & $por $b; return
    }
    $l = New-Object Windows.Controls.Border; $l.Height = 1; $l.Background = '#2C343D'; $l.Margin = '0,4,0,12'; & $por $l
    $x = Novo-Texto '' '#E8ECEF' 'SemiBold'; $x.FontSize = 17; $x.LineHeight = 24; $x.Text = "$(T $u.T): $(T $(if (-not $lidos) { 'nada para comparar ainda' } elseif ($bons.Count -eq $itens.Count) { 'tudo como o recomendado' } else { "$($bons.Count) de $($itens.Count) como o recomendado" }))"; & $por $x
    $x = Novo-Texto $u.X '#B4BEC7'; $x.Margin = '0,2,0,8'; & $por $x
    if ($S.Nivel -eq 'iniciante') {   # um passo so, que nao esteja ja em O que fazer agora
        $ja = @(Get-PorFazer $S.Problemas $S.Nota | ForEach-Object Id); $tinha = [bool]$faltam; $faltam = @($faltam | Where-Object { -not (@($MesmoAssunto[$_.Id]) + $_.Problema | Where-Object { $_ -and $_ -in $ja }) })
        if ($faltam) { $f = $faltam[0]; $x = Novo-Texto $(if ($ja) { $f.Item.T } else { "Comece por aqui: $(T $f.Item.T)" }) $Cor.muda 'SemiBold'; & $por $x; & $por (Novo-Texto $f.Item.X); $b = New-Object Windows.Controls.Button; $b.Content = T 'Ver como'; if ($ja) { $b.Style = $Win.Resources['Neutro'] }; $b.HorizontalAlignment = 'Left'; $b.Margin = '0,10,0,0'; $b.Tag = $f; $b.Add_Click({ param($quem) Abrir-ItemUso $quem.Tag }); & $por $b }
        elseif ($tinha) { & $por (Novo-Texto 'O que falta para este perfil está logo abaixo.') }
        elseif ($bons -and $bons.Count -eq $itens.Count) { & $por (Novo-Texto 'Nada para fazer neste perfil.' $Cor.ok) }
        elseif ($itens) { & $por (Novo-Texto 'O que deu para ler está certo. Nem tudo foi lido neste PC.') }
    } else {
        $g = New-Object Windows.Controls.Primitives.UniformGrid; $g.Columns = if ($S.Nivel -eq 'nerd') { 3 } else { 2 }
        $g.Margin = '-5,4,-5,0'
        foreach ($e in $itens) {
            $tom = if ($null -eq $e.Ok) { 'nao' } elseif ($e.Ok) { 'ok' } else { 'muda' }
            $diz = if ($tom -eq 'nao') { 'não deu para ler' } elseif ($tom -eq 'muda') { "recomendado: $(T $(if ($e.Problema) { 'ver em Resolver um problema' } else { $e.Item.Faca }))" } else { Get-DetalheUso $e }
            $b = Novo-Bloco $tom $e.Item.T (Maiuscula (T $diz)) $(if ($S.Nivel -eq 'avancado' -and $e.Item.Bios -and $diz -ne $e.Item.Bios) { "$(T 'Na BIOS'): $($e.Item.Bios)" }) { param($quem) Abrir-ItemUso $quem.Tag } $e; $b.Margin = '5'; $null = $g.Children.Add($b)
        }
        & $por $g
    }
    $x = New-Object Windows.Controls.WrapPanel; $x.Margin = '0,10,0,0'; $mais = { param($nome, $ao) $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Padding = '12,7'; $b.Margin = '0,0,8,0'; $b.Content = Maiuscula (T $nome); $b.Add_Click($ao); $null = $x.Children.Add($b) }
    if ($S.Uso -eq 'personalizado') { & $mais 'escolher os itens' { $S.MarcandoUso = $true; Mostrar-Uso; Focar-Escolha $ui.CorpoUso.Children[0] 'personalizado' } }
    if (Get-GuiasUso $S.Uso $S.MeusItens) { & $mais 'guias deste perfil' { Abrir-Guias -Aba 'uso' } }
    if ($S.Nivel -eq 'nerd') { & $mais 'abrir o Modo nerd' { Clicar $ui.BtNerd } }
    & $por $x
}
function Mudar-Layout([string]$qual) {
    $S.Layout = $qual; if ($qual -eq 'compacto' -and $S.Tecnico) { Mudar-Nivel 'curioso' }
    Salvar-Aparencia; Mostrar-Cards; if ($ui.Organizar.Visibility -eq 'Visible') { $null = $ui["Bt$qual"].Focus() }
}
function Marcar-Som {
    $lig = $S.Som -and $S.Volume -gt 0; $ui.TxMudo.Text = [string][char]$(if ($lig) { 0xE767 } else { 0xE74F }); $ui.Volume.Opacity = if ($lig) { 1 } else { 0.45 }
    [Windows.Automation.AutomationProperties]::SetName($ui.BtMudo, (T $(if ($lig) { 'Sons: ligados' } else { 'Sons: desligados' })))
}

# Depois do reinicio, diz uma vez se a placa manteve o que foi pedido.
function Conferir-Tentativa {
    $arq = "$($S.Pasta)\tentativa.json"; $x = Read-Tentativa $arq $S.Perguntas
    if (-not $x) { return }
    if (-not $x.Reiniciou) { Registrar 'Ajuste enviado. Falta reiniciar o PC para valer.'; return }
    Remove-Item -LiteralPath $arq
    if ($x.Ficou) { Registrar "A placa manteve depois de reiniciar: $($x.Ficou -join ', ')." }
    if ($x.SemLeitura) { Registrar "Não consegui conferir depois de reiniciar: $($x.SemLeitura -join ', ')." }
    if ($x.Voltou) { $m = "A placa não manteve depois de reiniciar: $($x.Voltou -join ', ')."; Registrar $m; Avisar "$m`n`nRepetir o mesmo ajuste não deve adiantar. Tente mudar direto na BIOS e envie o relatório contando o que houve." 'Warning' }
}

function Analisar {
    Trocar-Fixo $ui.TxTituloLendo 'Text' 'Lendo sua BIOS'; $S.Passos = @(); Registrar 'Analisando...'; Passo 'Placa, memória e segurança'
    $lendo = if ($Adiantado) { $Adiantado } else { Iniciar-Fundo { Get-Diagnostico } }; $script:Adiantado = $null; if (-not $Demo) { $saude = if ($AdiantadoSaude) { $AdiantadoSaude } else { Iniciar-Fundo { param($c) Get-Saude 30 $c } "$((Read-Config).saude_desde)" }; $script:AdiantadoSaude = $null }; $d = Esperar-Fundo $lendo; $d.Kb = $Kb; $S.Diag = $d; $S.PecasProntas = $null
    if (-not $Demo) {
        $S.ArqInv = Get-ArquivoInventario; $S.Inv = Read-Inventario $S.ArqInv
        if (-not $S.Inv) { Save-Inventario $S.ArqInv $d $null $null; $S.Inv = Read-Inventario $S.ArqInv }
        $S.Mudou = @(Compare-Inventario $S.Inv $d); Add-DadosMemoria $d $S.Inv
        foreach ($m in $S.Mudou) { Registrar "Componente mudou: $($m.Peca), de '$($m.Antes)' para '$($m.Agora)'." }
    }
    Mostrar-Cabecalho

    Passo 'Opções da BIOS'
    $S.Perguntas = @(); $S.Motor = 'nenhum'; $S.Nativo = $null
    if ($Demo) {
        $S.Ctx = @{ Uefi = $true; Gpt = $true; SetupMode = $true; ChavesLidas = $true; Faltando = @('demo'); Tpm2 = $false; TemMotor = $true; Sem24h = $true; EnergiaLida = $true; Ligado = $false }
        $S.Perguntas = @(ConvertFrom-ListaBios ([IO.File]::ReadAllLines("$Kit\mock_nvram_b450_chinesa.txt", $Latin1))); $S.Motor = 'simulação'
    } else {
        $S.Pasta = Get-PastaPc
        $rel = [Diagnostics.Stopwatch]::StartNew(); $S.Nativo = Get-Nativo $d.Id[0] $d.Id[1] $d.Id[2] $d.Id[3] -romMb $d.RomMb
        if ($S.Nativo) {
            $S.Motor = "nativo, mapa $($S.Nativo.Arquivo)"; $S.Perguntas = $S.Nativo.Perguntas
        }
        $rel.Stop(); $S.Saude = try { Esperar-Fundo $saude } catch { [pscustomobject]@{ Leu = $false } }
        $levou = @{ 'Placa, memória e segurança' = $lendo.Rel.Elapsed.TotalSeconds; 'Opções da BIOS' = $rel.Elapsed.TotalSeconds; 'Registros do Windows' = $saude.Rel.Elapsed.TotalSeconds }
        Definir-Revisao
        if ($S.Ajustes) { Passo 'Primeiro backup' }
        if ($S.Ajustes -and -not (Get-Pontos $S.Pasta | Where-Object { $_.Motivo -in 'Original', 'Primeiro backup neste programa' -and $_.Motor -eq (Get-Motor) })) { $null = Novo-Ponto 'Primeiro backup neste programa' }   # nao e 'original': a BIOS pode ter sido mudada antes
        $S.Original = $true
        $S.Ctx = @{ Uefi = $d.Uefi; Gpt = $d.Particao -eq 'GPT'; SetupMode = $d.SetupMode; ChavesLidas = $d.ChavesLidas; Faltando = $d.Faltando; Tpm2 = $d.Tpm2; TemMotor = $S.Motor -ne 'nenhum'; Sem24h = (Test-Sem24h ($el = Get-Energia)); EnergiaLida = (Test-EnergiaLida $el); MemAtual = $d.MemAtual; MemAnunciada = $d.MemAnunciada; MemPerfil = $d.MemPerfil; MemPerfil2 = $d.MemPerfil2; SlotsRuins = $d.SlotsRuins; SemXmp = $d.SemXmp; Ligado = $d.SbLigado }
    }
    $S.Detalhes = $null; Mostrar-Cards
    if (-not $Demo) { Atualizar-Sozinha; Conferir-Tentativa; $S.PecasProntas = @{ Rev = $S.Diag.Rev; T = (Iniciar-Fundo { param($d) Get-Pecas $d } $S.Diag) } }   # Pecas do PC abre na hora
    Registrar "Análise concluída. Leitura das opções: $($S.Motor)."; if (-not $Demo) { Anotar-Tempos $levou }
}

# --- Modo gravacao / live ---
function Abrir-NoExplorador([string]$o) { if ($Gravando -and -not (Perguntar 'O Explorador de Arquivos mostra o caminho completo, que pode ter o seu nome. Abrir mesmo assim?' 'Abrir' 'Cancelar')) { return }; Start-Process explorer.exe $o }
function Marcar-Gravacao { $ui.BtGravando.Visibility = if ($Gravando) { 'Visible' } else { 'Collapsed' } }
function Mudar-Gravacao {
    $script:Gravando = -not $Gravando; if (-not $Demo) { Save-Config 'gravacao' $Gravando }; Marcar-Gravacao; Update-Telas; Marcar-Idioma; if ($S.Ctx) { Mostrar-Cabecalho; Mostrar-Cards; Mostrar-Rodape }
    if ($Gravando) { Avisar "Enquanto ele estiver ligado, o programa esconde:`n- o caminho das pastas e o seu nome de usuário`n- o nome do computador e o IP`n- o nome dos programas que fecharam com erro`n`nO que está fora dele continua à vista. Antes de gravar, silencie as notificações do Windows e confira a barra de tarefas." -Titulo 'Modo gravação / live ligado' }
}
# Pelo Explorer, para o navegador nao abrir como Administrador.
# -Mostrado: o endereco inteiro acabou de aparecer na pergunta, e a pessoa aceitou abrir.
function Abrir-Site([string]$url, [switch]$Mostrado) {
    if (-not (Test-SiteConfiavel $url) -and -not ($Mostrado -and (Test-EnderecoLimpo $url))) { Registrar 'Endereço fora da lista de confiança: não abri.'; Avisar "Não abri este endereço:`n$url`n`nEle não está na lista de sites confiáveis do programa. Se você não esperava por isso, baixe o programa de novo pela página oficial." 'Warning' -Titulo 'Endereço desconhecido'; return }
    Start-Process explorer.exe "`"$url`""
}
# Endereco escrito em um texto vira link, se for de um site da lista.
function Ligar-Enderecos($tb) {
    $x = $tb.Text; $re = '(?<![\w@/.])((?:[a-z0-9-]+\.)+(?:com|ms|net|org)(?:/[\w./-]*[\w/])?)'; if ($x -notmatch $re) { return }
    $tb.Inlines.Clear(); foreach ($p in [regex]::Split($x, $re)) { if ($p -match "^$re$" -and (Test-SiteConfiavel "https://$p")) { $l = Novo-Link $p { param($quem) Abrir-Site $quem.Tag }; $l.Tag = "https://$p"; $l.ToolTip = "https://$p"; $tb.Inlines.Add($l) } elseif ($p) { $tb.Inlines.Add((New-Object Windows.Documents.Run $p)) } }
}

$UrlVersao = "https://api.github.com/repos/$Repositorio/releases/latest"
# Para ensaiar a atualizacao sem publicar: config.json com "fonte_teste" = arquivo no mesmo formato da resposta do GitHub.
function Get-FonteTeste { if ($Instalado) { return }; $f = (Read-Config).fonte_teste; if ($f -and (Test-Path -LiteralPath $f)) { $f } }
function Get-MinhaVersao { [regex]::Match($Versao, '\d+(\.\d+)+').Value }
# Numero da versao nova, ou $null se nao houver.
function Compare-Versao([string]$publicada) {
    $nova = [regex]::Match($publicada, '\d+(\.\d+)+').Value
    if ($nova -and [version]$nova -gt [version](Get-MinhaVersao)) { $nova }
}
# O pacote da versao, so se der para conferir: nome esperado, SHA-256 informado pelo GitHub e endereco deste repositorio.
# O aviso pode ficar aberto enquanto sai outra versao, e o arquivo dele deixar de existir.
function Baixar-Versao([string]$url, [string]$destino) {
    $sumiu = 'Esta versão foi trocada por outra mais nova enquanto o aviso estava aberto. Clique em Verificar atualização de novo.'
    if (Get-FonteTeste) { if (-not (Test-Path -LiteralPath $url)) { throw $sumiu }; Copy-Item -LiteralPath $url $destino; return }
    try { $null = Esperar-Fundo (Iniciar-Fundo { param($u, $a) Invoke-WebRequest $u -OutFile $a -UseBasicParsing -TimeoutSec 180 } $url, $destino) } catch { if ("$($_.Exception.Message)" -match '\b404\b') { throw $sumiu }; throw }
}
function Get-Pacote($r, [string]$nova) {
    foreach ($a in $r.assets) {
        $daqui = "$($a.browser_download_url)".StartsWith("https://github.com/$Repositorio/releases/download/", [StringComparison]::OrdinalIgnoreCase) -or (Get-FonteTeste)
        # um arquivo por jeito de usar: pasta, portatil ou instalado
        $quero = if ($Instalado) { "Darzek_v${nova}_instalador.exe" } elseif ($NoExe) { 'Darzek_portatil.exe' } else { "Darzek_v$nova.zip" }   # o portatil nao leva a versao no nome: ele se atualiza no lugar
        if ($a.name -eq $quero -and $daqui -and "$($a.digest)" -match '^sha256:([0-9a-fA-F]{64})$') { return [pscustomobject]@{ Url = $a.browser_download_url; Sha256 = $Matches[1] } }
    }
}
function Oferecer-Versao($r, [string]$nova) {
    Registrar "Há uma versão nova: $nova."
    $pct = Get-Pacote $r $nova; $cab = "Você tem a $(Get-MinhaVersao). Há uma versão nova: $nova."
    if (-not $pct) {
        if (Perguntar "$cab`n`nAbrir a página para baixar?") { Abrir-Site "https://github.com/$Repositorio/releases/latest" } else { Save-Config 'ignorada' $nova }
        return
    }
    $lista = @("$($r.body)" -split "`n" | Where-Object { $_ -match '^\s*[-*] ' } | Select-Object -First 3 | ForEach-Object { '- ' + ($_ -replace '^\s*[-*] ').Trim() })
    $onde = if (Get-FonteTeste) { 'da pasta de ensaio' } else { "de github.com/$Repositorio" }
    if (-not (Perguntar "$cab$(if ($lista) { "`n`n" + ($lista -join "`n") })`n`nO programa baixa $onde, confere o arquivo, fecha e abre de novo. Se algo falhar, a versão atual volta.`n`nSeus backups, relatórios e preferências ficam como estão." "Atualizar para a $nova" 'Agora não')) { Save-Config 'ignorada' $nova; return }   # nao insiste na mesma versao
    if ($Demo) { Registrar 'DEMO, nada gravado: atualização'; return }
    Registrar "Baixando a versão $nova..."
    if ($NoExe) { Update-Exe $pct $nova; return }
    $zip = "$env:TEMP\tuner_v$nova`_$([Guid]::NewGuid().ToString('N')).zip"
    try {
        Baixar-Versao $pct.Url $zip
        if ((Get-FileHash -LiteralPath $zip).Hash -ne $pct.Sha256) { throw 'O pacote baixado não confere com o publicado. Nada foi mudado.' }
    } catch { Remove-Item -LiteralPath $zip -ErrorAction SilentlyContinue; throw }
    Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -File `"$Kit\atualizar.ps1`" -Zip `"$zip`" -Sha256 $($pct.Sha256) -Esperar $PID -Abrir"
    $S.SemPergunta = $true; $Win.Close()
}
# --- Atualizacao do .exe ---
# O arquivo novo e baixado ao lado do atual, conferido e so entao entra no lugar. O antigo espera a versao nova abrir e ler o PC.
function Update-Exe($pct, [string]$nova) {
    $eu = [Tuner.Exe]::Arquivo; $novo = "$Raiz\atualizacao_$([Guid]::NewGuid().ToString('N')).exe"
    try {
        Baixar-Versao $pct.Url $novo
        # aberto ate o fim, sem deixar escrever: ninguem troca o arquivo entre a conferencia e o uso
        $trava = [IO.File]::Open($novo, 'Open', 'Read', 'Read, Delete')
        try {
            $sha = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($trava)).Replace('-', '')
            if ($sha -ne $pct.Sha256) { throw 'O pacote baixado não confere com o publicado. Nada foi mudado.' }
            if ($Instalado) { $null = [Diagnostics.Process]::Start($novo, '/SILENT /NORESTART /ABRIR=1') }
            else {
                Remove-Item -LiteralPath "$eu.antiga" -Force -ErrorAction SilentlyContinue; [IO.File]::Move($eu, "$eu.antiga")
                try { [IO.File]::Move($novo, $eu); $null = [Diagnostics.Process]::Start($eu, '-Novidades') } catch { if (Test-Path -LiteralPath $eu) { [IO.File]::Move($eu, $novo) }; [IO.File]::Move("$eu.antiga", $eu); throw }
            }
        } finally { $trava.Close() }
    } catch { Remove-Item -LiteralPath $novo -Force -ErrorAction SilentlyContinue; throw }
    $S.SemPergunta = $true; $Win.Close()
}
function Remove-Antiga {
    Remove-Item -LiteralPath "$([Tuner.Exe]::Arquivo).antiga" -Force -ErrorAction SilentlyContinue
    # a pasta com o nome antigo so guarda o instalador que trouxe esta versao
    foreach ($p in $Raiz, $(if ($Instalado) { "$(Split-Path $Raiz)\$NomeAntigo" }) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }) {
        Get-ChildItem -LiteralPath $p -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^atualizacao_[0-9a-f]{32}\.exe$' } | Remove-Item -Force -ErrorAction SilentlyContinue
        if ($p -ne $Raiz -and -not (Get-ChildItem -LiteralPath $p -Force -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
    }
}
# $true = igual ao publicado; $false = diferente; nada = nao da para comparar (rodando da pasta, ou outra versao).
function Test-Original($r) {
    if (-not $NoExe -or [regex]::Match("$($r.tag_name)", '\d+(\.\d+)+').Value -ne (Get-MinhaVersao)) { return }
    $a = $r.assets | Where-Object name -eq 'Darzek_portatil.exe' | Select-Object -First 1   # o instalado e este mesmo arquivo
    if ("$($a.digest)" -match '^sha256:([0-9a-fA-F]{64})$') { $Matches[1] -eq (Get-FileHash -LiteralPath ([Tuner.Exe]::Arquivo)).Hash }
}
# Botao do menu.
function Verificar-Atualizacao {
    Registrar 'Procurando versão nova...'
    try {
        [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
        $f = Get-FonteTeste
        $r = if ($f) { [IO.File]::ReadAllText($f) | ConvertFrom-Json } else { Invoke-RestMethod $UrlVersao -UserAgent 'Darzek' -TimeoutSec 15 }
    } catch {
        $m = if ($_.Exception.Response.StatusCode -eq 404) { 'Ainda não há versão publicada no GitHub.' } else { 'Não consegui verificar. Confira a internet e tente de novo.' }
        Registrar $m; Avisar $m; return
    }
    if ("$($r.tag_name)" -notmatch '\d+(\.\d+)+') { Avisar 'Não consegui verificar. Confira a internet e tente de novo.'; return }
    $nova = Compare-Versao $r.tag_name
    if ($nova) { Oferecer-Versao $r $nova } elseif ((Test-Original $r) -eq $false) { Registrar 'O arquivo não é igual ao publicado.'; Avisar "O seu programa não é igual ao que foi publicado.`n`nAlguém pode ter mudado o arquivo. Feche, apague e baixe de novo pela página oficial." 'Error' -Titulo 'Este arquivo foi alterado' } else { $m = "Você já tem a versão mais nova ($(Get-MinhaVersao))."; Registrar $m; Avisar $m }
}
# Ao abrir, se a pessoa permitiu. Sem travar a tela; se nao houver internet, fica quieto.
function Procurar-VersaoNova {
    if ($f = Get-FonteTeste) { $S.Busca = [Threading.Tasks.Task]::FromResult([IO.File]::ReadAllText($f)) }
    else {
        Add-Type -AssemblyName System.Net.Http; [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
        $S.Http = New-Object Net.Http.HttpClient; $S.Http.Timeout = [TimeSpan]::FromSeconds(15); $S.Http.DefaultRequestHeaders.UserAgent.ParseAdd('Darzek')
        $S.Busca = $S.Http.GetStringAsync($UrlVersao)
    }
    $S.Vigia = New-Object Windows.Threading.DispatcherTimer; $S.Vigia.Interval = [TimeSpan]::FromMilliseconds(500)
    $S.Vigia.Add_Tick({
            if (-not $S.Busca.IsCompleted -or -not $Win.Content.IsEnabled -or @($Win.OwnedWindows).Count -or $ui.Tutorial.IsVisible) { return }   # espera nao haver nada aberto
            $S.Vigia.Stop(); if ($S.Busca.IsFaulted -or $S.Busca.IsCanceled) { return }
            try { $r = $S.Busca.Result | ConvertFrom-Json; $nova = Compare-Versao $r.tag_name } catch { return }
            if ($nova -and $nova -ne (Read-Config).ignorada) { Executar { Oferecer-Versao $r $nova } }
        })
    $S.Vigia.Start()
}

# Janela de componentes. Devolve $true se algo foi salvo.
# Resultado do CPU-Z: um cartao por tipo de pente, em vez de uma lista repetida.
function Mostrar-Leitura($z, $d) {
    $w = Nova-Janela 'leitura'; $gr = @($z.Pentes | Group-Object { "$($_.Fabricante)|$($_.Peca)|$($_.GB)|$($_.Jedec)|$(@($_.Xmp | ForEach-Object { "$($_.MTs) $($_.Tempos)" }) -join '/')" })
    $alvo = ($z.Pentes | ForEach-Object { if ($_.Xmp) { $_.Xmp[0].MTs } else { $_.Jedec } } | Measure-Object -Minimum).Minimum; $ok = -not (Test-MemoriaAbaixo $d.MemAtual $alvo)
    $r = $w.FindName('Resumo'); $r.Text = T $(if ($ok) { "Tudo certo: a memória roda a $($d.MemAtual) MT/s, como a fabricante promete." } else { "A memória roda a $($d.MemAtual), mas foi feita para $alvo MT/s." }); $r.Foreground = if ($ok) { $Cor.ok } else { $Cor.muda }
    foreach ($g in $gr) {
        $p = $g.Group[0]; $c = Novo-Cartao 0xE945 $(if ($g.Count -gt 1) { "$($g.Count) pentes iguais" } else { '1 pente' }) ''; $sp = $c.Child.Children[1]; $sp.Children[1].Text = "$($p.Fabricante) $($p.Peca), $($p.GB) GB, $($p.Tipo)"; $n = 0
        $li = New-Object Collections.ArrayList; if ($d.Slots -and $gr.Count -eq 1) { $null = $li.Add(@{ N = 'Slots usados'; V = (Get-TextoSlots $d.Slots.Lista) }) }
        foreach ($pf in $p.Xmp) { $n++; $null = $li.Add(@{ N = "Perfil $n (XMP)"; V = "$($pf.MTs) MT/s, $($pf.Tempos), $($pf.Volts) V" }) }; $null = $li.Add(@{ N = 'Sem perfil ligado'; V = "$($p.Jedec) MT/s" })
        foreach ($i in $li) { $x = Novo-Par $i.N $i.V; $x.Margin = '0,4,0,0'; $null = $sp.Children.Add($x) }
        $tb = Novo-Texto ''; $tb.Margin = '0,8,0,0'; $tb.Inlines.Add((Novo-Link 'o que são esses números?' { Abrir-Guias 'velocidade' })); $null = $sp.Children.Add($tb); $c.Margin = '0,0,0,10'; $null = $w.FindName('Pentes').Children.Add($c)
    }
    if ($d.Slots.Estado -in 'info', 'muda' -and $d.Slots.Melhor) { $sl = $d.Slots; $tb = if ($sl.Estado -eq 'info' -and $sl.Quantos -eq 2) { Novo-Texto "O dual channel está funcionando nos slots $(Get-TextoSlots $sl.Lista). Os slots $(Get-TextoSlots $sl.Melhor) só fazem diferença em velocidades mais altas." $Cor.info } else { Novo-Texto "Os pentes estão nos slots $(Get-TextoSlots $sl.Lista). O recomendado costuma ser $(Get-TextoSlots $sl.Melhor)." $Cor[$sl.Estado] }; $tb.Inlines.Add('   '); $tb.Inlines.Add((Novo-Link 'por quê?' { Abrir-Guias 'slots' })); $null = $w.FindName('Pentes').Children.Add($tb) }
    $null = $w.ShowDialog()
}
function Abrir-Componentes {
    $pp = $S.PecasProntas; if (-not $pp -or $pp.Rev -ne $S.Diag.Rev) { $pp = @{ Rev = $S.Diag.Rev; T = (Iniciar-Fundo { param($d) Get-Pecas $d } $S.Diag) } }
    if ($pp.T) { $ui.Status.Text = T 'Lendo tudo, aguarde...'; $x = $pp.T; $pp.T = $null; $S.PecasProntas = $null; $pp.Lista = @(Esperar-Fundo $x) }; $S.PecasProntas = $pp
    $w = Nova-Janela 'componentes'
    $k = @{}; foreach ($n in 'TxResumo', 'TxMudou', 'BtCpuZ', 'BtArquivo', 'BtSite', 'CpPlaca', 'CpMemoria', 'CpVelocidade', 'CpOutros', 'BtRefazer', 'BtSalvar', 'Lendo', 'BarraCpuZ', 'TxCpuZ') { $k[$n] = $w.FindName($n) }
    $d = $S.Diag; $mesma = $S.Inv.Memoria -eq $d.PentesId
    $k.TxResumo.Text = T "Último registro: $($S.Inv.Data)"
    $alt = [double[]](0, 0, 0)   # cada cartao vai para a coluna mais curta
    foreach ($p in $pp.Lista) { $c = Novo-Cartao $p.Icone $p.Nome ''; $x = $c.Child.Children[1].Children[1]; $x.Text = ($p.Linhas | ForEach-Object { T $_ }) -join "`n"; $x.FontSize = 13; $x.LineHeight = 19; if ($p.Nome -eq 'Rede') { $y = Novo-Par 'Seu IP nesta rede' ''; $y.FontSize = 13; $y.LineHeight = 19; Por-MeuIp $y; $null = $c.Child.Children[1].Children.Add($y) }; $m = [Array]::IndexOf($alt, ($alt | Measure-Object -Minimum).Minimum); $alt[$m] += 3 + ($p.Linhas | ForEach-Object { [math]::Ceiling($_.Length / 36) } | Measure-Object -Sum).Sum; $null = $w.FindName('Pecas').Children[$m].Children.Add($c) }
    $k.TxMudou.Text = T (($S.Mudou | ForEach-Object { "Mudou: $($_.Peca), de $($_.Antes) para $($_.Agora)" }) -join "`n")
    $k.CpPlaca.Text = "$($S.Inv.Manual.Placa)"
    if ($S.Inv.Manual) { $k.CpOutros.Text = "$($S.Inv.Manual.Outros)"; if ($mesma) { $k.CpMemoria.Text = "$($S.Inv.Manual.Memoria)"; $k.CpVelocidade.Text = "$($S.Inv.Manual.Velocidade)" } }
    $spd = if ($mesma) { $S.Inv.Spd }; $manual = if ($mesma) { $S.Inv.Manual } elseif ($S.Inv.Manual) { [ordered]@{ Placa = $S.Inv.Manual.Placa; Memoria = ''; Velocidade = ''; Outros = $S.Inv.Manual.Outros } }   # memoria nova: descarta so o que era da antiga
    $k.BtSite.Add_Click({ Abrir-Site 'https://www.cpuid.com/softwares/cpu-z.html' })
    $k.BtRefazer.Add_Click({ Save-Inventario $S.ArqInv $d $spd $manual; $w.DialogResult = $true })
    $k.BtSalvar.Add_Click({
            $v = $k.CpVelocidade.Text.Trim()
            if ($v -and ($v -notmatch '^\d{3,5}$' -or [int]$v -lt 800 -or [int]$v -gt 12000)) { Avisar 'A velocidade deve ser um número entre 800 e 12000, como 3200.' 'Warning'; return }
            Save-Inventario $S.ArqInv $d $spd ([ordered]@{ Placa = $k.CpPlaca.Text.Trim(); Memoria = $k.CpMemoria.Text.Trim(); Velocidade = $v; Outros = $k.CpOutros.Text.Trim() })
            $rv = [regex]::Match($k.CpPlaca.Text.Trim(), '(?i) rev\.? (\d{1,2}\.\d{1,2}[a-z]?)$').Groups[1].Value
            if ($rv) { $S.Inv = Read-Inventario $S.ArqInv; Guardar-Revisao $rv; Avisar-Conflito $rv }
            $w.DialogResult = $true
        })
    # a janela continua viva durante a leitura, mas nao deixa mexer nem fechar no meio
    $w.Add_Closing({ if ($S.LendoCpuZ) { $_.Cancel = $true } })
    # o CPU-Z nao diz quanto falta: a conta usa o tempo da ultima leitura e so chega a 100 quando ele termina
    $k.Anda = New-Object Windows.Threading.DispatcherTimer; $k.Anda.Interval = [TimeSpan]::FromMilliseconds(250); $k.Anda.Add_Tick({ $sg = $k.Desde.Elapsed.TotalSeconds; $k.BarraCpuZ.Value = Get-Andamento $sg $k.Costuma; $k.TxCpuZ.Text = T "Cerca de $([int]$k.BarraCpuZ.Value)%, $([int]$sg) s" })
    $ler = { param($arq)
        $S.LendoCpuZ = $true; $w.Cursor = 'Wait'; $w.Content.IsEnabled = $false; $k.Lendo.Visibility = 'Visible'; $k.Costuma = [int](Read-Config).cpuz_segundos; $k.Desde = [Diagnostics.Stopwatch]::StartNew(); $k.BarraCpuZ.Value = 0; $k.TxCpuZ.Text = ''; $k.Anda.Start(); $k.Lendo.BringIntoView(); $w.Dispatcher.Invoke([Action] {}, 'ContextIdle')
        $volta = { $k.Anda.Stop(); $S.LendoCpuZ = $false; $w.Cursor = $null; $w.Content.IsEnabled = $true; $k.Lendo.Visibility = 'Collapsed' }
        try {
            $z = Esperar-Fundo (Iniciar-Fundo { param($a) Get-DadosCpuZ $a } $arq)
            Save-Inventario $S.ArqInv $d $z $manual; $k.Anda.Stop(); $k.BarraCpuZ.Value = 100; $k.TxCpuZ.Text = '100%'; $w.Dispatcher.Invoke([Action] {}, 'ContextIdle'); if (-not $Demo -and $arq -notmatch '\.txt$') { Save-Config 'cpuz_segundos' ([math]::Max(3, [int]$k.Desde.Elapsed.TotalSeconds)) }; & $volta; Registrar 'Dados do CPU-Z salvos.'
            Mostrar-Leitura $z $d; $w.DialogResult = $true
        } catch { & $volta; Registrar "CPU-Z: $($_.Exception.Message)"; Avisar $_.Exception.Message 'Error' } }
    $k.BtArquivo.Add_Click({
            $f = New-Object Windows.Forms.OpenFileDialog
            $f.Title = T 'Selecione o relatório (.TXT) salvo pelo CPU-Z'; $f.Filter = (T 'Relatório do CPU-Z') + ' (*.txt)|*.txt|CPU-Z (*.zip;*.exe)|*.zip;*.exe'
            if ($f.ShowDialog() -eq 'OK') { & $ler $f.FileName }
        })
    $k.BtCpuZ.Add_Click({
            $z = Find-CpuZ
            if (-not $z) {
                $wg = Find-Winget; if (-not $wg) { Avisar 'O CPU-Z não está instalado. Baixe em cpuid.com, instale e tente de novo.'; return }
                if (-not (Perguntar "O CPU-Z não está neste PC.`n`nQuer instalar agora? O Windows baixa do site oficial da CPUID, pelo winget. Você aceita os termos na janela que abrir, e pode desinstalar depois.")) { return }
                Registrar 'Instalando o CPU-Z...'; $w.Cursor = 'Wait'
                try { Start-Process "$env:SystemRoot\System32\cmd.exe" -ArgumentList "/c `"`"$wg`" install --id CPUID.CPU-Z -e --source winget || pause`"" -Wait } finally { $w.Cursor = $null }
                $z = Find-CpuZ
                if (-not $z) { Registrar 'O CPU-Z não foi instalado.'; Avisar 'O CPU-Z não foi instalado.' 'Warning'; return }
            }
            if (Get-JogoProtegido) { Avisar 'O CPU-Z usa um driver próprio, e o anti-cheat pode travar a leitura ou fechar o jogo. Feche o jogo e tente de novo.' 'Warning' -Titulo 'Há um jogo com anti-cheat aberto'; return }
            if (Perguntar "Ler os dados da memória com o CPU-Z instalado?`n`nEle abre escondido por alguns segundos e usa um driver próprio. O relatório temporário é apagado.") { & $ler $z }
        })
    $w.ShowDialog()
}

function Get-Motor { if ($S.Nativo) { 'nativo' } else { 'nenhum' } }
function Novo-Ponto([string]$motivo) {
    # le de novo na hora: a analise na tela pode ser antiga
    $n = if ($S.Nativo) { Get-Nativo $S.Diag.Id[0] $S.Diag.Id[1] $S.Diag.Id[2] $S.Diag.Id[3] -romMb $S.Diag.RomMb }
    if ($S.Nativo -and -not $n) { throw 'Não consegui ler a BIOS para fazer o backup. Nada foi mudado.' }
    $pt = New-Ponto $S.Pasta $motivo $S.Diag.Id[2] $n (T $motivo)
    Registrar "Backup salvo: $motivo."; $pt
}

# Janela com os pontos salvos. Devolve $true se algo foi restaurado.
function Abrir-Restaurar {
    $w = Nova-Janela 'restaurar'
    $lista = $w.FindName('Lista'); $muda = $w.FindName('TxMuda'); $voltar = $w.FindName('BtVoltar')
    $energia = Get-Energia
    foreach ($pt in Get-Pontos $S.Pasta) { $i = New-Object Windows.Controls.ListBoxItem; $i.Content = "$($pt.Data)   $(T $pt.Motivo)"; $i.Tag = $pt; $null = $lista.Items.Add($i) }
    $lista.Add_SelectionChanged({
            $pt = $lista.SelectedItem.Tag; $voltar.IsEnabled = $false
            if (-not (Test-Ponto $pt)) { $muda.Text = T 'Este backup está incompleto ou foi alterado e não pode ser usado.'; return }
            $dif = @(Compare-Ponto $pt $S.Perguntas $energia)
            if ($dif) { $muda.Text = T ($dif -join "`n"); $voltar.IsEnabled = $true } else { $muda.Text = T 'Nada: o PC está igual a este backup.' }
        })
    $voltar.Add_Click({
            $pt = $lista.SelectedItem.Tag
            if (-not (Confirmar "Voltar para o backup de $($pt.Data)?`n`n$($muda.Text)`n`nO estado atual será salvo antes, para você poder desfazer.")) { return }
            if (-not (Perguntar-BitLocker)) { return }
            try {
                $null = Novo-Ponto 'Antes de restaurar'; $S.Mudei = $true
                Suspend-Criptografia | ForEach-Object { Registrar $_ }
                $r = @(Restore-Ponto $pt $S.Diag.Id[2] (Get-Motor))
                if ($r) { throw "A placa não aceitou: $($r -join '; ')." }
                Remove-Item -LiteralPath "$($S.Pasta)\tentativa.json" -ErrorAction SilentlyContinue   # o pedido anterior foi desfeito: nao ha o que cobrar no proximo boot
                Registrar "Restaurado o backup de $($pt.Data). Reinicie o PC."; Avisar 'Backup restaurado. Reinicie o PC.'
            } catch { Registrar "ERRO: $($_.Exception.Message)"; Avisar $_.Exception.Message 'Error' }
            $w.DialogResult = $true
        })
    $w.ShowDialog()
}

# So aparece em PC com BitLocker ligado.
function Perguntar-BitLocker {
    $u = @(Get-VolumesProtegidos | ForEach-Object DriveLetter | Where-Object { $_ })
    -not $u -or (Confirmar "O BitLocker está ligado em $($u -join ', ').`n`nSe algo sair do esperado, o Windows vai pedir a chave de recuperação ao iniciar. Ela costuma estar na conta Microsoft, em aka.ms/myrecoverykey.`n`nVocê tem essa chave em mãos?")
}

function Aplicar([string]$perfil) {
    if (-not $S.Ajustes -and $perfil -ne 'xmp') { throw 'Esta versão só faz diagnóstico.' }   # o XMP so mostra como resolver
    $p = Get-Plano $S.Perguntas $perfil $S.Ctx
    if ($p.Bloqueio) { Registrar "Bloqueado: $($p.Bloqueio)"; Avisar $p.Bloqueio 'Stop'; return }
    $o = @(Get-ListaAjustes $perfil $p); if ($o -and -not $S.Ajustes) { throw 'Esta versão só faz diagnóstico.' }
    if (-not $o -and $perfil -eq 'xmp' -and -not $Demo) { Abrir-Resolvedor 'memoria'; return }
    if (-not $o) { Avisar $(if ($p.Avisos) { $p.Avisos -join "`n`n" } else { 'Nada para mudar.' }); return }
    if (-not (Confirmar ("Vou fazer:`n`n- " + ($o -join "`n- ") + $(if ($p.Avisos) { "`n`nAtenção:`n- " + ($p.Avisos -join "`n- ") }) + $(if ($p.Chaves -or $p.Mudancas) { "`n`nPara desfazer: menu, Restaurar backup. Se o PC não ligar, limpe o CMOS (veja o manual da placa); isso devolve toda a BIOS ao padrão, inclusive RAID." }) + "`n`nContinuar?") $(if ($o.Count -eq 1) { 'Aplicar 1 ajuste' } else { "Aplicar $($o.Count) ajustes" }) 'Cancelar')) { Registrar 'Cancelado.'; return }
    if ($Demo) { Registrar "DEMO, nada gravado: $($o -join '; ')"; return }

    if (($p.Chaves -and -not (Pedir-BackupChaves '')) -or (($p.Chaves -or $p.Mudancas) -and -not (Perguntar-BitLocker))) { Registrar 'Cancelado.'; return }
    $null = Novo-Ponto "Antes de: $($NomePerfil[$perfil])"   # se falhar, para aqui e nada muda
    try {
        $S.Mudei = $true
        if ($p.Chaves -or $p.Mudancas) { Suspend-Criptografia | ForEach-Object { Registrar $_ } }
        if ($p.Chaves) {
            # Antes do resto: se as chaves falharem, o Secure Boot nao pode ser ligado.
            $null = Gravar-Chaves
        }
        $recusou = @(); $aceitas = @()
        if ($p.Mudancas -and $S.Nativo) {
            $recusou = @(Set-Nativo $p.Mudancas); $aceitas = @($p.Mudancas | Where-Object { $v = $_.Pergunta.Var; -not ($recusou | Where-Object { $_.StartsWith("${v}: ") }) }); Registrar "Ajustes enviados: $(($p.Mudancas | ForEach-Object Nome) -join ', ')"
        }
        if ($perfil -eq 'cftv' -and $S.Ctx.Sem24h) { powercfg /change standby-timeout-ac 0; powercfg /change hibernate-timeout-ac 0; Registrar 'Suspensão na tomada desligada.' }
        if ($aceitas) { Save-Tentativa "$($S.Pasta)\tentativa.json" $aceitas }   # so o que a placa aceitou precisa de reinicio
        if ($recusou) { throw "A placa não aceitou: $($recusou -join '; '). O restante foi aplicado; ajuste estes na BIOS." }
        Registrar 'Concluído. Reinicie o PC.'; Avisar 'Pronto. Use Reiniciar no Windows (não Desligar) e abra o painel de novo: ele confere se a placa manteve o ajuste.'
    } finally {
        # mesmo com falha no meio, a tela mostra o estado real da placa
        try { Analisar } catch { Registrar "ERRO: $($_.Exception.Message)" }
    }
}

$ui.BtJogos.Add_Click({ Executar { Aplicar 'jogos' } })
$ui.BtXmp.Add_Click({ Executar { Aplicar 'xmp' } })
$ui.BtCftv.Add_Click({ Executar { Aplicar 'cftv' } })
$ui.BtVirtual.Add_Click({ Executar { Aplicar 'virtual' } })
$ui.BtAnalisar.Add_Click({ Executar { Analisar } })
$ui.BtBackup.Add_Click({ Executar { if (-not $S.Ajustes) { throw 'Esta versão só faz diagnóstico.' }; $null = Novo-Ponto 'Feito por você'; Avisar $(if ((Get-Motor) -eq 'nenhum') { "Backup salvo: só a energia do Windows e a cópia das chaves.`n`nAs opções da BIOS não entraram, porque esta placa ainda não tem mapa." } else { "Backup salvo: opções da BIOS, energia do Windows e cópia das chaves.`n`nPara voltar a ele, use Restaurar backup." }) } })
$ui.BtRestaurar.Add_Click({ Executar { if (-not $S.Ajustes) { throw 'Esta versão só faz diagnóstico.' }; if (Abrir-Restaurar) { Analisar } } })
function Copiar-Texto($t) { try { [Windows.Clipboard]::SetText($t); $true } catch { $false } }   # outro programa pode estar segurando a area de transferencia
function Exportar-Relatorio {
    $pasta = "$Dados\relatorios"; $null = New-Item -ItemType Directory -Force $pasta
    $nome = "diagnostico_$(Get-Date -Format yyyyMMdd_HHmmss)"; $utf8 = [Text.UTF8Encoding]::new($true)
    $resumo = T (New-Relatorio $S.Diag $S.Perguntas $Demo $S.Motor)
    [IO.File]::WriteAllText("$pasta\$nome.txt", $resumo, $utf8)
    if ($S.Perguntas) { [IO.File]::WriteAllText("$pasta\${nome}_opcoes.txt", (T (New-ListaOpcoes $S.Diag $S.Perguntas $Demo)), $utf8) }
    # caminho curto: o completo mostraria o usuario do Windows em prints
    Registrar "Relatório salvo em relatorios\$nome.txt"
    $anotar = { if (-not $Demo) { Save-Config 'relatorio_pecas' (Get-MarcaPecas $S.Diag) } }; $w = Nova-Janela 'previa'; $liga = [bool]$Formulario.Url; $e = $w.FindName('TxEstado'); $bc = $w.FindName('BtCopiar'); $be = $w.FindName('BtEnviar'); $bn = $w.FindName('BtNavegador'); $co = $w.FindName('Comentario')
    $w.FindName('TxExplica').Text = T $(if ($liga) { 'Leia antes: é exatamente isto que chega a quem faz o programa. Não tem número de série nem nome de usuário, e só essa pessoa vê.' } else { 'Leia antes de mandar a alguém. Não tem número de série nem nome de usuário, mas o conjunto de peças pode identificar um PC incomum.' })
    $w.FindName('Placa').Text = "$($S.Diag.PlacaNome)"; $w.FindName('VersaoDele').Text = $Versao; $w.FindName('TxResumo').Text = $resumo; $e.Text = T "Salvo em relatorios\$nome.txt."
    $campos = { [ordered]@{ Placa = "$($S.Diag.PlacaNome)"; Versao = $Versao; Relatorio = $resumo; Comentario = $co.Text.Trim() } }; $diz = { param($t, $c) $e.Text = T $t; $e.Foreground = $c }
    $bc.Add_Click({ $bc.Content = T $(if (Copiar-Texto $resumo) { 'Copiado' } else { 'Não consegui copiar' }) })
    if (-not $liga) { foreach ($x in $be, $bn, $co, $w.FindName('RotuloComentario')) { $x.Visibility = 'Collapsed' }; $bc.Background = $Cor.ok; $bc.Foreground = '#14181D' }
    $be.Add_Click({
            $be.IsEnabled = $false; & $diz 'Enviando...' '#93A0AB'
            try { $null = Esperar-Fundo (Iniciar-Fundo { param($c) Send-Relatorio $c } @(, (& $campos))); $be.Content = T 'Enviado'; & $anotar; $co.IsReadOnly = $true; & $diz 'Enviado, obrigado! Se o Darzek ajudou você, deixe uma estrela no GitHub.' $Cor.ok; $bn.Content = T 'Deixar uma estrela'; $bn.Tag = 'estrela'; Registrar 'Relatório enviado, como você pediu.' }
            catch { $be.IsEnabled = $true; & $diz 'Não consegui enviar. Confira a internet e tente de novo, ou use Abrir no navegador.' $Cor.muda; Registrar "Relatório não enviado: $($_.Exception.Message)" }
        })
    $bn.Add_Click({ if ($bn.Tag -eq 'estrela') { Abrir-Site "https://github.com/$Repositorio"; return }; $tx = $resumo + $(if ($co.Text.Trim()) { "`r`n`r`n$($co.Text.Trim())" }); if (Copiar-Texto $tx) { & $diz 'Relatório copiado. No navegador, clique no campo Relatório, aperte Ctrl+V e envie.' $Cor.ok; & $anotar; Abrir-Site (Get-EnderecoFormulario (& $campos)) } else { & $diz 'Não consegui copiar. Feche outros programas e tente de novo.' $Cor.muda } })
    $null = $(if ($liga) { $be } else { $bc }).Focus(); $null = $w.ShowDialog()
}
foreach ($b in $ui.BtRelatorio, $ui.BtRelatorio2, $ui.BtRelatorio3) { $b.Add_Click({ Executar { Exportar-Relatorio } }) }
$ui.BtComponentes.Add_Click({ Executar { if (Abrir-Componentes) { Analisar } } })
function Criar-Atalho {
    $mesa = Get-Mesa; $tinha = Test-Path -LiteralPath (Get-NomeAtalho $mesa); $nm = [IO.Path]::GetFileNameWithoutExtension((Get-NomeAtalho $mesa))
    if (-not $tinha -and -not (Perguntar "Vou criar o ícone $nm. Ele abre o programa com dois cliques." 'Criar atalho' 'Agora não' -Titulo 'Criar um atalho na Área de Trabalho?')) { return }
    $a = New-Atalho $mesa; if (-not (Test-Path -LiteralPath $a)) { throw 'O Windows não deixou criar o atalho na Área de Trabalho.' }
    Registrar "Atalho criado: $(Split-Path $a -Leaf)"
    if (Perguntar $(if ($tinha) { "O ícone $nm já está na Área de Trabalho. Não criei outro: só atualizei o caminho dele para abrir este programa.`n`nSe mudar a pasta do programa de lugar, faça isto de novo." } else { "Procure o ícone $nm.`n`nSe mudar a pasta do programa de lugar, faça isto de novo." }) 'Mostrar o ícone' 'Fechar' -Titulo $(if ($tinha) { 'Você já tem este atalho' } else { 'Atalho criado na Área de Trabalho' })) { Abrir-NoExplorador "/select,`"$a`"" }
}
$ui.BtAtalho.Add_Click({ Executar { Criar-Atalho } })
# Os documentos abrem dentro do programa, sem a marcacao do arquivo. So os termos tem traducao.
$Docs0 = @('PRIVACY.md', 'Privacidade'), @('TERMOS.md', 'Termos de uso'), @('LICENSE', 'Licença'), @('SECURITY.md', 'Segurança'), @('TERCEIROS.md', 'Componentes de terceiros')
function Mostrar-Doc([string]$nome) {
    $w = Nova-Janela 'termos'; $onde = $w.FindName('Texto'); $quais = $w.FindName('Quais')
    $rico = { param($x, [string]$t) $x.Inlines.Clear(); $i = 0; foreach ($p in ($t -replace '`' -replace '(?<!\*)\*([^*]+)\*(?!\*)', '$1') -split '\*\*') { $r = New-Object Windows.Documents.Run $p; if ($i++ % 2) { $r.FontWeight = 'SemiBold'; $r.Foreground = '#E8ECEF' }; $x.Inlines.Add($r) } }
    $abrir = { param([string]$n)
        $quais.Children.Clear(); $null = $quais.Children.Add((Novo-Escolha 'O que você quer ler?' $Docs0 $n { param($quem) $d0 = "$($quem.Tag)"; & $abrir $d0; Focar-Escolha $quais $d0 })); $onde.Children.Clear(); $w.FindName('Rolagem').ScrollToTop(); $por = { param($x) $null = $onde.Children.Add($x) }
        if ($n -eq 'LICENSE') { $x = Novo-Texto '' '#D3DAE0'; $x.Text = (Read-Doc $n) -replace '(?m)^ +' -replace '(?<=\S)\r?\n(?=\S)', ' '; $x.LineHeight = 21; & $por $x; return }
        if ($n -ne 'TERMOS.md' -and $Idioma -notlike 'pt*') { $x = Novo-Texto 'Este texto só existe em português por enquanto.' $Cor.muda; $x.Margin = '0,0,0,10'; & $por $x }
        $linhas = (Read-Doc $n) -split '\r?\n'; $cru = $false
        for ($k = 0; $k -lt $linhas.Count; $k++) {
            $l = $linhas[$k]; if ($l.StartsWith('```')) { $cru = -not $cru; continue }; if (-not $l.Trim() -or (-not $cru -and ($l -match '^\|[-| :]+$' -or "$($linhas[$k + 1])" -match '^\|[-| :]+$'))) { continue }   # tabela: some o titulo das colunas
            if ($cru) { $x = Novo-Texto '' '#93A0AB'; $x.Text = $l; $x.FontSize = 13; & $por $x; continue }
            $l = $l -replace '\[([^\]]+)\]\([^)]+\)', '$1'
            if ($l.StartsWith('# ')) { $x = Novo-Texto $l.Substring(2) '#E8ECEF' 'SemiBold'; $x.FontSize = 26; $x.LineHeight = 34; $x.Margin = '0,0,0,4' }
            elseif ($l -match '^##+ (.+)') { $x = Novo-Texto $Matches[1] '#7FB8E6' 'SemiBold'; $x.FontSize = 16; $x.LineHeight = 24; $x.Margin = '0,20,0,6' }
            elseif ($l.StartsWith('- ')) { $x = Novo-Texto '' '#D3DAE0'; & $rico $x "$([char]0x2022)  $(T $l.Substring(2))"; $x.Margin = '14,0,0,6' }
            elseif ($l.StartsWith('|')) { $c = @($l.Trim('|', ' ') -split '\s*\|\s*'); $x = Novo-Texto '' '#D3DAE0'; & $rico $x "**$($c[0] -replace '\*\*')**`n$($c[1..$c.Count] -join "`n")"; $x.Margin = '14,0,0,10' }
            else { $x = Novo-Texto '' '#D3DAE0'; & $rico $x (T ($l -replace '^> ')); $x.Margin = '0,0,0,8' }
            & $por $x
        }
    }
    & $abrir $nome; $null = $w.ShowDialog()
}
$ui.BtSobre.Add_Click({
        $w = Nova-Janela 'sobre'; $w.MaxHeight = [math]::Min($w.MaxHeight, [Windows.SystemParameters]::WorkArea.Height); $w.FindName('Logo').Source = Get-Logo; $w.FindName('BtGit').Add_Click({ Abrir-Site $Redes.GitHub }); $w.FindName('BtTermos').Add_Click({ Mostrar-Doc 'TERMOS.md' }); $w.FindName('BtDocs').Add_Click({ Mostrar-Doc 'PRIVACY.md' })
        $abrirSelo = { param($id) if ($id -eq 'novidades') { Clicar $ui.BtNovidades } else { Abrir-Guias $id } }
        foreach ($s1 in @("Versão $Versao", $Cor.ok, 'novidades'), @($(if ($S.Ajustes) { 'Modo de teste' } else { 'Só leitura' }), $(if ($S.Ajustes) { $Cor.muda } else { $Cor.ok }), 'leitura'), @('Sem telemetria', $Cor.ok, 'dados'), @('GPL-3.0', '#7FB8E6', 'licenca')) {
            $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = T $s1[0]; $b.FontSize = 13; $b.Padding = '12,4'; $b.Margin = '0,0,8,6'; $b.Foreground = $s1[1]; $b.Background = $s1[1] -replace '^#', '#24'; $b.ToolTip = T 'Clique para saber o que é'; $b.Tag = $s1[2]; $b.Add_Click({ param($quem) & $abrirSelo $quem.Tag }); $null = $w.FindName('Selos').Children.Add($b) }
        foreach ($i in @(0xE72E, 'Seus dados ficam com você', 'Sem cadastro e sem senha. O relatório só fica público se você publicar.', 'dados'), @(0xE943, 'Código aberto', 'Escrito em PowerShell. Qualquer pessoa pode ler, conferir e melhorar.', 'licenca'),
            @(0xEA18, 'Por que pede administrador?', 'Porque o Windows só deixa ler a BIOS assim.', 'admin'), @(0xE774, 'Quando usa a internet', 'Para avisar de versão nova, se você deixar, e quando você pede para abrir uma página ou baixar algo.', 'dados'),
            @(0xE7BA, 'Sem garantia', 'A leitura pode ter erro. Confira no manual da placa antes de mudar a BIOS.'), @(0xE716, 'Projeto independente', 'Sem vínculo com as marcas citadas.')) { $cc = Novo-Cartao $i[0] $i[1] $i[2]; if ($i.Count -gt 3) { $x = Novo-Texto '' ; $x.FontSize = 13; $lk = Novo-Link 'saber mais' { param($quem) Abrir-Guias $quem.Tag }; $lk.Tag = $i[3]; $x.Inlines.Add($lk); $x.Margin = '0,4,0,0'; $null = $cc.Child.Children[1].Children.Add($x) }; $null = $w.FindName('Cartoes').Children.Add($cc) }
        $cx = $w.FindName('CxAvisar'); $cx.IsChecked = [bool](Read-Config).avisar; $cx.IsEnabled = -not $Demo; $cx.Add_Click({ Save-Config 'avisar' ([bool]$cx.IsChecked) })
        $null = $w.ShowDialog()
    })
# Para onde leva o botao de cada versao, em Novidades: um item do menu, pelo nome dele, ou um destes. Funciona mesmo com o item escondido do menu.
$IrPara = @{
    idioma = 'Idioma', { Clicar $ui.BtIdioma }
    telinhas = 'Criador de telinhas', { Abrir-Telinhas }; driver = 'Falta algum driver?', { Executar { Abrir-Resolvedor 'driver' } }; tela = 'Meu monitor usa a frequência máxima?', { Executar { Abrir-Resolvedor 'tela' } }
    guia_visor = 'Visor do water cooler e telinhas', { Abrir-Guias 'visor' }; organizar = 'Organizar cartões', { Abrir-Organizar $true }
}
function Get-Destino([string]$id) { if ($IrPara[$id]) { @{ Nome = T $IrPara[$id][0]; Ao = $IrPara[$id][1] } } elseif ($ui[$id]) { $n = "$($ui[$id].Content)"; if ($ui[$id].Content -isnot [string]) { $n = [Windows.Automation.AutomationProperties]::GetName($ui[$id]) }; if ($n) { @{ Nome = $n; Botao = $ui[$id] } } } }
# Abre depois que a janela de Novidades fechou: ela prende o resto do programa.
function Ir-Para($destino) { $S.Destino = $destino; $null = $Win.Dispatcher.BeginInvoke([Windows.Threading.DispatcherPriority]::ApplicationIdle, [Action]{ $d = $S.Destino; $S.Destino = $null; if (-not $d) { return }; if ($d.Botao) { Clicar $d.Botao } else { & $d.Ao } }) }
# Ponto verde no menu enquanto houver versao sem ler.
$S.NaoLidas = @()
function Marcar-Novidades { $n = $S.NaoLidas.Count; $ui.BtNovidades.Uid = if ($n) { 'novo' } else { '' }; [Windows.Automation.AutomationProperties]::SetHelpText($ui.BtNovidades, $(if ($n) { T "Versões não lidas: $n" } else { '' })) }
function Iniciar-Novidades {
    $c = Read-Config; $v = @((Read-Texto 'novidades.json' | ConvertFrom-Json).versao); $S.NaoLidas = @(Get-NaoLidas $v "$($c.novidades_ate)" "$($c.novidades_faltam)" ([bool]$S.Novo))
    if ("$($c.novidades_ate)" -ne $v[0]) { $S.Atualizou = -not $S.Novo; Save-Config 'novidades_ate' $v[0]; Save-Config 'novidades_faltam' ($S.NaoLidas -join ',') }; Marcar-Novidades
}
function Ler-Novidade([string[]]$quais) { if (-not ($S.NaoLidas | Where-Object { $_ -in $quais })) { return }; $S.NaoLidas = @($S.NaoLidas | Where-Object { $_ -notin $quais }); if (-not $Demo) { Save-Config 'novidades_faltam' ($S.NaoLidas -join ',') }; Marcar-Novidades }
$ui.BtNovidades.Add_Click({
        $w = Nova-Janela 'novidades'; $lista = $w.FindName('Versoes'); $pag = $w.FindName('PaginaNota'); $notas = Read-Texto 'novidades.json' | ConvertFrom-Json; $eAtual = { param($v) $Versao.StartsWith("$($v.versao) ") }
        $Secoes = [ordered]@{ novo = 'Novo', $Cor.ok; melhorado = 'Melhorado', $Cor.info; corrigido = 'Corrigido', $Cor.muda }
        $pintarLidas = { foreach ($b in $lista.Children) { $falta = $b.Tag -in $S.NaoLidas; $x = $b.Content.Children[0]; $x.Text = "$(if ($falta) { "$([char]0x25CF)  " })$($b.Resources['nome'])"; $x.Foreground = if ($falta) { $Cor.ok } else { '#E8ECEF' }; [Windows.Automation.AutomationProperties]::SetName($b, "$($b.Resources['nome']). $($b.Content.Children[1].Text)$(if ($falta) { ". $(T 'não lida')" })") }; $w.FindName('BtLidas').Visibility = if ($S.NaoLidas) { 'Visible' } else { 'Collapsed' } }
        $mostrarNota = { param($v)
            Ler-Novidade $v.versao; & $pintarLidas
            $pag.Children.Clear(); $w.FindName('Rolagem').ScrollToTop(); $por = { param($x) $null = $pag.Children.Add($x) }
            foreach ($b in $lista.Children) { $eu = $b.Tag -eq $v.versao; if ($eu) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') } else { $b.BorderBrush = 'Transparent' } }
            $x = Novo-Texto "Notas da versão $($v.versao)" '#7FB8E6' 'SemiBold'; $x.FontSize = 13; & $por $x
            $x = Novo-Texto $v.titulo '#E8ECEF' 'SemiBold'; $x.FontSize = 28; $x.LineHeight = 36; $x.Margin = '0,4,0,2'; & $por $x
            $x = Novo-Texto '' '#93A0AB'; $x.Text = Format-DataLonga $v.data; $x.FontSize = 13; & $por $x
            if ($v.resumo) { $x = Novo-Texto $v.resumo '#D5DBE0'; $x.FontSize = 16; $x.LineHeight = 25; $x.Margin = '0,14,0,0'; & $por $x }
            foreach ($k in $Secoes.Keys) {
                if (-not $v.$k) { continue }
                $l = New-Object Windows.Controls.Border; $l.Height = 1; $l.Background = '#2C343D'; $l.Margin = '0,22,0,18'; & $por $l
                $x = Novo-Texto $Secoes[$k][0] $Secoes[$k][1] 'SemiBold'; $x.FontSize = 16; $x.Margin = '0,0,0,10'; & $por $x
                foreach ($i in $v.$k) {
                    $tx = T $i; if ($k -eq 'corrigido') { $tx = $tx -replace '^[^:]{1,14}: ', ''; $tx = $tx.Substring(0, 1).ToUpper() + $tx.Substring(1) }   # as antigas trazem "Corrigido:" no texto
                    $d = New-Object Windows.Controls.DockPanel; $d.Margin = '0,0,0,10'; $m = Novo-Texto '' $Secoes[$k][1] 'SemiBold'; $m.Text = [string][char]0x2022; $m.Width = 20; $x = Novo-Texto '' '#D5DBE0'; $x.Text = $tx; $x.LineHeight = 23; $null = $d.Children.Add($m); $null = $d.Children.Add($x); & $por $d
                }
            }
            $wp = New-Object Windows.Controls.WrapPanel; $wp.Margin = '0,14,0,0'
            foreach ($id in $v.abre) { if (-not ($de = Get-Destino $id)) { continue }; $b = New-Object Windows.Controls.Button; if ($wp.Children.Count) { $b.Style = $Win.Resources['Neutro'] }; $b.Content = T "Abrir: $($de.Nome)"; $b.Margin = '0,0,8,8'; $b.Tag = $de; $b.Add_Click({ param($quem) Ir-Para $quem.Tag; $w.Close() }); $null = $wp.Children.Add($b) }
            if ($wp.Children.Count) { & $por $wp }
        }
        foreach ($v in $notas) {
            $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.HorizontalContentAlignment = 'Left'; $b.Padding = '12,8'; $b.Margin = '0,0,0,6'; $b.Tag = $v.versao; $sp = New-Object Windows.Controls.StackPanel; $b.Content = $sp
            $x = Novo-Texto '' '#E8ECEF' 'SemiBold'; $b.Resources['nome'] = "$($v.versao)  $(T $v.titulo)"; $x.TextWrapping = 'NoWrap'; $x.TextTrimming = 'CharacterEllipsis'; $x.MaxWidth = 220; $null = $sp.Children.Add($x); $b.ToolTip = T $v.titulo
            $dt = Format-DataLonga $v.data; $y = Novo-Texto $(if (& $eAtual $v) { "$dt, versão atual" } else { ' ' }) $(if (& $eAtual $v) { $Cor.info } else { '#93A0AB' }); if (-not (& $eAtual $v)) { $y.Text = $dt }; $y.FontSize = 12; $y.LineHeight = 17; $null = $sp.Children.Add($y)
            $b.Add_Click({ param($quem) & $mostrarNota ($notas | Where-Object versao -eq $quem.Tag) }); $null = $lista.Children.Add($b)
        }
        $w.FindName('BtLidas').Add_Click({ Ler-Novidade $S.NaoLidas; & $pintarLidas }); & $mostrarNota $notas[0]
        $null = $w.ShowDialog()
    })
# Os sites das fabricantes recusam consulta por programa: quem confere se abriu a placa certa e a pessoa.
function Procurar-Bios {
    $d = $S.Diag; $g = Get-PaginaBios $d.Id $S.Nativo.Pagina $d.Cpu
    if (-not $g) { Avisar "O modelo que o Windows informa é: $($d.Id[1]).`n`nPlacas sem marca conhecida costumam não ter site oficial. O caminho mais seguro é pedir a BIOS a quem vendeu a placa, com uma foto do modelo impresso nela.`n`nNão use arquivo de outro modelo, mesmo parecido: a placa pode não ligar mais." 'Warning' -Titulo 'Não achei o site oficial desta placa'; return }
    if ($d.Rev.Nivel -eq 'conflito') { Avisar "A revisão foi alterada para $($d.Rev.Numero), mas a BIOS instalada é da $($d.Rev.DaBios). Uma das duas está errada.`n`nAntes de procurar BIOS, confira o número impresso na placa. O arquivo da revisão errada pode deixar a placa sem ligar." 'Warning' }
    # quem separa BIOS por revisao so abre depois de a pessoa responder
    if (($d.Rev.Alerta -or ($g.Exata -and $d.Rev.Nivel -notin 'certa', 'ausente')) -and -not (Confirmar-Revisao)) { Avisar "Sem ter certeza da revisão, não vou abrir a página de uma revisão específica.`n`nBIOS da revisão errada pode deixar a placa sem ligar." 'Warning'; return }
    if ($d.Rev.Nivel -eq 'conflito') { return }   # Avisar-Conflito ja disse o que fazer
    $certo = $g.Exata -and $d.Rev.Nivel -eq 'certa'; $rv = if ($d.Rev.Nivel -in 'certa', 'informada') { $d.Rev.Numero }; $m = Get-PaginaBios $d.Id '' $d.Cpu $rv; $busca = $m.Busca
    $url = if ($certo) { $g.Url } elseif ($m.Montada) { $m.Url } else { $busca }; if (-not $url) { return }
    $onde = if ($url -ne $busca) { "Vou abrir a página oficial desta placa:`n$([Uri]::UnescapeDataString($url) -replace '^https://(www\.)?')" } else { "Vou abrir uma busca no Google só dentro do site oficial, $($g.Site). Entre no resultado que tiver o seu modelo inteiro." }
    if (-not (Confirmar "$onde`n`nConfira se a página mostra:`n- Modelo: $($g.Modelo)$(if ($rv) { "`n- Revisão: $rv" })`n`nSua BIOS: $($d.Bios). Se está tudo funcionando, atualizar não é obrigatório.`n`nSe for atualizar:`n- Use só o arquivo do modelo e da revisão exatos.`n- Não faça com risco de faltar energia.`n- Tenha a chave de recuperação do BitLocker, se ele estiver ligado.`n- As opções da BIOS podem voltar ao padrão, e esta placa vai precisar de um mapa novo para ser lida por completo." 'Abrir página oficial' 'Cancelar')) { return }
    Registrar 'Página de BIOS aberta no navegador.'; Abrir-Site $url
    if ($url -eq $busca -or -not $busca) { return }
    if (-not (Perguntar "Veja no navegador se a página mostra $($g.Modelo)$(if ($rv) { " e revisão $rv" }).`n`nSe for outra placa, ou se deu erro, não baixe nada de lá." 'É a minha placa' 'Não é, buscar no site' -Titulo 'Abriu a placa certa?')) { Registrar 'Busca no site oficial aberta no navegador.'; Abrir-Site $busca }
}
$ui.BtBios.Add_Click({ Executar { Procurar-Bios } })
# --- Pasta e dados da pessoa ---
# Lembra que a pessoa ja viu o aviso nesta pasta, sem escrever o caminho, que tem o nome dela.
function Get-SeloPasta { [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($(if ($NoExe) { $Raiz } else { $Kit }).ToLower()))).Replace('-', '').Substring(0, 8) }
$ui.BtPastaOk.Add_Click({ $ui.AvisoPasta.Visibility = 'Collapsed'; Save-Config 'pasta_vista' (Get-SeloPasta) })
# Passa a usar $nova, levando o que ja existe. Erro = tudo continua como estava.
function Usar-Pasta([string]$nova) {
    $chave = if ($nova -eq $Padrao) { '.' } else { Get-CaminhoCurto $nova }
    if ($nova -eq $Dados) { Save-Config 'dados' $chave; return }
    foreach ($x in $(if ($NoExe) { $Dados } else { $Raiz, $Dados })) { if ($nova -ne $Padrao -and "$nova\".StartsWith("$x\", [StringComparison]::OrdinalIgnoreCase)) { throw 'Escolha um lugar fora da pasta do programa e da pasta usada hoje.' } }
    if (-not (Test-PastaServe $nova)) { throw "Não consigo gravar nesta pasta:`n$nova`n`nEscolha outro lugar." }
    $velha = $Dados
    Move-MeusDados $velha $nova { Save-Config 'dados' $chave; $script:Dados = $nova; $script:ArqLog = "$nova\logs\$(Split-Path $ArqLog -Leaf)" }
    if ($velha -ne $Padrao -and -not (Get-ChildItem -LiteralPath $velha -Force -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $velha -Force -ErrorAction SilentlyContinue }
    if ($S.Pasta) { $S.Pasta = Get-PastaPc; $S.ArqInv = Get-ArquivoInventario }
    Registrar 'A pasta dos arquivos mudou.'
}
# Caminho, botao de escolher e avisos. Serve na apresentacao e na janela da pasta. $est.Pasta = escolha atual.
function Montar-Pasta($onde, $est, [scriptblock]$ao) {
    $onde.Children.Clear()
    $q = New-Object Windows.Controls.Border; $q.Background = '#1D232A'; $q.CornerRadius = 10; $q.Padding = '16,14'; $l = New-Object Windows.Controls.DockPanel; $i = Novo-Icone 0xE838; $i.Margin = '0,0,14,0'; $null = $l.Children.Add($i)
    $sp = New-Object Windows.Controls.StackPanel; $null = $sp.Children.Add((Novo-Texto 'Pasta dos seus arquivos' '#93A0AB'))
    $p = New-Object Windows.Controls.TextBox; $p.Text = Cobrir $est.Pasta; $p.IsReadOnly = $true; $p.TextWrapping = 'Wrap'; $p.FontSize = 15; $p.FontWeight = 'SemiBold'; $p.Background = 'Transparent'; $p.Foreground = '#E8ECEF'; $p.BorderThickness = 0; $p.Margin = '-2,2,0,10'; [Windows.Automation.AutomationProperties]::SetName($p, (T 'Pasta dos seus arquivos')); $null = $sp.Children.Add($p)
    $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = T 'Escolher outro lugar'; $b.HorizontalAlignment = 'Left'; $b.Padding = '14,7'
    $b.Tag = @{ Onde = $onde; Est = $est; Ao = $ao }   # esta funcao ja terminou quando o clique chega
    $b.Add_Click({ param($quem) $x = $quem.Tag
            $g = New-Object Windows.Forms.FolderBrowserDialog; $g.Description = T 'Escolha o lugar. O programa cria ali uma pasta só dele.'; $g.ShowNewFolderButton = $true; if ($x.Est.Pasta) { $g.SelectedPath = Split-Path $x.Est.Pasta }
            if ($g.ShowDialog() -eq 'OK') { $x.Est.Pasta = Get-PastaEscolhida $g.SelectedPath $PastaPropria; Montar-Pasta $x.Onde $x.Est $x.Ao; if ($x.Ao) { & $x.Ao } }
        }); $null = $sp.Children.Add($b); $null = $l.Children.Add($sp); $q.Child = $l; $null = $onde.Children.Add($q)
    $nota = { param($t, $c) $x = Novo-Texto $t $c; $x.FontSize = 13; $x.LineHeight = 19; $x.Margin = '4,10,0,0'; $null = $onde.Children.Add($x) }
    if (Test-PastaNuvem $est.Pasta) { & $nota 'Este lugar é do OneDrive: uma cópia dos arquivos também vai para a sua nuvem. Se não quiser, escolha uma pasta fora dele.' $Cor.muda }
    $pai = $est.Pasta; while ($pai -and -not (Test-Path -LiteralPath $pai)) { $pai = Split-Path $pai }
    if ($pai -and (Test-PastaAberta $pai)) { & $nota 'Outras contas deste PC podem mexer neste lugar. Se você divide o PC, prefira Documentos.' $Cor.muda }
    & $nota 'Cada backup ganha um nome com a data e o motivo, para você achar fácil.' '#93A0AB'
}
# portatil: junto do .exe, para ir e voltar com o pendrive
function Get-PastaSugerida { if ($NoExe -and -not $Instalado) { return $Padrao }; Get-PastaEscolhida ([Environment]::GetFolderPath('MyDocuments')) $PastaPropria }
# -Primeira: quem ja usava o programa escolhe uma vez, e o que existe vai junto.
function Mostrar-Pasta([switch]$Primeira) {
    $w = Nova-Janela 'pasta'; $k = @{}; foreach ($n in 'Titulo', 'Explica', 'Bloco', 'BtAbrir', 'BtFica', 'BtUsar') { $k[$n] = $w.FindName($n) }
    $est = @{ Pasta = $(if ($Primeira) { Get-PastaSugerida } else { $Dados }) }
    $ver = { $k.BtUsar.Visibility = if ($est.Pasta -ne $Dados) { 'Visible' } else { 'Collapsed' }; $k.BtAbrir.Visibility = if ($est.Pasta -eq $Dados) { 'Visible' } else { 'Collapsed' }; $k.BtFica.Content = T $(if ($est.Pasta -ne $Dados) { 'Deixar como está' } else { 'Fechar' }) }
    if ($Primeira) { $k.Titulo.Text = T 'Onde você quer guardar seus arquivos?'; $k.Explica.Text = T 'Agora é você quem escolhe o lugar. O programa cria uma pasta só dele e leva para lá os backups, relatórios e registros que já existem.' }
    $k.BtAbrir.Add_Click({ Abrir-NoExplorador "`"$Dados`"" })
    $k.BtUsar.Add_Click({ $w.Cursor = 'Wait'; try { Usar-Pasta $est.Pasta; $w.DialogResult = $true } catch { Avisar $_.Exception.Message 'Warning' } finally { $w.Cursor = $null } })
    Montar-Pasta $k.Bloco $est $ver; & $ver
    if ($w.ShowDialog()) { Avisar "Seus arquivos agora ficam em:`n$Dados" -Titulo 'Pronto, tudo no lugar' } elseif ($Primeira) { Save-Config 'dados' '.' }
}
# --- Monitor ao vivo. Janela propria: da para deixar aberta e usar o resto. A leitura roda fora da tela, em monitor.cs. ---
$Pontos = 60
$FonteNumero = $Letra
function Novo-Medidor([int]$icone, [string]$titulo, [string]$peca) {
    $c = New-Object Windows.Controls.Border; $c.Background = '#1D232A'; $c.CornerRadius = 12; $c.Padding = '18,16'; $c.Margin = '0,0,10,10'; $sp = New-Object Windows.Controls.DockPanel; $c.Child = $sp
    $cab = New-Object Windows.Controls.DockPanel; $cab.Margin = '0,0,0,12'; $i = Novo-Icone $icone 40; $i.Margin = '0,0,12,0'; $null = $cab.Children.Add($i)
    $v = Novo-Texto '' '#E8ECEF' 'SemiBold'; $v.FontFamily = $FonteNumero; $v.FontSize = 32; $v.LineHeight = 40; $v.Margin = '12,0,0,0'; $v.VerticalAlignment = 'Center'; [Windows.Controls.DockPanel]::SetDock($v, 'Right'); $null = $cab.Children.Add($v)
    $n = New-Object Windows.Controls.StackPanel; $n.VerticalAlignment = 'Center'; $tt = Novo-Texto $titulo '#E8ECEF' 'SemiBold'; $tt.FontSize = 15; $null = $n.Children.Add($tt)
    if ($peca) { $y = Novo-Texto '' '#93A0AB'; $y.Text = $peca; $y.FontSize = 13; $y.LineHeight = 18; $y.TextWrapping = 'NoWrap'; $y.TextTrimming = 'CharacterEllipsis'; $y.ToolTip = $peca; $null = $n.Children.Add($y) }; $null = $cab.Children.Add($n)
    [Windows.Controls.DockPanel]::SetDock($cab, 'Top'); $null = $sp.Children.Add($cab)
    # grafico: linhas em 25, 50 e 75%, e o ultimo minuto preenchido ate embaixo
    $cx = New-Object Windows.Controls.Border; $cx.MinHeight = 48; $cx.Background = '#14181D'; $cx.CornerRadius = 8; $cx.Margin = '0,0,0,10'; $cx.ClipToBounds = $true; $gr = New-Object Windows.Controls.Grid; $cx.Child = $gr
    foreach ($q in 0..3) { $gr.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition)); if ($q -lt 3) { $r = New-Object Windows.Controls.Border; $r.BorderBrush = '#232B33'; $r.BorderThickness = '0,0,0,1'; [Windows.Controls.Grid]::SetRow($r, $q); $null = $gr.Children.Add($r) } }
    $cv = New-Object Windows.Controls.Canvas; [Windows.Controls.Grid]::SetRowSpan($cv, 4)
    $ar = New-Object Windows.Shapes.Polygon; $ar.Opacity = 0.34; $ar.SetResourceReference([Windows.Shapes.Shape]::FillProperty, 'Destaque'); $ar.OpacityMask = New-Object Windows.Media.LinearGradientBrush ([Windows.Media.Colors]::Black), ([Windows.Media.Color]::FromArgb(20, 0, 0, 0)), 90
    $l = New-Object Windows.Shapes.Polyline; $l.StrokeThickness = 2; $l.StrokeLineJoin = 'Round'; $l.SetResourceReference([Windows.Shapes.Shape]::StrokeProperty, 'Destaque'); $pt = New-Object Windows.Shapes.Ellipse; $pt.Width = 8; $pt.Height = 8; $pt.Visibility = 'Hidden'; $pt.SetResourceReference([Windows.Shapes.Shape]::FillProperty, 'Destaque')
    foreach ($q in $ar, $l, $pt) { $null = $cv.Children.Add($q) }; $null = $gr.Children.Add($cv)
    foreach ($q in @('100%', 'Top'), @("$Pontos s", 'Bottom')) { $r = Novo-Texto '' '#7F8C97'; $r.Text = $q[0]; $r.FontSize = 11; $r.LineHeight = 14; $r.Margin = '8,5'; $r.VerticalAlignment = $q[1]; $r.HorizontalAlignment = 'Left'; [Windows.Controls.Grid]::SetRowSpan($r, 4); $null = $gr.Children.Add($r) }
    $x = Novo-Texto ''; $x.LineHeight = 21; $pe = New-Object Windows.Controls.StackPanel; $null = $pe.Children.Add($x); [Windows.Controls.DockPanel]::SetDock($pe, 'Bottom'); $null = $sp.Children.Add($pe); $null = $sp.Children.Add($cx)   # por ultimo: ocupa o resto
    @{ Cartao = $c; Valor = $v; Quadro = $cx; Linha = $l; Area = $ar; Ponto = $pt; Texto = $x; Fila = New-Object 'Collections.Generic.Queue[double]'; Painel = $pe }
}
function Por-Medida($m, [double]$pct, [string]$valor, [string]$texto) {
    $m.Valor.Inlines.Clear(); $n = $valor -replace '%$'; if ($n -eq $valor) { $m.Valor.FontSize = 15 } else { $m.Valor.FontSize = 32 }; $m.Valor.Inlines.Add((New-Object Windows.Documents.Run $n)); if ($n -ne $valor) { $u = New-Object Windows.Documents.Run '%'; $u.FontSize = 18; $u.Foreground = '#93A0AB'; $m.Valor.Inlines.Add($u) }
    $m.Texto.Inlines.Clear(); foreach ($p in [regex]::Split($texto, '(\d+(?:[.,]\d+)?)')) { if (-not $p) { continue }; $r = New-Object Windows.Documents.Run $p; if ($p -match '^\d') { $r.FontFamily = $FonteNumero; $r.Foreground = '#E8ECEF' }; $m.Texto.Inlines.Add($r) }
    if ($pct -lt 0) { return }
    $m.Fila.Enqueue([math]::Min(100, $pct)); while ($m.Fila.Count -gt $Pontos) { $null = $m.Fila.Dequeue() }
    $pts = New-Object Windows.Media.PointCollection; $lar = $m.Quadro.ActualWidth; $passo = ($lar - 6) / ($Pontos - 1); $alt = $m.Quadro.ActualHeight; $i = $Pontos - $m.Fila.Count; foreach ($p in $m.Fila) { $pts.Add((New-Object Windows.Point ($i * $passo), (5 + ($alt - 10) * (1 - $p / 100)))); $i++ }; $m.Linha.Points = $pts
    $fim = $pts[$pts.Count - 1]; $ar = $pts.Clone(); $ar.Add((New-Object Windows.Point $fim.X, $alt)); $ar.Add((New-Object Windows.Point $pts[0].X, $alt)); $m.Area.Points = $ar
    [Windows.Controls.Canvas]::SetLeft($m.Ponto, $fim.X - 4); [Windows.Controls.Canvas]::SetTop($m.Ponto, $fim.Y - 4); $m.Ponto.Visibility = 'Visible'
}
# Um quadrinho por nucleo fisico, com uma barra por thread. Em processador hibrido, P = desempenho e E = eficiencia.
function Montar-Nucleos($k, $a) {
    $k.Barras.Children.Clear(); $k.Celulas = @(); $cl = @($a.ClasseDe | Select-Object -Unique); $k.Hibrido = $cl.Count -gt 1; $alta = ($cl | Measure-Object -Maximum).Maximum; $conta = @{ P = 0; E = 0 }
    foreach ($g in @(0..($a.Nucleos.Count - 1) | Group-Object { $a.NucleoDe[$_] } | Sort-Object { [int]$_.Name })) {
        $th = @($g.Group); $tipo = if (-not $k.Hibrido) { '' } elseif ($a.ClasseDe[$th[0]] -eq $alta) { 'P' } else { 'E' }; $nome = if ($tipo) { $conta[$tipo]++; "$tipo$($conta[$tipo])" } else { "$($k.Celulas.Count + 1)" }
        $q = New-Object Windows.Controls.Border; $q.Background = '#14181D'; $q.CornerRadius = 8; $q.Padding = '10,7,10,8'; $q.Margin = '0,0,6,6'; $sp = New-Object Windows.Controls.StackPanel; $q.Child = $sp
        $cab = New-Object Windows.Controls.DockPanel; $r = Novo-Texto '' '#93A0AB'; $r.Text = $nome; $r.FontSize = 12; $r.LineHeight = 20; $p = Novo-Texto '' '#E8ECEF' 'SemiBold'; $p.FontFamily = $FonteNumero; $p.FontSize = 15; $p.LineHeight = 20; $p.TextWrapping = 'NoWrap'; $p.HorizontalAlignment = 'Right'; $null = $cab.Children.Add($r); $null = $cab.Children.Add($p); $null = $sp.Children.Add($cab)
        $bs = @(foreach ($i in $th) {
                $t = New-Object Windows.Controls.Grid; $t.Height = 5; $t.Margin = '0,4,0,0'; $t.Background = '#262E36'; foreach ($z in 0, 1) { $t.ColumnDefinitions.Add((New-Object Windows.Controls.ColumnDefinition)) }
                $b = New-Object Windows.Controls.Border; $b.CornerRadius = 2; $b.SetResourceReference([Windows.Controls.Border]::BackgroundProperty, 'Destaque'); $null = $t.Children.Add($b); $null = $sp.Children.Add($t); $t })
        $gh = Novo-Texto '' '#93A0AB'; $gh.FontSize = 12; $gh.LineHeight = 16; $gh.TextWrapping = 'NoWrap'; $gh.Margin = '0,6,0,0'; $null = $sp.Children.Add($gh)
        $k.Celulas += @{ Threads = $th; Pct = $p; Barras = $bs; Ghz = $gh; Nome = $nome }; $null = $k.Barras.Children.Add($q)
    }
}
function Mostrar-Nucleos($k, $a) {
    if (-not $a.Nucleos.Count) { return }; if (@($k.Celulas | ForEach-Object { $_.Threads }).Count -ne $a.Nucleos.Count) { Montar-Nucleos $k $a }
    $n = $k.Celulas.Count; $cabe = [math]::Max(1, [math]::Floor($k.Barras.ActualWidth / 92)); $k.Barras.Columns = [math]::Ceiling($n / [math]::Ceiling($n / $cabe))   # linhas parelhas
    foreach ($c in $k.Celulas) {
        $u = [math]::Round(($c.Threads | ForEach-Object { $a.Nucleos[$_] } | Measure-Object -Average).Average); $f = ($c.Threads | ForEach-Object { $a.MhzNucleo[$_] } | Measure-Object -Maximum).Maximum
        $c.Pct.Text = "$u%"; $c.Ghz.Text = if ($f -gt 0) { "$(($f / 1000).ToString('0.00', [Globalization.CultureInfo]::CurrentCulture)) GHz" } else { '' }
        for ($i = 0; $i -lt $c.Threads.Count; $i++) { $v = $a.Nucleos[$c.Threads[$i]]; $t = $c.Barras[$i]; $t.ColumnDefinitions[0].Width = New-Object Windows.GridLength $v, 'Star'; $t.ColumnDefinitions[1].Width = New-Object Windows.GridLength (100 - $v), 'Star'; $t.ToolTip = T "Thread $($c.Threads[$i] + 1): $([math]::Round($v))%" }
    }
}
function Format-Rede([double]$b) { if ($b -lt 0) { '?' } elseif ($b -ge 1MB) { "$([math]::Round($b / 1MB, 1).ToString([Globalization.CultureInfo]::CurrentCulture)) MB/$([char]0x2060)s" } else { "$([math]::Round($b / 1KB)) KB/$([char]0x2060)s" } }   # 2060: nao deixa a linha quebrar na barra
function Mostrar-Medidas {
    $a = [Tuner.Monitor]::Ultima; $k = $S.Mon; if (-not $a -or $a -eq $k.Vista) { if ([Tuner.Monitor]::Erro) { $k.Aviso.Text = T 'O Windows não entregou as medidas neste PC.' }; return }; $k.Vista = $a
    $nd = T 'sem leitura'
    Mostrar-Nucleos $k $a; $nn = $k.Celulas.Count; if ($a.CpuTemp -gt $k.MaxCpu) { if (-not $k.MaxCpu) { $k.Aviso.Text = T 'Atualiza a cada segundo e não guarda nada. A temperatura do processador vem da própria placa-mãe, sem driver.' }; $k.MaxCpu = $a.CpuTemp }
    Por-Medida $k.Cpu $a.Cpu $(if ($a.Cpu -lt 0) { $nd } else { "$([math]::Round($a.Cpu))%" }) (@($(if ($a.Mhz -gt 0) { T "Velocidade agora: $([math]::Round($a.Mhz)) MHz" }), $(if ($nn) { T "Núcleos: $nn. Threads: $($a.Nucleos.Count)." }), $(if ($k.Hibrido) { T 'P: desempenho. E: eficiência.' }), $(if ($a.CpuTemp -gt 0) { T "Temperatura: $([math]::Round($a.CpuTemp)) °C, máxima $([math]::Round($k.MaxCpu)) °C" } else { T 'Temperatura: o Windows não informa' }) | Where-Object { $_ }) -join '     ')
    if ($a.GpuTemp -gt $k.Max) { $k.Max = $a.GpuTemp }
    Por-Medida $k.Gpu $a.Gpu $(if ($a.Gpu -lt 0) { $nd } else { "$([math]::Round($a.Gpu))%" }) (T "$(if ($a.GpuTemp -gt 0) { "Temperatura: $([math]::Round($a.GpuTemp)) °C, máxima $([math]::Round($k.Max)) °C" } else { 'Temperatura: o driver não informa' })$(if ($a.VramTotal -gt 0 -and $a.VramUso -ge 0) { "`nMemória de vídeo: $(Format-Gb $a.VramUso) de $(Format-Gb $a.VramTotal) GB" })$(if ($a.GpuFan -gt 0) { "`nVentoinha: $([math]::Round($a.GpuFan)) RPM" })")
    $pm = if ($a.MemTotal) { 100 * $a.MemUso / $a.MemTotal } else { -1 }
    Por-Medida $k.Mem $pm $(if ($pm -lt 0) { $nd } else { "$([math]::Round($pm))%" }) (T "Em uso: $(Format-Gb $a.MemUso) de $(Format-Gb $a.MemTotal) GB`nLivre: $(Format-Gb ($a.MemTotal - $a.MemUso)) GB")
    Por-Medida $k.Disco $a.DiscoUso $(if ($a.DiscoUso -lt 0) { $nd } else { "$([math]::Round($a.DiscoUso))%" }) (T "Internet e rede: recebe $(Format-Rede $a.Baixa), envia $(Format-Rede $a.Sobe)")
}
function Abrir-Monitor {
    if ($S.Mon) {   # ja aberto: uma janela que abriu depois dele pode ter travado os cliques
        $j = $S.Mon.Janela; $null = [Tuner.Barra]::EnableWindow((New-Object Windows.Interop.WindowInteropHelper $j).Handle, $true); if ($j.WindowState -eq 'Minimized') { $j.WindowState = 'Normal' }; $null = $j.Activate(); return
    }
    Carregar-Motor
    $w = Nova-Janela 'monitor' -Solta; $k = @{ Janela = $w; Max = 0; MaxCpu = 0; Vista = $null; Aviso = $w.FindName('Aviso'); Cpu = Novo-Medidor 0xE9D9 'Processador' "$($S.Diag.Cpu)".Trim(); Gpu = Novo-Medidor 0xE7F4 'Placa de vídeo' "$($S.Diag.Gpu)".Trim(); Mem = Novo-Medidor 0xE945 'Memória'; Disco = Novo-Medidor 0xEDA2 'Discos e rede' (T 'Atividade dos discos'); Celulas = @(); Hibrido = $false }
    $k.Barras = New-Object Windows.Controls.Primitives.UniformGrid; $k.Barras.Margin = '0,10,-6,-6'; $null = $k.Cpu.Painel.Children.Add($k.Barras)
    foreach ($m in $k.Cpu, $k.Gpu, $k.Mem, $k.Disco) { $m.Valor.Text = '...'; $null = $w.FindName($(if ($m -eq $k.Cpu) { 'Principal' } else { 'Medidores' })).Children.Add($m.Cartao) }
    # telinha em pe: um cartao embaixo do outro. Telinha baixa: sem os quadros dos nucleos, para sobrar grafico
    $w.Add_SizeChanged({ param($quem) $pe = $quem.ActualWidth -lt 700; $quem.FindName('Medidores').Columns = if ($pe) { 1 } else { 3 }; $quem.FindName('Linha2').Height = New-Object Windows.GridLength $(if ($pe) { 1.9 } else { 1 }), 'Star'; if ($S.Mon) { $S.Mon.Barras.Visibility = if ($quem.ActualHeight -lt 560) { 'Collapsed' } else { 'Visible' } } })
    $S.Mon = $k; $k.Relogio = New-Object Windows.Threading.DispatcherTimer; $k.Relogio.Interval = [TimeSpan]::FromMilliseconds(500); $k.Relogio.Add_Tick({ if ($S.Mon) { Mostrar-Medidas } })
    $w.FindName('CxCima').Add_Click({ param($quem) $S.Mon.Janela.Topmost = [bool]$quem.IsChecked })
    # telinha: sem moldura, ocupando outra tela. Vale para monitor extra e para painel que o Windows trata como monitor
    $w.FindName('BtTelinha').Add_Click({ $j = $S.Mon.Janela
            if ($j.WindowStyle -eq 'None') { $j.WindowState = 'Normal'; $j.WindowStyle = 'SingleBorderWindow'; $j.ResizeMode = 'CanResize'; $j.Left, $j.Top, $j.Width, $j.Height = $S.Mon.Antes; $S.Mon.Aviso.Visibility = 'Visible'; return }
            $S.Mon.Antes = $j.Left, $j.Top, $j.Width, $j.Height; $t = @([Windows.Forms.Screen]::AllScreens | Where-Object { -not $_.Primary } | Sort-Object { $_.Bounds.Width * $_.Bounds.Height })[0]
            if (-not $t -and (Get-Visor).Tem) { Abrir-Telinhas; return }
            if (-not $t) { if (Perguntar "Só encontrei uma tela.`n`nO Monitor só ocupa uma telinha que aparece no Windows como monitor. No Lian Li, isso se chama modo de tela secundária, no L-Connect.`n`nSe o visor do seu water cooler tem um programa próprio, o guia mostra como trocar o fundo e traz vídeos prontos." 'Abrir o guia' 'Fechar') { Abrir-Guias 'visor' }; return }
            $f = [Windows.PresentationSource]::FromVisual($j).CompositionTarget.TransformFromDevice.M11; $j.WindowState = 'Normal'; $j.WindowStyle = 'None'; $j.ResizeMode = 'NoResize'; $j.MinWidth = 0; $j.MinHeight = 0; $S.Mon.Aviso.Visibility = 'Collapsed'
            $j.Left = $t.Bounds.Left * $f; $j.Top = $t.Bounds.Top * $f; $j.Width = $t.Bounds.Width * $f; $j.Height = $t.Bounds.Height * $f })
    $w.Add_KeyDown({ if ($_.Key -eq 'Escape' -and $S.Mon.Janela.WindowStyle -eq 'None') { Clicar $S.Mon.Janela.FindName('BtTelinha') } })
    $w.Add_Closed({ if ($S.Mon) { $S.Mon.Relogio.Stop(); $S.Mon = $null; Soltar-Leitura } })
    [Tuner.Monitor]::Iniciar(); $k.Relogio.Start(); $w.Show()
}
# --- Criador de telinhas para o visor do water cooler. Quem desenha e envia e telinha.cs, em uma linha propria; aqui fica so a janela. ---
function Carregar-Motor { Add-Motor; $script:SensorCpu = if ($S.Diag.Id) { Get-SensorCpu $S.Diag.Id } else { -1 }; [Tuner.Monitor]::Sensor = $SensorCpu }
function Test-NoVisor { [Tuner.Telinha]::NoVisor }
function Test-Telinha { ('Tuner.Telinha' -as [type]) -and [Tuner.Telinha]::Rodando }
function Soltar-Leitura { if (-not $S.Mon -and -not (Test-Telinha)) { [Tuner.Monitor]::Parar() } }   # o monitor e a telinha dividem a mesma leitura
$CoresPeca = '#FFFFFF', '#00E5FF', '#1E90FF', '#B026FF', '#FF1493', '#FF1E1E', '#FF7A00', '#FFE600', '#39FF14', '#E8ECEF', '#78E1FF', '#5AA0FF', '#B078FF', '#FF6FB5', '#FF5A5A', '#FF9A3D', '#F2B84B', '#5FE6AA', '#969FCD'; $CoresFundo = '#221854', '#0E2A3A', '#0F3324', '#3A0E1E', '#3A2A0A', '#2A2F38', '#000000'
$AvisoVisor = @{ ocupado = 'Outro programa está usando o visor. Feche o programa da fabricante, inclusive no ícone perto do relógio, e tente de novo.'; mudo = 'O visor não respondeu como esperado, então não enviei nada.'; caiu = 'A conexão com o visor caiu. Confira o cabo USB e tente de novo.'; outro = 'O programa da fabricante abriu, então deixei o visor com ele.' }
function Ler-CenaMotor { $k = $S.Tel; $c = $k.Cena; [pscustomobject]@{ Id = $k.Id; Nome = $k.Nome; Cor = $c.Cor; Arquivo = $(if ($c.Arquivo) { Split-Path $c.Arquivo -Leaf } else { '' }); Escuro = $c.Escuro; Vel = $c.Vel; Zoom = $c.Zoom; PX = $c.PX; PY = $c.PY; Contorno = $c.Contorno; Pecas = @($c.Pecas | Select-Object $PropsPeca) } }
function Salvar-Telinha { $k = $S.Tel; if (-not $k -or -not $k.Suja) { return }; $k.Suja = $null; if ($Demo -or $S.SemRastro) { return }; try { Save-Telinha $Dados (Ler-CenaMotor) } catch { Registrar "Não consegui salvar a telinha: $($_.Exception.Message)" } }
# Modelo nao muda: a primeira alteracao cria uma copia da pessoa.
function Mudar-Telinha {
    $k = $S.Tel; if ($k.Id -like '*`**') { $n = 1; $ja = @(Get-Telinhas $Dados | ForEach-Object Nome); while ("$(T 'Minha telinha') $n" -in $ja) { $n++ }; $k.Id = [guid]::NewGuid().ToString('N').Substring(0, 12); $k.Nome = "$(T 'Minha telinha') $n"; $k.Suja = Get-Date; Salvar-Telinha; if (-not $Demo) { Save-Config 'telinha' $k.Id }; Mostrar-Telinhas }
    $k.Suja = Get-Date; $k.Passo = Get-Date
}
# Desfazer e refazer: um retrato da telinha a cada pausa na edicao. Arrastar uma barra conta como um passo so. O nome da telinha fica de fora.
$MaxPassos = 60
function Get-RetratoTelinha { Ler-CenaMotor | Select-Object * -ExcludeProperty Id, Nome | ConvertTo-Json -Depth 4 -Compress }
function Guardar-Passo {
    $k = $S.Tel; $k.Passo = $null; $r = Get-RetratoTelinha; if ($r -ceq $k.Hist[$k.Pos]) { return }
    $k.Hist = @($k.Hist[0..$k.Pos]) + $r; if ($k.Hist.Count -gt $MaxPassos) { $k.Hist = @($k.Hist[($k.Hist.Count - $MaxPassos)..($k.Hist.Count - 1)]) }; $k.Pos = $k.Hist.Count - 1; Marcar-Passos
}
function Marcar-Passos { $k = $S.Tel; $k.BtDesfazer.IsEnabled = $k.Pos -gt 0; $k.BtRefazer.IsEnabled = $k.Pos -lt $k.Hist.Count - 1 }
function Andar-Passo([int]$para) {
    $k = $S.Tel; if ($k.Pega) { return }; if ($k.Passo) { Guardar-Passo }; $n = $k.Pos + $para; if ($n -lt 0 -or $n -ge $k.Hist.Count) { return }
    $antes = @($k.Cena.Pecas); $qual = [Array]::IndexOf($antes, $k.Sel); $k.Pos = $n; $k.Cena = Novo-CenaMotor (ConvertTo-Telinha ($k.Hist[$n] | ConvertFrom-Json) $k.Id)
    for ($i = 0; $i -lt $k.Cena.Pecas.Count -and $i -lt $antes.Count; $i++) { if ($k.Cena.Pecas[$i].Tipo -eq $antes[$i].Tipo) { $k.Cena.Pecas[$i].Fase = $antes[$i].Fase; $k.Cena.Pecas[$i].Area = $antes[$i].Area } }   # a animacao continua de onde estava
    [Tuner.Telinha]::Atual = $k.Cena; $k.Sel = if ($qual -ge 0 -and $qual -lt $k.Cena.Pecas.Count) { $k.Cena.Pecas[$qual] } else { 'fundo' }; $k.Suja = Get-Date; Marcar-Passos; Mostrar-Pecas
}
function Escolher-Telinha($t) { $k = $S.Tel; Salvar-Telinha; $k.Id = $t.Id; $k.Nome = $t.Nome; $k.Cena = Novo-CenaMotor $t; [Tuner.Telinha]::Atual = $k.Cena; $k.Sel = 'fundo'; $k.Passo = $null; $k.Hist = @(Get-RetratoTelinha); $k.Pos = 0; Marcar-Passos; if (-not $Demo) { Save-Config 'telinha' $t.Id }; Mostrar-Telinhas; Mostrar-Pecas }
function Novo-BotaoTelinha([string]$texto, [bool]$aqui, [scriptblock]$ao, $marca, [switch]$Cru) {
    $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = if ($Cru) { $texto } else { T $texto }; $b.Padding = '12,7'; $b.Margin = '0,0,6,6'; $b.Tag = $marca; if ($aqui) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') } else { $b.BorderBrush = 'Transparent' }
    [Windows.Automation.AutomationProperties]::SetName($b, "$($b.Content)$(if ($aqui) { " ($(T 'escolhido'))" })"); $b.Add_Click($ao); $b
}
function Mostrar-Telinhas {
    $k = $S.Tel; $l = $k.Lista; $l.Children.Clear(); foreach ($t in Get-Telinhas $Dados) { $meu = $t.Id -notlike '*`**'; $null = $l.Children.Add((Novo-BotaoTelinha $(if ($t.Id -eq $k.Id) { $k.Nome } else { $t.Nome }) ($t.Id -eq $k.Id) { param($quem) Escolher-Telinha $quem.Tag } $t -Cru:$meu)) }
    $meu = $k.Id -notlike '*`**'; $k.Minha.Visibility = if ($meu) { 'Visible' } else { 'Collapsed' }; $k.TxModelo.Visibility = if ($meu) { 'Collapsed' } else { 'Visible' }; if ($meu -and $k.CxNome.Text -ne $k.Nome) { $k.CxNome.Text = $k.Nome }
}
function Get-NomePeca($p) { if ($p.Tipo -eq 'numero') { T $DadosPeca[$p.Dado] } elseif ($p.Tipo -eq 'anel') { "$(T 'Anel'): $(T $RotuloDado[$p.Dado])" } else { T $TiposPeca[$p.Tipo] } }
# O botao da peca, com a lixeira dentro. O clique na lixeira nao chega ao botao.
function Novo-BotaoPeca([string]$nome, [bool]$aqui, [scriptblock]$ao, $peca) {
    $b = Novo-BotaoTelinha $nome $aqui $ao $peca -Cru; $b.Padding = '12,7,6,7'; $l = New-Object Windows.Controls.StackPanel; $l.Orientation = 'Horizontal'; $x = New-Object Windows.Controls.TextBlock; $x.Text = $nome; $x.VerticalAlignment = 'Center'; $null = $l.Children.Add($x)
    $q = New-Object Windows.Controls.Button; $q.Style = $Win.Resources['Neutro']; $q.Content = [string][char]0xE74D; $q.FontFamily = 'Segoe MDL2 Assets'; $q.FontSize = 13; $q.FontWeight = 'Normal'; $q.Width = 28; $q.Height = 24; $q.Padding = '0'; $q.Margin = '8,-3,0,-3'; $q.Background = 'Transparent'; $q.BorderBrush = 'Transparent'; $q.Foreground = '#93A0AB'; $q.Tag = $peca; $q.ToolTip = T 'Tirar esta peça'
    [Windows.Automation.AutomationProperties]::SetName($q, "$(T 'Tirar esta peça'): $nome"); $q.Add_MouseEnter({ param($quem) $quem.Foreground = $Cor.erro }); $q.Add_MouseLeave({ param($quem) $quem.Foreground = '#93A0AB' }); $q.Add_Click({ param($quem, $ev) $ev.Handled = $true; Tirar-Peca $quem.Tag }); $null = $l.Children.Add($q); $b.Content = $l; $b
}
function Mostrar-Pecas {
    $k = $S.Tel; $k.Pecas.Children.Clear(); $ao = { param($quem) $S.Tel.Sel = $quem.Tag; Mostrar-Pecas }
    $null = $k.Pecas.Children.Add((Novo-BotaoTelinha 'Fundo' ($k.Sel -is [string]) $ao 'fundo')); $vi = @{}; $nomes = @($k.Cena.Pecas | ForEach-Object { Get-NomePeca $_ }); $ip = 0; foreach ($p in $k.Cena.Pecas) { $n = $nomes[$ip++]; if (@($nomes -eq $n).Count -gt 1) { $vi[$n]++; $n = "$n $($vi[$n])" }; $null = $k.Pecas.Children.Add((Novo-BotaoPeca $n ([object]::ReferenceEquals($p, $k.Sel)) $ao $p)) }; Mostrar-AjustesPeca
}
function Novo-Regua([string]$nome, [double]$min, [double]$max, [double]$valor, [scriptblock]$ao, [scriptblock]$escreve) {
    $g = New-Object Windows.Controls.DockPanel; $g.Margin = '0,0,0,12'; $x = Novo-Texto $nome '#93A0AB'; $x.Width = 116; $x.VerticalAlignment = 'Center'; $null = $g.Children.Add($x); $v = Novo-Texto '' '#E8ECEF'; $v.Width = 52; $v.TextAlignment = 'Right'; $v.VerticalAlignment = 'Center'; $v.Text = & $escreve $valor; [Windows.Controls.DockPanel]::SetDock($v, 'Right'); $null = $g.Children.Add($v)
    $r = New-Object Windows.Controls.Slider; $r.Minimum = $min; $r.Maximum = $max; $r.Value = $valor; $r.SmallChange = ($max - $min) / 100; $r.LargeChange = ($max - $min) / 10; $r.VerticalAlignment = 'Center'; $r.Tag = @{ Ao = $ao; Tx = $v; Es = $escreve }; [Windows.Automation.AutomationProperties]::SetName($r, (T $nome))
    $r.Add_ValueChanged({ param($quem) $q = $quem.Tag; $q.Tx.Text = & $q.Es $quem.Value; & $q.Ao $quem.Value; Mudar-Telinha }); $null = $g.Children.Add($r); $g
}
function Novo-Cores([string[]]$cores, [string]$atual, [scriptblock]$ao) {
    $w = New-Object Windows.Controls.WrapPanel; $w.Margin = '0,0,0,8'
    foreach ($c in @($cores) + @(if ($atual -notin $cores) { $atual })) {
        $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Width = 34; $b.Height = 34; $b.Padding = '0'; $b.Margin = '0,0,6,6'; $b.Tag = @{ Cor = $c; Ao = $ao }; $e = New-Object Windows.Shapes.Ellipse; $e.Width = 20; $e.Height = 20; $e.Fill = $c; $e.Stroke = '#5C6873'; $b.Content = $e; if ($c -eq $atual) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') } else { $b.BorderBrush = 'Transparent' }
        [Windows.Automation.AutomationProperties]::SetName($b, "$(T 'Cor') $c"); $b.Add_Click({ param($quem) & $quem.Tag.Ao $quem.Tag.Cor; Mudar-Telinha; Mostrar-AjustesPeca }); $null = $w.Children.Add($b)
    }
    $b = Novo-BotaoTelinha 'Outra cor' $false { param($quem) $j = New-Object Windows.Forms.ColorDialog; $j.FullOpen = $true; $j.Color = [Drawing.ColorTranslator]::FromHtml($quem.Tag.Cor); if ($j.ShowDialog() -eq 'OK') { & $quem.Tag.Ao ('#{0:X2}{1:X2}{2:X2}' -f $j.Color.R, $j.Color.G, $j.Color.B); Mudar-Telinha; Mostrar-AjustesPeca } } @{ Cor = $atual; Ao = $ao }; $null = $w.Children.Add($b); $w
}
function Novo-Caixa([string]$texto, [bool]$sim, [scriptblock]$ao) { $c = New-Object Windows.Controls.CheckBox; $c.Content = T $texto; $c.IsChecked = $sim; $c.Margin = '0,0,0,12'; $c.Tag = $ao; $c.Add_Click({ param($quem) & $quem.Tag ([bool]$quem.IsChecked); Mudar-Telinha }); $c }
function Escolher-FundoTelinha([string]$arquivo) {
    if (-not $arquivo) { $f = New-Object Windows.Forms.OpenFileDialog; $f.Title = T 'Escolha uma foto ou um GIF'; $f.Filter = "$(T 'Imagens')|*.gif;*.png;*.jpg;*.jpeg"; if ($f.ShowDialog() -ne 'OK') { return }; $arquivo = $f.FileName }
    $k = $S.Tel; if ($k.Abrindo) { return }; $k.Abrindo = $true   # em segundo plano: foto grande nao trava a janela
    try { $n = Esperar-Fundo (Iniciar-Fundo { param($d, $a) Import-ImagemTelinha $d $a } @($Dados, $arquivo)); if (-not [object]::ReferenceEquals($S.Tel, $k)) { return }; $c = $k.Cena; $c.Zoom = 1; $c.PX = 0; $c.PY = 0; $c.Arquivo = "$Dados\telinhas\imagens\$n"; $k.Sel = 'fundo'; Mudar-Telinha; Mostrar-Pecas } catch { Avisar $_.Exception.Message 'Warning' } finally { $k.Abrindo = $false }
}
function Mostrar-AjustesPeca {
    $k = $S.Tel; $a = $k.Ajustes; $a.Children.Clear(); $por = { param($x) $null = $a.Children.Add($x) }; $p = $k.Sel; $titulo = { param($t) $x = Novo-Texto '' '#E8ECEF' 'SemiBold'; $x.Text = $t; $x.FontSize = 15; $x.Margin = '0,0,0,12'; & $por $x }
    $inteiro = { param($v) "$([math]::Round($v))" }; $vezes = { param($v) "$([math]::Round($v, 2).ToString([Globalization.CultureInfo]::CurrentCulture))x" }
    if ($p -is [string]) {
        & $titulo (T 'Fundo'); $wp = New-Object Windows.Controls.WrapPanel; $wp.Margin = '0,0,0,8'; $null = $wp.Children.Add((Novo-BotaoTelinha 'Escolher foto ou GIF' $false { Escolher-FundoTelinha })); if ($k.Cena.Arquivo) { $null = $wp.Children.Add((Novo-BotaoTelinha 'Tirar a imagem' $false { $S.Tel.Cena.Arquivo = ''; Mudar-Telinha; Mostrar-AjustesPeca })) }; & $por $wp
        if ($k.Cena.Arquivo) {
            $x = Novo-Texto 'Arraste a foto na prévia para escolher a parte que aparece. A roda do mouse aproxima e afasta.' '#93A0AB'; $x.FontSize = 13; & $por $x
            $cem = { param($v) "$([math]::Round(100 * $v))%" }; $lado = { param($v) $n = [int][math]::Round(100 * $v); if ($n -gt 0) { "+$n" } else { "$n" } }
            & $por (Novo-Regua 'Zoom' 0.5 4 $k.Cena.Zoom { param($v) $S.Tel.Cena.Zoom = [math]::Round($v, 2) } $cem); & $por (Novo-Regua 'Horizontal' -1 1 $k.Cena.PX { param($v) $S.Tel.Cena.PX = [math]::Round($v, 3) } $lado); & $por (Novo-Regua 'Vertical' -1 1 $k.Cena.PY { param($v) $S.Tel.Cena.PY = [math]::Round($v, 3) } $lado)
            & $por (Novo-Regua 'Escurecer' 0 0.9 $k.Cena.Escuro { param($v) $S.Tel.Cena.Escuro = $v } { param($v) "$([math]::Round(100 * $v))%" }); if ($k.Cena.Arquivo -like '*.gif') { & $por (Novo-Regua 'Velocidade' 0.25 2 $k.Cena.Vel { param($v) $S.Tel.Cena.Vel = $v } $vezes) }
            & $por (Novo-Caixa 'Contorno escuro nas letras e nos anéis' $k.Cena.Contorno { param($v) $S.Tel.Cena.Contorno = $v })
            $wp = New-Object Windows.Controls.WrapPanel; $null = $wp.Children.Add((Novo-BotaoTelinha 'Voltar ao centro' $false { $c = $S.Tel.Cena; $c.Zoom = 1; $c.PX = 0; $c.PY = 0; Mudar-Telinha; Mostrar-AjustesPeca })); & $por $wp
        } else { & $por (Novo-Cores $CoresFundo $k.Cena.Cor { param($c) $S.Tel.Cena.Cor = $c }) }
        $x = Novo-Texto 'Aceita JPG, PNG e GIF de até 60 MB. O visor mostra 480 x 480 pontos: foto maior é reduzida, e menor perde nitidez.' '#93A0AB'; $x.FontSize = 13; & $por $x
        if ($k.Cena.Arquivo) { $x = Novo-Texto 'O programa usa uma cópia da imagem, e o arquivo original não muda. GIF com o fundo parado fica mais liso no visor.' '#93A0AB'; $x.FontSize = 13; & $por $x }
        $x = Novo-Texto 'Foto com uma nuvem ao lado do nome ainda está só no OneDrive. O Windows baixa antes de abrir, e isso pode demorar.' '#93A0AB'; $x.FontSize = 13; & $por $x
        return
    }
    & $titulo (Get-NomePeca $p)
    if ($p.Tipo -eq 'texto') { $c = New-Object Windows.Controls.TextBox; $c.MaxLength = 60; $c.Text = $p.Texto; $c.Padding = '8,6'; $c.Background = '#14181D'; $c.Foreground = '#E8ECEF'; $c.BorderBrush = '#74818D'; $c.CaretBrush = 'White'; $c.Margin = '0,0,0,12'; [Windows.Automation.AutomationProperties]::SetName($c, (T 'Texto')); $c.Add_TextChanged({ param($quem) $S.Tel.Sel.Texto = $quem.Text; Mudar-Telinha }); & $por $c }
    if ($p.Tipo -in 'numero', 'anel') { & $por (Novo-Escolha 'O que mostrar' @($DadosPeca.Keys | Where-Object { ($p.Tipo -ne 'anel' -or $_ -ne 'ghz') -and ($_ -ne 'cputemp' -or $SensorCpu -ge 0 -or $p.Dado -eq 'cputemp') } | ForEach-Object { , @($_, $DadosPeca[$_], 0) }) $p.Dado { param($quem) $S.Tel.Sel.Dado = $quem.Tag; $S.Tel.Sel.Rotulo = T $RotuloDado[$quem.Tag]; Mudar-Telinha; Mostrar-Pecas }) }
    & $por (Novo-Cores $CoresPeca $p.Cor { param($c) $S.Tel.Sel.Cor = $c })
    if ($p.Redonda) { & $por (Novo-Regua 'Tamanho' 40 232 $p.Tam { param($v) $S.Tel.Sel.Tam = $v } $inteiro); & $por (Novo-Regua 'Espessura' 2 40 $p.Grosso { param($v) $S.Tel.Sel.Grosso = $v } $inteiro) } else { & $por (Novo-Regua 'Tamanho' 12 200 $p.Tam { param($v) $S.Tel.Sel.Tam = $v } $inteiro) }
    if ($p.Solta) { $doMeio = { param($v) $n = [int][math]::Round($v - 240); if ($n -gt 0) { "+$n" } else { "$n" } }; & $por (Novo-Regua 'Horizontal' 0 480 $p.X { param($v) $S.Tel.Sel.X = [math]::Round($v) } $doMeio); & $por (Novo-Regua 'Vertical' 0 480 $p.Y { param($v) $S.Tel.Sel.Y = [math]::Round($v) } $doMeio) }
    if ($p.Tipo -in 'cometa', 'estrelas', 'faiscas', 'ondas', 'neve', 'chuva', 'petalas') { & $por (Novo-Regua 'Velocidade' 0.25 2 ([math]::Max(0.25, [math]::Abs($p.Vel))) { param($v) $q = $S.Tel.Sel; $q.Vel = $(if ($q.Vel -lt 0) { -$v } else { $v }) } $vezes) }
    if ($p.Tipo -eq 'cometa') { & $por (Novo-Caixa 'Girar para o outro lado' ($p.Vel -lt 0) { param($v) $q = $S.Tel.Sel; $q.Vel = [math]::Abs($q.Vel) * $(if ($v) { -1 } else { 1 }) }) }
    if ($p.Tipo -in 'hora', 'ponteiros') { & $por (Novo-Caixa 'Mostrar os segundos' ($p.Dado -eq 'seg') { param($v) $S.Tel.Sel.Dado = $(if ($v) { 'seg' } else { '' }) }) }; if ($p.Tipo -eq 'data') { & $por (Novo-Caixa 'Mostrar o dia da semana' ($p.Dado -eq 'semana') { param($v) $S.Tel.Sel.Dado = $(if ($v) { 'semana' } else { '' }) }) }
    if ($p.Tipo -eq 'numero') { & $por (Novo-Caixa 'Mostrar o nome' $p.Nome { param($v) $S.Tel.Sel.Nome = $v }) }; if ($p.Solta -and -not $p.Redonda) { & $por (Novo-Caixa 'Letra fina' $p.Fina { param($v) $S.Tel.Sel.Fina = $v }) }
    $wp = New-Object Windows.Controls.WrapPanel; if ($p.Solta) { $null = $wp.Children.Add((Novo-BotaoTelinha 'Centralizar' $false { $S.Tel.Sel.X = 240; if ($S.Tel.Sel.Redonda) { $S.Tel.Sel.Y = 240 }; Mudar-Telinha; Mostrar-AjustesPeca })) }
    $null = $wp.Children.Add((Novo-BotaoTelinha 'Trazer para a frente' $false { $c = $S.Tel.Cena; $q = $S.Tel.Sel; $c.Pecas = [Tuner.Peca[]](@($c.Pecas | Where-Object { -not [object]::ReferenceEquals($_, $q) }) + $q); Mudar-Telinha; Mostrar-Pecas })); $null = $wp.Children.Add((Novo-BotaoTelinha 'Tirar' $false { Tirar-Peca })); & $por $wp
}
function Tirar-Peca($peca = $S.Tel.Sel) { $c = $S.Tel.Cena; $q = $peca; if ($q -is [string]) { return }; $c.Pecas = [Tuner.Peca[]]@($c.Pecas | Where-Object { -not [object]::ReferenceEquals($_, $q) }); if ([object]::ReferenceEquals($S.Tel.Sel, $q)) { $S.Tel.Sel = 'fundo' }; Mudar-Telinha; Mostrar-Pecas }
# Tudo o que da para por, a vista e em grupos: cada numero do PC tem o seu botao.
$GruposPeca = [ordered]@{ 'Números do PC' = @('cputemp', 'cpu', 'ghz', 'gputemp', 'gpu', 'mem'); 'Hora e texto' = @('hora', 'data', 'texto'); 'Efeitos' = @('anel', 'cometa', 'ponteiros', 'segundos', 'ondas', 'estrelas', 'faiscas', 'neve', 'chuva', 'petalas') }
function Mostrar-Novas($onde) {
    foreach ($g in $GruposPeca.Keys) {
        $l = New-Object Windows.Controls.StackPanel; $l.Margin = '0,0,0,6'; $x = Novo-Texto $g '#93A0AB'; $x.FontSize = 13; $x.Margin = '0,0,0,6'; $null = $l.Children.Add($x); $w = New-Object Windows.Controls.WrapPanel; $null = $l.Children.Add($w)
        foreach ($i in $GruposPeca[$g]) { if ($i -eq 'cputemp' -and $SensorCpu -lt 0) { continue }; $n = if ($DadosPeca.Contains($i)) { $DadosPeca[$i] } else { $TiposPeca[$i] }; $null = $w.Children.Add((Novo-BotaoTelinha "+ $(T $n)" $false { param($quem) if ($DadosPeca.Contains($quem.Tag)) { Adicionar-Peca 'numero' $quem.Tag } else { Adicionar-Peca $quem.Tag } } $i -Cru)) }
        $null = $onde.Children.Add($l)
    }
}
# O primeiro lugar sem outra peca, para a nova nao cair em cima. Com tudo ocupado, sai um pouco deslocada.
function Get-LugarLivre($pecas, [double]$y0) {
    $ot = @($pecas | Where-Object { $_.Solta -and -not $_.Redonda })
    foreach ($c in @(240, $y0), @(240, 330), @(130, 330), @(350, 330), @(240, 84), @(135, 130), @(345, 130), @(240, 404), @(96, 230), @(384, 230)) { $r = New-Object Windows.Rect ($c[0] - 46), ($c[1] - 28), 92, 56; if (-not ($ot | Where-Object { ($_.Area.Width -gt 0 -and $r.IntersectsWith($_.Area)) -or $r.Contains($_.X, $_.Y) })) { return $c } }
    $n = $ot.Count; (240 + 16 * ($n % 5 - 2)), ($y0 - 14 * ($n % 4))
}
function Adicionar-Peca([string]$tipo, [string]$dado) {
    $c = $S.Tel.Cena; if ($c.Pecas.Count -ge 24) { Avisar 'Uma telinha aceita até 24 peças.'; return }
    $d = @{ hora = @{ Tam = 90; Fina = $true }; data = @{ Tam = 24; Y = 330 }; numero = @{ Tam = 44; Y = 330; Dado = $(if ($dado) { $dado } else { 'temp' }) }; texto = @{ Tam = 34; Texto = T 'Seu texto' }; anel = @{ Tam = 214; Cor = '#78E1FF' }; cometa = @{ Tam = 214; Cor = '#78E1FF' }; estrelas = @{ Cor = '#D2DCFF' }; faiscas = @{ Cor = '#78BEFF' }; ponteiros = @{ Tam = 150; Dado = 'seg'; Cor = '#FFFFFF' }; segundos = @{ Tam = 222; Cor = '#00E5FF' }; ondas = @{ Tam = 220; Cor = '#00E5FF' }; neve = @{ Cor = '#FFFFFF' }; chuva = @{ Cor = '#9FD8FF' }; petalas = @{ Cor = '#FFA6CF' } }[$tipo]; $d.Tipo = $tipo; if ($tipo -in 'hora', 'data', 'numero', 'texto') { $lu = Get-LugarLivre $c.Pecas $(if ($d.Y) { $d.Y } else { 240 }); $d.X = $lu[0]; $d.Y = $lu[1]; if ($tipo -eq 'hora' -and ($d.X -ne 240 -or $d.Y -ne 240)) { $d.Tam = 44 } }   # hora grande so cabe no meio
    $p = Novo-PecaMotor (ConvertTo-Telinha ([pscustomobject]@{ Pecas = @([pscustomobject]$d) }) '').Pecas[0]; $c.Pecas = [Tuner.Peca[]]$(if ($tipo -in 'estrelas', 'faiscas', 'ondas', 'neve', 'chuva', 'petalas') { @($p) + @($c.Pecas) } else { @($c.Pecas) + $p }); $S.Tel.Sel = $p; Mudar-Telinha; Mostrar-Pecas
}
function Ligar-Visor([switch]$Mantem) {   # -Mantem: assume o visor como ele estava, aceso ou apagado
    if ((Test-NoVisor)) { [Tuner.Telinha]::Pausada = -not [Tuner.Telinha]::Pausada; Marcar-Luz; return }; $k = $S.Tel; if ($k.Acendendo) { return }; $k.Acendendo = $true; try { $v = Esperar-Fundo (Iniciar-Fundo { Get-VisorAceso }) } finally { $k.Acendendo = $false }; if (-not [object]::ReferenceEquals($S.Tel, $k)) { return }
    if (-not $v.Tem) { Avisar "Não achei um visor compatível ligado a este PC.`n`nPor enquanto, o envio funciona no visor redondo de 2,1 polegadas que testamos, o do PCYes Vision. A sua telinha fica salva." -Titulo 'Visor não encontrado'; return }
    if (-not $v.Porta) { Avisar 'O visor não acendeu. Confira o cabo USB, ou ligue-o pelo programa da fabricante, feche esse programa e tente de novo.'; return }
    [Tuner.Telinha]::Apagada = $Mantem -and (Test-LuzApagada); Save-LuzApagada ([Tuner.Telinha]::Apagada); [Tuner.Telinha]::Ligar($v.Porta); Registrar 'Enviando a telinha para o visor'; $k.Oferta = (Get-Date).AddSeconds(4)
}
function Abrir-Telinhas {
    if ($S.Tel) { $j = $S.Tel.Janela; $null = [Tuner.Barra]::EnableWindow((New-Object Windows.Interop.WindowInteropHelper $j).Handle, $true); if ($j.WindowState -eq 'Minimized') { $j.WindowState = 'Normal' }; $null = $j.Activate(); return }
    Carregar-Motor; $w = Nova-Janela 'telinha' -Solta; $k = @{ Janela = $w; Sel = 'fundo'; Suja = $null; Vez = 0; Vista = $null; Pega = $null }; foreach ($n in 'Lista', 'Pecas', 'Ajustes', 'Minha', 'TxModelo', 'Marca', 'GuiaV', 'GuiaH', 'TxPeso', 'LuzPeso', 'TxVisor', 'BtLigar', 'Brilho', 'Aro', 'Grade', 'BtDesfazer', 'BtRefazer', 'Alca', 'Angulo', 'TxAngulo', 'TxBrilho', 'BtLuz', 'BtSoltar', 'CxSozinha') { $k[$n] = $w.FindName($n) }; $k.CxNome = $w.FindName('Nome')
    $S.Tel = $k; $i = Get-Idioma $Idioma; if ($i) { [Tuner.Telinha]::Cultura = [Globalization.CultureInfo]::GetCultureInfo($i.Cultura) }; $cf = Ler-ConfigVisor; [Tuner.Telinha]::Angulo = $cf.Angulo; [Tuner.Telinha]::Luz = $cf.Brilho; [Tuner.Telinha]::Despedida = T 'Deixe uma estrela no GitHub'; $k.Tela = New-Object Windows.Media.Imaging.WriteableBitmap 480, 480, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32), $null; $w.FindName('Vista').Source = $k.Tela
    $ja = @(Get-Telinhas $Dados); $t = $ja | Where-Object Id -eq $cf.Telinha; if (-not $t) { $t = $ja[0] }; $k.Id = $t.Id; Escolher-Telinha $t; [Tuner.Telinha]::Iniciar()
    Mostrar-Novas $w.FindName('Novas')
    $k.CxNome.Add_TextChanged({ param($quem) $q = $S.Tel; if ($q.Nome -ne $quem.Text) { $q.Nome = $quem.Text; $q.Suja = Get-Date; foreach ($b in $q.Lista.Children) { if ($b.Tag.Id -eq $q.Id) { $b.Content = $quem.Text } } } })
    $w.FindName('BtApagar').Add_Click({ $q = $S.Tel; if (-not (Confirmar "Vou apagar a telinha $($q.Nome). Ela some de vez, sem passar pela Lixeira." 'Apagar' 'Cancelar')) { return }; $q.Suja = $null; try { Remove-Telinha $Dados (Ler-CenaMotor) } catch { Avisar $_.Exception.Message 'Warning'; return }; Escolher-Telinha @(Get-Telinhas $Dados)[0] })
    $k.BtLigar.Add_Click({ Ligar-Visor }); $k.BtSoltar.Add_Click({ [Tuner.Telinha]::Desligar() }); $w.FindName('CxLinhas').Add_Click({ param($quem) $S.Tel.Grade.Visibility = if ($quem.IsChecked) { 'Visible' } else { 'Collapsed' } }); $w.FindName('BtMenos').Add_Click({ $S.Tel.Angulo.Value -= 1 }); $w.FindName('BtMais').Add_Click({ $S.Tel.Angulo.Value += 1 }); $k.BtLuz.Add_Click({ [Tuner.Telinha]::Apagada = -not [Tuner.Telinha]::Apagada; Save-LuzApagada ([Tuner.Telinha]::Apagada); Marcar-Luz })
    $k.Angulo.Add_ValueChanged({ param($quem) $g = [int][math]::Round($quem.Value); [Tuner.Telinha]::Angulo = $g; $S.Tel.TxAngulo.Text = "$(if ($g -gt 0) { '+' })$g$([char]0xB0)"; $S.Tel.SalvaVisor = Get-Date }); $k.Brilho.Add_ValueChanged({ param($quem) $b = [int]$quem.Value; [Tuner.Telinha]::Luz = $b; $S.Tel.TxBrilho.Text = "$b%"; if ((Test-NoVisor)) { if ([Tuner.Telinha]::Apagada) { [Tuner.Telinha]::Apagada = $false; Save-LuzApagada $false }; [Tuner.Visor]::Brilho($b) }; $S.Tel.SalvaVisor = Get-Date })
    $k.Angulo.Value = $cf.Angulo; $k.Brilho.Value = $cf.Brilho; $k.TxAngulo.Text = "$(if ($cf.Angulo -gt 0) { '+' })$($cf.Angulo)$([char]0xB0)"; $k.TxBrilho.Text = "$($cf.Brilho)%"; $k.SalvaVisor = $null; Marcar-Luz
    $k.Sozinha = Test-Sozinha; $k.CxSozinha.IsChecked = $k.Sozinha; $k.CxSozinha.Add_Click({ param($quem) Trocar-Sozinha ([bool]$quem.IsChecked) })
    $k.BtDesfazer.Add_Click({ Andar-Passo -1 }); $k.BtRefazer.Add_Click({ Andar-Passo 1 })
    $w.Add_PreviewKeyDown({ param($quem, $ev) if (-not ([Windows.Input.Keyboard]::Modifiers -band 'Control') -or [Windows.Input.Keyboard]::FocusedElement -is [Windows.Controls.TextBox]) { return }; $sh = [Windows.Input.Keyboard]::Modifiers -band 'Shift'; if ("$($ev.Key)" -eq 'Z' -and -not $sh) { Andar-Passo -1; $ev.Handled = $true } elseif ("$($ev.Key)" -eq 'Y' -or "$($ev.Key)" -eq 'Z') { Andar-Passo 1; $ev.Handled = $true } })   # em campo de texto, o Ctrl+Z e do proprio campo
    # arrastar: a peca acompanha o mouse e gruda no meio
    $k.Aro.Add_MouseLeftButtonDown({ param($quem, $ev) $q = $S.Tel; $null = $quem.Focus(); $pt = $ev.GetPosition($q.Janela.FindName('Vista')); $x = $pt.X * 1.25; $y = $pt.Y * 1.25; if ((Test-NaAlca $x $y)) { $p = $q.Sel; $q.Pega = @{ Tam = $p.Tam; Longe = [math]::Max(4, [math]::Sqrt(($x - $p.X) * ($x - $p.X) + ($y - $p.Y) * ($y - $p.Y))); Andou = $false }; $null = $quem.CaptureMouse(); return }; $p = [Tuner.Telinha]::Achar($x, $y); if ($p) { $q.Pega = @{ DX = $p.X - $x; DY = $p.Y - $y; De = $pt; Andou = $false }; $q.Sel = $p; $null = $quem.CaptureMouse() } else { $q.Sel = 'fundo'; if ($q.Cena.Arquivo) { $q.Pega = @{ Foto = $pt; De = $pt; Andou = $false }; $null = $quem.CaptureMouse() } }; Mostrar-Pecas })
    $k.Aro.Add_MouseMove({ param($quem, $ev) $q = $S.Tel; $pt = $ev.GetPosition($q.Janela.FindName('Vista')); if (-not $q.Pega) { $quem.Cursor = if (Test-NaAlca ($pt.X * 1.25) ($pt.Y * 1.25)) { 'SizeNWSE' } else { 'Hand' }; return }
            if ($q.Pega.Longe) { $q.Pega.Andou = $true; $dx = $pt.X * 1.25 - $q.Sel.X; $dy = $pt.Y * 1.25 - $q.Sel.Y; Mudar-Tamanho ($q.Pega.Tam * [math]::Sqrt($dx * $dx + $dy * $dy) / $q.Pega.Longe); return }
            if (-not $q.Pega.Andou -and [math]::Abs($pt.X - $q.Pega.De.X) + [math]::Abs($pt.Y - $q.Pega.De.Y) -lt 4) { return }; $q.Pega.Andou = $true; if ($q.Pega.Foto) { [Tuner.Telinha]::Arrastar($q.Cena, ($pt.X - $q.Pega.Foto.X) * 1.25, ($pt.Y - $q.Pega.Foto.Y) * 1.25); $q.Pega.Foto = $pt; return }; Mover-Peca ($pt.X * 1.25 + $q.Pega.DX) ($pt.Y * 1.25 + $q.Pega.DY) -Gruda })
    $k.Aro.Add_MouseLeftButtonUp({ param($quem) $q = $S.Tel; $quem.ReleaseMouseCapture(); $andou = $q.Pega.Andou; $q.Pega = $null; $q.GuiaV.Visibility = 'Hidden'; $q.GuiaH.Visibility = 'Hidden'; if ($andou) { Mudar-Telinha; Mostrar-AjustesPeca } })
    $k.Aro.Add_MouseWheel({ param($quem, $ev) $p = $S.Tel.Sel; if ($S.Tel.Pega) { return }; if ($p -is [string]) { $c = $S.Tel.Cena; if ($c.Arquivo) { $c.Zoom = [math]::Round([math]::Max(0.5, [math]::Min(4.0, $c.Zoom * $(if ($ev.Delta -gt 0) { 1.06 } else { 1 / 1.06 }))), 3); Mudar-Telinha; Mostrar-AjustesPeca; $ev.Handled = $true }; return }; Mudar-Tamanho ($p.Tam + [math]::Sign($ev.Delta) * [math]::Max(1, $p.Tam * 0.04)); Mudar-Telinha; Mostrar-AjustesPeca; $ev.Handled = $true })
    $k.Aro.Add_KeyDown({ param($quem, $ev) $p = $S.Tel.Sel; if ($p -is [string]) { return }; if ("$($ev.Key)" -in 'Add', 'OemPlus', 'Subtract', 'OemMinus') { Mudar-Tamanho ($p.Tam + $(if ("$($ev.Key)" -in 'Add', 'OemPlus') { 2 } else { -2 })); Mudar-Telinha; Mostrar-AjustesPeca; $ev.Handled = $true; return }; $n = if ([Windows.Input.Keyboard]::Modifiers -band 'Shift') { 10 } else { 2 }; $d = switch ("$($ev.Key)") { 'Left' { -$n, 0 } 'Right' { $n, 0 } 'Up' { 0, -$n } 'Down' { 0, $n } 'Delete' { Tirar-Peca; $ev.Handled = $true } }; if ($d -and $p.Solta) { Mover-Peca ($p.X + $d[0]) ($p.Y + $d[1]); Mudar-Telinha; Mostrar-AjustesPeca; $ev.Handled = $true } })
    $k.Relogio = New-Object Windows.Threading.DispatcherTimer; $k.Relogio.Interval = [TimeSpan]::FromMilliseconds(50); $k.Relogio.Add_Tick({ if ($S.Tel) { Pintar-Telinha } }); $k.Relogio.Start()
    $w.Add_Closed({ $q = $S.Tel; if (-not $q) { return }; $q.Relogio.Stop(); Salvar-Telinha; Salvar-Visor; $S.Tel = $null; if (-not (Test-NoVisor)) { [Tuner.Telinha]::Parar(); Soltar-Leitura } }); $w.Show()
    if (Parar-Sozinha) { Ligar-Visor -Mantem }   # estava no visor pelo icone perto do relogio: o criador assume
}
# Onde a peca gruda: no meio da telinha, na linha das outras (pelo meio, pelo comeco ou pelo fim delas) e a mesma distancia do meio, do outro lado. Devolve a posicao e onde desenhar a guia.
function Get-Alinhado([double]$v, [double]$antes, [double]$depois, $outras, [double]$perto = 6) {
    if ([math]::Abs($v - 240) -le $perto) { return @{ Em = 240; Guia = 240 } }; $melhor = $null; foreach ($c in @(foreach ($o in $outras) { , @($o.Meio, $o.Meio); , @(($o.Ini + $antes), $o.Ini); , @(($o.Fim - $depois), $o.Fim); , @((480 - $o.Meio), (480 - $o.Meio)) })) { $d = [math]::Abs($v - $c[0]); if ($d -le $perto -and (-not $melhor -or $d -lt $melhor.D)) { $melhor = @{ D = $d; Em = $c[0]; Guia = $c[1] } } }
    if ($melhor) { @{ Em = $melhor.Em; Guia = $melhor.Guia } } else { @{ Em = $v; Guia = $null } }
}
# A bolinha que muda o tamanho: no canto do texto, ou na linha do anel e do cometa.
function Get-Alca($p) { if ($p -is [string] -or -not $p.Solta) { return }; if ($p.Redonda) { ($p.X + $p.Tam * 0.7071), ($p.Y + $p.Tam * 0.7071) } else { ($p.Area.Right + 6), ($p.Area.Bottom + 4) } }
function Test-NaAlca([double]$x, [double]$y) { $a = Get-Alca $S.Tel.Sel; [bool]($a -and [math]::Abs($x - $a[0]) -lt 14 -and [math]::Abs($y - $a[1]) -lt 14) }
function Mudar-Tamanho([double]$tam) { $p = $S.Tel.Sel; $p.Tam = [math]::Round([math]::Max($(if ($p.Redonda) { 40 } else { 12 }), [math]::Min($(if ($p.Redonda) { 232 } else { 200 }), $tam))) }
function Mover-Peca([double]$x, [double]$y, [switch]$Gruda) {
    $q = $S.Tel; $p = $q.Sel; if ($p -is [string]) { return }
    if ($Gruda) {
        $r = $p.Area; $ot = @($q.Cena.Pecas | Where-Object { $_.Solta -and -not $_.Redonda -and -not $p.Redonda -and -not [object]::ReferenceEquals($_, $p) })
        $h = Get-Alinhado $x ($p.X - $r.X) ($r.Right - $p.X) @($ot | ForEach-Object { @{ Meio = $_.X; Ini = $_.Area.X; Fim = $_.Area.Right } }); $v = Get-Alinhado $y ($p.Y - $r.Y) ($r.Bottom - $p.Y) @($ot | ForEach-Object { @{ Meio = $_.Y; Ini = $_.Area.Y; Fim = $_.Area.Bottom } }); $x = $h.Em; $y = $v.Em
        if ($null -ne $h.Guia) { $q.GuiaV.X1 = $q.GuiaV.X2 = $h.Guia * 0.8; $q.GuiaV.Visibility = 'Visible' } else { $q.GuiaV.Visibility = 'Hidden' }; if ($null -ne $v.Guia) { $q.GuiaH.Y1 = $q.GuiaH.Y2 = $v.Guia * 0.8; $q.GuiaH.Visibility = 'Visible' } else { $q.GuiaH.Visibility = 'Hidden' }
    }
    $p.X = [math]::Max(0, [math]::Min(480, $x)); $p.Y = [math]::Max(0, [math]::Min(480, $y))
}
function Salvar-Visor { $k = $S.Tel; if (-not $k.SalvaVisor) { return }; $k.SalvaVisor = $null; if (-not $Demo) { Save-Config 'visor_brilho' ([int]$k.Brilho.Value); Save-Config 'visor_angulo' ([int]$k.Angulo.Value) } }
# Verde = vai; amarelo = esta indo, e da para pausar.
function Marcar-Luz {
    $k = $S.Tel; $k.BtLuz.IsEnabled = (Test-NoVisor); $k.BtLuz.Content = T $(if ((Test-NoVisor) -and [Tuner.Telinha]::Apagada) { 'Acender a tela' } else { 'Apagar a tela' })
    $no = (Test-NoVisor); $pa = $no -and [Tuner.Telinha]::Pausada; $k.BtLigar.Content = T $(if (-not $no) { 'Mostrar no visor' } elseif ($pa) { 'Continuar' } else { 'Pausar' }); $k.BtLigar.Background = if ($no -and -not $pa) { $Cor.muda } else { $Cor.ok }; $k.BtSoltar.Visibility = if ($no) { 'Visible' } else { 'Collapsed' }
}
function Trocar-Sozinha([bool]$quer) {
    $k = $S.Tel; $fb = @()
    try {
        if ($quer -and (Test-Admin)) { $fb = @(Esperar-Fundo (Iniciar-Fundo { Get-TarefaFabricante }) | Where-Object { $_ }) }
        if (-not (Test-Admin)) { Avisar 'Abra o programa como administrador.' 'Error' }
        elseif (-not $quer) { Tirar-Sozinha; Registrar 'A telinha não volta mais sozinha' }
        elseif (Perguntar "Ao ligar o PC, o programa abre escondido, só com um ícone perto do relógio, e mostra a sua telinha.`n`nPara isso, ele guarda uma cópia dele em Arquivos de Programas, onde só um administrador altera, e cria uma tarefa no Windows.`n`nDesmarque esta opção para apagar as duas.$(if ($fb) { "`n`nO PCYES também abre junto com o Windows e ficaria com o visor. Vou desligar esse início automático dele. Ele continua instalado, e desmarcar esta opção liga de novo." })" 'Ligar' 'Agora não' -Titulo 'Fazer a telinha voltar sozinha?') { Salvar-Telinha; Salvar-Visor; Ligar-Sozinha $fb; Save-LuzApagada ((Test-NoVisor) -and [Tuner.Telinha]::Apagada); Registrar 'A telinha volta sozinha quando o Windows ligar'; if (Get-Process PCYES -ErrorAction SilentlyContinue) { Avisar 'Pronto. Falta fechar o PCYES agora, pelo ícone dele perto do relógio: só um programa usa o visor por vez.' } }
    } catch { Avisar "Não consegui mudar esta opção: $($_.Exception.Message)" 'Error' }
    $k.Sozinha = Test-Sozinha; $k.CxSozinha.IsChecked = $k.Sozinha
}
function Pintar-Telinha {
    $k = $S.Tel; $v = [Tuner.Telinha]::Vista; if ($v -and -not [object]::ReferenceEquals($v, $k.Vista)) { $k.Vista = $v; $k.Tela.WritePixels((New-Object Windows.Int32Rect 0, 0, 480, 480), $v, 1920, 0) }
    $p = $k.Sel; if ($p -isnot [string] -and $p.Solta) { $r = $p.Area; $k.Marca.Width = [math]::Max(4, $r.Width * 0.8 + 10); $k.Marca.Height = [math]::Max(4, $r.Height * 0.8 + 6); [Windows.Controls.Canvas]::SetLeft($k.Marca, $r.X * 0.8 - 5); [Windows.Controls.Canvas]::SetTop($k.Marca, $r.Y * 0.8 - 3); $k.Marca.RadiusX = $k.Marca.RadiusY = $(if ($p.Redonda) { $k.Marca.Width / 2 } else { 6 }); $k.Marca.Visibility = 'Visible'; $al = Get-Alca $p; [Windows.Controls.Canvas]::SetLeft($k.Alca, $al[0] * 0.8 - 7); [Windows.Controls.Canvas]::SetTop($k.Alca, $al[1] * 0.8 - 7); $k.Alca.Visibility = 'Visible' } else { $k.Marca.Visibility = 'Hidden'; $k.Alca.Visibility = 'Hidden' }
    if ($k.Passo -and -not $k.Pega -and ((Get-Date) - $k.Passo).TotalMilliseconds -gt 400) { Guardar-Passo }
    if ($k.Vez++ % 10) { return }; if ($k.Suja -and ((Get-Date) - $k.Suja).TotalMilliseconds -gt 900) { Salvar-Telinha }; if ($k.SalvaVisor -and ((Get-Date) - $k.SalvaVisor).TotalMilliseconds -gt 900) { Salvar-Visor }; Marcar-Luz
    # primeira vez no visor: oferece a volta sozinha, uma vez so
    if ($k.Oferta -and (Get-Date) -gt $k.Oferta) { $k.Oferta = $null; if ((Test-NoVisor) -and -not $k.Sozinha -and -not $Demo -and (Test-Admin) -and -not (Read-Config).sozinha_oferta) { Save-Config 'sozinha_oferta' $true; $null = $k.Janela.Dispatcher.BeginInvoke([Action] { if ($S.Tel) { Trocar-Sozinha $true } }) } }
    $kb = [Tuner.Telinha]::Peso; $n = if ($k.Abrindo -or [Tuner.Telinha]::Carregando) { '#93A0AB', 'Abrindo a imagem...' } elseif ([Tuner.Telinha]::ErroFundo) { $Cor.erro, 'Não consegui abrir esta imagem. Tente outra.' } elseif ($kb -lt 45) { $Cor.ok, 'Leve: deve ficar lisa no visor.' } elseif ($kb -lt 95) { $Cor.muda, 'Média: pode perder alguns quadros no visor.' } else { $Cor.erro, 'Pesada: deve travar no visor. Prefira imagem em que só uma parte se mexe.' }; $k.LuzPeso.Fill = $n[0]; $k.TxPeso.Text = T $n[1]
    $no = (Test-NoVisor); $e = [Tuner.Telinha]::Erro
    $k.TxVisor.Foreground = if ($e) { $Cor.muda } else { '#93A0AB' }; $k.TxVisor.Text = T $(if ($no -and [Tuner.Telinha]::Apagada) { 'Tela apagada. A telinha volta ao clicar em Acender a tela.' } elseif ($no -and [Tuner.Telinha]::Pausada) { 'Pausada: a hora e os números ficam parados no visor até você continuar.' } elseif ($no -and $k.Sozinha) { 'No visor agora. Continua mesmo depois de fechar o programa.' } elseif ($no) { 'No visor agora. Continua se você fechar esta janela, enquanto o programa estiver aberto.' } elseif ($e) { if ($AvisoVisor[$e]) { $AvisoVisor[$e] } else { $AvisoVisor.caiu } } else { 'Feche o programa da fabricante antes de mostrar: só um usa o visor por vez.' })
}
$Win.Add_Closed({ if ($S.Mon) { $S.Mon.Janela.Close() }; if ($S.Tel) { $S.Tel.Janela.Close() }; if (Test-Telinha) { [Tuner.Telinha]::Parar() }; if (-not $Demo) { Rodar-Sozinha } })   # o visor fica com o nome do programa, e nao com uma hora parada
$ui.BtMonitor.Add_Click({ Abrir-Monitor }); $ui.BtVisor.Add_Click({ if ((Get-Visor).Tem) { Abrir-Telinhas } else { Abrir-Guias 'visor' } })
function Escolher-Sons {
    $w = Nova-Janela 'sons'; $lista = $w.FindName('Estilos')
    $ouvir = { param([string[]]$quais) if (-not $S.Volume) { $ui.Volume.Value = 60 }; if (-not $S.Som) { $S.Som = $true; if (-not $Demo) { Save-Config 'som' $true }; Marcar-Som }
        foreach ($x in $quais) { if ($quais.Count -gt 1) { (Get-Som $x).PlaySync() } else { Tocar $x } } }
    $marcar = { foreach ($b in $lista.Children) { if ($b.Tag -eq $S.Estilo) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') } else { $b.BorderBrush = 'Transparent' } } }
    foreach ($e in $EstilosSom.Keys) {
        $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.HorizontalContentAlignment = 'Left'; $b.Padding = '14,12'; $b.Margin = '0,0,8,8'; $b.Tag = $e; $l = New-Object Windows.Controls.DockPanel; $i = Novo-Icone 0xE8D6 36; $i.Margin = '0,0,14,0'; $null = $l.Children.Add($i)
        $sp = New-Object Windows.Controls.StackPanel; $null = $sp.Children.Add((Novo-Texto $EstilosSom[$e][0] '#E8ECEF' 'SemiBold')); $null = $sp.Children.Add((Novo-Texto $EstilosSom[$e][1])); $null = $l.Children.Add($sp); $b.Content = $l; [Windows.Automation.AutomationProperties]::SetName($b, "$(T $EstilosSom[$e][0]). $(T $EstilosSom[$e][1])")
        $b.Add_Click({ param($quem) $S.Estilo = $quem.Tag; $Sons.Clear(); if (-not $Demo) { Save-Config 'estilo_som' $S.Estilo }; & $marcar; & $ouvir 'inicio' }); $null = $lista.Children.Add($b)
    }
    $w.FindName('BtMostra').Add_Click({ & $ouvir @('inicio', 'pronto', 'aviso', 'erro') }); & $marcar; $null = $w.ShowDialog()
}
$ui.BtSons.Add_Click({ Escolher-Sons })
$ui.BtPasta.Add_Click({ Executar { Mostrar-Pasta } }); $ui.BtResolverMenu.Add_Click({ Executar { Abrir-Resolvedor } })
$NomeDado = [ordered]@{
    registros = 'Registros', 'O que o programa fez, com data e hora.'; relatorios = 'Relatórios e listas salvos', 'Os arquivos da pasta relatorios.'
    fundos = 'Fundos do visor', 'Os vídeos prontos que você salvou.'; telinhas = 'Telinhas do visor', 'As telinhas que você criou e as imagens delas.'
    pecas = 'Dados das peças', 'Lista de peças, leitura do CPU-Z, o que você digitou e a revisão da placa.'; preferencias = 'Preferências', 'Idioma, sons, organização da tela, a pasta escolhida e o aceite dos termos.'
    backups = 'Backups da BIOS', 'Sem eles, não dá para restaurar as opções da BIOS pelo programa. Só apague se tiver certeza.'
}
function Abrir-DeNovo { if ($NoExe) { $null = [Diagnostics.Process]::Start([Tuner.Exe]::Arquivo) } elseif ((Test-Admin) -and (Test-Path -LiteralPath "$Raiz\Darzek.exe")) { Start-Process -FilePath "$Raiz\Darzek.exe" } else { Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$Kit\painel.ps1`"" } }
function Abrir-Apagar {
    $w = Nova-Janela 'apagar'
    $caixas = @(foreach ($d in Get-MeusDados $Perfil $Dados) {
            if ($d.Id -eq 'backups' -and -not $d.Quantos) { continue }   # quem so le nunca teve backup
            $c = New-Object Windows.Controls.CheckBox; $c.Tag = $d.Id; $c.Foreground = '#E8ECEF'; $c.Margin = '0,0,0,12'; $c.IsEnabled = $d.Quantos -gt 0; $c.IsChecked = $d.Quantos -gt 0 -and $d.Id -in 'registros', 'relatorios'
            $sp = New-Object Windows.Controls.StackPanel; $sp.Margin = '6,-2,0,0'; $n = Novo-Texto '' '#E8ECEF' 'SemiBold'; $n.Text = "$(T $NomeDado[$d.Id][0]) ($($d.Quantos))"; $x = Novo-Texto $NomeDado[$d.Id][1] $(if ($d.Id -eq 'backups') { $Cor.muda } else { '#B4BEC7' }); $x.FontSize = 13; $x.MaxWidth = 520
            $null = $sp.Children.Add($n); $null = $sp.Children.Add($x); $c.Content = $sp; [Windows.Automation.AutomationProperties]::SetName($c, "$($n.Text). $($x.Text)"); $null = $w.FindName('Opcoes').Children.Add($c); $c })
    $bt = $w.FindName('BtApagar'); $tudo = $w.FindName('CxTudo'); if ($Desinstalando) { $tudo.Content = T 'Tudo' }   # aqui nada recomeca: o programa esta saindo
    $ver = { $m = @($caixas | Where-Object IsChecked); $bt.IsEnabled = $m.Count -gt 0; $tudo.IsChecked = $m.Count -gt 0 -and $m.Count -eq @($caixas | Where-Object IsEnabled).Count; $w.FindName('TxFecha').Visibility = if (-not $Desinstalando -and 'preferencias' -in @($m | ForEach-Object Tag)) { 'Visible' } else { 'Collapsed' } }; & $ver
    foreach ($c in $caixas) { $c.Add_Click($ver) }; $tudo.Add_Click({ $v = [bool]$tudo.IsChecked; foreach ($c in $caixas) { if ($c.IsEnabled) { $c.IsChecked = $v } }; & $ver })
    $bt.Add_Click({
            $quais = @($caixas | Where-Object IsChecked | ForEach-Object Tag)
            if (-not (Confirmar "Vou apagar:`n`n- $(($quais | ForEach-Object { T $NomeDado[$_][0] }) -join "`n- ")`n`nTudo some de vez, sem passar pela Lixeira.$(if (Test-PastaNuvem $Dados) { " A pasta é do OneDrive, então a lixeira dele pode guardar uma cópia por um tempo." }) Continuar?" 'Apagar' 'Cancelar')) { return }
            $fecha = 'preferencias' -in $quais; if ($fecha) { try { Set-Inicio $false } catch { Write-Verbose $_.Exception.Message }; if ((Test-Sozinha) -and (Test-SozinhaMinha)) { try { Tirar-Sozinha } catch { Write-Verbose $_.Exception.Message } }; $S.SemRastro = $true }   # daqui em diante nada mais e escrito
            $sobrou = @(Remove-MeusDados $Perfil $quais $Dados); $w.DialogResult = $true
            if ($fecha) {
                $txt = if ($sobrou) { "Não consegui apagar: $($sobrou -join ', ').`n`nFeche os arquivos abertos, abra o programa de novo e tente outra vez." } else { 'Ele vai começar do zero, como na primeira vez. Se fechar, nada novo é gravado.' }
                if ($Desinstalando) { Avisar $(if ($sobrou) { "Não consegui apagar: $($sobrou -join ', ')." } else { 'Seus dados foram apagados.' }); return }
                if (Perguntar $txt 'Abrir de novo' 'Fechar' -Titulo $(if ($sobrou) { 'Quase tudo foi apagado' } else { 'Pronto, apaguei tudo' })) { Abrir-DeNovo }
                $Win.Close(); return
            }
            if ($sobrou) { Registrar "Não consegui apagar: $($sobrou -join ', ')."; Avisar "Não consegui apagar: $($sobrou -join ', ').`n`nFeche os arquivos abertos e tente de novo." 'Warning' } else { Registrar 'Dados apagados, como você pediu.'; Avisar "Pronto, os dados escolhidos foram apagados.`n`nEnquanto o programa estiver aberto, ele cria um registro novo." }
            if ('pecas' -in $quais -and -not $Desinstalando) { Analisar }
        })
    $w.Add_ContentRendered({ $null = $w.FindName('BtNada').Focus() }); $null = $w.ShowDialog()
}
$ui.CxInicio.Add_Click({
        $quer = [bool]$ui.CxInicio.IsChecked
        try {
            if (-not (Test-Admin)) { Avisar 'Abra o programa como administrador.' 'Error' }
            elseif (-not $quer) { Set-Inicio $false; Registrar 'O programa não abre mais junto com o Windows'; Avisar 'Pronto. O programa não abre mais junto com o Windows.' }
            elseif (Perguntar "O programa vai abrir sozinho toda vez que você entrar no Windows.$(if (-not $Instalado) { "`n`nComo ele não está instalado, o Windows vai pedir a permissão de administrador a cada vez. A versão instalada abre sem perguntar." })`n`nPara desligar, desmarque esta opção em Ajustes." 'Ligar' 'Agora não' -Titulo 'Abrir junto com o Windows?') { Set-Inicio $true; Registrar 'O programa abre junto com o Windows' }
        } catch { Avisar "Não consegui mudar esta opção: $($_.Exception.Message)" 'Error' }
        $ui.CxInicio.IsChecked = Test-Inicio
    })
$ui.BtApagarDados.Add_Click({ Executar { if (-not $Demo) { Abrir-Apagar } } })
# --- Primeira abertura: termos, apresentacao e so entao a leitura ---
$VersaoTermos = '3'   # mudou o sentido dos termos? Aumente, e eles aparecem de novo
# Bandeira e nome. O desenho vem do arquivo do idioma: formas de 30 x 20, na ordem. Sem desenho valido, vai o codigo.
# Na lista, cada idioma aparece no idioma da tela. O nome original fica na dica do mouse, e a bandeira ajuda quem trocou sem querer.
$NomeIdioma = @{ 'pt' = 'Português'; 'pt-PT' = 'Português (Portugal)'; 'en' = 'Inglês'; 'en-GB' = 'Inglês (Reino Unido)'; 'es' = 'Espanhol'; 'es-419' = 'Espanhol (América Latina)'; 'de' = 'Alemão'; 'fr' = 'Francês'; 'ja' = 'Japonês'; 'ru' = 'Russo'; 'zh-CN' = 'Chinês simplificado'; 'zh-TW' = 'Chinês tradicional' }
function Get-NomeIdioma($i) { if ($NomeIdioma[$i.Codigo]) { T $NomeIdioma[$i.Codigo] } else { $i.Nome } }
function Novo-Idioma($i) {
    $l = New-Object Windows.Controls.StackPanel; $l.Orientation = 'Horizontal'
    try {
        $d = New-Object Windows.Media.DrawingGroup; $d.ClipGeometry = [Windows.Media.Geometry]::Parse('M0,0H30V20H0Z')
        foreach ($f in $i.Bandeira) { $d.Children.Add((New-Object Windows.Media.GeometryDrawing ([Windows.Media.BrushConverter]::new().ConvertFromString("$($f[0])")), $null, ([Windows.Media.Geometry]::Parse("$($f[1])")))) }
        if (-not $d.Children.Count) { throw 'sem desenho' }
        $g = New-Object Windows.Controls.Image; $g.Width = 27; $g.Height = 18; $g.Source = New-Object Windows.Media.DrawingImage $d
    } catch { $g = New-Object Windows.Controls.TextBlock; $g.Text = $i.Codigo.ToUpper(); $g.Foreground = '#93A0AB'; $g.VerticalAlignment = 'Center'; $g.MinWidth = 27 }
    $g.Margin = '0,0,10,0'; $x = New-Object Windows.Controls.TextBlock; $x.Text = Get-NomeIdioma $i; $x.VerticalAlignment = 'Center'; $null = $l.Children.Add($g); $null = $l.Children.Add($x); if ($x.Text -ne $i.Nome) { $l.ToolTip = $i.Nome }; $l
}
# Miniatura da tela principal, para a pessoa saber o que vem. E um exemplo, e diz isso.
function Nova-Vitrine {
    $q = New-Object Windows.Controls.Border; $q.Background = '#0F1317'; $q.BorderBrush = '#2C343D'; $q.BorderThickness = 1; $q.CornerRadius = 12; $q.Padding = '20,16'; $q.Margin = '0,0,0,14'; $v = New-Object Windows.Controls.StackPanel; $q.Child = $v
    $a = New-Object Windows.Controls.DockPanel; $e = Novo-Texto 'Exemplo' '#93A0AB'; $e.FontSize = 13; [Windows.Controls.DockPanel]::SetDock($e, 'Right'); $n = Novo-Texto 'Sua placa-mãe aparece aqui' '#E8ECEF' 'SemiBold'; $n.FontSize = 18; $n.LineHeight = 26; $null = $a.Children.Add($e); $null = $a.Children.Add($n); $null = $v.Children.Add($a)
    $s1 = New-Object Windows.Controls.WrapPanel; $s1.Margin = '0,8,0,0'
    foreach ($i in @('Segurança', 'em dia', 'ok'), @('Memória', 'abaixo do anunciado', 'muda'), @('Leitura', 'completa', 'ok')) { $x = Novo-Par $i[0] $i[1] $Cor[$i[2]]; $x.FontSize = 13; $x.VerticalAlignment = 'Center'; $b = New-Object Windows.Controls.Border; $b.Child = $x; $b.CornerRadius = 13; $b.Height = 26; $b.Padding = '12,0'; $b.Margin = '0,0,8,4'; $b.Background = $Cor[$i[2]] -replace '^#', '#24'; $null = $s1.Children.Add($b) }
    $null = $v.Children.Add($s1); $x = Novo-Texto '1 ponto pede atenção: velocidade da memória.' $Cor.muda 'SemiBold'; $x.FontSize = 15; $x.Margin = '0,8,0,10'; $null = $v.Children.Add($x)
    $u = New-Object Windows.Controls.Primitives.UniformGrid; $u.Rows = 1; $u.Margin = '0,0,-10,0'
    foreach ($i in @(0xE7FC, 'Jogos', 'Requisitos de BIOS atendidos', 'ok'), @(0xE945, 'Memória', 'A memória roda a 2666, e o anunciado é 3200', 'muda'), @(0xE7F4, 'Máquinas virtuais', 'Tudo certo, nada a fazer', 'ok'), @(0xE714, 'CFTV e servidor', 'Tudo certo, nada a fazer', 'ok')) {
        $c = New-Object Windows.Controls.Border; $c.Background = '#1D232A'; $c.CornerRadius = 8; $c.Padding = '12,10'; $c.Margin = '0,0,10,0'; $l = New-Object Windows.Controls.StackPanel; $h = New-Object Windows.Controls.StackPanel; $h.Orientation = 'Horizontal'
        $g = New-Object Windows.Controls.TextBlock; $g.Text = [string][char]$i[0]; $g.FontFamily = 'Segoe MDL2 Assets'; $g.FontSize = 16; $g.Margin = '0,0,8,0'; $g.VerticalAlignment = 'Center'; $g.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'Destaque'); $null = $h.Children.Add($g); $null = $h.Children.Add((Novo-Texto $i[1] '#E8ECEF' 'SemiBold'))
        $x = Novo-Texto $i[2] $Cor[$i[3]]; $x.FontSize = 12; $x.LineHeight = 17; $x.Margin = '0,4,0,0'; $null = $l.Children.Add($h); $null = $l.Children.Add($x); $c.Child = $l; $null = $u.Children.Add($c) }
    $null = $v.Children.Add($u); $q
}
function Abrir-BoasVindas {
    $w = [Windows.Markup.XamlReader]::Parse((Read-Texto "telas/boasvindas.xaml"))
    $w.Resources.MergedDictionaries.Add($Win.Resources); $w.Icon = $Icone; $w.Title = $Win.Title; $w.Height = [math]::Min($w.Height, [Windows.SystemParameters]::WorkArea.Height); $w.FindName('BvLogo').Source = Get-Logo; Vestir $w; $S.JanelaBv = $w
    $jaAceitou = $Instalado -and (Get-ItemProperty 'HKLM:\SOFTWARE\Darzek' -ErrorAction SilentlyContinue).termos -eq $VersaoTermos   # leu e aceitou no instalador
    $guia = @{ P = 0; Aceito = [bool]$jaAceitou; Avisar = [bool](Read-Config).avisar; Fim = $false; Pasta = $(if ($Dados -ne $Padrao -or $EscolhaDados -eq '.') { $Dados } else { Get-PastaSugerida }) }; foreach ($n in 'BvNao', 'BvSeguir', 'BvVoltar', 'BvPontos', 'BvPagina', 'BvFixo', 'BvPe', 'BvRolagem') { $guia[$n] = $w.FindName($n) }
    $por = { param($x) $null = $guia.BvPagina.Children.Add($x) }
    $cab = { param($t, $sub) $x = Novo-Texto $t '#E8ECEF' 'SemiBold'; $x.FontSize = 28; $x.LineHeight = 36; & $por $x; $y = Novo-Texto $sub; $y.FontSize = 15; $y.LineHeight = 23; $y.Margin = '0,8,0,20'; & $por $y }
    $grade = { param($itens, [int]$col = 2) $u = New-Object Windows.Controls.Primitives.UniformGrid; $u.Columns = $col; $u.Margin = '0,0,-10,0'; foreach ($i in $itens) { $null = $u.Children.Add((Novo-Cartao $i[0] $i[1] $i[2] $(if ($i.Count -gt 3) { $i[3] } else { '#E8ECEF' }))) }; & $por $u }
    $caixa = { param($t, [bool]$v, [scriptblock]$ao) $c = New-Object Windows.Controls.CheckBox; $c.Foreground = '#E8ECEF'; $c.FontSize = 15; $c.VerticalContentAlignment = 'Center'; $c.Margin = '2,10,0,8'; $c.Content = T $t; $c.IsChecked = $v; $c.Add_Click($ao); $c }
    $nomes = 'Boas-vindas', 'Nosso combinado', 'O que ele faz', 'Seus arquivos', 'Tudo pronto'
    $paginas = @(
        { & $cab 'Vamos conhecer o seu PC' 'O programa lê a BIOS, a memória e a segurança, e explica tudo em palavras simples.'
            foreach ($i in @(0xE7B3, 'Ele lê', 'Em alguns segundos, sem mudar nada.'), @(0xE82F, 'Ele explica', 'O que está certo, o que pode melhorar e como resolver.'), @(0xE73E, 'Você decide', 'Nada acontece sem você querer.')) { $c = Novo-Cartao $i[0] $i[1] $i[2]; $c.Margin = '0,0,0,10'; & $por $c }
            $x = Novo-Texto 'Idioma' '#93A0AB'; $x.Margin = '0,12,0,6'; & $por $x; $wp = New-Object Windows.Controls.WrapPanel
            foreach ($i in Get-EmOrdem $Idiomas { Get-NomeIdioma $_ }) { $z = New-Object Windows.Controls.Button; $z.Style = $Win.Resources['Neutro']; $z.Content = Novo-Idioma $i; [Windows.Automation.AutomationProperties]::SetName($z, "$(Get-NomeIdioma $i), $($i.Nome)"); $z.Padding = '14,9'; $z.Tag = $i.Codigo; $z.Margin = '0,0,8,8'; if ($i.Codigo -eq $Idioma) { $z.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') }; $z.Add_Click({ param($quem) Trocar-Idioma $quem.Tag; & $mostrar }); $null = $wp.Children.Add($z) }; & $por $wp }
        { & $cab 'Um combinado rápido' 'São poucos pontos, para não ter surpresa depois.'
            & $grade @(@(0xE73E, 'Quem decide é você', $(if ($S.Ajustes) { 'Ler não muda nada. Um ajuste só acontece se você confirmar.' } else { 'O programa lê e orienta. Quem muda a BIOS é você.' })),
                @(0xE72E, 'Seus dados são seus', 'Ficam no seu PC, e o programa não envia nada. Ao abrir uma página ou ver se há versão nova, o site vê o seu endereço IP.'),
                @(0xE897, 'Ele pode errar', 'É um projeto pessoal e gratuito, sem garantia. Na dúvida, vale o manual da sua placa.'),
                @(0xE7FC, 'Sobre jogos', 'Ele confere o que os jogos pedem da BIOS. Não promete que o jogo vai abrir.'),
                @(0xE74E, 'Antes de mexer na BIOS', 'Tenha cópia dos seus arquivos e, se usa BitLocker, a chave de recuperação.'),
                $(if ($S.Ajustes) { @(0xE7BA, 'Esta é a versão de testes', 'Os ajustes ainda não foram provados na maioria das placas e podem deixar o PC sem ligar. Use só se souber recuperar.', $Cor.muda) } else { @(0xE7BA, 'Modo de teste', 'Vem desligado. Libera ajustes ainda não provados, que podem deixar o PC sem ligar.') }))
            $z = New-Object Windows.Controls.Button; $z.Style = $Win.Resources['Neutro']; $z.Content = T 'Ler os termos completos'; $z.HorizontalAlignment = 'Left'; $z.Padding = '12,5'; $z.FontSize = 13; $z.Add_Click({ Mostrar-Doc 'TERMOS.md' }); $null = $guia.BvFixo.Children.Add($z)   # fora da rolagem: em tela baixa, o aceite nao pode sumir
            if ($jaAceitou) { $x = Novo-Texto 'Você já aceitou os termos ao instalar.' $Cor.ok; $x.Margin = '2,12,0,8'; $null = $guia.BvFixo.Children.Add($x) }
            else { $null = $guia.BvFixo.Children.Add((& $caixa 'Li e concordo' $guia.Aceito { param($quem) $guia.Aceito = [bool]$quem.IsChecked; $guia.BvSeguir.IsEnabled = $guia.Aceito })) } }
        { & $cab 'O que você vai encontrar' 'Uma tela só responde o principal. O resto fica no menu, no canto de cima.'; & $por (Nova-Vitrine)
            & $grade @(@(0xE90F, 'Resolver um problema', 'Jogo que não abre, memória lenta, PC que não liga: a causa e os passos.'), @(0xE774, 'BIOS nova sem susto', 'Abre o site oficial e ajuda a conferir o modelo e a revisão.'),
                @(0xE950, 'Peças do PC', 'Placa-mãe, processador, memória, vídeo, discos e mais, em uma tela.'), @(0xE943, 'Modo nerd', 'Tudo o que dá para ler do PC, com busca.'),
                @(0xE8A5, 'Relatório para pedir ajuda', 'Sem número de série nem nome de usuário. Você lê antes de copiar.'), @(0xE82F, 'Termos explicados', 'TPM, Secure Boot, XMP e outros, em palavras simples.')) 3 }
        { & $cab 'Onde guardar seus arquivos?' 'O programa cria uma pasta só dele, no lugar que você quiser. Dá para mudar depois, no menu.'
            $bl = New-Object Windows.Controls.StackPanel; & $por $bl; Montar-Pasta $bl $guia
            $x = Novo-Texto 'O que vai para essa pasta' '#93A0AB'; $x.Margin = '0,20,0,8'; & $por $x
            $vai = @(@(0xE8A5, 'Relatórios', 'Só os que você salvar.'), @(0xE81C, 'Registros', 'O que o programa fez, das últimas 30 aberturas.')); if ($S.Ajustes) { $vai = @(, @(0xE74E, 'Backups da BIOS', 'As opções da sua placa, para você poder voltar.')) + $vai }; & $grade $vai $vai.Count
            $x = Novo-Texto 'Mais uma coisa' '#93A0AB'; $x.Margin = '0,20,0,0'; & $por $x
            & $por (& $caixa 'Ao abrir, me avise na tela se houver versão nova' $guia.Avisar { param($quem) $guia.Avisar = [bool]$quem.IsChecked }) }
        { & $cab 'Tudo pronto!' 'Clique em Começar. Leva alguns segundos, e ler não muda nada.'
            foreach ($i in @(0xE950, 'Placa, BIOS e peças', 'Modelo, versão da BIOS, processador, memória e placa de vídeo.'), @(0xE72E, 'Segurança e boot', 'UEFI, disco, TPM 2.0, Secure Boot e certificados da Microsoft.'), @(0xE9D5, 'Opções da BIOS', 'Só se a sua placa já tiver um mapa. Sem mapa, o resto funciona do mesmo jeito.')) { $c = Novo-Cartao $i[0] $i[1] $i[2]; $c.Margin = '0,0,0,10'; & $por $c }
            if ($S.Ajustes) { $c = Novo-Cartao 0xE74E 'Primeiro backup' 'Uma cópia das opções atuais, para você poder voltar.'; $c.Margin = '0,0,0,10'; & $por $c } })
    $mostrar = {
        $guia.BvPagina.Children.Clear(); $guia.BvFixo.Children.Clear(); & $paginas[$guia.P]; $guia.BvRolagem.ScrollToTop(); $guia.BvPontos.Children.Clear()
        foreach ($i in 0..($paginas.Count - 1)) {
            $l = New-Object Windows.Controls.StackPanel; $l.Orientation = 'Horizontal'; $l.Margin = '0,0,0,14'; $g = New-Object Windows.Controls.Grid; $g.Width = 28; $g.Height = 28; $e = New-Object Windows.Shapes.Ellipse; if ($i -le $guia.P) { $e.SetResourceReference([Windows.Shapes.Shape]::FillProperty, 'Destaque') } else { $e.Fill = '#2C343D' }; if ($i -lt $guia.P) { $e.Opacity = 0.45 }
            $x = Novo-Texto '' $(if ($i -eq $guia.P) { '#0E1512' } else { '#E8ECEF' }) 'SemiBold'; $x.Text = if ($i -lt $guia.P) { [string][char]0x2713 } else { "$($i + 1)" }; $x.HorizontalAlignment = 'Center'; $x.VerticalAlignment = 'Center'; $x.FontSize = 13; $x.LineHeight = 17; $null = $g.Children.Add($e); $null = $g.Children.Add($x)
            $n = Novo-Texto $nomes[$i] $(if ($i -eq $guia.P) { '#E8ECEF' } else { '#93A0AB' }) $(if ($i -eq $guia.P) { 'SemiBold' } else { 'Normal' }); $n.VerticalAlignment = 'Center'; $n.Margin = '12,0,0,0'; $null = $l.Children.Add($g); $null = $l.Children.Add($n); $null = $guia.BvPontos.Children.Add($l)
        }
        [Windows.Automation.AutomationProperties]::SetName($guia.BvPontos, (T "Passo $($guia.P + 1) de $($paginas.Count)"))
        $guia.BvVoltar.Visibility = if ($guia.P) { 'Visible' } else { 'Collapsed' }; $guia.BvVoltar.Content = T 'Voltar'; $guia.BvPe.Text = T 'Grátis e de código aberto.'; $guia.BvNao.Visibility = if ($guia.P -eq 1 -and -not $jaAceitou) { 'Visible' } else { 'Hidden' }; $guia.BvNao.Content = T 'Não aceito, sair'
        $guia.BvSeguir.Content = T $(if ($guia.P -eq 1 -and -not $jaAceitou) { 'Aceitar e continuar' } elseif ($guia.P -eq $paginas.Count - 1) { 'Começar' } else { 'Próximo' }); $guia.BvSeguir.IsEnabled = $guia.P -ne 1 -or $guia.Aceito
        if ($Anima) { $guia.BvPagina.BeginAnimation([Windows.UIElement]::OpacityProperty, (Novo-Movimento 0 1 200)) }; if ($guia.BvSeguir.IsEnabled) { $null = $guia.BvSeguir.Focus() }
    }
    $guia.BvVoltar.Add_Click({ $guia.P--; & $mostrar }); $guia.BvNao.Add_Click({ $w.Close() })
    $guia.BvSeguir.Add_Click({
            if ($guia.P -eq 1 -and -not $guia.Aceito) { return }; if ($guia.P -lt $paginas.Count - 1) { $guia.P++; & $mostrar; return }
            # so agora escreve no lugar escolhido: quem desiste no meio nao deixa pasta para tras
            try { Usar-Pasta $guia.Pasta } catch { Avisar $_.Exception.Message 'Warning'; $guia.P = 3; & $mostrar; return }
            $guia.Fim = $true; $w.Close()
        })
    & $mostrar; $null = $w.ShowDialog(); $S.JanelaBv = $null
    if ($guia.Fim) { Save-Config 'termos' $VersaoTermos; Save-Config 'avisar' $guia.Avisar }
    $guia.Fim
}
# --- Resolvedor ---
function Abrir-Resolvedor([string]$qual) {
    if (-not $S.Ctx) { return }
    $w = Nova-Janela 'resolvedor'
    $r = @{ Fazer = '' }; foreach ($x in 'Problemas', 'Resposta', 'Rolagem', 'BtDeNovo', 'BtExportar') { $r[$x] = $w.FindName($x) }
    $titulo = { param($t, $cor) $x = Novo-Texto $t $cor 'SemiBold'; $x.Margin = '0,14,0,6'; $null = $r.Resposta.Children.Add($x) }
    $linha = { param([string]$marca, [string]$t, $cor) $l = New-Object Windows.Controls.DockPanel; $m = Novo-Texto '' $cor 'SemiBold'; $m.Text = $marca; $m.Width = 26; $x = Novo-Texto '' '#E8ECEF'; $x.Text = $t; Ligar-Enderecos $x; $x.Margin = '0,0,0,6'; $null = $l.Children.Add($m); $null = $l.Children.Add($x); $null = $r.Resposta.Children.Add($l) }
    $mostrar = { param($id)
        $p = $S.Problemas | Where-Object Id -eq $id; $r.Resposta.Children.Clear(); $r.Rolagem.ScrollToTop()
        foreach ($b in $r.Problemas.Children) { if ($b -isnot [Windows.Controls.Button]) { continue }; if ($b.Tag -eq $id) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') } else { $b.BorderBrush = 'Transparent' } }
        $c1 = Novo-Texto $p.Causa $Cor[$p.Estado] 'SemiBold'; $c1.FontSize = 16; $c1.LineHeight = 24; $null = $r.Resposta.Children.Add($c1)
        foreach ($i in $p.Notas) { $x = Novo-Texto $i; $x.Margin = '0,6,0,0'; $null = $r.Resposta.Children.Add($x) }
        if ($p.Infos) { & $titulo 'O que foi lido neste PC' '#7FB8E6'; $q = 0; foreach ($i in $p.Infos) { $q++; $x = Novo-Par $(if ($Gravando -and $p.Id -eq 'programas') { "Programa $q" } else { $i.N }) $i.V $(if ($i.Ok -eq $false) { $Cor.nao } else { '#E8ECEF' }); $x.Margin = '0,0,0,4'; $null = $r.Resposta.Children.Add($x) } }
        $sl = $S.Diag.Slots
        if ($p.Id -eq 'slots' -and $sl.Melhor -and $sl.Estado -ne 'ok') {
            $x = Novo-DesenhoSlots $sl; $x.LayoutTransform = New-Object Windows.Media.ScaleTransform 0.75, 0.75; $x.HorizontalAlignment = 'Left'; $x.Margin = '0,8,0,0'; $null = $r.Resposta.Children.Add($x)
            $x = Novo-Texto 'É um exemplo: a ordem dos slots muda de uma placa para outra. Vale o manual.' '#93A0AB'; $x.FontSize = 13; $x.Margin = '0,6,0,0'; $null = $r.Resposta.Children.Add($x)
        }
        if ($p.Itens) { & $titulo 'O que foi conferido'  '#7FB8E6'; foreach ($i in $p.Itens) { if ($null -eq $i.Ok) { & $linha '?' "$(T $i.N): $(T 'não deu para ler')" $Cor.nao } elseif ($i.Ok) { & $linha ([string][char]0x2713) (T $i.N) $Cor.ok } else { & $linha '!' "$(T $i.N): $(T 'falta')" $Cor.muda } } }
        if ($p.Extras) { & $titulo 'Alguns anti-cheats também pedem' '#7FB8E6'; foreach ($i in $p.Extras) { & $linha 'i' "$(T $i.N): $(T $i.V)" '#93A0AB' }; $x = Novo-Texto 'É só informação. Mude apenas se o jogo pedir: a FACEIT exige por grupos de jogadores; a Riot, conforme a mensagem de erro.' '#93A0AB'; $x.FontSize = 13; $x.Margin = '26,0,0,0'; $null = $r.Resposta.Children.Add($x) }
        if ($p.Passos) {
            & $titulo $(switch ($p.Estado) { 'ok' { 'Se o problema continuar' } 'info' { if ($p.Id -eq 'bios') { 'Como saber' } else { 'O que fazer, nesta ordem' } } default { 'O que fazer, nesta ordem' } }) '#7FB8E6'; $n = 0
            foreach ($t in $p.Passos) {
                if ($t.StartsWith('> ')) { $k = New-Object Windows.Controls.TextBox; $k.Text = $t.Substring(2); $k.IsReadOnly = $true; $k.FontFamily = $Letra; $k.Padding = '10,6'; $k.Margin = '26,0,0,8'; $k.Background = '#14181D'; $k.Foreground = '#E8ECEF'; $k.BorderBrush = '#46515C'; [Windows.Automation.AutomationProperties]::SetName($k, (T 'Comando para copiar')); $null = $r.Resposta.Children.Add($k); continue }
                $n++; & $linha "$n." ((T $t) -replace '^\d\) ') '#7FB8E6'
            }
        }
        if ($p.Acao) { $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = T $p.Acao.T; $b.HorizontalAlignment = 'Left'; $b.Margin = '26,6,0,4'; $b.Tag = $p.Acao.F; $b.Add_Click({ param($quem) if ($quem.Tag -eq 'slots') { Save-Config 'slots_ok' ($S.Diag.Slots.Lista -join ',') } elseif ($quem.Tag -eq 'tela') { Save-Config 'tela_ok' ($S.Diag.Telas.Max -join ',') } else { Save-Config 'saude_desde' (Get-Date).ToString('o') }; $r.Fazer = 'analisar'; $w.DialogResult = $true }); $null = $r.Resposta.Children.Add($b) }
        if ($p.Abrir) { $b = New-Object Windows.Controls.Button; $b.Content = T 'Abrir no Windows'; $b.HorizontalAlignment = 'Left'; $b.Margin = '26,6,0,4'; $b.Tag = $p.Abrir; $b.ToolTip = T $(if ($p.Id -eq 'tela') { 'Configurações avançadas da tela' } else { 'Segurança do Windows, Isolamento de núcleo' }); $b.Add_Click({ param($quem) Abrir-Site $quem.Tag }); $null = $r.Resposta.Children.Add($b) }
        if ($p.Nao) { & $titulo 'Não faça' '#F0787A'; foreach ($t in $p.Nao) { & $linha ([string][char]0x2715) (T $t) '#F0787A' } }
        if ($p.Links.Count) {
            & $titulo 'Páginas oficiais' '#7FB8E6'; $wp = New-Object Windows.Controls.WrapPanel
            foreach ($k in $p.Links.Keys) { $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = T $k; $b.Tag = $p.Links[$k]; $b.ToolTip = $p.Links[$k]; $b.Padding = '12,5'; $b.FontSize = 13; $b.Margin = '0,0,8,6'; $b.Add_Click({ param($quem) Abrir-Site $quem.Tag }); $null = $wp.Children.Add($b) }
            $null = $r.Resposta.Children.Add($wp)
        }
    }
    $peso = @{ muda = 0; nao = 1; info = 2; ok = 3 }; $grupo = ''
    foreach ($p in @($S.Problemas | Where-Object Grupo -eq 'registro' | Sort-Object { $peso[$_.Estado] }) + @(Get-EmOrdem @($S.Problemas | Where-Object Grupo -ne 'registro') { T $_.Titulo })) {
        $gn = if ($p.Grupo -eq 'registro') { 'O que o Windows registrou' } else { 'Dúvidas comuns' }; if ($gn -ne $grupo) { $grupo = $gn; $x = Novo-Texto $gn '#93A0AB' 'SemiBold'; $x.FontSize = 13; $x.Margin = '4,4,0,8'; $null = $r.Problemas.Children.Add($x) }
        $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.HorizontalContentAlignment = 'Stretch'; $b.Padding = '14,10'; $b.Margin = '0,0,0,8'; $b.Tag = $p.Id
        $e = @{ ok = 'nada a resolver'; muda = 'pede atenção'; nao = 'sem resposta'; info = 'bom saber' }[$p.Estado]; $l = New-Object Windows.Controls.DockPanel; $l.MinHeight = 60
        $sinal = New-Object Windows.Controls.StackPanel; $sinal.Orientation = 'Horizontal'; $sinal.Margin = '0,4,0,0'; [Windows.Controls.DockPanel]::SetDock($sinal, 'Bottom')
        $i = New-Object Windows.Controls.TextBlock; $i.Text = [string][char]$(switch ($p.Estado) { 'ok' { 0xE73E } 'muda' { 0xE7BA } 'info' { 0xE946 } default { 0xE9CE } }); $i.FontFamily = 'Segoe MDL2 Assets'; $i.FontSize = 12; $i.Foreground = $Cor[$p.Estado]; $i.VerticalAlignment = 'Center'; $i.Margin = '0,1,7,0'
        $x = Novo-Texto $e $Cor[$p.Estado]; $x.FontSize = 13; $null = $sinal.Children.Add($i); $null = $sinal.Children.Add($x); $n1 = Novo-Texto $p.Titulo '#E8ECEF' 'SemiBold'; $n1.VerticalAlignment = 'Top'
        $null = $l.Children.Add($sinal); $null = $l.Children.Add($n1); $b.Content = $l; [Windows.Automation.AutomationProperties]::SetName($b, "$(T $p.Titulo). $(T $e)")
        $b.Add_Click({ param($quem) & $mostrar $quem.Tag }); $null = $r.Problemas.Children.Add($b)
    }
    $r.BtDeNovo.Add_Click({ $r.Fazer = 'analisar'; $w.DialogResult = $true }); $r.BtExportar.Add_Click({ $r.Fazer = 'exportar'; $w.DialogResult = $true })
    if (-not $qual) { $qual = @(@($S.Problemas | Where-Object Estado -eq 'muda') + @($r.Problemas.Children | Where-Object { $_ -is [Windows.Controls.Button] } | ForEach-Object { [pscustomobject]@{ Id = $_.Tag } }))[0].Id }
    if (-not ($S.Problemas | Where-Object Id -eq $qual)) { $qual = $S.Problemas[0].Id }
    & $mostrar $qual; $null = $w.ShowDialog()
    if ($r.Fazer -eq 'analisar') { Analisar } elseif ($r.Fazer -eq 'exportar') { Exportar-Relatorio }
}
$ui.BtResolver.Add_Click({ Executar { Abrir-Resolvedor } })
# --- Modo nerd ---
function Abrir-Nerd {
    # aproveita o que a tela principal ja leu. Depois de 5 minutos le de novo: temperatura, espaco e rede mudam
    if ($S.Detalhes -and ((Get-Date) - $S.LidoEm).TotalMinutes -ge 5) { $S.Detalhes = $null }
    while (-not $S.Detalhes) { $ui.Status.Text = T 'Lendo tudo, aguarde...'; $t = Iniciar-Detalhes; Aguardar-Fundo $t.T; Receber-Detalhes $t }
    $agora = try { Get-Agora } catch { @{} }
    $lista = @($S.Detalhes | ForEach-Object {
            $bios = $_.Grupo -eq 'Opções da BIOS'   # os nomes vem da BIOS e ficam como sao
            [pscustomobject]@{ Grupo = T $_.Grupo; Item = $(if ($bios) { $_.Item } else { T $_.Item }); Valor = $(if ($bios) { $_.Valor } elseif ($agora[$_.Item]) { T $agora[$_.Item] } else { T $_.Valor }) } })
    $w = Nova-Janela 'nerd'
    $n = @{ So = ''; Vista = @() }; foreach ($x in 'Busca', 'Grupos', 'Linhas', 'TxConta', 'BtCopiar', 'BtSalvar') { $n[$x] = $w.FindName($x) }
    $mostrar = {
        $n.Vista = @(Select-Detalhes $lista $n.So $n.Busca.Text.Trim()); $n.Linhas.ItemsSource = $n.Vista; $n.TxConta.Text = T "$($n.Vista.Count) de $($lista.Count) itens"
        foreach ($b in $n.Grupos.Children) { if ($b.Tag -eq $n.So) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') } else { $b.BorderBrush = 'Transparent' } }
    }
    foreach ($g in @('') + @($lista | ForEach-Object Grupo | Select-Object -Unique)) {
        $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = if ($g) { $g } else { T 'Tudo' }; $b.Tag = $g; $b.Padding = '12,5'; $b.FontSize = 13; $b.Margin = '0,0,6,6'
        $b.Add_Click({ param($quem) $n.So = $quem.Tag; & $mostrar }); $null = $n.Grupos.Children.Add($b)
    }
    $n.Busca.Add_TextChanged({ & $mostrar })
    $n.BtCopiar.Add_Click({ $n.TxConta.Text = T $(if (Copiar-Texto (Format-Detalhes $n.Vista)) { 'Copiado' } else { 'Não consegui copiar' }) })
    $n.BtSalvar.Add_Click({
            $null = New-Item -ItemType Directory -Force "$Dados\relatorios"; $arq = "nerd_$(Get-Date -Format yyyyMMdd_HHmmss).txt"
            [IO.File]::WriteAllText("$Dados\relatorios\$arq", (Format-Detalhes $n.Vista), [Text.UTF8Encoding]::new($true)); Registrar "Relatório salvo em relatorios\$arq"; $n.TxConta.Text = T "Relatório salvo em relatorios\$arq"
        })
    Mostrar-Rodape; & $mostrar; $w.Add_ContentRendered({ $null = $n.Busca.Focus() }); $null = $w.ShowDialog()
}
$ui.BtNerd.Add_Click({ Executar { if ($S.Ctx) { Abrir-Nerd } } })
function Mostrar-Como {
    $w = Nova-Janela 'como'
    $w.FindName('AvisoTeste').Visibility = if ($S.Ajustes) { 'Visible' } else { 'Collapsed' }
    foreach ($i in @(0xE7B3, '1. Ele lê', 'BIOS, memória, segurança e peças. Ler não muda nada.'), @(0xE82F, '2. Ele explica', 'Diz o que está certo, o que pode melhorar e como resolver, em palavras simples.'),
        $(if ($S.Ajustes) { @(0xE73E, '3. Você decide', 'Antes de mudar algo, mostra a lista, faz um backup e pede confirmação. Depois de reiniciar, confere se a placa aceitou.') } else { @(0xE73E, '3. Você decide', 'Esta versão não muda a BIOS nem o Windows. Quem segue os passos é você.') })) { $null = $w.FindName('Passos').Children.Add((Novo-Cartao $i[0] $i[1] $i[2])) }
    foreach ($g in $Guias | Group-Object Grupo) {
        $x = Novo-Texto $g.Name '#7FB8E6' 'SemiBold'; $x.Margin = '0,10,0,6'; $null = $w.FindName('Termos').Children.Add($x); $wp = New-Object Windows.Controls.WrapPanel; $null = $w.FindName('Termos').Children.Add($wp)
        foreach ($i in $g.Group) { $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = T $i.Titulo; $b.Tag = $i.Id; $b.Padding = '12,6'; $b.FontSize = 13; $b.Margin = '0,0,8,8'; $b.Add_Click({ param($quem) Abrir-Guias $quem.Tag }); $null = $wp.Children.Add($b) }
    }
    $w.FindName('BtTutorial').Add_Click({ $w.DialogResult = $true })
    if ($w.ShowDialog()) { Abrir-Tutorial }
}
$ui.BtComo.Add_Click({ Mostrar-Como })

# --- Guias: a biblioteca do programa. Os textos ficam em guias.ps1 ---
# O que foi lido neste PC sobre o tema: { N; V; Tom }.
function Get-NoSeuPc($g) {
    if (-not $S.Ctx -or $Demo) { return }
    $d = $S.Diag; $sim = { param($n, $ok, $bom = 'ativo', $mau = 'desativado') @{ N = $n; V = $(if ($ok) { $bom } else { $mau }); Tom = $(if ($ok) { 'ok' } else { 'muda' }) } }; $so = { param($n, $v) if ($v) { @{ N = $n; V = "$v"; Tom = '' } } }
    switch ($g.Id) {
        { $_ -in 'entrar', 'boot' } { if ($k = Get-Tecla $d) { & $so 'Tecla da BIOS neste PC' $k.B; & $so 'Tecla do menu de boot' $k.M } }
        'atualizar' { & $so 'Sua BIOS' $d.Bios } 'revisao' { if ($d.Rev) { & $so 'Revisão da placa' (Get-TextoRevisao $d) } }
        'csm' { & $sim 'Boot' $d.Uefi 'UEFI' 'Legacy' } 'gpt' { & $sim 'Disco do Windows' ($d.Particao -eq 'GPT') 'GPT' $d.Particao }
        'secureboot' { & $sim 'Secure Boot' $d.SbLigado; & $so 'Chaves' (Get-TextoChaves $d) } 'tpm' { & $sim 'TPM 2.0' $d.Tpm2 'ativo' 'inativo ou ausente' }
        'bitlocker' { $u = @(Get-VolumesProtegidos | ForEach-Object DriveLetter | Where-Object { $_ }); & $so 'BitLocker' $(if ($u) { "ligado em $($u -join ', ')" } else { 'desligado' }) }
        'vbs' { & $so 'Segurança por virtualização (VBS)' $d.Vbs; & $so 'Integridade da memória (HVCI)' $d.Hvci }
        { $_ -in 'xmp', 'velocidade' } { & $so 'Velocidade agora' $(if ($d.MemAtual) { "$($d.MemAtual) MT/s" }); & $so 'Velocidade anunciada' $(if ($d.MemAnunciada) { "$($d.MemAnunciada) MT/s" }); & $so 'Perfil gravado no pente' $d.MemPerfil }
        'slots' { if ($d.Slots) { @{ N = 'Slots usados'; V = "$($d.MemSlots) ($(Get-TextoSlots $d.Slots.Lista))"; Tom = $(if ($d.Slots.Estado -eq 'ok') { 'ok' } else { 'muda' }) } } else { & $so 'Slots usados' $d.MemSlots } }
        'svm' { & $sim 'Virtualização' $d.Virt } 'energia' { & $sim 'Windows' (-not $S.Ctx.Sem24h) 'não suspende nem hiberna' 'suspende ou hiberna sozinho' }
        'nucleos' { if ($d.Threads) { & $sim 'Núcleos ativos' ($d.NucleosAtivos -ge $d.Nucleos) "$($d.NucleosAtivos) de $($d.Nucleos)" "$($d.NucleosAtivos) de $($d.Nucleos)"; & $so 'Threads' $d.Threads; if ($d.Limite) { & $sim 'Número de processadores no msconfig' (-not $d.Limite.Processadores) 'desmarcado, certo' "marcado em $($d.Limite.Processadores): desmarque" } } }
        'registros' { foreach ($p in @($S.Problemas | Where-Object Grupo -eq 'registro' | Select-Object -First 3)) { @{ N = $p.Titulo; V = $p.Causa; Tom = $p.Estado } } }
        'peso' { $q = [Diagnostics.Process]::GetCurrentProcess(); & $so 'Memória usada pelo programa agora' "$([math]::Round($q.PrivateMemorySize64 / 1MB)) MB" }
    }
}
# Desenho dos 4 slots: cheio = tem pente; marca = recomendado.
function Novo-DesenhoSlots($sl) {
    $l = New-Object Windows.Controls.StackPanel; $l.Orientation = 'Horizontal'; $l.Margin = '0,6,0,10'
    $cpu = New-Object Windows.Controls.Border; $cpu.Width = 84; $cpu.Height = 84; $cpu.CornerRadius = 6; $cpu.Background = '#2C343D'; $cpu.BorderBrush = '#46515C'; $cpu.BorderThickness = 1; $cpu.VerticalAlignment = 'Center'; $cpu.Margin = '0,0,22,0'; $x = Novo-Texto 'Processador' '#93A0AB'; $x.FontSize = 12; $x.HorizontalAlignment = 'Center'; $x.VerticalAlignment = 'Center'; $cpu.Child = $x; $null = $l.Children.Add($cpu)
    foreach ($n in 'A1', 'A2', 'B1', 'B2') {
        $c = New-Object Windows.Controls.StackPanel; $c.Width = 62; $b = New-Object Windows.Controls.Border; $b.Width = 22; $b.Height = 120; $b.CornerRadius = 4; $b.BorderThickness = 2; $b.BorderBrush = '#74818D'
        if ($n -in $sl.Lista) { $b.SetResourceReference([Windows.Controls.Border]::BackgroundProperty, 'Destaque') }
        $t1 = Novo-Texto '' '#E8ECEF' 'SemiBold'; $t1.Text = "$($NumeroSlot[$n])"; $t2 = Novo-Texto '' '#93A0AB'; $t2.Text = $n; $t2.FontSize = 12; $t3 = Novo-Texto $(if ($n -in 'A2', 'B2') { 'melhor' } else { ' ' }) $Cor.ok; $t3.FontSize = 12
        foreach ($e in $t1, $b, $t2, $t3) { $e.HorizontalAlignment = 'Center'; $null = $c.Children.Add($e) }; $null = $l.Children.Add($c)
    }
    $q = New-Object Windows.Controls.StackPanel; $null = $q.Children.Add($l); $x = Novo-Texto $(if ($sl) { "Pentes nos slots $(Get-TextoSlots $sl.Lista). Os melhores são 2 e 4." } else { 'Os melhores são 2 e 4.' }); $x.FontSize = 13; $null = $q.Children.Add($x); $q   # o desenho tambem por escrito
}
# Guias que tem todas as palavras, sem ligar para acento; se nenhum tiver, os que tem mais delas.
function Find-Guia([string[]]$palavras) {
    $palavras = @($palavras | Where-Object { $_ }); if (-not $palavras) { return }
    $cmp = [Globalization.CultureInfo]::InvariantCulture.CompareInfo; $op = [Globalization.CompareOptions]'IgnoreCase, IgnoreNonSpace'
    $nota = @(foreach ($g in $Guias) {
            $txt = (@($g.Titulo) + @($g.Partes | ForEach-Object { $_.T; $_.X }) | ForEach-Object { T "$_" }) -join ' '; $txt += " $($g.Busca)"; if ($g.Id -eq 'anticheat') { $txt += " $($JogosPedem -join ' ')" }
            [pscustomobject]@{ Id = $g.Id; N = @($palavras | Where-Object { $cmp.IndexOf($txt, $_, $op) -ge 0 }).Count } })
    $max = ($nota | Measure-Object N -Maximum).Maximum; if ($max) { $nota | Where-Object N -eq $max | ForEach-Object Id }
}
function Abrir-Guias([string]$id, [string]$Aba = 'todos') {
    $trilha = @(Get-GuiasUso $S.Uso $S.MeusItens); if (-not $id) { $id = if ($Aba -eq 'uso' -and $trilha) { $trilha[0] } else { 'entrar' } }
    $w = Nova-Janela 'guias'; $lista = $w.FindName('Lista'); $pag = $w.FindName('Pagina'); $busca = $w.FindName('Busca'); $est = @{ Id = $id; Tutorial = $false; Aba = $Aba; Tudo = $false; Completo = $false }
    $por = { param($x) $null = $pag.Children.Add($x) }
    $teclas = {
        & $cab 'Tecla de cada marca'; $minha = if ($S.Diag) { Get-Tecla $S.Diag }; $q = New-Object Windows.Controls.StackPanel
        foreach ($i in @(@{ N = 'Marca'; B = 'Abrir a BIOS'; M = 'Menu de boot' }) + $TeclasMarca) {
            $l = New-Object Windows.Controls.Grid; $eu = $minha -and $i.N -eq $minha.N; $cx = New-Object Windows.Controls.Border; $cx.Padding = '12,6'; $cx.CornerRadius = 6; $cx.Child = $l; if ($eu) { $cx.Background = '#245FD08A' } elseif ($i.N -eq 'Marca') { $cx.Background = '#14181D' }
            foreach ($c in 0..2) { $cd = New-Object Windows.Controls.ColumnDefinition; $cd.Width = New-Object Windows.GridLength $(if ($c) { 1.0 } else { 1.4 }), 'Star'; $l.ColumnDefinitions.Add($cd); $x = Novo-Texto "$(@($i.N, $i.B, $i.M)[$c])$(if ($eu -and -not $c) { ' (o seu)' })" $(if ($eu) { '#E8ECEF' } elseif ($i.N -eq 'Marca') { '#93A0AB' } else { '#D5DBE0' }) $(if ($eu -or $i.N -eq 'Marca') { 'SemiBold' } else { 'Normal' }); [Windows.Controls.Grid]::SetColumn($x, $c); $null = $l.Children.Add($x) }
            $null = $q.Children.Add($cx) }
        & $por $q; foreach ($i in 'Costuma ser assim, mas o modelo pode mudar. A primeira tela do PC quase sempre mostra a tecla certa. Em outras marcas, veja no manual.', 'No Acer, o menu pode vir desligado: na BIOS, ligue F12 Boot Menu. No HP, aperte Esc e depois a outra tecla.', 'Em teclado 60%, F8 costuma ser Fn e 8, F11 é Fn e o sinal de menos, e F12 é Fn e o sinal de igual. Nem todo teclado aceita isso antes de o Windows abrir. Com Bluetooth, use o cabo.', 'Com BitLocker ligado, tenha a chave de recuperação à mão: o Windows pode pedir.') { $x = Novo-Texto $i '#B4BEC7'; $x.FontSize = 13; $x.LineHeight = 20; $x.Margin = '0,8,0,0'; & $por $x }
    }
    $cab = { param($x) $y = Novo-Texto $x '#7FB8E6' 'SemiBold'; $y.Margin = '0,16,0,6'; & $por $y }
    $passos = { param($itens, [switch]$Pontos) $n = 0; foreach ($i in $itens) { $n++; $l = New-Object Windows.Controls.DockPanel; $m = Novo-Texto '' '#7FB8E6' 'SemiBold'; $m.Text = $(if ($Pontos) { [string][char]0x2022 } else { "$n." }); $m.Width = 26; $x = Novo-Texto $i '#E8ECEF'; Ligar-Enderecos $x; $x.Margin = '0,0,0,6'; $null = $l.Children.Add($m); $null = $l.Children.Add($x); & $por $l } }
    $mostrar = {
        $g = $Guias | Where-Object Id -eq $est.Id; $pag.Children.Clear(); $w.FindName('Rolagem').ScrollToTop()
        foreach ($b in $lista.Children) { if ($b -is [Windows.Controls.Button]) { [Windows.Automation.AutomationProperties]::SetName($b, "$($b.Content.Text)$(if ($b.Tag -eq $g.Id) { " ($(T 'aberto'))" })"); if ($b.Tag -eq $g.Id) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') } else { $b.BorderBrush = 'Transparent' } } }
        $cb = New-Object Windows.Controls.DockPanel; $fav = $g.Id -in $S.Favoritos; $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Background = 'Transparent'; $b.FontFamily = 'Segoe MDL2 Assets'; $b.FontSize = 18; $b.Padding = '9,7'; $b.VerticalAlignment = 'Top'; $b.Content = [string][char]$(if ($fav) { 0xE735 } else { 0xE734 }); $b.Foreground = $(if ($fav) { $Cor.muda } else { '#93A0AB' }); $b.ToolTip = T $(if ($fav) { 'Tirar dos favoritos' } else { 'Pôr nos favoritos' }); [Windows.Automation.AutomationProperties]::SetName($b, $b.ToolTip); $b.Tag = 'estrela'
        [Windows.Controls.DockPanel]::SetDock($b, 'Right'); $b.Add_Click({ $S.Favoritos = @(if ($est.Id -in $S.Favoritos) { $S.Favoritos | Where-Object { $_ -ne $est.Id } } else { $S.Favoritos; $est.Id }); if (-not $Demo) { Save-Config 'favoritos' ($S.Favoritos -join ',') }; & $listar; & $mostrar; foreach ($o in $pag.Children[0].Children) { if ($o.Tag -eq 'estrela') { $null = $o.Focus() } } }); $null = $cb.Children.Add($b)
        $x = Novo-Texto $g.Titulo '#E8ECEF' 'SemiBold'; $x.FontSize = 22; $x.LineHeight = 30; $null = $cb.Children.Add($x); & $por $cb
        # janela larga: outros guias do mesmo assunto ao lado
        $rel = $w.FindName('Relacionados'); $rel.Children.Clear(); $x = Novo-Texto 'Guias relacionados' '#93A0AB' 'SemiBold'; $x.FontSize = 13; $x.Margin = '0,0,0,8'; $null = $rel.Children.Add($x)
        foreach ($o in @($Guias | Where-Object { $_.Grupo -eq $g.Grupo -and $_.Id -ne $g.Id } | Select-Object -First 6)) { $null = $rel.Children.Add((& $botao $o)) }
        # do Avancado em diante, o que esta escolhido na BIOS desta placa; no Nerd, tambem o endereco e as escolhas
        $lidos = @(if ($S.Tecnico -and $g.Regra) { Get-Lidos $(if ($g.Regra -eq 'above4g') { 'above4g', 'rebar' } else { $g.Regra }) $S.Perguntas }); $pc = @(Get-NoSeuPc $g)
        if ($pc -or $lidos) {
            $q = New-Object Windows.Controls.Border; $q.Background = '#14181D'; $q.CornerRadius = 8; $q.Padding = '14,10'; $q.Margin = '0,10,0,4'; $l = New-Object Windows.Controls.StackPanel; $q.Child = $l
            $x = Novo-Texto 'No seu PC' '#93A0AB'; $x.FontSize = 13; $null = $l.Children.Add($x); foreach ($i in $pc) { $null = $l.Children.Add((Novo-Par $i.N $i.V $(if ($i.Tom) { $Cor[$i.Tom] } else { '#E8ECEF' }))) }
            foreach ($i in $(if ($S.Nivel -eq 'nerd') { $lidos } else { $lidos | Sort-Object Nome, Texto -Unique })) {
                $null = $l.Children.Add((Novo-Lido $i)); if ($S.Nivel -ne 'nerd') { continue }
                foreach ($e in @('Onde fica', $i.Onde), @('Escolhas', $i.Escolhas)) { if ($e[1]) { $x = Novo-Texto '' '#93A0AB'; $x.FontSize = 13; $x.Margin = '16,0,0,0'; $x.Text = "$(T $e[0]): "; $r = New-Object Windows.Documents.Run $e[1]; $r.FontFamily = $Letra; $r.FontSize = 13; $x.Inlines.Add($r); $null = $l.Children.Add($x) } }
            }
            & $por $q
        }
        $curto = $S.Nivel -eq 'iniciante' -and -not $est.Completo -and @($g.Partes | Where-Object { $_.T -in $ParteExtra }).Count
        foreach ($p in $g.Partes) {
            if ($curto -and $p.T -in $ParteExtra) { continue }
            if ($p.T -eq '@jogos') { & $cab 'O que cada jogo pede'; & $passos $JogosPedem -Pontos; $x = Novo-Texto 'Conferido nas páginas oficiais em 26/12/2026.' '#93A0AB'; $x.FontSize = 13; & $por $x; continue }
            if ($p.T -eq '@slots') { & $por (Novo-DesenhoSlots $S.Diag.Slots); continue }
            if ($p.T -eq '@teclas') { & $teclas; continue }
            if ($p.T) { & $cab $p.T }
            if ($p.T -eq 'Dúvidas comuns') { for ($n = 0; $n + 1 -lt $p.X.Count; $n += 2) { $x = Novo-Texto $p.X[$n] '#E8ECEF' 'SemiBold'; $x.Margin = '0,4,0,2'; & $por $x; $x = Novo-Texto $p.X[$n + 1] '#D5DBE0'; Ligar-Enderecos $x; $x.LineHeight = 22; $x.Margin = '0,0,0,10'; & $por $x }; continue }
            if ($p.X -is [array]) { & $passos $p.X -Pontos:($p.T -in 'Outras montagens', 'Como pensar', 'O que ele faz com essa permissão', 'O que fica guardado no seu PC', 'Onde fica') } else { $x = Novo-Texto $p.X '#D5DBE0'; $x.LineHeight = 22; if (-not $p.T) { $x.Margin = '0,8,0,0' }; & $por $x }
        }
        if ($g.Id -eq 'registros' -and $S.Ctx) { $b = New-Object Windows.Controls.Button; $b.Content = T 'Resolver um problema'; $b.HorizontalAlignment = 'Left'; $b.Margin = '0,8,0,0'; $b.Add_Click({ $est.Resolver = $true; $w.Close() }); & $por $b }
        if ($g.Id -eq 'visor') { $b = New-Object Windows.Controls.Button; $b.Content = T 'Abrir o criador de telinhas'; $b.HorizontalAlignment = 'Left'; $b.Margin = '0,8,0,0'; $b.Add_Click({ Abrir-Telinhas }); & $por $b; $b = New-Object Windows.Controls.Button; $b.Content = T 'Salvar os fundos'; $b.HorizontalAlignment = 'Left'; $b.Margin = '0,8,0,0'; $b.Add_Click({ try { $p = Salvar-Fundos $Dados; Registrar 'Fundos do visor salvos'; Abrir-NoExplorador "`"$p`"" } catch { Avisar "Não consegui salvar os fundos em:`n$Dados`n`n$($_.Exception.Message)" 'Warning' } }); & $por $b }
        if ($g.Id -eq 'energia') { & $cab 'Mudar'; $b = New-Object Windows.Controls.Button; $b.Content = T 'Abrir no Windows'; $b.HorizontalAlignment = 'Left'; $b.Add_Click({ Abrir-Site 'ms-settings:powersleep' }); & $por $b }
        elseif ($g.Regra) {
            & $cab 'Mudar nesta placa'; $r = $g.Regra; $ops = @($S.Perguntas | Where-Object { $_.Nome -match $Regras[$r].nomes -or ($r -eq 'above4g' -and $_.Nome -match $Regras.rebar.nomes) })
            foreach ($o in $ops) { if ($S.Nivel -eq 'nerd' -and $o.Nome -in $lidos.Nome) { continue }; $x = Novo-Texto '' '#E8ECEF' 'SemiBold'; $x.Text = $o.Nome; & $por $x; $x = Novo-Texto "Agora: $(($o.Opcoes | Where-Object Ativa | Select-Object -First 1).Texto). Escolhas: $(@($o.Opcoes | ForEach-Object Texto) -join ', ')."; $x.Margin = '0,0,0,8'; & $por $x }
            if (-not $ops) { $x = Novo-Texto 'Esta placa ainda não tem mapa, então o nome da opção pode ser outro. Procure no manual pelo nome deste guia.'; $x.Margin = '0,0,0,8'; & $por $x }
            & $passos @('Se usa BitLocker, guarde antes a chave de recuperação.', 'Clique em Entrar na BIOS, aqui embaixo.', 'Procure a opção pelo nome. Se houver um modo avançado, abra (em geral F7 ou F2).', 'Anote o valor atual, para poder voltar, e escolha o novo.', 'Salve com F10. Depois, abra este programa e veja como ficou.')
        }
        if ($g.Regra -and $g.Id -ne 'energia' -or $g.Id -in 'entrar', 'boot') { $b = New-Object Windows.Controls.Button; $b.Content = T $(if ($g.Id -eq 'boot') { 'Escolher por onde iniciar' } else { 'Entrar na BIOS' }); $b.HorizontalAlignment = 'Left'; $b.Margin = '0,8,0,0'; $b.Tag = $g.Id; $b.Add_Click({ param($quem) Abrir-EntrarBios -Menu:($quem.Tag -eq 'boot') }); & $por $b }
        if ($curto) { $x = Novo-Texto ''; $x.Margin = '0,18,0,0'; $x.Tag = 'completo'; $x.Inlines.Add((Novo-Link 'Ver o guia completo' { $est.Completo = $true; & $mostrar; $null = $w.FindName('Rolagem').Focus() })); & $por $x }
    }
    $botao = { param($g, [string]$n) $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.HorizontalContentAlignment = 'Left'; $b.Padding = '14,8'; $b.Margin = '0,0,0,6'; $b.Tag = $g.Id; $x = New-Object Windows.Controls.TextBlock; $x.Text = "$n$(T $g.Titulo)"; $x.TextWrapping = 'Wrap'; $b.Content = $x; if ($g.Id -eq $est.Id) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') }
        $b.Add_Click({ param($quem) $deLado = $quem.Parent -ne $lista; $est.Id = $quem.Tag; $est.Completo = $false; & $mostrar; if ($deLado) { $null = $w.FindName('Rolagem').Focus() } }); $b }
    $abas = { $ab = $w.FindName('Abas'); $ab.Children.Clear()
        $nomes = [ordered]@{ todos = 'Todos'; favoritos = 'Favoritos' }; if ($trilha) { $nomes['uso'] = $Usos[$S.Uso].T }; foreach ($x in $Guias.Grupo | Select-Object -Unique) { $nomes[$x] = $x }
        foreach ($a in $nomes.GetEnumerator()) {
            $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Padding = '12,6'; $b.Margin = '0,0,6,6'; $b.Tag = $a.Key; $b.Content = T $a.Value; $eu = $a.Key -eq $est.Aba -and -not $busca.Text; if ($eu) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') } else { $b.Background = 'Transparent' }
            [Windows.Automation.AutomationProperties]::SetName($b, "$($b.Content)$(if ($eu) { " ($(T 'aberto'))" })"); $b.Add_Click({ param($quem) $est.Aba = $quem.Tag; $est.Tudo = $false; if ($busca.Text) { $busca.Text = '' } else { & $listar }; foreach ($o in $w.FindName('Abas').Children) { if ($o.Tag -eq $est.Aba) { $null = $o.Focus() } } }); $null = $ab.Children.Add($b) } }
    $listar = {
        $lista.Children.Clear(); $q = @($busca.Text.Trim() -split '\s+' | Where-Object { $_ }); $w.FindName('Dica').Visibility = if ($busca.Text) { 'Collapsed' } else { 'Visible' }; $grupo = ''; & $abas
        $rot = { param($n) $x = Novo-Texto $n '#93A0AB' 'SemiBold'; $x.FontSize = 13; $x.Margin = '4,10,0,6'; $null = $lista.Children.Add($x) }; $favs = @($Guias | Where-Object { $_.Id -in $S.Favoritos }); $pai = $est.Aba
        # a busca olha todos os guias, em qualquer aba e nivel
        $ver = if ($q) { $acha = @(Find-Guia $q); $Guias | Where-Object { $_.Id -in $acha } } elseif ($pai -eq 'todos') { $Guias } elseif ($pai -eq 'favoritos') { $favs } elseif ($pai -eq 'uso') { foreach ($i in $trilha) { $Guias | Where-Object Id -eq $i } } else { $Guias | Where-Object Grupo -eq $pai }
        $ver = @($ver); $fora = 0; if (-not $q -and $pai -notin 'favoritos', 'uso' -and -not $est.Tudo) { $fora = @($ver | Where-Object { -not (Test-NoNivel $_.Id $S.Nivel) }).Count; $ver = @($ver | Where-Object { Test-NoNivel $_.Id $S.Nivel }) }
        if (-not $q -and $pai -eq 'todos' -and $favs) { & $rot 'Favoritos'; foreach ($g in $favs) { $null = $lista.Children.Add((& $botao $g)) } }
        $n = 0; foreach ($g in $ver) { $n++
            if (($q -or $pai -eq 'todos') -and $g.Grupo -ne $grupo) { $grupo = $g.Grupo; & $rot $grupo }
            $null = $lista.Children.Add((& $botao $g $(if ($pai -eq 'uso' -and -not $q) { "$n.  " }))) }
        if ($fora) { $x = Novo-Texto ''; $x.Margin = '4,6,0,0'; $x.Inlines.Add((Novo-Link $(if ($fora -eq 1) { 'mais 1 guia, de outro nível' } else { "mais $fora guias, de outro nível" }) { $est.Tudo = $true; & $listar; $null = $lista.Children[$lista.Children.Count - 1].Focus() })); $null = $lista.Children.Add($x) }
        if (-not $lista.Children.Count) { $null = $lista.Children.Add((Novo-Texto $(if ($q) { 'Nada com esse nome. Tente outra palavra.' } else { 'Nenhum favorito ainda. Abra um guia e clique na estrela.' }) '#93A0AB')) }
    }
    $nivelar = { $z = $w.FindName('NivelGuias'); $z.Children.Clear(); $null = $z.Children.Add((Novo-EscolhaNivel)) }; $S.AoNivel = { & $nivelar; Focar-Escolha $w.FindName('NivelGuias') $S.Nivel; $est.Tudo = $false; $est.Completo = $false; & $listar; & $mostrar }; & $nivelar
    $largo = { $w.FindName('CaixaRelacionados').Visibility = if ($w.ActualWidth -ge 1380) { 'Visible' } else { 'Collapsed' } }; $w.Add_SizeChanged($largo)
    $busca.Add_TextChanged({ & $listar }); $bt = $w.FindName('BtTutorial'); $bt.Visibility = if ($S.Ctx -and -not $S.JanelaBv -and @($Win.OwnedWindows | Where-Object IsVisible).Count -eq 0) { 'Visible' } else { 'Collapsed' }; $bt.Add_Click({ $est.Tutorial = $true; $w.Close() })
    & $listar; & $mostrar; $w.Add_ContentRendered({ $null = $busca.Focus() }); $null = $w.ShowDialog(); $S.AoNivel = $null
    if ($est.Tutorial) { Abrir-Tutorial } elseif ($est.Resolver -and -not @($Win.OwnedWindows | Where-Object IsVisible).Count) { Executar { Abrir-Resolvedor } }
}
$ui.BtGuias.Add_Click({ Abrir-Guias })

# --- Pensa em upgrade? ---
$NomeFonte = [ordered]@{ ok = 'atende com folga'; muda = 'atende no limite'; erro = 'fonte fraca' }
# Botao de peca, com a cor do veredito. Serve ao upgrade e ao Montar um PC.
$SinalPeca = @{ ok = [string][char]0x2713; muda = '!'; erro = [string][char]0x2715; info = 'i' }
function Pintar-Peca($b, [string]$texto, [string]$tom, [string]$diz, [bool]$escolhido) {
    $b.Content = "$(if ($tom) { "$($SinalPeca[$tom])  " })$texto"; [Windows.Automation.AutomationProperties]::SetName($b, "$texto$(if ($diz) { ", $(T $diz)" })$(if ($escolhido) { " ($(T 'escolhido'))" })")
    if ($tom) { $b.Foreground = $Cor[$tom]; $b.Background = $Cor[$tom] -replace '^#', '#1A' } else { $b.ClearValue([Windows.Controls.Control]::ForegroundProperty); $b.ClearValue([Windows.Controls.Control]::BackgroundProperty) }
    if ($escolhido) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') } else { $b.BorderBrush = 'Transparent' }
}

# --- Montar um PC do zero: nao le nada deste computador. So o banco, a compatibilidade e a conta da fonte ---
$NomeChip = @{ ok = 'aceita'; muda = 'aceita, com cuidado'; erro = 'não aceita' }
$NomeCabe = @{ ok = 'cabe'; erro = 'não cabe' }
$DizTamanho = [ordered]@{ 'E-ATX' = 'E-ATX: a maior, com até 30,5 x 33 cm. É de PCs de ponta, e só cabe em gabinete grande.'; 'ATX' = 'ATX: o tamanho mais comum, com 30,5 x 24,4 cm. Costuma ter mais encaixes para placas e SSDs.'; 'Micro-ATX' = 'Micro-ATX: mais curta, com até 24,4 x 24,4 cm. Atende a maioria das pessoas e cabe em quase todo gabinete.'; 'Mini-ITX' = 'Mini-ITX: a menor, com 17 x 17 cm. É para PCs pequenos: tem 1 slot de placa de vídeo e, em geral, 2 de memória.' }
$Gabinetes = [ordered]@{ 'E-ATX' = 'Torre grande (E-ATX)'; 'ATX' = 'Torre média (ATX)'; 'Micro-ATX' = 'Compacto (Micro-ATX)'; 'Mini-ITX' = 'Pequeno (Mini-ITX)' }
function Abrir-Montar {
    $w = Nova-Janela 'montar'; $k = @{}; foreach ($n in 'Soquetes', 'Cpus', 'Chipsets', 'MarcaMae', 'Tamanho', 'TxTamanho', 'TxModelos', 'Modelos', 'FichaMae', 'Marcas', 'Placas', 'MemTipo', 'MemPentes', 'MemGb', 'MemVel', 'Nvme', 'Ssd', 'Hds', 'Water', 'Gabinetes', 'Fontes', 'FonteW', 'Resumo', 'BtCopiar', 'BtLimpar') { $k[$n] = $w.FindName($n) }
    $banco = Get-Banco; $zero = @{ Cpu = $null; Chip = ''; Mae = $null; MarcaMae = 'ASUS'; Tam = 'todos'; Placa = $null; Tipo = 'DDR5'; Pentes = 2; Gb = 16; Vel = 0; Water = 'nao'; Nvme = 1; Ssd = 0; Hds = 0; Gab = '' }; $e = @{ Soq = 'AM5'; Marca = 'NVIDIA'; Texto = '' }; foreach ($n in $zero.Keys) { $e[$n] = $zero[$n] }
    $semPlaca = [pscustomobject]@{ nome = ''; watts = 0; fonte = 0 }; $todas = @(@($banco.placas) + @($banco.placas_antigas) | Sort-Object ordem); $cpus = @($banco.processadores | Sort-Object geracao, nucleos, l3, ghz -Descending)
    $fonte = { $v = 0; if ([int]::TryParse($k.FonteW.Text, [ref]$v) -and $v -ge 100 -and $v -le 3000) { $v } else { 0 } }
    $somar = { param($g, $c, $q = (& $fonte)) if (-not $g -and $e.Marca -eq 'sem') { $g = $semPlaca }; if ($g.nome -or $c) { Get-ContaFonte $g $c $q (($e.Pentes - 2) * $WattsPente + $Waters[$e.Water].W + 8 * [math]::Max(0, $e.Nvme - 1) + 4 * $e.Ssd + 10 * $e.Hds) } }
    $tipoMem = { if ($e.Mae) { $e.Mae.mem } else { $m = @($cpus | Where-Object soquete -eq $e.Soq)[0].mem; if ($m -match ' ') { $e.Tipo } else { $m } } }
    $tam = { if ($e.Mae) { $e.Mae.formato } elseif ($e.Tam -ne 'todos') { $e.Tam } }
    $tomChip = { param($x) if ($e.Cpu) { switch (Get-AceitaCpu $banco $x $e.Cpu) { 0 { 'erro' } 1 { 'ok' } default { 'muda' } } } }
    $botao = { param($tag, $painel, $ao) $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Padding = '11,6'; $b.Margin = '0,0,6,6'; $b.FontSize = 13; $b.Tag = $tag; $b.Add_Click($ao); $null = $painel.Children.Add($b) }
    $ver = {
        foreach ($b in $k.Cpus.Children) { $t = "$((& $somar $e.Placa $b.Tag).Tom)"; Pintar-Peca $b $b.Tag.nome $t $(if ($t) { $NomeFonte[$t] }) ($b.Tag.nome -eq $e.Cpu.nome) }
        foreach ($b in $k.Placas.Children) { $t = "$((& $somar $b.Tag $e.Cpu).Tom)"; Pintar-Peca $b (Get-NomeVideo $b.Tag) $t $(if ($t) { $NomeFonte[$t] }) ($b.Tag.nome -eq $e.Placa.nome) }
        foreach ($b in $k.Chipsets.Children) { $t = "$(& $tomChip $b.Tag)"; Pintar-Peca $b $b.Tag $t $(if ($t) { $NomeChip[$t] }) ($b.Tag -eq $e.Chip) }
        foreach ($b in $k.Modelos.Children) { Pintar-Peca $b $b.Tag.nome '' '' ($b.Tag.nome -eq $e.Mae.nome) }
        $tamanho = & $tam; foreach ($b in $k.Gabinetes.Children) { $t = if ($tamanho) { if (Test-Cabe $b.Tag $tamanho) { 'ok' } else { 'erro' } }; Pintar-Peca $b (T $Gabinetes[$b.Tag]) $t $(if ($t) { $NomeCabe[$t] }) ($b.Tag -eq $e.Gab) }
        $v = & $fonte; foreach ($b in $k.Fontes.Children) { $t = if ($e.Cpu) { "$((& $somar $e.Placa $e.Cpu $b.Tag).Tom)" }; Pintar-Peca $b "$($b.Tag) W" $t $(if ($t) { $NomeFonte[$t] }) ($b.Tag -eq $v) }
        $c = $e.Cpu; $g = $e.Placa; $m = $e.Mae; $conta = & $somar $g $c; $tipo = & $tipoMem; $wt = $Waters[$e.Water]
        $k.FichaMae.Inlines.Clear(); $k.FichaMae.Visibility = if ($e.Chip) { 'Visible' } else { 'Collapsed' }
        if ($m) { $k.FichaMae.Inlines.Add((New-Object Windows.Documents.Run "$(T "$($m.nome): placa $($m.formato), com espaço para $($m.m2) SSDs NVMe (M.2) e $($m.sata) discos SATA.")$(if ($m.slots) { " $(T "Memória: $($m.slots) slots $($m.mem)$(if ($m.max) { ", até $($m.max) GB" }).")" })  ")); $l = Novo-Link 'página oficial' { param($quem) Abrir-Site $quem.Tag }; $l.Tag = $m.link; $k.FichaMae.Inlines.Add($l) }
        elseif ($e.Chip) { $q = @($banco.placas_mae | Where-Object chipset -eq $e.Chip); $a = $q | Measure-Object m2 -Minimum -Maximum; $s1 = $q | Measure-Object sata -Minimum -Maximum
            $de = { param($x) if ($x.Minimum -eq $x.Maximum) { "$($x.Minimum)" } else { "$($x.Minimum)-$($x.Maximum)" } }
            $k.FichaMae.Inlines.Add((New-Object Windows.Documents.Run (T $(if ($q) { "Para comparar, nas placas ASUS com $($e.Chip) cabem: $(& $de $a) SSDs NVMe e $(& $de $s1) discos SATA." } else { 'O banco ainda não tem modelos com este chipset. Veja a ficha da placa.' })))) }
        $k.TxTamanho.Text = if ($tamanho) { T $DizTamanho[$tamanho] } else { ($DizTamanho.Values | ForEach-Object { T $_ }) -join "`n" }
        $pecas = @($(if ($c) { "Processador: $($c.nome), até cerca de $((Get-ContaFonte $semPlaca $c 0).Cpu) W." } else { 'Processador: escolha um.' }), $(if ($m) { "Placa-mãe: $($m.marca) $($m.nome), $($m.formato)." } else { "Placa-mãe: soquete $($e.Soq)$(if ($e.Chip) { ", chipset $($e.Chip)" })$(if ($tamanho) { ", $tamanho" })." }),
            "Memória: $($e.Pentes) pente(s) de $($e.Gb) GB, $tipo de $($e.Vel) MT/s.", $(if ($g) { "Placa de vídeo: $(Get-NomeVideo $g), até $($g.watts) W." } elseif ($e.Marca -eq 'sem') { 'Placa de vídeo: nenhuma.' } else { 'Placa de vídeo: escolha uma.' }),
            $(if ($e.Nvme) { "SSD NVMe: $($e.Nvme)." }), $(if ($e.Ssd) { "SSD SATA: $($e.Ssd)." }), $(if ($e.Hds) { "HD (disco rígido): $($e.Hds)." }), $(if ($wt.W) { "Water cooler: $(T $wt.T)." }), $(if ($e.Gab) { "Gabinete: $(T $Gabinetes[$e.Gab])." }), $(if ($v) { "Fonte: $v W." })) | Where-Object { $_ }
        $soma = if ($c -and $conta) { "Tudo junto, no pico: cerca de $($conta.Soma) W."; "Fonte recomendada: $($conta.Pede) W ou mais." }; $avisos = @(Get-AvisosMontagem $banco $e $tipo $tamanho)
        $k.Resumo.Children.Clear(); $por = { param($t, $cor = '#D5DBE0', $peso = 'Normal') $x = Novo-Texto $t $cor $peso; $x.Margin = '0,0,0,7'; $null = $k.Resumo.Children.Add($x); $x }
        $avisar = { param($q) foreach ($a in $avisos | Where-Object { $_[0] -eq $q }) { $x = & $por '' $Cor[$q]; $x.Text = "$($SinalPeca[$q])  $(T $a[1])"; $x.Margin = '0,6,0,2' } }
        & $avisar 'erro'; if ($avisos | Where-Object { $_[0] -eq 'erro' }) { $k.Resumo.Children[$k.Resumo.Children.Count - 1].Margin = '0,6,0,14' }   # o que nao combina vem antes da lista
        foreach ($l in $pecas) { $null = & $por $l }
        if ($soma) { $tom = if ($conta.Tom) { $conta.Tom } else { 'info' }; $x = & $por $soma[0] '#93A0AB'; $x.Margin = '0,8,0,4'; $x = & $por $soma[1] $Cor[$tom] 'SemiBold'; $x.FontSize = 16; $x.LineHeight = 23
            if ($v) { $null = & $por $(switch ($conta.Tom) { 'ok' { "A de $v W atende com folga." } 'muda' { "A de $v W atende no limite." } default { "A de $v W é fraca para este conjunto." } }) $Cor[$tom] } }
        & $avisar 'muda'; & $avisar 'info'
        $fim = 'Antes de comprar, veja a lista de processadores na página da placa-mãe e meça a placa de vídeo e o cooler no gabinete.'; $x = & $por $fim '#93A0AB'; $x.FontSize = 13; $x.LineHeight = 20; $x.Margin = '0,12,0,0'
        $e.Texto = (@($pecas) + @($soma) + @($avisos | ForEach-Object { $_[1] }) + $fim | Where-Object { $_ } | ForEach-Object { "- $(T $_)" }) -join "`r`n"; $k.BtCopiar.IsEnabled = [bool]$c; $k.BtCopiar.Content = T 'Copiar lista'
    }
    # uma escolha com poucas opcoes; $campo e onde ela fica guardada
    $escolha = { param($painel, $campo, $rotulo, $itens) $k[$painel].Children.Clear(); $null = $k[$painel].Children.Add((Novo-Escolha $rotulo @($itens | ForEach-Object { if ($_ -is [array]) { , $_ } else { , @("$_", "$_") } }) "$($e[$campo])" {
                    param($quem) $p = $quem.Parent.Parent.Parent; $c1 = $p.Tag; $e[$c1] = if ($e[$c1] -is [int]) { [int]$quem.Tag } else { $quem.Tag }; $e.Outra = $e.MarcaMae -eq 'outra' -and ($e.Outra -or $c1 -eq 'MarcaMae'); if ($c1 -in 'Tam', 'MarcaMae') { $e.Mae = $null; & $listarMae } else { & $extras; & $ver }; Focar-Escolha $p "$($e[$c1])" })); $k[$painel].Tag = $campo }
    $extras = {
        $m = @($cpus | Where-Object soquete -eq $e.Soq)[0].mem; if ($m -match ' ' -and -not $e.Mae) { & $escolha 'MemTipo' 'Tipo' 'Tipo de memória' @('DDR5', 'DDR4') } else { $k.MemTipo.Children.Clear() }
        $o = $OpcoesMem[(& $tipoMem)]; if ($e.Gb -notin $o.Gb) { $e.Gb = 16 }; if ($e.Vel -notin $o.Vel) { $e.Vel = $o.Padrao }
        & $escolha 'MemPentes' 'Pentes' 'Pentes de memória' @(1, 2, 4); & $escolha 'MemGb' 'Gb' 'GB em cada pente' $o.Gb; & $escolha 'MemVel' 'Vel' 'Velocidade (MT/s)' $o.Vel
        & $escolha 'Nvme' 'Nvme' 'SSDs NVMe (M.2)' (0..4); & $escolha 'Ssd' 'Ssd' 'SSDs SATA' (0..4); & $escolha 'Hds' 'Hds' 'HDs (disco rígido)' (0..4)
        & $escolha 'Water' 'Water' 'Usa water cooler?' @($Waters.Keys | ForEach-Object { , @($_, $Waters[$_].T) })
    }
    $listarMae = {
        $k.Modelos.Children.Clear(); $l = @($banco.placas_mae | Where-Object chipset -eq $e.Chip); $k.MarcaMae.Visibility = $k.Tamanho.Visibility = $k.TxTamanho.Visibility = if ($e.Chip) { 'Visible' } else { 'Collapsed' }; $mm = @($l | Group-Object marca); $e.MarcaMae = if ($mm.Name -contains $e.MarcaMae) { $e.MarcaMae } else { 'outra' }; $k.TxModelos.Visibility = if ($e.Chip -and $e.MarcaMae -eq 'outra') { 'Visible' } else { 'Collapsed' }
        & $escolha 'MarcaMae' 'MarcaMae' 'Marca' @(@($mm | ForEach-Object { , @($_.Name, "$($_.Name) ($($_.Count))") }) + , @('outra', 'Outra marca'))
        & $escolha 'Tamanho' 'Tam' 'Tamanho' @(@(, @('todos', 'Qualquer')) + @('E-ATX', 'ATX', 'Micro-ATX', 'Mini-ITX' | ForEach-Object { , @($_, $_) }))
        foreach ($m in $l | Where-Object { $_.marca -eq $e.MarcaMae -and $e.Tam -in 'todos', $_.formato }) { & $botao $m $k.Modelos { param($quem) $e.Mae = if ($e.Mae.nome -ne $quem.Tag.nome) { $quem.Tag }; & $extras; & $ver } }; & $extras; & $ver
    }
    $listarCpu = {
        $k.Soquetes.Children.Clear(); $k.Cpus.Children.Clear(); $k.Chipsets.Children.Clear()
        $null = $k.Soquetes.Children.Add((Novo-Escolha 'Marca e soquete' @($banco.soquetes.PSObject.Properties.Name | ForEach-Object { $q = $_; $l = @($cpus | Where-Object soquete -eq $q); , @($q, "$($l[0].marca) $q ($($l.Count))") }) $e.Soq { param($quem) $e.Soq = $quem.Tag; $e.Cpu = $e.Mae = $null; $e.Chip = ''; $e.Tam = 'todos'; $e.Vel = 0; & $listarCpu; Focar-Escolha $k.Soquetes $e.Soq }))
        foreach ($c in $cpus | Where-Object soquete -eq $e.Soq) { & $botao $c $k.Cpus { param($quem) $e.Cpu = if ($e.Cpu.nome -ne $quem.Tag.nome) { $quem.Tag }; & $ver } }
        foreach ($x in $banco.soquetes.($e.Soq)) { & $botao $x $k.Chipsets { param($quem) $e.Chip = if ($e.Chip -ne $quem.Tag) { $quem.Tag } else { '' }; $e.Mae = $null; if (-not $e.Outra) { $e.MarcaMae = 'ASUS' }; & $listarMae } }; & $listarMae
    }
    $listarGpu = {
        $k.Marcas.Children.Clear(); $k.Placas.Children.Clear()
        $null = $k.Marcas.Children.Add((Novo-Escolha 'Marca' @(@(foreach ($q in 'NVIDIA', 'AMD', 'Intel') { , @($q, "$q ($(@($todas | Where-Object marca -eq $q).Count))") }) + , @('sem', 'Sem placa de vídeo')) $e.Marca { param($quem) $e.Marca = $quem.Tag; $e.Placa = $null; & $listarGpu; Focar-Escolha $k.Marcas $e.Marca }))
        foreach ($g in $todas | Where-Object marca -eq $e.Marca) { & $botao $g $k.Placas { param($quem) $e.Placa = if ($e.Placa.nome -ne $quem.Tag.nome) { $quem.Tag }; & $ver } }; & $ver
    }
    foreach ($x in $Gabinetes.Keys) { & $botao $x $k.Gabinetes { param($quem) $e.Gab = if ($e.Gab -ne $quem.Tag) { $quem.Tag } else { '' }; & $ver } }
    foreach ($x in 450, 550, 650, 750, 850, 1000, 1200, 1600) { & $botao $x $k.Fontes { param($quem) $k.FonteW.Text = if ((& $fonte) -ne $quem.Tag) { "$($quem.Tag)" } else { '' } } }
    & $listarCpu; & $listarGpu; $k.FonteW.Add_TextChanged({ & $ver })
    $k.BtLimpar.Add_Click({ foreach ($n in $zero.Keys) { $e[$n] = $zero[$n] }; $k.FonteW.Text = ''; & $listarMae })
    $k.BtCopiar.Add_Click({ if (Copiar-Texto $e.Texto) { $k.BtCopiar.Content = T 'Copiado' } else { Avisar 'Não consegui copiar' 'Warning' } })
    $null = $w.ShowDialog()
}
# --- Area da empresa ---
# Devolve o que a pessoa pediu; quem faz e o Abrir-Empresa, com a janela ja fechada, e depois ela volta com o estado novo.
function Mostrar-Empresa([string]$etiqueta, [string[]]$antes) {
    $w = Nova-Janela 'empresa'; $r = @{ Fazer = ''; Etiqueta = $etiqueta }; $d = $S.Diag; $a = Get-AuditoriaChaves $d; $v = Get-VereditoChaves $d $a; $q = $Cor[$v.Tom]
    $w.FindName('TxTitulo').Text = T $v.Titulo; $w.FindName('TxTexto').Text = Maiuscula (T $v.Texto); $w.FindName('Bola').Background = "$q" -replace '^#(FF)?(?=[0-9A-Fa-f]{6}$)', '#26'; $x = $w.FindName('Sinal'); $x.Foreground = $q; $x.Text = [string][char]@{ ok = 0xE73E; muda = 0xE7BA; nao = 0xE9CE }[$v.Tom]
    $ac = switch ($v.Id) {
        'semchaves' { if ($S.Ajustes) { 'instalar', 'Instalar as chaves' } else { 'chaves', 'Ver como resolver' } } 'faltam' { if ($S.Ajustes -and $d.SbLigado) { 'pedir', 'Pedir ao Windows' } else { 'chaves', 'Ver como resolver' } }
        'teste' { if ($S.Ajustes) { 'trocar', 'Como trocar' } else { 'bios', 'Procurar BIOS nova' } } 'pronta' { $null } { $_ -in 'tpm', 'desligado' } { 'entrar', 'Entrar na BIOS' } default { 'jogo', 'Ver como resolver' }
    }
    $b = $w.FindName('BtFazer'); if ($ac) { $b.Content = T $ac[1]; $b.Tag = $ac[0]; $b.Add_Click({ param($quem) $r.Fazer = $quem.Tag; $w.DialogResult = $true }) } else { $b.Visibility = 'Collapsed' }
    $n = $w.FindName('TxNota'); $n.Text = T $(if ($v.Id -eq 'semchaves' -and -not $S.Ajustes) { 'A instalação ainda está em teste e não existe nesta versão. Dá para restaurar as chaves de fábrica na BIOS, mas em placa sem marca elas podem ser de teste: confira aqui depois.' } elseif ($v.Id -eq 'semchaves') { 'Em teste: use só em placa que possa ir para a bancada. Se for gravar a BIOS, grave antes: a gravação pode apagar as chaves.' } else { '' }); if (-not $n.Text) { $n.Visibility = 'Collapsed' }
    $cd = $w.FindName('CorpoDetalhe')
    $detalhar = { param($m) $cd.Children.Clear(); $null = $cd.Children.Add((Novo-Texto $m.Nome '#E8ECEF' 'SemiBold')); foreach ($l in @($m.Explica) + @($m.Linhas)) { if ($l) { $x = Novo-Texto $l '#D5DBE0'; $x.Margin = '0,6,0,0'; $null = $cd.Children.Add($x) } }; $dt = $w.FindName('Detalhe'); $dt.Visibility = 'Visible'; $w.UpdateLayout(); $dt.BringIntoView() }
    $por = { param($onde, $tom, $nome, $diz, $explica, $linhas) $k = Novo-Bloco $tom $nome (Maiuscula (T $diz)) '' { param($quem) & $detalhar $quem.Tag } @{ Nome = $nome; Explica = $explica; Linhas = $linhas }; $k.Margin = '5'; $null = $w.FindName($onde).Children.Add($k) }; $sim = { param($s) if ($s) { 'ok' } else { 'muda' } }
    & $por 'Pedem' (& $sim ($d.Uefi -and $d.Particao -eq 'GPT')) 'Boot e disco' "$(if ($d.Uefi) { 'UEFI' } else { 'Legacy' }), $($d.Particao)" 'O Secure Boot só funciona em UEFI, com o disco do Windows em GPT.'; & $por 'Pedem' (& $sim $d.Tpm2) 'TPM 2.0' (Get-TextoTpm $d) 'Guarda chaves e senhas em um lugar protegido. O Windows 11 pede, e alguns jogos também.'
    & $por 'Pedem' (& $sim $d.SbLigado) 'Secure Boot' $(if ($d.SbLigado) { 'ativo' } else { 'desativado' }) 'Só deixa o PC iniciar com programas de assinatura confiável. Alguns jogos pedem.'; & $por 'Pedem' $(if ($d.Vbs -eq 'ativa') { 'ok' } else { 'nao' }) 'Segurança por virtualização (VBS)' $(if ($d.Vbs -eq 'ativa') { 'ativa' } else { 'desligada. Só alguns jogos pedem' }) 'Usa a virtualização do processador para isolar partes do Windows. Protege mais e pode custar um pouco de desempenho em alguns jogos.'
    foreach ($i in $a.Itens) { & $por 'Chaves' $i.Tom "$($i.Nome): $(T $i.Papel)" $i.Diz $ExplicaChave[$i.Nome] $(if ($i.Nome -ne 'dbx') { @($i.Certs | ForEach-Object { "$($_.Nome), até $($_.Ate.ToString('dd/MM/yyyy'))" }) }) }
    $e = $a.Servico; $x = $w.FindName('TxServico'); $x.Text = T $(if ($e.Erro) { "O Windows tentou atualizar os certificados e parou com o erro $($e.Erro)." } elseif ($e.Estado -eq 'Updated') { 'O Windows informa que os certificados de 2023 estão em dia.' } elseif ($e.Estado -eq 'InProgress' -or $e.Pendente) { 'O Windows está atualizando os certificados. Reinicie o PC e confira de novo. Pode levar mais de um reinício.' } else { 'O Windows ainda não atualizou os certificados de 2023 neste PC.' })
    if ($v.Id -in 'legado', 'naoleu', 'semchaves') { $x.Visibility = 'Collapsed' }   # o Windows lembra do que fez antes, e nao do que a placa tem agora
    $et = $w.FindName('Etiqueta'); $et.Text = $etiqueta; $ver = { $w.FindName('Previa').Text = T (New-RelatorioPlaca $d $a $r.Etiqueta.Trim() $antes) }; & $ver; $et.Add_TextChanged({ $r.Etiqueta = $et.Text; & $ver })
    $w.FindName('BtSalvar').Add_Click({ Salvar-RelatorioPlaca $d $a $r.Etiqueta $antes }); $null = $w.ShowDialog(); $r
}
function Salvar-RelatorioPlaca($d, $a, [string]$etiqueta, [string[]]$antes) {
    $pasta = "$Dados\relatorios"; $null = [IO.Directory]::CreateDirectory($pasta); $base = if ($etiqueta.Trim()) { $etiqueta.Trim() } else { "$($d.Id[1])" }; $nome = "placa_$($base -replace '[^\w-]+', '_')_$(Get-Date -Format yyyyMMdd_HHmmss).txt"
    [IO.File]::WriteAllText("$pasta\$nome", (T (New-RelatorioPlaca $d $a $etiqueta.Trim() $antes)), [Text.UTF8Encoding]::new($true)); Registrar "Relatório salvo em relatorios\$nome"
    if (Perguntar "Salvo em relatorios\$nome." 'Abrir' 'Fechar' -Titulo 'Relatório da placa pronto') { Start-Process notepad.exe "`"$pasta\$nome`"" }
}
function Abrir-Empresa {
    $et = ''; $antes = @()
    while ($true) {
        $r = Mostrar-Empresa $et $antes; $et = $r.Etiqueta
        switch ($r.Fazer) {
            'instalar' { $antes = @(Instalar-ChavesPlaca $et) }
            'pedir' {
                if (-not (Confirmar "Vou pedir ao Windows para colocar os certificados de 2023 nesta placa. É o caminho da própria Microsoft, e quem escreve é o Windows.`n`nDepois, reinicie o PC. Pode levar mais de um reinício." 'Pedir ao Windows' 'Cancelar')) { continue }
                if (-not (Perguntar-BitLocker)) { continue }; Suspend-Criptografia | ForEach-Object { Registrar $_ }; Request-ChavesWindows; Registrar 'Pedido feito ao Windows: certificados de 2023.'; Avisar 'Pedido feito. Reinicie o PC e abra a Área da empresa de novo para conferir.'
            }
            'trocar' {
                if (Perguntar "Se a fabricante tiver uma BIOS nova, comece por ela. Se não tiver:`n`n1. Na BIOS, desligue o Secure Boot.`n2. Na mesma tela, apague as chaves. O nome varia: Clear Secure Boot Keys, Delete All Keys ou Reset to Setup Mode.`n3. Salve, volte ao Windows e abra a Área da empresa. O botão Instalar as chaves aparece.`n`nSe a chave de teste voltar sozinha, desligue Factory Key Provision, na mesma tela, e apague de novo.`n`nNão use Restore Factory Keys: ela pode colocar a chave de teste de volta." 'Fazer o backup e entrar na BIOS' 'Agora não' -Titulo 'Trocar a chave de teste') { if (Pedir-BackupChaves $et) { Abrir-EntrarBios; return } }
            }
            'chaves' { Abrir-Resolvedor 'chaves'; return } 'jogo' { Abrir-Resolvedor 'jogo'; return } 'bios' { Procurar-Bios; return } 'entrar' { Abrir-EntrarBios; return } default { return }
        }
    }
}
# Todo caminho que instala chaves passa por aqui. Devolve os avisos, para a mensagem final.
function Gravar-Chaves {
    $pasta = "$($S.Pasta)\chaves_$(Get-Date -Format yyyyMMdd_HHmmss)"; $null = New-Item -ItemType Directory -Force $pasta
    $propria = { Confirmar "A placa recusou a chave principal da Microsoft. Dá para criar uma só desta placa.`n`nA parte secreta dela é descartada. Por isso, o Windows não consegue mais atualizar a KEK desta placa. Para trocar, só apagando as chaves na BIOS." 'Criar a chave' 'Parar aqui' -Titulo 'Criar uma chave própria?' }
    Install-Chaves $pasta $propria | ForEach-Object { $null = Registrar $_; $_ } | Where-Object { $_ -like 'AVISO:*' }; $null = Registrar 'Chaves instaladas.'
}
# Copia das chaves fora do disco do Windows, obrigatoria antes de apagar ou instalar. Devolve a pasta; $null = desistiu.
function Pedir-BackupChaves([string]$etiqueta) {
    while (Perguntar "Antes de mexer nas chaves, guarde uma cópia delas fora do disco do Windows: em um pendrive, HD externo, segundo disco ou pasta de rede.`n`nSe o PC não iniciar depois, a cópia continua ao seu alcance." 'Escolher o lugar' 'Cancelar' -Titulo 'Primeiro, o backup das chaves') {
        $g = New-Object Windows.Forms.FolderBrowserDialog; $g.Description = T 'Escolha onde guardar o backup das chaves, fora do disco do Windows.'; if ($g.ShowDialog() -ne 'OK') { continue }
        $nao = Get-RecusaDisco $g.SelectedPath; if ($nao) { Avisar $nao 'Warning'; continue }
        try { $p = Save-BackupChaves $g.SelectedPath $S.Diag (Get-AuditoriaChaves $S.Diag) $etiqueta; $null = Registrar 'Backup das chaves salvo fora do disco do Windows.'; return $p } catch { Avisar "Não consegui salvar o backup das chaves: $($_.Exception.Message)" 'Error' }
    }
}
# Instala as chaves oficiais em placa sem a chave principal. Devolve o estado de antes, para o relatorio. Leitura incompleta: nao faz nada.
function Instalar-ChavesPlaca([string]$etiqueta) {
    if (-not $S.Ajustes) { throw 'Esta versão só faz diagnóstico.' }; $a = Get-AuditoriaChaves $S.Diag
    if ((Get-VereditoChaves $S.Diag $a).Id -ne 'semchaves') { throw 'Esta placa não está sem a chave principal. Nada foi gravado.' }; $antes = @(Get-LinhasChaves $a)
    if (-not (Confirmar "Vou instalar nesta placa as chaves oficiais da Microsoft: db, dbx, KEK e, por último, a PK.`n`n- A BIOS não é gravada nem atualizada.`n- Se a placa recusar a db ou a KEK, paro antes da PK.`n- Para desfazer, só pela BIOS, na opção de apagar as chaves do Secure Boot.`n`nIsto ainda está em teste. Use só em placa que possa ir para a bancada. Continuar?" 'Instalar as chaves' 'Cancelar')) { return }
    if ($Demo) { Registrar 'DEMO, nada gravado: chaves'; return $antes }
    $copia = Pedir-BackupChaves $etiqueta; if (-not $copia -or -not (Perguntar-BitLocker)) { Registrar 'Cancelado.'; return }
    $null = Novo-Ponto 'Antes de: chaves do Secure Boot'   # se falhar, para aqui e nada muda
    try {
        $S.Mudei = $true; Suspend-Criptografia | ForEach-Object { Registrar $_ }; $avisos = @(Gravar-Chaves)
    } finally { try { Analisar } catch { Registrar "ERRO: $($_.Exception.Message)" } }
    Avisar "Chaves instaladas e conferidas.$(if ($avisos) { "`n`n$($avisos -join "`n`n")" })`n`nBackup de antes: $copia`n`nSalve o relatório da placa: ele mostra o antes e o depois. Em seguida, entre na BIOS e ligue o Secure Boot." -Titulo 'Pronto'
    $antes
}
$ui.BtEmpresa.Add_Click({ Executar { Abrir-Empresa } })
$ui.BtMontar.Add_Click({ Executar { Abrir-Montar } })

function Abrir-Upgrade {
    $u = @(Esperar-Fundo (Iniciar-Fundo { Get-UsoAgora }))[0]; $banco = Get-Banco; $d = $S.Diag
    $w = Nova-Janela 'upgrade'; $k = @{}; foreach ($n in 'Apertos', 'Aguenta', 'FonteW', 'LegendaFonte', 'Placas', 'RespostaPlaca', 'TxSoquete', 'Trocas', 'Processadores', 'RespostaCpu', 'Conta', 'ExMemoria', 'ExWater', 'TxCores') { $k[$n] = $w.FindName($n) }; $est = @{ Placa = $null; Cpu = $null; Pentes = 0; Water = "$((Read-Config).water)" }; if (-not $Waters.Contains($est.Water)) { $est.Water = 'nao' }
    $sinal = @{ ok = [string][char]0x2713; muda = '!'; info = 'i'; nao = '?'; erro = [string][char]0x2715 }
    $cartao = { param($onde, $titulo, $tom, $linhas) $b = New-Object Windows.Controls.Border; $b.Background = '#1D232A'; $b.CornerRadius = 10; $b.Padding = '18,14'; $b.Margin = '0,0,0,10'; $sp = New-Object Windows.Controls.StackPanel; $b.Child = $sp
        $x = Novo-Texto '' $Cor[$tom] 'SemiBold'; $x.FontSize = 15; $x.Text = "$($sinal[$tom])  $(T $titulo)"; $null = $sp.Children.Add($x); foreach ($l in $linhas) { if ($l) { $y = Novo-Texto $l '#D5DBE0'; $y.LineHeight = 22; $y.Margin = '0,5,0,0'; $null = $sp.Children.Add($y) } }; $null = $onde.Children.Add($b); $sp }
    # --- o que aperta
    $cheia = @($S.Problemas | Where-Object Id -eq 'cheia').Count; $am = Get-ApertoMemoria $u $cheia ([int]$d.MemMax); $gb = { param($v) $v.ToString('0.#', [Globalization.CultureInfo]::CurrentCulture) }
    $null = & $cartao $k.Apertos 'Memória' $am.Tom @("Em uso agora: $(& $gb $u.MemUso) de $($u.MemTotal) GB ($($u.MemPct)%).",
        $(if ($u.PagPico -ge 0.5) { "Desde que o PC ligou, há $($u.Horas) hora(s), o Windows chegou a usar $(& $gb $u.PagPico) GB do disco como memória. Quanto mais, maior o aperto." }),
        $(if ($am.Tom -eq 'ok') { 'Agora há folga. Para ter certeza, olhe de novo com os seus programas mais pesados abertos.' } elseif ($d.Notebook) { 'Mais memória ajudaria. Veja no manual do notebook se ela pode ser trocada: em muitos, vem soldada.' } elseif ($am.NoMaximo) { 'A memória já está no máximo que a placa informa.' } elseif (-not $am.Alvo) { 'Mais memória ajudaria. Veja no manual da placa-mãe quanto ela aceita.' } else { "Mais memória ajudaria: $($am.Alvo) GB, em dois pentes iguais de $($am.Alvo / 2) GB$(if ($u.MemTipo) { ", $($u.MemTipo)" }). Um kit novo é mais seguro que misturar com o atual." }),
        $(if ($am.Tom -ne 'ok' -and $am.Alvo -and -not $d.Notebook) { 'Antes de comprar, confira na página da sua placa-mãe a lista de memórias testadas.' }))
    $td = Get-ApertoDisco $u; $null = & $cartao $k.Apertos 'Disco do Windows' $td @("Livre: $($u.DiscoLivre) de $($u.DiscoTotal) GB$(if ($u.DiscoTipo) { ", $($u.DiscoTipo)" }).", $(if ($u.DiscoTipo -eq 'HDD') { 'O Windows está em um disco rígido. Trocar por um SSD costuma ser a melhora que mais se sente no dia a dia.' } elseif ($td -eq 'ok') { 'Espaço de sobra, e o disco não é o problema.' } else { 'Pouco espaço livre deixa o Windows lento. Limpe ou mude arquivos antes de pensar em trocar o disco.' }))
    $sp = & $cartao $k.Apertos 'Placa de vídeo e processador' 'info' @('Isto só se descobre com o jogo aberto. Deixe o Monitor ao vivo em outra tela e olhe os dois números durante a partida.', 'Vídeo perto de 100% e processador com folga: quem segura é a placa de vídeo.', 'Vídeo com folga e algum núcleo perto de 100%: quem segura é o processador, a memória ou o próprio jogo.')
    $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = T 'Abrir o Monitor ao vivo'; $b.HorizontalAlignment = 'Left'; $b.Margin = '0,12,0,0'; $b.Add_Click({ Abrir-Monitor }); $null = $sp.Children.Add($b)
    if ($d.Notebook) { $k.Aguenta.Children.Clear(); $null = & $cartao $k.Aguenta 'Notebook' 'info' @('Em notebook, em geral só dá para trocar a memória e o disco, e nem sempre. Veja no manual do seu modelo.') }
    # --- o que aguenta
    $ficha = { param($i, $onde, $data) $x = Novo-Texto ''; $x.FontSize = 13; $x.Margin = '0,10,0,0'; $lk = Novo-Link 'página oficial' { param($quem) Abrir-Site $quem.Tag }; $lk.Tag = $i.link; $x.Inlines.Add($lk); $r = New-Object Windows.Documents.Run "   $(T "conferido em $(Format-DataLonga $data)")"; $r.Foreground = '#93A0AB'; $x.Inlines.Add($r); $null = $onde.Children.Add($x) }
    # 0 = ainda nao digitou um valor que faca sentido
    $fonte = { $v = 0; if ([int]::TryParse($k.FonteW.Text, [ref]$v) -and $v -ge 100 -and $v -le 3000) { $v } else { 0 } }
    # placa de video e processador contam juntos: vale o que a pessoa escolheu ou, na falta, o que ela ja tem
    $meu = Get-DoBanco (@($banco.processadores) + @($banco.processadores_antigos)) $d.Cpu; if (-not $u.Soquete -and $meu) { $u.Soquete = $meu.soquete }; $minha = Get-DoBanco (@($banco.placas) + @($banco.placas_antigas)) $d.Gpu; $chipset = Get-Chipset $d.Id[1]
    $somar = { param($g, $c) Get-ContaFonte $(if ($g) { $g } else { $minha }) $(if ($c) { $c } else { $meu }) (& $fonte) ($est.Pentes * $WattsPente + $Waters[$est.Water].W) }
    $pintar = {
        foreach ($b in @($k.Placas.Children) + @($k.Processadores.Children)) {
            $t = if ($b.Tag.PSObject.Properties['fonte']) { (& $somar $b.Tag $est.Cpu).Tom } else { (& $somar $est.Placa $b.Tag).Tom }; $n = $b.Tag.nome; Pintar-Peca $b $(if ($b.Tag.gb) { Get-NomeVideo $b.Tag } else { $n }) $t $(if ($t) { $NomeFonte[$t] }) ($n -in $est.Placa.nome, $est.Cpu.nome)
        }
        $x = $k.LegendaFonte; $x.Inlines.Clear(); $x.Visibility = if (& $fonte) { 'Visible' } else { 'Collapsed' }
        foreach ($t in $NomeFonte.Keys) { $r = New-Object Windows.Documents.Run "$($sinal[$t])  $(Maiuscula (T $NomeFonte[$t]))      "; $r.Foreground = $Cor[$t]; $x.Inlines.Add($r) }
        $g = if ($est.Placa) { $est.Placa } else { $minha }; $k.TxCores.Visibility = if (& $fonte) { 'Visible' } else { 'Collapsed' }; $k.TxCores.Text = T $(if ($g) { "As cores somam a placa de vídeo $($g.nome) e a sua fonte de $(& $fonte) W. Clique em outra placa, acima, para comparar." } else { 'A sua placa de vídeo não está no banco. Clique em uma na lista de cima, e os processadores também ganham cor.' }) }
    $ver = { & $pintar; foreach ($x in $k.RespostaPlaca, $k.RespostaCpu, $k.Conta) { $x.Children.Clear() }; $g = $est.Placa; $c = $est.Cpu; $s1 = & $somar $g $c; $tom = if ($s1.Tom) { $s1.Tom } else { 'info' }
        if ($g) {
            $sp = & $cartao $k.RespostaPlaca (Get-NomeVideo $g) $tom @($(if ($g.fonte) { "A fabricante pede uma fonte de $($g.fonte) W ou mais." } else { 'A fabricante não informa uma fonte mínima. A conta usa o consumo dela.' }), "A placa sozinha gasta até $($g.watts) W.", $(if ($g.cabos -and $g.gen5) { "Cabos de energia: $($g.cabos) pinos com adaptador, ou um cabo PCIe Gen 5 da própria fonte. Outros modelos da mesma placa podem pedir outro cabo." } elseif ($g.cabos) { "Cabos de energia: $($g.cabos) pinos, segundo a fabricante. Outros modelos da mesma placa podem pedir outro cabo." } else { 'Cabos de energia: veja na página do modelo exato que você vai comprar.' }),
                'Meça o espaço no gabinete: o comprimento muda de um modelo para outro.', 'Fonte antiga ou de marca desconhecida pode não entregar o que está na etiqueta. Na dúvida, troque a fonte primeiro.')
            & $ficha $g $sp $banco.conferido
        }
        if ($c) {
            $serve = $c.soquete -eq $u.Soquete
            $sp = & $cartao $k.RespostaCpu $c.nome $tom @($(if ($serve) { "Encaixa no soquete $($c.soquete). Tem $($c.nucleos) núcleos e $($c.threads) threads; o seu tem $($d.Nucleos) e $($d.Threads)." } else { "Não encaixa na sua placa-mãe: pede uma com soquete $($c.soquete) e memória $(T $c.mem). Tem $($c.nucleos) núcleos e $($c.threads) threads; o seu tem $($d.Nucleos) e $($d.Threads)." }), $(if ($meu) { (Get-Troca $c $meu)[1] }),
                $(if ($serve -and (Get-AceitaCpu $banco $chipset $c) -eq 2) { "Com o chipset $chipset, a AMD diz que ele só funciona com uma BIOS especial, que nem toda placa tem." }), $(if ($serve -and (Get-AceitaCpu $banco $chipset $c) -eq 3) { 'Esta placa pode precisar de uma BIOS mais nova antes da troca.' }), $(if ($serve) { 'Encaixar não basta: ele precisa estar na lista de processadores da sua placa-mãe, com a versão de BIOS que ela pede.' }), $(if (-not $Waters[$est.Water].W) { "Consumo padrão de $($c.tdp) W. Confira se o seu cooler aguenta." } elseif ($c.tdp -le $Waters[$est.Water].Cpu) { "Consumo padrão de $($c.tdp) W. Um water cooler de $(T $Waters[$est.Water].T) costuma dar conta." } else { "Consumo padrão de $($c.tdp) W. É bastante para um water cooler de $(T $Waters[$est.Water].T): veja na página dele quais processadores ele atende." }))
            if ($serve -and (Get-PaginaBios $d.Id $S.Nativo.Pagina $d.Cpu)) { $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = T 'Abrir a página da minha placa-mãe'; $b.HorizontalAlignment = 'Left'; $b.Margin = '0,12,0,0'; $b.Add_Click({ Executar { Procurar-Bios } }); $null = $sp.Children.Add($b) }
            & $ficha $c $sp $banco.conferido_cpu
        }
        if (-not $g -and -not $c) { return }
        if (-not $s1) { $null = & $cartao $k.Conta 'Conta da fonte' 'info' @('Escolha também uma placa de vídeo, para somar o consumo dos dois.'); return }
        $v = & $fonte; $pl = if ($g) { $g } else { $minha }; $pc = if ($c) { $c } else { $meu }
        $null = & $cartao $k.Conta 'Conta da fonte' $tom @($(if ($g) { "Placa de vídeo: $($pl.nome), até $($pl.watts) W." } else { "A sua placa de vídeo: $($pl.nome), até $($pl.watts) W." }), $(if ($c) { "Processador: $($pc.nome), até cerca de $($s1.Cpu) W." } elseif ($pc) { "O seu processador: $($pc.nome), até cerca de $($s1.Cpu) W." } else { 'O seu processador não está no banco, então a conta usa só o que a fabricante da placa de vídeo pede.' }),
            $(if ($pc) { "Resto do PC: cerca de $($s1.Resto) W." }), $(if ($pc -and $est.Pentes) { "Memória a mais: $($est.Pentes) pente(s), cerca de $($est.Pentes * $WattsPente) W." }), $(if ($pc -and $Waters[$est.Water].W) { "Water cooler: até cerca de $($Waters[$est.Water].W) W." }), $(if ($pc) { "Tudo junto, no pico: cerca de $($s1.Soma) W." }), "Fonte recomendada: $($s1.Pede) W ou mais.",
            $(switch ($s1.Tom) { 'ok' { "A sua, de $v W, atende com folga." } 'muda' { "A sua, de $v W, atende no limite." } 'erro' { "A sua, de $v W, é fraca para este conjunto. Conte com uma fonte nova." } default { 'Digite os watts da sua fonte, no campo acima, para comparar.' } }), $(if ($pc) { 'É uma estimativa, com 30% de sobra. Nunca pede menos que a fabricante da placa de vídeo.' }), $(if ($est.Pentes) { 'Misturar kits de memória pode deixar o PC instável ou baixar a velocidade dela.' })) }
    # clicar de novo no escolhido volta para a peca que a pessoa ja tem
    $chip = { param($i, $painel, $qual) $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Padding = '11,6'; $b.Margin = '0,0,6,6'; $b.FontSize = 13; $b.Tag = $i
        $b.Add_Click($(if ($qual -eq 'Placa') { { param($quem) $est.Placa = if ($est.Placa.nome -ne $quem.Tag.nome) { $quem.Tag }; & $ver } } else { { param($quem) $est.Cpu = if ($est.Cpu.nome -ne $quem.Tag.nome) { $quem.Tag }; & $ver } })); $null = $painel.Children.Add($b) }
    foreach ($g in $banco.placas) { & $chip $g $k.Placas 'Placa' }
    $grupos = @{}; foreach ($q in 'upgrade', 'downgrade', 'todos', 'nova') { $grupos[$q] = New-Object Collections.ArrayList }
    foreach ($c in $banco.processadores | Sort-Object geracao, nucleos, l3, ghz -Descending) {
        if ($c.nome -eq $meu.nome) { continue }; $q = if ($meu) { (Get-Troca $c $meu)[0] } else { 'todos' }
        if ($c.soquete -eq $u.Soquete) { if (Get-AceitaCpu $banco $chipset $c) { $null = $grupos[$q].Add($c) } } elseif ($c.soquete -in 'AM5', 'LGA1851', 'LGA1700' -and $q -ne 'downgrade' -and (-not $meu -or $c.marca -eq $meu.marca)) { $null = $grupos.nova.Add($c) }
    }
    $servem = $grupos.upgrade.Count + $grupos.downgrade.Count + $grupos.todos.Count; $est.Grupo = if ($meu -and $servem) { 'upgrade' } elseif ($servem) { 'todos' } else { 'nova' }
    $listar = { $k.Trocas.Children.Clear(); $k.Processadores.Children.Clear(); $abas = @(if ($meu -and $servem) { , @('upgrade', "Upgrade ($($grupos.upgrade.Count))"); , @('downgrade', "Downgrade e parecidos ($($grupos.downgrade.Count))") } elseif ($servem) { , @('todos', "Todos os que servem ($servem)") }; if ($grupos.nova) { , @('nova', "Com placa-mãe nova ($($grupos.nova.Count))") })
        $null = $k.Trocas.Children.Add((Novo-Escolha 'O que você procura?' $abas $est.Grupo { param($quem) $est.Grupo = $quem.Tag; $est.Cpu = $null; & $listar; Focar-Escolha $k.Trocas $est.Grupo }))
        foreach ($c in $grupos[$est.Grupo]) { & $chip $c $k.Processadores 'Cpu' }; if (-not $grupos[$est.Grupo]) { $null = $k.Processadores.Children.Add((Novo-Texto 'Nenhum melhor no banco: o seu já está entre os melhores para esta placa.')) }; & $ver }
    $k.TxSoquete.Text = T $(if ($servem -and $chipset) { "O seu soquete é $($u.Soquete) e o chipset é $chipset. Só aparece o que a tabela da fabricante aceita nele." } elseif ($servem) { "O seu soquete é $($u.Soquete). Estes encaixam nele:" } elseif ($u.Soquete) { "O seu soquete é $($u.Soquete). O banco ainda não tem processadores para ele. Veja a lista na página da sua placa-mãe." } else { 'A placa não informou o soquete. Veja a lista de processadores na página dela.' })
    # extras da conta. So oferece os pentes que cabem nos slots livres; sem saber, dois.
    $livres = if ("$($d.MemSlots)" -match '^(\d+) de (\d+)$') { [int]$Matches[2] - [int]$Matches[1] } else { 2 }
    $extras = {
        $k.ExMemoria.Children.Clear(); $k.ExWater.Children.Clear()
        if ($livres -gt 0) { $null = $k.ExMemoria.Children.Add((Novo-Escolha 'Vai somar pentes de memória?' @(0..$livres | ForEach-Object { , @("$_", $(if ($_) { "Mais $_" } else { 'Não' })) }) "$($est.Pentes)" { param($quem) $est.Pentes = [int]$quem.Tag; & $extras; & $ver; Focar-Escolha $k.ExMemoria "$($est.Pentes)" })) }
        $null = $k.ExWater.Children.Add((Novo-Escolha 'Usa water cooler?' @($Waters.Keys | ForEach-Object { , @($_, $Waters[$_].T) }) $est.Water { param($quem) $est.Water = $quem.Tag; if (-not $Demo) { Save-Config 'water' $quem.Tag }; & $extras; & $ver; Focar-Escolha $k.ExWater $est.Water })) }
    & $extras
    $fw = (Read-Config).fonte_w; if ($fw -is [int]) { $k.FonteW.Text = "$fw" }
    & $listar; $k.FonteW.Add_TextChanged({ $v = & $fonte; if ($v -and -not $Demo) { Save-Config 'fonte_w' $v }; & $ver })
    $null = $w.ShowDialog()
}
$ui.BtUpgrade.Add_Click({ Executar { Abrir-Upgrade } })

# --- Pacotes para jogos: o que ja tem, o que falta e o que esta desatualizado ---
$NomeAcao = [ordered]@{ instalar = 'Instalar'; atualizar = 'Atualizar'; reparar = 'Reparar'; reinstalar = 'Reinstalar' }
$PaginaVc = 'https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist'
# --- Decolagem: o progresso de uma fila de instalacoes, em cenas. Cada bloco aceso e um item que terminou de verdade. Se algo falha, o foguete fica no chao. ---
# Quem desligou as animacoes no Windows ve so os blocos e o quadro final.
$Movimento = { [Windows.SystemParameters]::ClientAreaAnimation }
function Animar($alvo, $prop, [double]$ate, [int]$ms, [int]$espera = 0, $suave = $null, [scriptblock]$depois = $null) {
    if (-not (& $Movimento)) { $alvo.BeginAnimation($prop, $null); $alvo.SetValue($prop, $ate); if ($depois) { & $depois }; return }
    $a = New-Object Windows.Media.Animation.DoubleAnimation; $a.To = $ate; $a.Duration = [TimeSpan]::FromMilliseconds($ms); $a.BeginTime = [TimeSpan]::FromMilliseconds($espera); $a.EasingFunction = $suave; if ($depois) { $a.Add_Completed($depois) }
    $alvo.BeginAnimation($prop, $a, 'SnapshotAndReplace')
}
function Balancar($alvo, $prop, [double]$de, [double]$ate, [int]$ms) { if (& $Movimento) { $a = New-Object Windows.Media.Animation.DoubleAnimation $de, $ate, ([TimeSpan]::FromMilliseconds($ms)); $a.AutoReverse = $true; $a.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; $alvo.BeginAnimation($prop, $a) } }
$Desloca = @{ X = [Windows.Media.TranslateTransform]::XProperty; Y = [Windows.Media.TranslateTransform]::YProperty; Some = [Windows.UIElement]::OpacityProperty; Largura = [Windows.Media.ScaleTransform]::ScaleXProperty; Altura = [Windows.Media.ScaleTransform]::ScaleYProperty; Gira = [Windows.Media.RotateTransform]::AngleProperty }
function New-Decolagem($onde) {
    $v = [Windows.Markup.XamlReader]::Parse((Read-Texto 'telas/decolagem.xaml')); $d = @{ Vista = $v; Fase = ''; P = 0 }; foreach ($n in 'Ceu', 'Chao', 'LuzTorre', 'Braco', 'Blocos', 'Fumaca', 'Foguete', 'Fogo', 'Janela', 'Chip', 'Luzes', 'Astronauta', 'Perna1', 'Perna2', 'Duvida', 'TxCena', 'Espaco', 'Viagem', 'Rastro', 'Lista') { $d[$n] = $v.FindName($n) }
    $onde.Children.Clear(); $null = $onde.Children.Add($v); $d.Duvida.Text = '?'; $S.Dec = $d; $d   # $S.Dec: as cenas seguintes rodam quando a anterior acaba, ja fora desta funcao
}
function Dizer-Cena($d, [string]$t) { $d.TxCena.Text = T $t }
# Nuvens de fumaca que crescem e somem. $forte: a da decolagem.
function Soltar-Fumaca($d, [int]$quantas, [bool]$forte) {
    if (-not (& $Movimento)) { return }; $r = New-Object Random
    foreach ($i in 1..$quantas) { $e = New-Object Windows.Shapes.Ellipse; $t0 = $r.Next(10, 18); $e.Width = $e.Height = $t0; $e.Fill = if ($forte) { '#B4BEC7' } else { '#5B6875' }; $e.Opacity = 0.75; [Windows.Controls.Canvas]::SetLeft($e, 427 + $r.Next(-14, 14)); [Windows.Controls.Canvas]::SetTop($e, 186)
        $g = New-Object Windows.Media.TransformGroup; $s1 = New-Object Windows.Media.ScaleTransform 1, 1, ($t0 / 2), ($t0 / 2); $m = New-Object Windows.Media.TranslateTransform; $g.Children.Add($s1); $g.Children.Add($m); $e.RenderTransform = $g; $null = $d.Fumaca.Children.Add($e)
        $ms = $r.Next(1100, 2100); $q = $i * $(if ($forte) { 45 } else { 130 }); $lado = $(if ($i % 2) { 1 } else { -1 }) * $r.Next(20, $(if ($forte) { 170 } else { 60 }))
        Animar $m $Desloca.X $lado $ms $q (New-Object Windows.Media.Animation.QuadraticEase); Animar $m $Desloca.Y (-$r.Next(0, 26)) $ms $q; Animar $s1 $Desloca.Largura $(if ($forte) { 4 } else { 2 }) $ms $q; Animar $s1 $Desloca.Altura $(if ($forte) { 3 } else { 2 }) $ms $q; Animar $e $Desloca.Some 0 $ms $q }
}
function Andar($d, [bool]$anda) { foreach ($x in @($d.Perna1, -24, 24), @($d.Perna2, 24, -24)) { if ($anda) { Balancar $x[0].RenderTransform $Desloca.Gira $x[1] $x[2] 170 } else { Animar $x[0].RenderTransform $Desloca.Gira 0 80 } } }
# Cena 1: o astronauta cruza a base, sobe a torre e entra.
function Comecar-Decolagem($d) {
    Dizer-Cena $d 'O astronauta está entrando...'; $m = $d.Astronauta.RenderTransform
    if (-not (& $Movimento)) { $d.Astronauta.Opacity = 0; $d.Fase = 'dentro'; Acender-Luzes $d; return }
    $d.Fase = 'entrando'; $m.X = 60; $m.Y = 204; $d.Astronauta.Opacity = 1; Andar $d $true
    Animar $m $Desloca.X 334 2300 0 $null { $q = $S.Dec; if ($q.Fase -eq 'entrando') { Andar $q $false; Animar $q.Astronauta.RenderTransform $Desloca.Y 142 900 0 $null { $q = $S.Dec; if ($q.Fase -eq 'entrando') { Andar $q $true; Animar $q.Astronauta.RenderTransform $Desloca.X 425 900 0 $null { $q = $S.Dec; if ($q.Fase -eq 'entrando') { Animar $q.Astronauta $Desloca.Some 0 220 0 $null { $q = $S.Dec; if ($q.Fase -eq 'entrando') { Andar $q $false; $q.Fase = 'dentro'; Acender-Luzes $q } } } } } } } }
}
# Cena 2: luzes, conforme os itens terminam.
function Acender-Luzes($d) {
    if ($d.Fase -notin 'dentro', 'solto') { return }; $cor = $d.Vista.TryFindResource('Destaque'); $d.Janela.Stroke = $cor; $d.Chip.Fill = $cor; if ($d.LuzTorre.Tag -ne 1) { $d.LuzTorre.Tag = 1; $d.LuzTorre.Fill = '#F0787A'; Balancar $d.LuzTorre $Desloca.Some 0.25 1 600 }
    $n = [math]::Max(1, [math]::Ceiling($d.P * 5)); foreach ($i in 0..4) { if ($i -lt $n) { $d.Luzes.Children[$i].Fill = $cor } }
    if ($d.P -ge 0.6 -and $d.Fase -eq 'dentro') { $d.Fase = 'solto'; Dizer-Cena $d 'A plataforma está saindo...'; Animar $d.Braco.RenderTransform $Desloca.Largura 0 1100 0 (New-Object Windows.Media.Animation.CubicEase); Soltar-Fumaca $d 7 $false } elseif ($d.Fase -eq 'dentro') { Dizer-Cena $d 'Ligando os painéis...' }
}
function Passar-Decolagem($d, [int]$certos, [int]$total, [int]$erros = 0) {
    $d.P = if ($total) { ($certos + $erros) / $total } else { 0 }; $ate = if ($total) { $certos / $total } else { 0 }; $cor = $d.Vista.TryFindResource('Destaque'); $q = $d.Blocos.Children.Count; foreach ($i in 0..($q - 1)) { if ($i -lt [math]::Round($ate * $q)) { $d.Blocos.Children[$i].Fill = $cor } elseif ($i -lt [math]::Round($d.P * $q)) { $d.Blocos.Children[$i].Fill = '#F0787A' } }; Acender-Luzes $d
}
# Fim: sobe, ou fica no chao. $depois roda quando a cena acaba.
function Terminar-Decolagem($d, [bool]$certo, [string[]]$nomes, [scriptblock]$depois) {
    $d.Astronauta.BeginAnimation($Desloca.Some, $null); $d.Astronauta.RenderTransform = New-Object Windows.Media.TranslateTransform; $d.Fase = 'fim'
    if ($certo) {
        $d.Astronauta.Opacity = 0; $d.P = 1; $cor = $d.Vista.TryFindResource('Destaque'); $d.Janela.Stroke = $cor; $d.Chip.Fill = $cor; foreach ($l in $d.Luzes.Children) { $l.Fill = $cor }; Animar $d.Braco.RenderTransform $Desloca.Largura 0 400
        $g = $d.Foguete.RenderTransform; Animar $d.Fogo $Desloca.Some 1 350 300; Balancar $d.Fogo.RenderTransform $Desloca.Altura 0.8 1.15 80; Balancar $g.Children[1] $Desloca.X -0.8 0.8 45; Soltar-Fumaca $d 34 $true
        $entra = New-Object Windows.Media.Animation.CubicEase; $entra.EasingMode = 'EaseIn'; Animar $g.Children[0] $Desloca.Y -270 2300 900 $entra; Animar $d.Ceu.RenderTransform $Desloca.Y 46 2300 900 $entra; Dizer-Cena $d 'Decolou! Deu tudo certo.'
        # quadro final: o foguete no espaco e o que foi feito
        foreach ($i in 0..([math]::Min($nomes.Count, 6) - 1)) { if ($nomes[$i]) { $x = Novo-Texto '' '#D5DBE0'; $x.Text = "$([char]0x2713)  $(if ($i -eq 5 -and $nomes.Count -gt 6) { T "e mais $($nomes.Count - 5)" } else { $nomes[$i] })"; $x.TextWrapping = 'NoWrap'; $x.TextTrimming = 'CharacterEllipsis'; $x.LineHeight = 25; $null = $d.Lista.Children.Add($x) } }
        Animar $d.Chao.RenderTransform $Desloca.Y 14 2300 900 $entra; Animar $d.Chao $Desloca.Some 0 700 3000; $n = $d.Viagem.RenderTransform.Children[3]; if (& $Movimento) { $n.X = -120; $n.Y = 63 }; $sai = New-Object Windows.Media.Animation.CubicEase
        Animar $d.Espaco $Desloca.Some 1 300 3300; Animar $n $Desloca.X 0 1700 3300 $sai; Animar $n $Desloca.Y 0 1700 3300 $sai; Balancar $d.Rastro.RenderTransform $Desloca.Altura 0.75 1.1 90; Animar $d.Lista $Desloca.Some 1 500 3500 $null $depois
    } else {
        Dizer-Cena $d 'O foguete ficou no chão: algo não deu certo.'; $d.Janela.Stroke = '#F0787A'; $d.Chip.Fill = '#F0787A'; foreach ($l in $d.Luzes.Children) { $l.Fill = '#F0787A' }; Soltar-Fumaca $d 9 $false
        Animar $d.Fogo $Desloca.Some 0.7 160; Animar $d.Fogo $Desloca.Some 0 420 260; $m = $d.Astronauta.RenderTransform; $m.X = 510; $m.Y = 204; Andar $d $false; Animar $d.Astronauta $Desloca.Some 1 300 500; Animar $d.Duvida $Desloca.Some 1 300 800 $null $depois
    }
}
# Espera a cena sem travar a tela. Se a janela fechar no meio, segue.
function Esperar-Cena($d, [scriptblock]$ate, [int]$max) {
    $rel = [Diagnostics.Stopwatch]::StartNew(); while (-not (& $ate) -and $rel.ElapsedMilliseconds -lt $max -and $d.Vista.IsVisible) { $f = New-Object Windows.Threading.DispatcherFrame; $t = New-Object Windows.Threading.DispatcherTimer; $t.Interval = [TimeSpan]::FromMilliseconds(60); $t.Tag = $f; $t.Add_Tick({ param($quem) $quem.Stop(); $quem.Tag.Continue = $false }); $t.Start(); [Windows.Threading.Dispatcher]::PushFrame($f) }
}
# Fim da fila: decola se tudo o que foi pedido terminou bem. $true = a cena ja disse tudo, e nao precisa de aviso.
function Fechar-Cena($k, $fila, $res) {
    $d = $k.Dec; if (-not $d -or -not $d.Vista.IsVisible) { return $false }; $mau = @($res | Where-Object { -not $_.Ok }); $fez = @($res | Where-Object { $_.Ok -and -not $_.Nada }); $certo = -not $mau -and $fez -and @($res).Count -eq @($fila).Count
    if (-not $mau -and -not $fez) { $k._Cena.Visibility = 'Collapsed'; if ($k.TemOutros) { $k._Outros.Visibility = 'Visible' }; return $false }
    Esperar-Cena $d { $S.Dec.Fase -ne 'entrando' } 6000; $d.Fim = $false; $nomes = @($fez | ForEach-Object { $r = $_; $e = @($fila | Where-Object { $_.E.Id -eq $r.Id })[0].E; "$(T $r.Nome)$(if ($e.Nova) { ": $($e.Nova)" })" })
    Terminar-Decolagem $d $certo $nomes { $S.Dec.Fim = $true }; if (-not $mau -and -not $certo) { Dizer-Cena $d 'Parei antes do fim. O foguete espera a próxima.' }
    Esperar-Cena $d { $S.Dec.Fim } 7000; $certo -and -not ($res | Where-Object { $_.Reinicia -or $_.Nada })
}

$SemWinget = 'Não achei o winget, o instalador da Microsoft, neste Windows. Atualize o "Instalador de Aplicativo" na Microsoft Store e tente de novo.'
# As duas janelas, a de pacotes e a de programas, usam a mesma tela e a mesma fila. Fechar no meio nao interrompe um instalador: para depois dele.
function Novo-Painel($w) {
    $k = @{ Lista = @(); Agora = ''; Ocupado = $false; Parar = $false; Winget = Find-Winget }; foreach ($n in 'TxTitulo', 'TxIntro', 'BtNovas', 'BtTudo', 'TxResumo', 'TxConta', 'BtFechar', 'TxAgora', 'Lista', 'Cena', 'Outros') { $k["_$n"] = $w.FindName($n) }
    $w.Add_Closing({ param($quem, $o) if ($k.Ocupado) { $o.Cancel = $true; if ($k.Fila1) { $k.Parar = $true; $k._BtFechar.IsEnabled = $false; $k._TxAgora.Text = T 'Vou parar depois deste.' } } }); $k
}
# Um por vez, para saber qual falhou. $fila: @{ E = pacote; A = acao }.
function Fazer-Fila($k, $fila, [scriptblock]$desenhar) {
    $k.Ocupado = $k.Fila1 = $true; $k.Parar = $false; $k._BtFechar.Content = T 'Parar'; $res = @(); $n = 0; $k._Outros.Visibility = 'Collapsed'; $k._Cena.Visibility = 'Visible'; $k.Dec = New-Decolagem $k._Cena; Comecar-Decolagem $k.Dec; Passar-Decolagem $k.Dec 0 $fila.Count
    try {
        foreach ($f in $fila) {
            if ($k.Parar) { break }; $n++; $k.Agora = $f.E.Id; & $desenhar; $k._TxAgora.Text = T "Fazendo $n de $($fila.Count): $(T $f.E.Nome). Pode levar alguns minutos."; Registrar "Pacote: $(T $NomeAcao[$f.A]), $(T $f.E.Nome)."
            $r = try { @(Esperar-Fundo (Iniciar-Fundo { param($e, $a, $g) Invoke-Pacote $e $a $g } @($f.E, $f.A, "$($k.Winget)")))[-1] } catch { [pscustomobject]@{ Id = $f.E.Id; Ok = $false; Reinicia = $false; Codigo = $_.Exception.Message } }
            $res += [pscustomobject]@{ Id = $f.E.Id; Nome = $f.E.Nome; Ok = $r.Ok; Reinicia = $r.Reinicia; Nada = [bool]$r.Nada; Codigo = $r.Codigo }; $k.Feitos = $res; Passar-Decolagem $k.Dec @($res | Where-Object Ok).Count $fila.Count @($res | Where-Object { -not $_.Ok }).Count; Registrar $(if ($r.Nada) { "Pacote sem mudança: $(T $f.E.Nome)." } elseif ($r.Ok) { "Pacote pronto: $(T $f.E.Nome)." } else { "Pacote com erro: $(T $f.E.Nome), $($r.Codigo)." })
        }
    } finally { $k.Ocupado = $k.Fila1 = $false; $k.Agora = ''; $k._TxAgora.Text = ''; $k._BtFechar.Content = T 'Fechar'; $k._BtFechar.IsEnabled = $true }
    $res
}
function Contar-Fila($res, [int]$total) {
    $nada = @($res | Where-Object Nada)
    $mau = @($res | Where-Object { -not $_.Ok }); $fim = if (@($res).Count -lt $total) { "`n`nParei antes do fim: $(@($res).Count) de $total." }
    if ($nada) { $fim = "`n`nSem mudança: $(($nada | ForEach-Object Nome) -join ', '). O winget não tem essa versão para a sua instalação, e o próprio programa costuma se atualizar ao abrir.$fim"; if ($nada.Count -eq @($res).Count) { Avisar $fim.Trim(); return } }
    if ($mau) { Avisar "Não deu certo:`n`n- $(($mau | ForEach-Object { "$(T $_.Nome): $($_.Codigo)" }) -join "`n- ")`n`nConfira a internet, feche esses programas e tente de novo.$fim" 'Warning' }
    elseif ($res | Where-Object Reinicia) { Avisar "Pronto. Reinicie o PC para terminar.$fim" } elseif ($res) { Avisar "Pronto, deu tudo certo.$fim" }
}
function Abrir-Pacotes {
    $w = Nova-Janela 'pacotes'; $k = Novo-Painel $w; $k.Novas = @{}; $wg = $k.Winget; $bits = { param($a) ($a | ForEach-Object { if ($_ -eq 'x86') { '32 bits' } elseif ($_ -eq 'x64') { '64 bits' } }) -join ', ' }
    $sinal = @{ ok = [string][char]0x2713; falta = [string][char]0x2715; velho = '!'; quer = 'i' }; $tons = @{ ok = $Cor.ok; falta = $Cor.erro; velho = $Cor.muda; quer = $Cor.info }
    $ler = { $k.Ocupado = $true; try { $k.Lista = @(Esperar-Fundo (Iniciar-Fundo { param($n) Get-PacotesPc $n } @(, $k.Novas))) } finally { $k.Ocupado = $false } }
    $desenhar = {
        $k._Lista.Children.Clear(); $conta = @{ ok = 0; falta = 0; velho = 0 }
        foreach ($e in $k.Lista) {
            $tom = if ($e.Opcional -and $e.Estado -eq 'falta') { 'quer' } else { $conta[$e.Estado]++; $e.Estado }
            $b = New-Object Windows.Controls.Border; $b.Background = '#1D232A'; $b.CornerRadius = 10; $b.Padding = '18,12'; $b.Margin = '0,0,0,8'; $dk = New-Object Windows.Controls.DockPanel; $b.Child = $dk
            $bts = New-Object Windows.Controls.WrapPanel; $bts.VerticalAlignment = 'Center'; $bts.Margin = '16,0,0,0'; [Windows.Controls.DockPanel]::SetDock($bts, 'Right'); $null = $dk.Children.Add($bts)
            if ($k.Agora -eq $e.Id) { $null = $bts.Children.Add((Novo-Girando)) } else {
                foreach ($a in $(switch ($e.Estado) { 'falta' { 'instalar' } 'velho' { 'atualizar' } default { if ($e.Repara) { 'reparar' }; if ($e.Id -ne 'net35') { 'reinstalar' } } })) {
                    $x = New-Object Windows.Controls.Button; $x.Content = T $NomeAcao[$a]; $x.Margin = '6,0,0,0'; $x.Tag = @{ E = $e; A = $a }; if ($a -in 'reparar', 'reinstalar' -or $tom -eq 'quer') { $x.Style = $Win.Resources['Neutro'] }; $x.IsEnabled = -not $k.Ocupado
                    [Windows.Automation.AutomationProperties]::SetName($x, "$(T $NomeAcao[$a]) $(T $e.Nome)"); $x.Add_Click({ param($quem) & $fazer @(, $quem.Tag) }); $null = $bts.Children.Add($x)
                }
            }
            $y = Novo-Texto '' $tons[$tom] 'SemiBold'; $y.Text = $sinal[$tom]; $y.Width = 26; $y.FontSize = 15; $null = $dk.Children.Add($y); $sp = New-Object Windows.Controls.StackPanel; $null = $dk.Children.Add($sp); $null = $sp.Children.Add((Novo-Texto $e.Nome '#E8ECEF' 'SemiBold'))
            $x = Novo-Texto '' $tons[$tom]; $x.FontSize = 13; $x.LineHeight = 20
            $x.Text = Maiuscula (T $(if ($tom -eq 'quer') { 'só se um jogo ou programa pedir' } elseif ($e.Metade) { "falta a parte de $(& $bits $e.Faltam)" } elseif ($e.Estado -eq 'falta') { 'falta neste PC' } elseif ($e.Estado -eq 'velho') { "tem a $($e.Versao), e a mais nova é a $($e.Nova)" } elseif ($e.Id -in 'vc14', 'net10' -and -not $k.Novas.ContainsKey($e.Id)) { "já tem, versão $($e.Versao)" } else { "em dia, versão $($e.Versao)" })); $null = $sp.Children.Add($x)
            $x = Novo-Texto $e.Para '#93A0AB'; $x.FontSize = 13; $x.LineHeight = 20; $null = $sp.Children.Add($x); $null = $k._Lista.Children.Add($b)
        }
        $k.Fila = @(foreach ($e in $k.Lista) { if ($e.Estado -ne 'ok' -and -not ($e.Opcional -and $e.Estado -eq 'falta')) { @{ E = $e; A = $(if ($e.Estado -eq 'falta') { 'instalar' } else { 'atualizar' }) } } })
        $k._TxResumo.Text = T $(if (-not $k.Fila) { 'Este PC tem tudo o que os jogos costumam pedir' } elseif ($conta.falta -eq 1 -and -not $conta.velho) { 'Falta 1 pacote' } elseif ($conta.falta -and -not $conta.velho) { "Faltam $($conta.falta) pacotes" } elseif ($conta.falta) { "Para instalar: $($conta.falta). Para atualizar: $($conta.velho)." } elseif ($conta.velho -eq 1) { '1 pacote tem versão mais nova' } else { "$($conta.velho) pacotes têm versão mais nova" })
        $k._TxResumo.Foreground = if (-not $k.Fila) { $Cor.ok } else { $Cor.muda }; $k._TxConta.Text = T "$($conta.ok) em dia. Ver esta lista não usa a internet."
        $k._BtTudo.Visibility = if ($k.Fila) { 'Visible' } else { 'Collapsed' }; $k._BtTudo.Content = T $(if ($conta.velho -and $conta.falta) { 'Instalar e atualizar tudo' } elseif ($conta.velho) { 'Atualizar tudo' } else { 'Instalar o que falta' }); $k._BtTudo.IsEnabled = $k._BtNovas.IsEnabled = -not $k.Ocupado
    }
    $fazer = { param($fila)
        if ($k.Ocupado -or -not $fila) { return }; if ($Demo) { Avisar 'Na simulação, nada é instalado.'; return }
        if (-not $wg -and ($fila | Where-Object { $_.E.Id -notin 'dx', 'net35' })) { if (Perguntar 'Não achei o winget, o instalador da Microsoft, neste Windows. Dá para baixar os pacotes na página dela.' 'Abrir a página' 'Fechar') { Abrir-Site $PaginaVc }; return }
        $mb = 0; foreach ($f in $fila) { $mb += Get-TamanhoAcao $f.E $f.A }
        if (-not (Confirmar "Vou fazer:`n`n- $(($fila | ForEach-Object { "$(T $NomeAcao[$_.A]): $(T $_.E.Nome), $(Get-TamanhoAcao $_.E $_.A) MB" }) -join "`n- ")`n`nSão cerca de $mb MB, dos servidores da Microsoft. Nada é removido antes.`n`nAo continuar, você aceita a licença da Microsoft de cada pacote. Feche os jogos e salve o que estiver aberto." 'Continuar' 'Cancelar')) { return }
        $res = @(Fazer-Fila $k $fila $desenhar); & $ler; & $desenhar; if (-not (Fechar-Cena $k $fila $res)) { Contar-Fila $res $fila.Count }
    }
    $k._BtTudo.Add_Click({ & $fazer $k.Fila })
    $k._BtNovas.Add_Click({ if (-not $wg) { Avisar $SemWinget; return }
            $k.Ocupado = $true; & $desenhar; $k._TxAgora.Text = T 'Perguntando à Microsoft...'; $achou = $false
            try { $n = @(Esperar-Fundo (Iniciar-Fundo { param($g) Get-VersoesNovas $g } @("$wg")))[-1]; if ($n.Count) { $k.Novas = $n; $achou = $true } } catch { Write-Verbose $_.Exception.Message }
            & $ler; $k._TxAgora.Text = T $(if ($achou) { 'Versões conferidas agora.' } else { 'Não consegui conferir. Veja a internet e tente de novo.' }); & $desenhar })
    & $ler; & $desenhar; $null = $w.ShowDialog()
}
$ui.BtPacotes.Add_Click({ Executar { Abrir-Pacotes } })

# --- Atualizar programas: o mesmo que "winget upgrade --all", mas a pessoa ve a lista antes, desmarca o que quiser e sabe qual falhou ---
function Abrir-Programas {
    $w = Nova-Janela 'pacotes'; $k = Novo-Painel $w; $k.Fora = @{}; $k.Pular = @("$((Read-Config).programas_pular)" -split ',' | Where-Object { $_ }); $k.Feitos = @(); $k.Leu = $false; $k.Erro = ''; $w.Title = $k._TxTitulo.Text = T 'Atualizar programas'; $k._BtNovas.Content = T 'Procurar de novo'; $k._BtNovas.ToolTip = $null
    $k._TxIntro.Text = T 'Mostra os programas deste PC que têm versão nova no winget, o instalador da Microsoft. Desmarque o que não quiser mexer. Nada é atualizado antes de você confirmar.'
    # o que o winget nao alcanca: cada um no atualizador dele
    $k.TemOutros = $true; $k._Outros.Visibility = 'Visible'; $marcas = @(Get-MarcasDriver $S.Diag); $apps = @(try { Get-AppsDriver } catch { Write-Verbose $_.Exception.Message })
    $site = @{ AMD = 'https://www.amd.com/en/support/download/drivers.html'; NVIDIA = 'https://www.nvidia.com/en-us/drivers/'; Intel = 'https://www.intel.com/content/www/us/en/support/detect.html' }
    foreach ($i in @(@('Windows e drivers', 'ms-settings:windowsupdate'), @('Aplicativos da Microsoft Store', 'ms-windows-store://downloadsandupdates')) + @($apps | ForEach-Object { , @($_.Nome, $_) }) + @($marcas | Where-Object { $_ -notin @($apps.Marca) } | ForEach-Object { , @("Drivers da $_", $site[$_], $_) })) {
        $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = T $i[0]; $b.Tag = $i[1]; $b.Padding = '12,6'; $b.Margin = '0,0,8,4'; $b.ToolTip = if ($i[1] -isnot [string]) { T 'Atualizador de drivers da própria fabricante, já instalado neste PC' } elseif ($i[2] -eq 'Intel') { T 'Página do Intel Driver & Support Assistant, a ferramenta da Intel que acha os drivers dela' }
        # pelo Explorer, para nao abrir como administrador
        $b.Add_Click({ param($quem) if ($quem.Tag -is [string]) { Abrir-Site $quem.Tag } else { Registrar "Abrindo: $($quem.Tag.Nome)."; Start-Process explorer.exe "`"$($quem.Tag.Arquivo)`"" } }); $null = $w.FindName('OutrosBotoes').Children.Add($b) }
    $marcados = { @($k.Lista | Where-Object { -not $k.Fora[$_.Id] -and $_.Id -notin @($k.Feitos | Where-Object Ok | ForEach-Object Id) }) }
    $pulado = { param($p) "$($p.Id)=$($p.Nova)" -in $k.Pular }   # o winget ja disse que esta versao nao serve aqui; outra versao volta a aparecer marcada
    $resumo = { $q = @(& $marcados).Count; $k._BtTudo.Visibility = if ($k.Lista) { 'Visible' } else { 'Collapsed' }; $k._BtTudo.IsEnabled = $q -and -not $k.Ocupado; $k._BtNovas.IsEnabled = -not $k.Ocupado
        $k._BtTudo.Content = T $(if ($q -and $q -eq @($k.Lista | Where-Object { -not (& $pulado $_) }).Count) { "Atualizar tudo ($q)" } else { "Atualizar os marcados ($q)" }) }
    $desenhar = {
        $k._Lista.Children.Clear()
        foreach ($e in $k.Lista) {
            $f = @($k.Feitos | Where-Object Id -eq $e.Id)[0]; $b = New-Object Windows.Controls.Border; $b.Background = '#1D232A'; $b.CornerRadius = 10; $b.Padding = '18,11'; $b.Margin = '0,0,0,8'; $dk = New-Object Windows.Controls.DockPanel; $b.Child = $dk
            if ($k.Agora -eq $e.Id) { $x = Novo-Girando; $x.VerticalAlignment = 'Center'; [Windows.Controls.DockPanel]::SetDock($x, 'Right'); $null = $dk.Children.Add($x) }
            elseif ($f) { $x = Novo-Texto $(if ($f.Nada) { 'Sem mudança' } elseif ($f.Ok) { 'Atualizado' } else { 'Não deu certo' }) $(if ($f.Nada) { $Cor.info } elseif ($f.Ok) { $Cor.ok } else { $Cor.erro }) 'SemiBold'; $x.VerticalAlignment = 'Center'; [Windows.Controls.DockPanel]::SetDock($x, 'Right'); $null = $dk.Children.Add($x) }
            $x = Novo-Texto ''; $x.VerticalAlignment = 'Center'; $x.Margin = '12,0,14,0'; $x.FontSize = 13; $lk = Novo-Link 'O que é?' { param($quem) & $sobre $quem.Tag }; $lk.Tag = $e; $lk.IsEnabled = -not $k.Ocupado; $x.Inlines.Add($lk); [Windows.Controls.DockPanel]::SetDock($x, 'Right'); $null = $dk.Children.Add($x)
            $sp = New-Object Windows.Controls.StackPanel; $x = Novo-Texto '' '#E8ECEF' 'SemiBold'; $x.Text = $e.Nome; $null = $sp.Children.Add($x); $x = Novo-Texto $(if ($e.Versao -match '^[<>] ') { "Versão nova: $($e.Nova)" } else { "De $($e.Versao) para $($e.Nova)" }) '#93A0AB'; $x.FontSize = 13; $x.LineHeight = 20; $null = $sp.Children.Add($x); if (& $pulado $e) { $x = Novo-Texto 'O winget não tem essa versão para a sua instalação. O próprio programa costuma se atualizar ao abrir.' $Cor.info; $x.FontSize = 13; $x.LineHeight = 20; $null = $sp.Children.Add($x) }
            $c = New-Object Windows.Controls.CheckBox; $c.Content = $sp; $c.Tag = $e.Id; $c.IsChecked = -not $k.Fora[$e.Id]; $c.IsEnabled = -not $k.Ocupado -and -not $f.Ok; $c.VerticalContentAlignment = 'Center'; $c.ToolTip = $e.Id; [Windows.Automation.AutomationProperties]::SetName($c, "$($e.Nome), $($e.Nova)")
            $c.Add_Click({ param($quem) $k.Fora[$quem.Tag] = -not $quem.IsChecked; & $resumo }); $null = $dk.Children.Add($c); $null = $k._Lista.Children.Add($b)
        }
        $n = @($k.Lista | Where-Object { -not (& $pulado $_) -and $_.Id -notin @($k.Feitos | Where-Object Ok | ForEach-Object Id) }).Count; $k._TxResumo.Text = T $(if (-not $k.Leu) { 'Procurando versões novas...' } elseif ($k.Erro) { 'Não consegui conferir. Veja a internet e tente de novo.' } elseif (-not $n) { 'Seus programas estão em dia' } elseif ($n -eq 1) { '1 programa tem versão nova' } else { "$n programas têm versão nova" })
        $k._TxResumo.Foreground = if ($k.Erro -or $n) { $Cor.muda } elseif ($k.Leu) { $Cor.ok } else { '#B4BEC7' }; $k._TxConta.Text = if ($k.Erro) { $k.Erro } else { T 'Só entram os programas que o winget conhece. O Windows e os drivers têm o Windows Update.' }; & $resumo
    }
    $sobre = { param($p) if ($k.Ocupado) { return }; $k.Ocupado = $true; $w.Cursor = 'Wait'; $f = $null; try { $f = @(Esperar-Fundo (Iniciar-Fundo { param($g, $i) Get-SobrePrograma $g $i } @("$($k.Winget)", $p.Winget)))[-1] } catch { Write-Verbose $_.Exception.Message } finally { $k.Ocupado = $false; $w.Cursor = $null }
        $q = $(if ($f.Autor) { "$(T "Feito por $($f.Autor.TrimEnd('.')).")`n`n" }) + $(if ($f.Texto) { "$(T 'Texto da própria fabricante, em geral em inglês:')`n$($f.Texto)" } else { T 'Não achei uma descrição deste programa.' }) + $(if ($f.Site) { "`n`n$(T "Site informado no winget: $($f.Site)")" })
        if (Perguntar $q $(if ($f.Site) { 'Abrir o site do programa' } else { 'Pesquisar na internet' }) 'Fechar' -Titulo $p.Nome) { if ($f.Site) { Abrir-Site $f.Site -Mostrado } else { Abrir-Site "https://www.google.com/search?q=$([Uri]::EscapeDataString("$($p.Nome) $($f.Autor)"))" } } }
    $buscar = {
        if (-not $k.Winget) { $k.Leu = $true; $k.Erro = T $SemWinget; & $desenhar; return }
        $k._Cena.Visibility = 'Collapsed'; $k._Outros.Visibility = 'Visible'; $k.Ocupado = $true; $k.Leu = $false; $k.Erro = ''; $k.Lista = @(); $k.Feitos = @(); & $desenhar
        try { $k.Lista = @(Esperar-Fundo (Iniciar-Fundo { param($g) Get-Atualizacoes $g } @("$($k.Winget)")) | Where-Object { $_ }) } catch { $k.Erro = T $_.Exception.Message } finally { $k.Ocupado = $false; $k.Leu = $true; foreach ($p in $k.Lista) { if (& $pulado $p) { $k.Fora[$p.Id] = $true } } }
        & $desenhar
    }
    $k._BtNovas.Add_Click({ & $buscar })
    $k._BtTudo.Add_Click({
            $fila = @(& $marcados | ForEach-Object { @{ E = $_; A = 'atualizar' } }); if (-not $fila -or $k.Ocupado) { return }; if ($Demo) { Avisar 'Na simulação, nada é instalado.'; return }
            if (-not (Confirmar "Programas para atualizar: $($fila.Count)`n`n- $(($fila | ForEach-Object { "$($_.E.Nome): $($_.E.Nova)" }) -join "`n- ")`n`nCada um é baixado do site da própria empresa, e o tamanho só aparece na hora. Ao continuar, você aceita as licenças deles.`n`nProgramas abertos podem ser fechados: salve o que estiver fazendo." 'Atualizar' 'Cancelar')) { return }
            $res = @(Fazer-Fila $k $fila $desenhar)
            # confere: se o winget disse que deu certo e a versao continua a mesma, nao foi atualizado
            $k.Ocupado = $true; $ainda = try { @(Esperar-Fundo (Iniciar-Fundo { param($g) Get-Atualizacoes $g } @("$($k.Winget)"))) } catch { @() } finally { $k.Ocupado = $false }; foreach ($r in $res) { $a = $fila | Where-Object { $_.E.Id -eq $r.Id }; if ($r.Ok -and -not $r.Reinicia -and ($ainda | Where-Object { $_.Id -eq $r.Id -and $_.Versao -eq $a.E.Versao -and $_.Nova -eq $a.E.Nova })) { $r.Nada = $true }; if ($r.Nada) { $k.Pular = @($k.Pular) + "$($a.E.Id)=$($a.E.Nova)" | Select-Object -Unique } }
            if ($res | Where-Object Nada) { Save-Config 'programas_pular' ($k.Pular -join ',') }; $k.Feitos = $res; & $desenhar; if (-not (Fechar-Cena $k $fila $res)) { Contar-Fila $res $fila.Count } })
    $w.Add_ContentRendered({ & $buscar }); $null = $w.ShowDialog()
}
$ui.BtProgramas.Add_Click({ Executar { Abrir-Programas } })

# --- Entrar na BIOS: pede ao Windows para reiniciar direto nela ---
function Abrir-EntrarBios([switch]$Menu) {
    $w = Nova-Janela 'entrar'; $k = @{}; foreach ($n in 'Avisos', 'Escolher', 'Marcado', 'TxMarcado', 'BtAgora', 'Bt1', 'Bt5', 'Bt15', 'BtDesistir', 'BtIcone') { $k[$n] = $w.FindName($n) }
    $aviso = { param($t, $c) $x = Novo-Texto $t $c; $x.LineHeight = 21; $x.Margin = '0,0,0,10'; $null = $k.Avisos.Children.Add($x) }
    if (@(Get-VolumesProtegidos).Count) { & $aviso 'O BitLocker está ligado neste PC. Só entrar não pede nada, mas, se mudar algo na BIOS, o Windows pode pedir a chave de recuperação. Guarde-a antes.' $Cor.muda }
    $da = $env:firmware_type -eq 'UEFI' -and (Test-EntraNaBios); if (-not $da) { & $aviso 'Esta placa não aceita o pedido do Windows para abrir a BIOS. Reinicie e aperte Delete ou F2 várias vezes, assim que a tela acender.' $Cor.muda; $w.FindName('RbBios').IsEnabled = $false; $Menu = $true }
    $pintar = { $v = $S.Reinicio -and $S.Reinicio -gt (Get-Date); $k.Marcado.Visibility = if ($v) { 'Visible' } else { 'Collapsed' }; $k.Escolher.Visibility = if ($v) { 'Collapsed' } else { 'Visible' }; if ($v) { $k.TxMarcado.Text = T "O PC reinicia às $($S.Reinicio.ToString('t', [Globalization.CultureInfo]::CurrentCulture))."; [Windows.Automation.AutomationProperties]::SetName($k.BtDesistir, "$($k.TxMarcado.Text) $($k.BtDesistir.Content)"); $w.UpdateLayout(); $null = $k.BtDesistir.Focus() } }
    # sempre do arquivo: o atalho da Area de Trabalho e outra janela, e pode ter mudado. Marcado antes da ultima vez que o Windows iniciou nao vale mais.
    $S.Reinicio = $null; $h, $bt = "$((Read-Config).reinicio)" -split '\|'; $r = [datetime]::MinValue; if ($bt -eq (Get-HoraBoot) -and [datetime]::TryParse($h, [Globalization.CultureInfo]::InvariantCulture, 'RoundtripKind', [ref]$r) -and $r -gt (Get-Date)) { $S.Reinicio = $r }
    $w.FindName('RbMenu').IsChecked = $Menu; $w.FindName('RbBios').IsChecked = -not $Menu; $modo = { [bool]$w.FindName('RbMenu').IsChecked }
    $ir = { param([int]$seg)
        if ($Demo) { Avisar 'Na simulação, o PC não reinicia.'; return }
        if ($seg -lt 60 -and -not (Confirmar "$(if (& $modo) { 'O PC vai reiniciar agora e abrir o menu do Windows.' } else { 'O PC vai reiniciar agora e abrir a BIOS.' })`n`nSalve o que estiver aberto: o que não foi salvo se perde." 'Reiniciar agora' 'Cancelar')) { return }
        $r = Marcar-Reinicio $seg -Menu:(& $modo); if ($r) { Registrar "O Windows recusou o reinício para a BIOS (código $r)."; Avisar "O Windows não aceitou o pedido (código $r).`n`nReinicie e aperte Delete ou F2 várias vezes, assim que a tela acender." 'Warning'; return }
        $S.Reinicio = (Get-Date).AddSeconds($seg); Save-Config 'reinicio' "$($S.Reinicio.ToString('o'))|$(Get-HoraBoot)"; Registrar 'Reinício para a BIOS marcado, como você pediu.'; & $pintar }
    $k.BtAgora.Add_Click({ & $ir 5 }); $k.Bt1.Add_Click({ & $ir 60 }); $k.Bt5.Add_Click({ & $ir 300 }); $k.Bt15.Add_Click({ & $ir 900 })
    $k.BtDesistir.Add_Click({ $r = Chamar-Reinicio @('/a'); if ($r -notin 0, 1116) { Registrar "O Windows não cancelou o reinício (código $r)."; Avisar "O Windows não cancelou o reinício (código $r).`n`nSalve o que estiver aberto: o PC ainda vai reiniciar." 'Warning'; return }   # 1116 = nao havia nada marcado
            $S.Reinicio = $null; Save-Config 'reinicio' ''; Registrar 'Reinício cancelado.'; & $pintar; Avisar "O reinício foi cancelado.`n`nSe, na próxima vez, o PC ainda abrir a BIOS, é só sair sem salvar." })
    $k.BtIcone.Visibility = if (-not $Demo -and "$(Get-Abridor)" -like '*.exe') { 'Visible' } else { 'Collapsed' }
    $k.BtIcone.Add_Click({ $a = New-AtalhoBios (Get-Mesa); if (Test-Path -LiteralPath $a) { Avisar "Criei o ícone $([IO.Path]::GetFileNameWithoutExtension($a)) na Área de Trabalho.`n`nEle abre só esta janela, e o PC só reinicia depois que você escolher." } })
    & $pintar; $null = $w.ShowDialog()
}
$ui.BtEntrar.Add_Click({ Executar { Abrir-EntrarBios } })

# --- Tutorial: paradas sobre a tela de verdade. So abre depois da leitura, e da para pular em qualquer uma. ---
$Paradas = @(
    @{ Alvo = 'Cabecalho'; T = 'O que foi lido neste PC'; X = $(if ($S.Ajustes) { 'Placa, BIOS, processador, memória, vídeo e segurança. Ler não muda nada. Qualquer ajuste só acontece se você confirmar.' } else { 'Placa, BIOS, processador, memória, vídeo e segurança. Esta versão só lê: não muda a BIOS nem as configurações do Windows.' }) }
    @{ Alvo = 'Semaforo'; T = 'Tem algo a resolver?'; X = 'A nota conta quantos itens estão certos, e a frase diz o que olhar primeiro. Clique em um selo para entender, ou no botão para ver a causa e os passos.' }
    @{ Alvo = 'PainelUso'; T = 'Para que você usa o PC?'; X = 'Escolha um perfil, e o programa compara o seu PC com o recomendado para aquele uso. Escolha também quanto quer ver, de Iniciante a Nerd.' }
    @{ Alvo = 'Agora'; T = 'O que fazer agora'; X = 'Um quadro para cada ponto que falta, do mais importante para o menos. O botão mostra o passo a passo.' }
    @{ Alvo = 'Cartoes'; Rola = 'Grade'; T = 'Um cartão para cada objetivo'; X = 'Cada cartão diz por escrito como está, e a cor acompanha: verde, certo; amarelo, falta algo ou dá para melhorar; cinza, não deu para ler.' }
    @{ Alvo = 'CartaoXmp'; T = 'Um exemplo: a memória'; X = 'Aqui você vê se a memória roda na velocidade da caixa e se os pentes estão nos melhores slots. As palavras em azul abrem a explicação.' }
    @{ Alvo = 'BtModo'; T = 'Mais ou menos detalhes'; X = 'Cada clique sobe um nível: Iniciante mostra só o que fazer; Curioso, os cartões; Avançado, cada opção da BIOS; Nerd, tudo o que foi lido.' }
    @{ Alvo = 'BtIdioma'; T = 'Idioma'; X = 'Troque quando quiser. A tela muda na hora, sem fechar nada.' }
    @{ Alvo = 'BtMudo'; T = 'Sons'; X = 'Ligue, desligue ou mude o volume aqui. No menu, dá para escolher o estilo.' }
    @{ Alvo = 'Folha'; T = 'O resto fica no menu'; X = 'Guias que explicam cada termo, Entrar na BIOS sem apertar tecla, Monitor ao vivo, Peças do PC, relatório para pedir ajuda e aparência.' })
function Mostrar-Parada {
    $i = $S.Parada; $a = $S.Vistas[$i]; $tela = $ui.Tutorial; $alvo = $ui[$a.Alvo]; if ($a.Rola) { $ui[$a.Rola].BringIntoView() } elseif ($a.Alvo -in 'PainelUso', 'CartaoXmp', 'Agora') { $alvo.BringIntoView() }; $Win.UpdateLayout()
    $r = $alvo.TransformToAncestor($Win.Content).TransformBounds((New-Object Windows.Rect 0, 0, $alvo.ActualWidth, $alvo.ActualHeight)); $r.Inflate(6, 6)
    $r.Intersect((New-Object Windows.Rect 4, 4, ([math]::Max(1, $tela.ActualWidth - 8)), ([math]::Max(1, $tela.ActualHeight - 8))))
    if ($r.IsEmpty) { $r = New-Object Windows.Rect ($tela.ActualWidth / 2), ($tela.ActualHeight / 3), 1, 1 }   # fora da vista em janela muito pequena
    $ui.Sombra.Data = New-Object Windows.Media.CombinedGeometry 'Exclude', (New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect 0, 0, $tela.ActualWidth, $tela.ActualHeight)), (New-Object Windows.Media.RectangleGeometry $r, 10, 10)
    $ui.Moldura.Margin = New-Object Windows.Thickness $r.X, $r.Y, 0, 0; $ui.Moldura.Width = $r.Width; $ui.Moldura.Height = $r.Height
    $ui.TutConta.Text = T "Passo $($i + 1) de $($S.Vistas.Count)"; $ui.TutTitulo.Text = T $a.T; $ui.TutTexto.Text = T $a.X
    $ui.TutVoltar.Visibility = if ($i) { 'Visible' } else { 'Collapsed' }; $ui.TutProximo.Content = T $(if ($i -lt $S.Vistas.Count - 1) { 'Próximo' } else { 'Começar' })
    [Windows.Automation.AutomationProperties]::SetName($ui.TutProximo, "$($ui.TutConta.Text). $($ui.TutTitulo.Text). $($ui.TutTexto.Text) $($ui.TutProximo.Content)")
    # balao embaixo do alvo; sem espaco, em cima; sem espaco nos dois, por dentro, no pe da tela
    $ui.Balao.Margin = 0   # a medida inclui a margem, que ainda e a da parada anterior
    $ui.Balao.Measure((New-Object Windows.Size 440, 9999)); $h = $ui.Balao.DesiredSize.Height
    $y = if ($r.Bottom + 12 + $h -le $tela.ActualHeight - 8) { $r.Bottom + 12 } elseif ($r.Y - 12 - $h -ge 8) { $r.Y - 12 - $h } else { [math]::Max(8, $tela.ActualHeight - $h - 24) }
    $ui.Balao.Margin = New-Object Windows.Thickness ([math]::Max(8, [math]::Min($r.X, $tela.ActualWidth - 448))), $y, 0, 0; $null = $ui.TutProximo.Focus()
}
# $aoFim roda quando o tutorial fecha, terminado ou pulado.
function Abrir-Tutorial([scriptblock]$aoFim) {
    $S.AoFim = $aoFim; if (-not $S.Ctx) { if ($aoFim) { & $aoFim }; return }
    if ($ui.Organizar.Visibility -eq 'Visible') { Abrir-Organizar $false }
    $ui.Cartoes.ScrollToTop(); $S.Parada = 0; $S.Vistas = @($Paradas | Where-Object { $ui[$_.Alvo].IsVisible -and (-not $_.Rola -or $ui[$_.Rola].IsVisible) }); $ui.Tutorial.Visibility = 'Visible'; Mostrar-Parada
    if ($Anima) { $ui.Tutorial.BeginAnimation([Windows.UIElement]::OpacityProperty, (Novo-Movimento 0 1 150)) }
}
function Fechar-Tutorial { $ui.Tutorial.Visibility = 'Collapsed'; $null = $ui.BtMenu.Focus(); $f = $S.AoFim; $S.AoFim = $null; if ($f) { & $f } }
$ui.TutPular.Add_Click({ Fechar-Tutorial }); $ui.TutVoltar.Add_Click({ $S.Parada--; Mostrar-Parada })
$ui.TutProximo.Add_Click({ if ($S.Parada -ge $S.Vistas.Count - 1) { Fechar-Tutorial } else { $S.Parada++; Mostrar-Parada } })
$ui.Tutorial.Add_SizeChanged({ if ($ui.Tutorial.IsVisible) { Mostrar-Parada } })
$ui.BtModo.Add_Click({ $n = @($Niveis.Keys); Mudar-Nivel $n[([Array]::IndexOf($n, $S.Nivel) + 1) % $n.Count] })   # um nivel por vez, e do Nerd volta ao Iniciante
$ui.BtAtualizar.Add_Click({ Executar { Verificar-Atualizacao } })
foreach ($k in $OrdemPadrao) {
    foreach ($d in @(0xE70E, 'cima'), @(0xE70D, 'baixo'), @(0xED1A, 'ocultar')) {
        $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Padding = '8,5'; $b.Margin = '4,0,0,0'; $b.FontFamily = 'Segoe MDL2 Assets'; $b.FontSize = 13; $b.Content = [string][char]$d[0]; $b.Tag = $k, $d[1]
        $b.Add_Click({ param($quem) $k1, $faz = $quem.Tag
                if ($faz -eq 'ocultar') { $S.Ocultos += $k1 } else { $S.Ordem = Move-Cartao $S.Ordem $k1 $(if ($faz -eq 'cima') { -1 } else { 1 }) $S.Ocultos }
                Salvar-Aparencia; Arrumar-Cartoes; if (-not $quem.IsEnabled -or $faz -eq 'ocultar') { $null = $ui.BtPronto.Focus() } })   # o foco do teclado nao se perde
        $null = $ui["Ord$($Cards[$k])"].Children.Add($b)
    }
}
function Abrir-Organizar([bool]$abrir) { if (-not $S.Ctx) { return }; $ui.Organizar.Visibility = if ($abrir) { 'Visible' } else { 'Collapsed' }; Arrumar-Cartoes; if ($abrir) { $ui.Cartoes.ScrollToTop(); $null = $ui.BtPronto.Focus() } else { $null = $ui.BtMenu.Focus() } }
# So entra rede que ja existe: botao para perfil vazio leva a pessoa a quem pegar o nome primeiro.
$Redes = [ordered]@{ GitHub = 'https://github.com/Noturno30?tab=repositories' }
foreach ($n in $Redes.Keys) {
    $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Content = $n; $b.Tag = $Redes[$n]; $b.Padding = '12,5'; $b.FontSize = 13; $b.Margin = '0,0,8,0'; $b.ToolTip = $Redes[$n]
    $b.Add_Click({ param($quem) Abrir-Site $quem.Tag }); $null = $ui.Redes.Children.Add($b)
}
$ui.BtOrganizar.Add_Click({ Abrir-Organizar $true }); $ui.BtPronto.Add_Click({ Abrir-Organizar $false })
$ui.BtGrade.Add_Click({ Mudar-Layout 'grade' }); $ui.BtLista.Add_Click({ Mudar-Layout 'lista' }); $ui.BtCompacto.Add_Click({ Mudar-Layout 'compacto' }); $ui.BtFoco.Add_Click({ Mudar-Layout 'foco' })
$ui.BtPadrao.Add_Click({ $S.Ordem = $OrdemPadrao; $S.Ocultos = @(); Mudar-Layout 'grade' })
$ui.Volume.Value = $S.Volume; Marcar-Som
$ui.BtMudo.Add_Click({ $S.Som = -not $S.Som; if ($S.Som -and -not $S.Volume) { $ui.Volume.Value = 60 }; if (-not $Demo) { Save-Config 'som' $S.Som }; Marcar-Som; Tocar 'pronto' })
# arrastar dispara dezenas de vezes: grava e toca so quando a pessoa para
$Calma = New-Object Windows.Threading.DispatcherTimer; $Calma.Interval = [TimeSpan]::FromMilliseconds(350)
$Calma.Add_Tick({ $Calma.Stop(); $Sons.Clear(); if (-not $Demo) { Save-Config 'volume' $S.Volume; Save-Config 'som' $S.Som }; Tocar 'pronto' })
$ui.Volume.Add_ValueChanged({ $S.Volume = [int]$ui.Volume.Value; $S.Som = $S.Volume -gt 0; Marcar-Som; $Calma.Stop(); $Calma.Start() })
# Hora no formato que a pessoa usa no Windows
function Marcar-Hora { $ui.Relogio.Text = (Get-Date).ToString('t', [Globalization.CultureInfo]::CurrentCulture); $ui.Relogio.ToolTip = (Get-Date).ToString('D', [Globalization.CultureInfo]::CurrentCulture) }
$S.Faxina = New-Object Windows.Threading.DispatcherTimer; $S.Faxina.Interval = [TimeSpan]::FromSeconds(3); $S.Faxina.Add_Tick({ if ($Piscina -and $S.Ctx) { try { Soltar-Fundo } catch { Write-Verbose $_.Exception.Message } } }); $S.Faxina.Start()
$Hora = New-Object Windows.Threading.DispatcherTimer; $Hora.Interval = [TimeSpan]::FromSeconds(1); $Hora.Add_Tick({ Marcar-Hora; if ($S.TxRam) { $S.TxRam.Text = T (Get-TextoRam) } }); Marcar-Hora; $Hora.Start()
# --- Menu a gosto: cada um deixa so o que usa ---
# Ajustes nao sai nunca: e por ele que se volta aqui. Categoria sem nenhum item some junto.
function Get-GruposMenu {
    $g = $null; foreach ($x in $ui.Itens.Children) { if ($x -is [Windows.Controls.TextBlock]) { if ($g) { $g }; $g = @{ Titulo = $x; Itens = @() } } else { if (-not $g) { $g = @{ Titulo = $null; Itens = @() } }; if ($S.Ajustes -or $x.Name -notin 'BtBackup', 'BtRestaurar') { $g.Itens += $x } } }; $g
}
function Aplicar-Menu { foreach ($g in Get-GruposMenu) { $ve = 0; foreach ($x in $g.Itens) { $x.Visibility = if ($x.Name -in $S.MenuOcultos) { 'Collapsed' } else { $ve++; 'Visible' } }; if ($g.Titulo) { $g.Titulo.Visibility = if ($ve) { 'Visible' } else { 'Collapsed' } } } }
# --- Arrastar para mudar a ordem, pela alca que aparece ao passar o mouse, ou com Alt e as setas. So dentro da categoria. ---
# Quem muda de lugar na lista e o vizinho: tirar da tela o item arrastado soltaria o mouse.
function Get-VizinhoMenu($b, [int]$lado) { $g = @(Get-GruposMenu | Where-Object { $_.Titulo -and $b -in $_.Itens })[0]; $v = @($g.Itens | Where-Object { $_.Visibility -eq 'Visible' }); $i = [array]::IndexOf($v, $b) + $lado; if ($i -ge 0 -and $i -lt $v.Count) { $v[$i] } }
function Get-TopoMenu($b) { [Windows.Controls.Primitives.LayoutInformation]::GetLayoutSlot($b).Y }
function Deslizar-Item($b, [double]$de) { $m = New-Object Windows.Media.TranslateTransform 0, $de; $b.RenderTransform = $m; if ([Windows.SystemParameters]::ClientAreaAnimation) { $a = New-Object Windows.Media.Animation.DoubleAnimation $de, 0, ([TimeSpan]::FromMilliseconds(140)); $a.EasingFunction = New-Object Windows.Media.Animation.CubicEase; $m.BeginAnimation([Windows.Media.TranslateTransform]::YProperty, $a) } else { $m.Y = 0 } }
function Trocar-ComVizinho($b, [int]$lado) {
    $n = Get-VizinhoMenu $b $lado; if (-not $n) { return $false }; $de = Get-TopoMenu $n; $l = $ui.Itens.Children; $l.Remove($n); $l.Insert($l.IndexOf($b) + $(if ($lado -lt 0) { 1 } else { 0 }), $n)
    $ui.Itens.UpdateLayout(); Deslizar-Item $n ($de - (Get-TopoMenu $n)); $true
}
function Salvar-OrdemMenu { $S.MenuOrdem = @($ui.Itens.Children | Where-Object { $_ -is [Windows.Controls.Button] } | ForEach-Object Name); if (-not $Demo) { Save-Config 'menu_ordem' ($S.MenuOrdem -join ',') } }
function Pegar-Item($b, [double]$y) { $S.Arrasto = @{ B = $b; Pega = $y - (Get-TopoMenu $b); Mudou = $false }; $b.RenderTransform = New-Object Windows.Media.TranslateTransform; $b.Opacity = 0.85; [Windows.Controls.Panel]::SetZIndex($b, 9) }
function Levar-Item([double]$y) {
    $a = $S.Arrasto; $b = $a.B; $topo = $y - $a.Pega
    foreach ($lado in -1, 1) { while (($n = Get-VizinhoMenu $b $lado) -and $lado * ($topo - (Get-TopoMenu $n)) -gt - $n.ActualHeight / 2) { if (-not (Trocar-ComVizinho $b $lado)) { break }; $a.Mudou = $true } }
    $b.RenderTransform.Y = $topo - (Get-TopoMenu $b)
}
function Soltar-Item { $a = $S.Arrasto; if (-not $a) { return }; $S.Arrasto = $null; $a.B.Opacity = 1; [Windows.Controls.Panel]::SetZIndex($a.B, 0); Deslizar-Item $a.B $a.B.RenderTransform.Y; if ($a.Mudou) { Salvar-OrdemMenu } }
foreach ($b in $ui.Itens.Children) { if ($b -is [Windows.Controls.Button] -and $b.Name -ne 'BtAnalisar') { $b.AllowDrop = $true } }   # mostra a alca
$ui.Itens.Add_PreviewMouseLeftButtonDown({ $o = $_.OriginalSource; if ($o -is [Windows.Controls.TextBlock] -and $o.Name -eq 'alca' -and $o.TemplatedParent.AllowDrop) { Pegar-Item $o.TemplatedParent $_.GetPosition($ui.Itens).Y; $null = $ui.Itens.CaptureMouse(); $_.Handled = $true } })
$ui.Itens.Add_PreviewMouseMove({ if ($S.Arrasto) { Levar-Item $_.GetPosition($ui.Itens).Y } })
$ui.Itens.Add_PreviewMouseLeftButtonUp({ if ($S.Arrasto) { $ui.Itens.ReleaseMouseCapture(); $_.Handled = $true } })
$ui.Itens.Add_LostMouseCapture({ Soltar-Item })
$ui.Itens.Add_PreviewKeyDown({ if ($_.Key -eq 'System' -and "$($_.SystemKey)" -in 'Up', 'Down') { $b = [Windows.Input.Keyboard]::FocusedElement; if ($b -is [Windows.Controls.Button] -and $b.AllowDrop) { if (Trocar-ComVizinho $b $(if ("$($_.SystemKey)" -eq 'Up') { -1 } else { 1 })) { Salvar-OrdemMenu; $b.BringIntoView() }; $_.Handled = $true } } })
# Itens que nao podem ser escondidos: sem eles, a pessoa perde o caminho para a BIOS, para o backup ou para esta propria tela.
$SempreNoMenu = 'BtRelatorio', 'BtAjustes', 'BtEntrar', 'BtBackup', 'BtRestaurar'
# -Primeira: na primeira abertura, o menu comeca vazio e a pessoa escolhe pelo menos 4. Fechar no meio nao vale: pergunta de novo na proxima vez.
$MinimoMenu = 4; $SugestaoMenu = 'BtResolverMenu', 'BtUpgrade', 'BtMonitor', 'BtGuias', 'BtAtualizar'
function Get-EscolhidosMenu { @(Get-GruposMenu | ForEach-Object { $_.Itens } | Where-Object { $_.Name -notin $SempreNoMenu -and $_.Name -notin $S.MenuOcultos }).Count }
function Abrir-Personalizar([switch]$Primeira) {
    $w = Nova-Janela 'menu'; $k = @{ Caixas = @(); Donas = @() }
    if ($Primeira) {
        Save-Config 'menu_escolhido' $false; $S.MenuOcultos = @(Get-GruposMenu | ForEach-Object { $_.Itens } | ForEach-Object Name | Where-Object { $_ -notin $SempreNoMenu }); Aplicar-Menu
        $w.FindName('TxTitulo').Text = T 'Monte o seu menu'; $w.FindName('TxOrdem').Visibility = 'Collapsed'; $w.FindName('TxSub').Text = T 'Escolha pelo menos 4 itens para começar. O resto não some: fica em Ajustes, Personalizar o menu, e você muda quando quiser.'; $w.FindName('BtRedefinir').Content = T 'Escolher por mim'; $w.FindName('BtRedefinir').ToolTip = T 'Marca os mais usados'
        $w.Add_Closing({ param($quem, $ev) if ((Get-EscolhidosMenu) -lt $MinimoMenu) { $ev.Cancel = $true; $w.FindName('TxConta').Foreground = $Cor.muda; Tocar 'aviso' } else { Save-Config 'menu_ocultos' ($S.MenuOcultos -join ','); Save-Config 'menu_escolhido' $true } })
    }
    $marcar = { foreach ($c in $k.Caixas) { $c.IsChecked = $c.Tag -notin $S.MenuOcultos }; foreach ($c in $k.Donas) { $n = @($c.Tag | Where-Object { $_ -notin $S.MenuOcultos }).Count; $c.IsChecked = if ($n -eq $c.Tag.Count) { $true } elseif ($n) { $null } else { $false } }
        if ($Primeira) { $n = Get-EscolhidosMenu; $x = $w.FindName('TxConta'); $x.Text = T $(if ($n -lt $MinimoMenu) { "$n de $MinimoMenu escolhidos" } else { 'Pronto para começar' }); $x.Foreground = if ($n -lt $MinimoMenu) { '#93A0AB' } else { $Cor.ok } } }
    $mudar = { param([string[]]$quais, [bool]$ver) $S.MenuOcultos = @($S.MenuOcultos | Where-Object { $_ -notin $quais }) + @(if (-not $ver) { $quais | Where-Object { $_ -notin $SempreNoMenu } }); if (-not $Demo) { Save-Config 'menu_ocultos' ($S.MenuOcultos -join ',') }; Aplicar-Menu; & $marcar }
    foreach ($g in Get-GruposMenu) {
        if (-not $g.Itens) { continue }; $b = New-Object Windows.Controls.Border; $b.Background = '#1D232A'; $b.CornerRadius = 10; $b.Padding = '16,12'; $b.Margin = '0,0,0,12'; $sp = New-Object Windows.Controls.StackPanel; $b.Child = $sp
        $prende = { param($c, $por) $c.IsEnabled = $false; $c.Opacity = 0.6; $c.ToolTip = T $por; [Windows.Controls.ToolTipService]::SetShowOnDisabled($c, $true) }
        if ($g.Titulo) {   # a caixa da categoria marca ou desmarca todas de uma vez
            $c = New-Object Windows.Controls.CheckBox; $c.Tag = [string[]]@($g.Itens | ForEach-Object Name | Where-Object { $_ -notin $SempreNoMenu }); $c.Content = Novo-Texto '' '#7FB8E6' 'SemiBold'; $c.Content.Text = $g.Titulo.Text; [Windows.Automation.AutomationProperties]::SetName($c, $g.Titulo.Text); $c.Margin = '0,2,0,6'; $c.VerticalContentAlignment = 'Center'
            $c.Add_Click({ param($quem) & $mudar $quem.Tag ([bool]@($quem.Tag | Where-Object { $_ -in $S.MenuOcultos }).Count) }); $k.Donas += $c; $null = $sp.Children.Add($c); if (-not $c.Tag.Count) { & $prende $c 'Fica sempre no menu, por ser essencial.' }
        }
        foreach ($x in $g.Itens) {
            $c = New-Object Windows.Controls.CheckBox; $c.Tag = $x.Name; $c.Margin = if ($g.Titulo) { '22,4,0,4' } else { '0,4,0,4' }; $c.VerticalContentAlignment = 'Center'; [Windows.Automation.AutomationProperties]::SetName($c, "$($x.Content)")
            $l = New-Object Windows.Controls.StackPanel; $l.Orientation = 'Horizontal'; $y = New-Object Windows.Controls.TextBlock; $y.Text = $x.Tag; $y.FontFamily = 'Segoe MDL2 Assets'; $y.FontSize = 15; $y.Width = 26; $y.VerticalAlignment = 'Center'; $y.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'Destaque'); $null = $l.Children.Add($y)
            $y = Novo-Texto '' '#E8ECEF'; $y.Text = "$($x.Content)"; $null = $l.Children.Add($y); $c.Content = $l
            if ($x.Name -in $SempreNoMenu) { & $prende $c $(if ($x.Name -eq 'BtAjustes') { 'Fica sempre no menu, para você poder voltar aqui.' } else { 'Fica sempre no menu, por ser essencial.' }) }
            $c.Add_Click({ param($quem) & $mudar $quem.Tag ([bool]$quem.IsChecked) }); $k.Caixas += $c; $null = $sp.Children.Add($c)
        }
        $null = $w.FindName($(if (-not $g.Titulo -or 'BtNerd' -in @($g.Itens | ForEach-Object Name)) { 'Coluna1' } else { 'Coluna2' })).Children.Add($b)
    }
    if ($Primeira) { $w.FindName('BtRedefinir').Add_Click({ & $mudar $SugestaoMenu $true }); & $marcar; $null = $w.ShowDialog(); return }
    $w.FindName('BtRedefinir').Add_Click({ $S.MenuOrdem = @(); if (-not $Demo) { Save-Config 'menu_ordem' '' }; Ordenar-Menu; & $mudar @($S.MenuOcultos) $true }); & $marcar; $null = $w.ShowDialog()
}
$ui.BtGravacao.Add_Click({ Mudar-Gravacao }); $ui.BtGravando.Add_Click({ Mudar-Gravacao }); $ui.BtPersonalizar.Add_Click({ Abrir-Personalizar })   # sem Executar: a tela nao escurece, e da para ver o menu mudar
# Barra lateral: larga, com nomes, ou estreita, so com icones. Em janela pequena, estreita sozinha.
# -Suave: a largura desliza, e os nomes somem antes de encostar na borda.
function Recolher-Menu([bool]$curto, [switch]$Suave) {
    $anda = $Suave -and $Anima; $S.MenuCurto = $curto; $de = $ui.Folha.ActualWidth; $para = if ($curto) { 60 } else { 250 }; $v = if ($curto) { 'Collapsed' } else { 'Visible' }; $cheio = [double](-not $curto)
    $ui.RolaMenu.VerticalScrollBarVisibility = if ($curto) { 'Hidden' } else { 'Auto' }; $ui.Folha.Width = $para; if (-not $anda -or -not $curto) { $ui.NomeMenu.Visibility = $v; $ui.PeMenu.Visibility = $v }
    $nomes = @($ui.NomeMenu, $ui.PeMenu) + @($ui.Itens.Children | ForEach-Object { if ($_ -is [Windows.Controls.TextBlock]) { $_ } elseif ($_.ApplyTemplate() -or $_.Template) { $_.Template.FindName('nome', $_) } })
    foreach ($x in $nomes) { if (-not $x) { continue }; if ($anda) { $a = Novo-Movimento $x.Opacity $cheio $(if ($curto) { 110 } else { 260 }); if (-not $curto) { $a.BeginTime = [TimeSpan]::FromMilliseconds(60) }; $x.Opacity = $cheio; $x.BeginAnimation([Windows.UIElement]::OpacityProperty, $a) } else { $x.Opacity = $cheio } }
    if (-not $anda) { return }
    $a = Novo-Movimento $de $para 260; $a.Add_Completed({ if ($S.MenuCurto) { $ui.NomeMenu.Visibility = 'Collapsed'; $ui.PeMenu.Visibility = 'Collapsed' } }); $ui.Folha.BeginAnimation([Windows.FrameworkElement]::WidthProperty, $a)
    $ui.GiroMenu.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, (Novo-Movimento $(if ($curto) { 180 } else { -180 }) 0 320))
}
$S.MenuFixo = $null; $S.Largo = 1080
$ui.BtMenu.Add_Click({ $S.MenuFixo = -not $S.MenuCurto; Recolher-Menu $S.MenuFixo -Suave; Tocar 'menu'; if (-not $Demo) { Save-Config 'menu_curto' $S.MenuFixo } })
if ($ap.menu_curto -is [bool]) { $S.MenuFixo = $ap.menu_curto }; Recolher-Menu ([bool]$S.MenuFixo)
$Win.Add_SizeChanged({ $c = $Win.ActualWidth -lt $S.Largo -or $S.MenuFixo; if ($c -ne $S.MenuCurto) { Recolher-Menu $c } })
# Listas suspensas. Ficam abertas quando a pessoa usa um atalho, como o de tirar print; fecham no clique fora, no Esc, no proprio botao ou se a janela mudar de lugar.
$Listas = @{ ListaAjustes = 'BtAjustes'; ListaIdiomas = 'BtIdioma' }
foreach ($n in $Listas.Keys) {   # sem isto, a lista ficaria por cima dos outros programas
    $ui[$n].Add_Opened({ param($quem) if ($f = [Windows.PresentationSource]::FromVisual($quem.Child)) { $null = [Tuner.Barra]::SetWindowPos($f.Handle, [IntPtr](-2), 0, 0, 0, 0, 0x13) } })
}
# A lista se abre como o menu lateral: desliza, em vez de aparecer de uma vez.
function Mover-Lista($p, [bool]$abre) {
    $c = $p.Child; $c.UpdateLayout(); $l = $c.ActualWidth; $h = $c.ActualHeight; $ms = if ($abre) { 260 } else { 160 }; $cheio = New-Object Windows.Rect 0, 0, $l, $h; $nada = New-Object Windows.Rect 0, 0, $l, 0
    $g = New-Object Windows.Media.RectangleGeometry $(if ($abre) { $cheio } else { $nada }), 10, 10; $c.Clip = $g
    $a = New-Object Windows.Media.Animation.RectAnimation $(if ($abre) { $nada } else { $cheio }), $(if ($abre) { $cheio } else { $nada }), (New-Object Windows.Duration ([TimeSpan]::FromMilliseconds($ms)))
    $a.EasingFunction = New-Object Windows.Media.Animation.CubicEase; $a.FillBehavior = 'Stop'
    $a.Add_Completed($(if ($abre) { { $c.Clip = $null }.GetNewClosure() } else { { $p.IsOpen = $false; $c.Clip = $null; $p.Tag = $null }.GetNewClosure() }))
    $g.BeginAnimation([Windows.Media.RectangleGeometry]::RectProperty, $a); $c.BeginAnimation([Windows.UIElement]::OpacityProperty, (Novo-Movimento ([double](-not $abre)) ([double]$abre) $ms))
}
function Girar-Seta([bool]$abre) { $g = $ui.GiroIdioma; if (-not $g) { return }; $de = $g.Angle; $g.Angle = if ($abre) { 180 } else { 0 }; if ($Anima) { $g.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, (Novo-Movimento $de $g.Angle 260)) } }
function Abrir-Lista([string]$n) { Fechar-Listas -Ja; $ui[$n].IsOpen = $true; if ($n -eq 'ListaIdiomas') { Girar-Seta $true }; if ($Anima) { Mover-Lista $ui[$n] $true } }
# Tag = ja esta fechando: um segundo clique no meio nao recomeca o movimento. -Ja: some na hora.
function Fechar-Lista([string]$n, [switch]$Ja) {
    $p = $ui[$n]; if (-not $p.IsOpen -or ($p.Tag -and -not $Ja)) { return }; if ($n -eq 'ListaIdiomas') { Girar-Seta $false }
    if ($Ja -or -not $Anima) { $p.IsOpen = $false; $p.Child.Clip = $null; $p.Tag = $null } else { $p.Tag = 'fechando'; Mover-Lista $p $false }
}
function Fechar-Listas([switch]$Clique, [switch]$Ja) { foreach ($n in $Listas.Keys) { if ($ui[$n].IsOpen -and -not ($Clique -and ($ui[$n].Child.IsMouseOver -or $ui[$Listas[$n]].IsMouseOver))) { Fechar-Lista $n -Ja:$Ja } } }
$Win.Add_PreviewMouseDown({ Fechar-Listas -Clique }); $Win.Add_LocationChanged({ Fechar-Listas -Ja }); $Win.Add_SizeChanged({ Fechar-Listas -Ja })
$ui.ListaAjustes.PlacementTarget = $ui.BtAjustes; $ui.BtAjustes.Add_Click({ if ($ui.ListaAjustes.IsOpen) { Fechar-Lista 'ListaAjustes'; return }; $ui.CxInicio.IsChecked = Test-Inicio; Abrir-Lista 'ListaAjustes'; $null = $ui.ItensAjustes.Children[0].Focus() })
$ui.ItensAjustes.Add_KeyDown({ if ($_.Key -eq 'Escape') { Fechar-Lista 'ListaAjustes'; $null = $ui.BtAjustes.Focus(); $_.Handled = $true } })
$Win.Add_KeyDown({ if ($_.Key -eq 'Escape' -and $ui.Tutorial.IsVisible) { Fechar-Tutorial } })
function Trocar-Idioma([string]$codigo) {
    Set-Idioma $codigo; Marcar-Letra $Win; Update-Telas; Ordenar-Menu; Marcar-Idioma; Marcar-Som; if ($S.Mon) { $S.Mon.Janela.Close(); Abrir-Monitor }
    if (-not $Demo) { Save-Config 'idioma' $codigo }
    Mostrar-Passos; if ($S.Diag) { Mostrar-Cabecalho }; if ($S.Ctx) { Mostrar-Cards; Mostrar-Rodape }   # a leitura pode nao ter terminado
}
# Botao do cabecalho com o idioma atual; a lista mostra todos os arquivos de lang\.
function Marcar-Idioma {
    $a = Get-Idioma $Idioma; if (-not $a) { $a = [pscustomobject]@{ Codigo = $Idioma; Nome = $Idioma.ToUpper(); Bandeira = @() } }
    $c = Novo-Idioma $a; $v = New-Object Windows.Controls.TextBlock; $v.Text = [string][char]0xE70D; $v.FontFamily = 'Segoe MDL2 Assets'; $v.FontSize = 10; $v.VerticalAlignment = 'Center'; $v.Margin = '10,2,0,0'; $v.RenderTransformOrigin = '0.5,0.5'; $ui.GiroIdioma = New-Object Windows.Media.RotateTransform; $v.RenderTransform = $ui.GiroIdioma; $null = $c.Children.Add($v)
    $ui.BtIdioma.Content = $c; $ui.BtIdioma.ToolTip = T 'Mudar o idioma'; [Windows.Automation.AutomationProperties]::SetName($ui.BtIdioma, "$(T 'Mudar o idioma'). $($a.Nome)")
    $ui.Idiomas.Children.Clear()
    foreach ($i in Get-EmOrdem $Idiomas { Get-NomeIdioma $_ }) {
        $b = New-Object Windows.Controls.Button; $b.Style = $Win.Resources['Neutro']; $b.Background = 'Transparent'; $b.HorizontalContentAlignment = 'Left'; $b.Padding = '10,7'; $b.Tag = $i.Codigo; $b.Content = Novo-Idioma $i; [Windows.Automation.AutomationProperties]::SetName($b, "$(Get-NomeIdioma $i), $($i.Nome)")
        if ($i.Codigo -eq $Idioma) { $b.SetResourceReference([Windows.Controls.Control]::BorderBrushProperty, 'Destaque') }
        $b.Add_Click({ param($quem) Fechar-Lista 'ListaIdiomas' -Ja; if ($quem.Tag -ne $Idioma) { Trocar-Idioma $quem.Tag }; $null = $ui.BtIdioma.Focus() }); $null = $ui.Idiomas.Children.Add($b)
    }
}
$ui.ListaIdiomas.PlacementTarget = $ui.BtIdioma
$ui.BtIdioma.Add_Click({ if ($ui.ListaIdiomas.IsOpen) { Fechar-Lista 'ListaIdiomas'; return }; Abrir-Lista 'ListaIdiomas'; foreach ($b in $ui.Idiomas.Children) { if ($b.Tag -eq $Idioma) { $null = $b.Focus() } } })
$ui.Idiomas.Add_KeyDown({ if ($_.Key -eq 'Escape') { Fechar-Lista 'ListaIdiomas'; $null = $ui.BtIdioma.Focus(); $_.Handled = $true } })
$Gravando = $ap.gravacao -eq $true; Marcar-Gravacao; if ($Gravando) { Update-Telas }; $S.MenuOrdem = @("$($ap.menu_ordem)" -split ',' | Where-Object { $_ -like 'Bt*' }); Marcar-Letra $Win; Marcar-Idioma; Ordenar-Menu; $S.MenuOcultos = @("$($ap.menu_ocultos)" -split ',' | Where-Object { $_ -like 'Bt*' -and $ui[$_] -and $_ -notin $SempreNoMenu }); Aplicar-Menu

# fechar no meio de uma leitura: ela nao grava nada, entao o programa so termina
$Win.Add_Closing({
        param($quem, $ev); if ($S.Ocupado -and -not $S.LendoCpuZ) { [Environment]::Exit(0) }
        # uma vez para cada conjunto de pecas, enquanto e beta: pede o relatorio de quem esta testando. Nada sai do PC sem a pessoa mandar
        if (-not $S.Ctx -or $Demo -or $Foto -or $S.SemPergunta -or $S.SemRastro -or $Versao -notlike '*beta*' -or -not (Test-Admin)) { return }; $marca = Get-MarcaPecas $S.Diag; $qual = Get-PedidoRelatorio (Read-Config) $marca; Save-Config 'relatorio_pecas' $marca; if (-not $qual) { return }
        if ($qual -eq 'mudou') { $pt = 'As peças deste PC mudaram: pode mandar um relatório novo?'; $px = "Encontrei peças diferentes das do último relatório. Um novo mostra como o programa lê este PC agora.`n`nVocê lê tudo antes e escolhe se envia. Não tem número de série nem nome de usuário." }
        else { $pt = 'Antes de sair: pode mandar o relatório deste PC?'; $px = "Este programa ainda está em teste, e cada placa-mãe responde de um jeito. O relatório mostra o que ele conseguiu ler neste PC.`n`nVocê lê tudo antes e escolhe se envia. Não tem número de série nem nome de usuário." }
        if (Perguntar $px 'Ver e enviar' 'Só fechar' -Titulo $pt) { $ev.Cancel = $true; $null = $Win.Dispatcher.BeginInvoke([Action] { Executar { Exportar-Relatorio } }) }
    })
$Win.Add_ContentRendered({
        [Tuner.Abertura]::Fechar(); $null = $Win.Activate()
        if (-not $Demo -and -not (Test-Admin)) { Avisar 'Abra o programa como administrador.' 'Error'; $Win.Close(); return }
        Executar { Analisar }; if ($S.Ctx) { Tocar 'info' } else { Trocar-Fixo $ui.TxTituloLendo 'Text' 'A leitura não terminou'; Trocar-Fixo $ui.TxCalma 'Text' 'No menu, clique em Analisar de novo.' }
        if ($S.Ctx -and -not $Demo -and -not $Foto) { if ($NoExe) { Remove-Antiga } else { Remove-Restos $Raiz $Kit } }
        if ($S.Ctx -and -not $Demo -and -not $Foto) { try { Trocar-Inicio; Trocar-Atalhos (Get-LugaresAtalho); Update-Atalho (Get-Mesa) } catch { Write-Verbose $_.Exception.Message } }
        if (-not $Demo -and -not $Foto) {
            Limit-Registros $Perfil -onde $Dados
            if ((Read-Config).pasta_vista -ne (Get-SeloPasta) -and ((Test-PastaAberta $Raiz) -or (-not $NoExe -and (Test-PastaAberta $Kit)))) { $ui.AvisoPasta.Visibility = 'Visible'; Registrar 'Outras contas deste PC podem trocar os arquivos desta pasta.'; Mostrar-Rodape }
        }
        if ($PastaSumida) { Avisar "Seus arquivos ficam em:`n$PastaSumida`n`nEssa pasta não abriu agora. Ela pode estar em um disco desligado. Enquanto isso, uso a pasta do programa, e depois junto tudo." 'Warning' -Titulo 'Não achei a pasta dos seus arquivos' }
        elseif (-not $Demo -and -not $Foto -and -not $EscolhaDados -and -not $S.Novo) { Mostrar-Pasta -Primeira; Mostrar-Rodape }
        if (-not $Demo -and -not $Foto) { Iniciar-Novidades }
        if (-not $S.Novo -and ($Novidades -or $S.Atualizou)) { Clicar $ui.BtNovidades }   # tambem para quem instalou por cima, sem o atualizador
        if (-not $Demo -and -not $Foto) {
            if ((Read-Config).avisar) { Procurar-VersaoNova }
            # fora da versao instalada, abrir com o Windows pede permissao toda vez: pergunta uma vez, na hora em que isso acabou de incomodar. Quem saiu das Novidades por um botao responde na proxima
            if ($S.Ctx -and -not $Instalado -and -not $S.Novo -and -not $S.Destino -and (Test-Inicio) -and -not (Read-Config).inicio_perguntado -and (Test-AbriuSozinho (Get-UltimoInicio))) {
                $parar = Perguntar "O Windows pediu a sua permissão agora há pouco porque este programa abre sozinho ao ligar o PC.$(if (Test-Sozinha) { "`n`nA telinha do visor não depende disso: ela volta sozinha, sem pedir nada." })`n`nPara mudar depois: em Ajustes, Abrir junto com o Windows." 'Parar de abrir' 'Deixar como está' -Titulo 'Quer que o programa pare de abrir ao ligar o PC?'
                Save-Config 'inicio_perguntado' $true   # so depois da resposta: a 0.75 marcava antes, e quem viu o erro ficava sem a pergunta
                if ($parar) {
                    try { Set-Inicio $false; Registrar 'O programa não abre mais junto com o Windows' } catch { Avisar "Não consegui mudar esta opção: $($_.Exception.Message)" 'Error' }
                }
            }
            # quem ja usava recebe a oferta uma vez so. Se saiu das Novidades por um botao, fica para a proxima abertura
            $c = Read-Config
            if ($S.Novo) { Save-Config 'apresentado' $true }
            elseif ($S.Ctx -and -not $c.apresentado -and $c.menu_escolhido -ne $false -and -not $S.Destino) {
                Save-Config 'apresentado' $true; Save-Config 'passeio' $true
                if (Perguntar "Dá para escolher o que aparece no menu e ver um passeio rápido pela tela.`n`nPara ver depois: em Ajustes, Personalizar o menu. Em Como funciona?, Ver o tutorial." 'Quero ver' 'Agora não' -Titulo 'Quer conhecer melhor o programa?') { Abrir-Personalizar; Abrir-Tutorial }
            }
            # o passeio pela tela abre sozinho uma unica vez, por ultimo, para nenhum aviso cair por cima
            if ($S.Ctx -and ($S.Novo -or (Read-Config).menu_escolhido -eq $false) -and (Read-Config).menu_escolhido -ne $true) { Abrir-Personalizar -Primeira }
            if ($S.Ctx -and -not (Read-Config).passeio) { Save-Config 'passeio' $true; Abrir-Tutorial }
        }
        if ($Foto) {
            $Win.UpdateLayout(); $Win.Dispatcher.Invoke([Action] {}, 'ApplicationIdle')
            $r = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$Win.ActualWidth), ([int]$Win.ActualHeight), 96, 96, 'Pbgra32'
            $r.Render($Win); $e = New-Object Windows.Media.Imaging.PngBitmapEncoder; $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($r))
            $f = [IO.File]::Create($Foto); $e.Save($f); $f.Close()
            $linhas = @($ui.Placa.Text) + @('TxJogos', 'TxXmp', 'TxCftv', 'TxVirtual' | ForEach-Object { $ui[$_].Children } | ForEach-Object { $q = if ($_ -is [Windows.Controls.Border]) { $_.Child } elseif ($_ -is [Windows.Controls.Button]) { $_.Content } else { $_ }; if ($q -is [Windows.Controls.DockPanel]) { ($q.Children | Where-Object { $_ -is [Windows.Controls.StackPanel] }).Children } else { $q } } | ForEach-Object { (New-Object Windows.Documents.TextRange $_.ContentStart, $_.ContentEnd).Text })
            [IO.File]::WriteAllLines("$Foto.txt", [string[]]$linhas); $Win.Close()
        }
    })
Vestir $Win
if ($EntrarNaBios) {   # atalho da Area de Trabalho: so esta janela
    [Tuner.Abertura]::Fechar(); if (Test-Admin) { Abrir-EntrarBios } else { Avisar 'Abra o programa como administrador.' 'Error' }; return
}
if ($Desinstalando) {
    try { Set-Inicio $false } catch { Write-Verbose $_.Exception.Message }; if ((Test-Sozinha) -and (Test-SozinhaMinha)) { try { Tirar-Sozinha } catch { Write-Verbose $_.Exception.Message } }   # e o programa da fabricante volta a abrir com o Windows
    # nada e apagado sem a pessoa pedir; backups comecam desmarcados, como no menu
    [Tuner.Abertura]::Fechar()
    if ($PastaSumida) { Avisar "Seus arquivos ficam em:`n$PastaSumida`n`nEssa pasta não abriu agora, então nada foi apagado. Se quiser, apague depois." 'Warning' -Titulo 'Não achei a pasta dos seus arquivos'; return }
    if (@(Get-MeusDados $Perfil $Dados | Where-Object Quantos).Count -and (Perguntar "Seus arquivos ficam em:`n$Dados`n`nSe um dia instalar de novo, dá para aproveitar tudo." 'Escolher o que apagar' 'Deixar tudo' -Titulo 'Quer apagar também os seus dados?')) { Abrir-Apagar }
    if ($Instalado) { Remove-PastasVazias $Perfil }   # a pasta das preferencias, se nada ficou nela
    return
}
if (-not $Demo -and -not $Foto -and (Read-Config).termos -ne $VersaoTermos -and (Test-Admin)) { [Tuner.Abertura]::Fechar(); $S.Novo = $true; if (-not (Abrir-BoasVindas)) { return }; Tocar 'inicio' }
$null = $Win.ShowDialog()
if ($Piscina) { $null = $Piscina.BeginClose($null, $null) }
