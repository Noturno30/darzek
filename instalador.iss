; Instalador do Darzek (Inno Setup 6). Quem chama e o gerar_pacote.ps1 -Exe, com /DVersao, /DExe, /DTermos e /DVersaoTermos.
#define Nome "Darzek"
; o nome ate a 0.66: a atualizacao tira a pasta e os atalhos dele
#define Antigo "BIOS 1-Click Tuner"
[Setup]
; cada versao escreve as suas instrucoes de desinstalacao do zero: somadas as antigas, a 0.69 ainda fazia o que a 0.68 mandava e derrubava a telinha de outra copia.
; Pode, porque o programa e um arquivo so, sempre no mesmo lugar. Se um dia houver arquivo que sai de uma versao para outra, apague-o em [InstallDelete]
UninstallLogMode=overwrite
; o mesmo de $AppId, em idiomas.ps1: e por ele que o programa sabe que foi instalado
AppId={{6F0E0B52-3C1B-4E0D-9B7B-2D5C1B8A7E41}
AppName={#Nome}
AppVersion={#Versao}
AppVerName={#Nome} {#Versao} (beta)
AppPublisher=Noturno30
VersionInfoVersion={#Versao}
DefaultDirName={autopf}\{#Nome}
; quem vem do nome antigo muda para a pasta nova
UsePreviousAppDir=no
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
AppMutex=BIOS1ClickTuner
; sem escolher a pasta: fora da pasta de programas, outra conta poderia trocar o .exe, que roda como administrador
DisableDirPage=yes
DisableProgramGroupPage=yes
SetupIconFile=programa\darzek.ico
WizardImageFile=instalador\lado_100.png,instalador\lado_150.png,instalador\lado_200.png
WizardSmallImageFile=instalador\topo_100.png,instalador\topo_150.png,instalador\topo_200.png
WizardBackColor=#14181D
WizardSmallImageBackColor=#14181D
; sempre pergunta, ja com o do Windows marcado: quem quer ler os termos em outro idioma consegue. Na atualizacao, sem janelas, vale o da vez anterior
ShowLanguageDialog=yes
; todos na lista, mesmo que o Windows nao seja daquele idioma
ShowUndisplayableLanguages=yes
UninstallDisplayIcon={app}\{#Nome}.exe
WizardStyle=modern dark windows11
DisableWelcomePage=no
DisableReadyPage=yes
Compression=lzma2
SolidCompression=yes
[Languages]
; os termos completos, no idioma da pessoa; saem de TERMOS.md e dos arquivos de idioma, em gerar_pacote.ps1
Name: "en"; MessagesFile: "compiler:Default.isl"; LicenseFile: "{#Termos}\en.rtf"
Name: "pt"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"; LicenseFile: "{#Termos}\pt.rtf"
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"; LicenseFile: "{#Termos}\es.rtf"
[Messages]
pt.WelcomeLabel1=Vamos instalar o [name]
pt.WelcomeLabel2=Ele mostra, em palavras simples, como estão a BIOS, a memória e a segurança do seu PC.%n%nSó lê: não muda nada na BIOS nem no Windows.%n%n[name/ver]
pt.WizardLicense=Termos de uso
pt.LicenseLabel=Leia antes de continuar.
pt.ClickNext=Clique em Avançar para continuar.
pt.LicenseLabel3=Para instalar, é preciso ler e aceitar os termos abaixo.
pt.LicenseAccepted=Li e &aceito os termos
pt.LicenseNotAccepted=&Não aceito
pt.WizardSelectTasks=Quase lá
pt.SelectTasksDesc=Escolha se quer um ícone na Área de Trabalho.
pt.SelectTasksLabel2=Depois, clique em Instalar.
pt.WizardInstalling=Instalando
pt.InstallingLabel=Leva poucos segundos.
pt.FinishedHeadingLabel=Tudo pronto!
pt.FinishedLabelNoIcons=O [name] foi instalado.
pt.FinishedLabel=O [name] foi instalado. Ele também está no menu Iniciar.
pt.ClickFinish=Clique em Concluir para fechar.
es.WelcomeLabel1=Vamos a instalar [name]
es.WelcomeLabel2=Muestra, con palabras sencillas, cómo están la BIOS, la memoria y la seguridad de su PC.%n%nSolo lee: no cambia nada en la BIOS ni en Windows.%n%n[name/ver]
es.WizardLicense=Términos de uso
es.LicenseLabel=Léalos antes de continuar.
es.ClickNext=Haga clic en Siguiente para continuar.
es.LicenseLabel3=Para instalar, debe leer y aceptar los términos siguientes.
es.LicenseAccepted=Leí y &acepto los términos
es.LicenseNotAccepted=&No acepto
es.WizardSelectTasks=Casi listo
es.SelectTasksDesc=Elija si quiere un icono en el escritorio.
es.SelectTasksLabel2=Después, haga clic en Instalar.
es.WizardInstalling=Instalando
es.InstallingLabel=Tarda pocos segundos.
es.FinishedHeadingLabel=¡Todo listo!
es.FinishedLabelNoIcons=[name] se instaló.
es.FinishedLabel=[name] se instaló. También está en el menú Inicio.
es.ClickFinish=Haga clic en Finalizar para cerrar.
en.WelcomeLabel1=Let's install [name]
en.WelcomeLabel2=It shows, in plain words, the state of your PC's BIOS, memory and security.%n%nRead-only: it changes nothing in the BIOS or in Windows.%n%n[name/ver]
en.WizardLicense=Terms of use
en.LicenseLabel=Read them before you continue.
en.ClickNext=Click Next to continue.
en.LicenseLabel3=To install, you need to read and accept the terms below.
en.LicenseAccepted=I have read and &accept the terms
en.LicenseNotAccepted=I do &not accept
en.WizardSelectTasks=Almost there
en.SelectTasksDesc=Choose whether you want a desktop icon.
en.SelectTasksLabel2=Then click Install.
en.WizardInstalling=Installing
en.InstallingLabel=It takes a few seconds.
en.FinishedHeadingLabel=All set!
en.FinishedLabelNoIcons=[name] was installed.
en.FinishedLabel=[name] was installed. You can also find it in the Start menu.
en.ClickFinish=Click Finish to close.
[CustomMessages]
pt.Estrela=★ Gostou? Dê uma estrela no GitHub
es.Estrela=★ ¿Le gustó? Dele una estrella en GitHub
en.Estrela=★ Like it? Give it a star on GitHub
#include "instalador\idiomas.iss"
[Tasks]
Name: "mesa"; Description: "{cm:CreateDesktopIcon}"
[Files]
Source: "{#Exe}"; DestDir: "{app}"; DestName: "{#Nome}.exe"; Flags: ignoreversion
[Icons]
Name: "{autoprograms}\{#Nome}"; Filename: "{app}\{#Nome}.exe"
Name: "{autodesktop}\{#Nome}"; Filename: "{app}\{#Nome}.exe"; Tasks: mesa
[Registry]
; quem leu e aceitou aqui nao precisa aceitar de novo na primeira abertura. Instalacao sem janelas nao conta como aceite
Root: HKLM; Subkey: "SOFTWARE\{#Nome}"; ValueType: string; ValueName: "termos"; ValueData: "{#VersaoTermos}"; Flags: uninsdeletekey; Check: not WizardSilent
Root: HKLM; Subkey: "SOFTWARE\{#Antigo}"; ValueType: none; Flags: deletekey
[Run]
Filename: "{app}\{#Nome}.exe"; Description: "{cm:LaunchProgram,{#Nome}}"; Flags: nowait postinstall skipifsilent runascurrentuser
; atualizacao pedida dentro do programa: abre de novo e mostra as novidades
Filename: "{app}\{#Nome}.exe"; Parameters: "-Novidades"; Flags: nowait runascurrentuser; Check: PediuAbrir
#ifdef Publicado
; so depois que o projeto estiver no ar: antes disso, a pagina nao existe
Filename: "https://github.com/Noturno30/darzek"; Description: "{cm:Estrela}"; Flags: shellexec nowait postinstall skipifsilent unchecked runasoriginaluser
#endif
[UninstallRun]
; a telinha que volta sozinha sai no [Code]: ela pode ser de uma copia em pasta
Filename: "{sys}\schtasks.exe"; Parameters: "/Delete /F /TN ""{#Nome} Inicio"""; Flags: runhidden; RunOnceId: "Inicio"
; as do nome antigo, se o programa novo nunca chegou a abrir
Filename: "{sys}\schtasks.exe"; Parameters: "/Delete /F /TN ""{#Antigo} Inicio"""; Flags: runhidden; RunOnceId: "Inicio0"
[UninstallDelete]
; a pasta pode ter sido criada por uma versao anterior, e so as instrucoes da atual valem
Type: dirifempty; Name: "{app}"
; o que o programa cria aqui: atualizacao baixada e o atalho do menu dele
Type: files; Name: "{app}\atualizacao_*.exe"
Type: files; Name: "{commondesktop}\{#Nome}.lnk"
Type: files; Name: "{commondesktop}\Entrar na BIOS.lnk"
Type: files; Name: "{commondesktop}\Entrar en la BIOS.lnk"
Type: files; Name: "{commondesktop}\Enter the BIOS.lnk"
[Code]
var Terminou: Boolean;

function PediuAbrir: Boolean;
begin
  Result := ExpandConstant('{param:ABRIR|0}') = '1';
end;

{ na atualizacao, o programa que chamou ainda esta fechando }
function InitializeSetup: Boolean;
var i: Integer;
begin
  if PediuAbrir then
    for i := 1 to 100 do
      if CheckForMutexes('BIOS1ClickTuner') then Sleep(200);
  Result := True;
end;

procedure CurPageChanged(Pagina: Integer);
begin
  if Pagina = wpSelectTasks then WizardForm.NextButton.Caption := SetupMessage(msgButtonInstall);
end;

{ so depois de tudo copiado: se a instalacao falhar antes, o programa de nome antigo continua inteiro }
procedure TirarNomeAntigo;
var p, v, n: String;
begin
  p := ExpandConstant('{autopf}\{#Antigo}');
  DeleteFile(p + '\{#Antigo}.exe'); DeleteFile(p + '\unins000.exe'); DeleteFile(p + '\unins000.dat'); DeleteFile(p + '\unins000.msg'); RemoveDir(p);
  DeleteFile(ExpandConstant('{autoprograms}\{#Antigo}.lnk'));
  v := ExpandConstant('{commondesktop}\{#Antigo}.lnk'); n := ExpandConstant('{commondesktop}\{#Nome}.lnk');
  if FileExists(v) then begin
    if not FileExists(n) then CreateShellLink(n, '', ExpandConstant('{app}\{#Nome}.exe'), '', ExpandConstant('{app}'), '', 0, SW_SHOWNORMAL);
    DeleteFile(v);
  end;
end;

procedure CurStepChanged(Passo: TSetupStep);
begin
  if Passo = ssPostInstall then TirarNomeAntigo;
  if Passo = ssDone then Terminou := True;
end;

{ a atualizacao nao foi ate o fim: abre de novo a versao que ja estava }
procedure DeinitializeSetup;
var r: Integer; e: String;
begin
  e := ExpandConstant('{autopf}\{#Nome}\{#Nome}.exe');
  if not FileExists(e) then e := ExpandConstant('{autopf}\{#Antigo}\{#Antigo}.exe');
  if PediuAbrir and not Terminou and FileExists(e) and not CheckForMutexes('BIOS1ClickTuner') then Exec(e, '', '', SW_SHOW, ewNoWait, r);
end;

{ a tarefa e a pasta da telinha sao uma so por PC. Se quem ligou foi uma copia em pasta, que continua no PC, ela fica }
procedure TirarTelinha(Nome: String);
var a: AnsiString; s, p: String; r, i: Integer;
begin
  p := ExpandConstant('{autopf}\') + Nome;
  if LoadStringFromFile(p + '\origem.json', a) then begin
    s := String(a); StringChangeEx(s, ' ', '', True);
    if Pos('"instalado":false', s) > 0 then Exit;
  end;
  Exec(ExpandConstant('{sys}\schtasks.exe'), '/End /TN "' + Nome + '"', '', SW_HIDE, ewWaitUntilTerminated, r);
  Exec(ExpandConstant('{sys}\schtasks.exe'), '/Delete /F /TN "' + Nome + '"', '', SW_HIDE, ewWaitUntilTerminated, r);
  for i := 1 to 10 do begin
    if not DirExists(p) or DelTree(p, True, True, True) then Break;
    Sleep(300);
  end;
end;

{ os dados da pessoa so saem se ela pedir: quem pergunta e o proprio programa. Sem janelas, ficam }
procedure CurUninstallStepChanged(Passo: TUninstallStep);
var r: Integer;
begin
  if (Passo = usUninstall) and not UninstallSilent then
    Exec(ExpandConstant('{app}\{#Nome}.exe'), '-Desinstalando', '', SW_SHOW, ewWaitUntilTerminated, r);
  if Passo = usUninstall then begin TirarTelinha('{#Nome} Telinha'); TirarTelinha('{#Antigo} Telinha'); end;
end;
