// Codigo do "Darzek.exe" da pasta. Roda o painel.ps1 que esta em "programa", com o motor do PowerShell dentro deste processo:
// assim o Gerenciador de Tarefas mostra o nome e o icone do programa, e nao "Windows PowerShell". Os .ps1 continuam a vista, e sao eles que rodam.
// Nao baixa, nao instala e nao le nada. O gerar_pacote.ps1 compila este arquivo com o csc que ja vem no Windows.
using System;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Threading;
using System.Windows.Forms;

// DLL do Windows so do proprio Windows, nunca uma com o mesmo nome ao lado do .exe
[assembly: System.Runtime.InteropServices.DefaultDllImportSearchPaths(System.Runtime.InteropServices.DllImportSearchPath.System32)]
[assembly: System.Runtime.Versioning.TargetFramework(".NETFramework,Version=v4.8")]

static class Iniciar
{
    [STAThread]
    static int Main(string[] args)
    {
        string pasta = AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\');
        string painel = Path.Combine(pasta, @"programa\painel.ps1");
        if (!File.Exists(painel))
        {
            // aberto de dentro do zip: o Windows extrai so este arquivo
            MessageBox.Show("Extraia o arquivo .zip inteiro para uma pasta e abra este arquivo de lá.\n\n" +
                "Extraiga todo el archivo .zip en una carpeta y abra este archivo desde allí.\n\n" +
                "Extract the whole .zip file to a folder and open this file from there.",
                "Darzek", MessageBoxButtons.OK, MessageBoxIcon.Information);
            return 1;
        }
        // so estes argumentos passam: nada que venha de fora vira comando
        string abre = ". '" + System.Management.Automation.Language.CodeGeneration.EscapeSingleQuotedStringContent(painel) + "'";
        foreach (string a in new string[] { "-Demo", "-EntrarNaBios", "-Novidades", "-SoTelinha" }) if (args.Length == 1 && String.Equals(args[0], a, StringComparison.OrdinalIgnoreCase)) abre += " " + a;
        Environment.CurrentDirectory = pasta;
        try
        {
            InitialSessionState inicio = InitialSessionState.CreateDefault();
            // vale so para este processo, como o -ExecutionPolicy Bypass de antes: os arquivos vieram de um zip baixado, e a regra padrao do PC barraria
            inicio.ExecutionPolicy = Microsoft.PowerShell.ExecutionPolicy.Bypass;
            using (Runspace r = RunspaceFactory.CreateRunspace(inicio))
            {
                r.ApartmentState = ApartmentState.STA; r.ThreadOptions = PSThreadOptions.UseCurrentThread; r.Open(); Runspace.DefaultRunspace = r;
                // como administrador, so modulos do proprio Windows: a pasta de modulos da pessoa pode ser trocada por qualquer programa
                Environment.SetEnvironmentVariable("PSModulePath", Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\Modules"));
                using (PowerShell p = PowerShell.Create())
                {
                    p.Runspace = r; p.AddScript(abre, false);
                    try { p.Invoke(); } catch (Exception e) { Runspace.DefaultRunspace = r; return Parou(e); }   // a mensagem sai com o motor ainda aberto: os relogios da tela rodam enquanto ela espera
                }
            }
            return 0;
        }
        catch (Exception e) { return Parou(e); }
    }
    static int Parou(Exception e)
    {
        RuntimeException q = e as RuntimeException; string onde = q == null || q.ErrorRecord == null ? "" : "\n\n" + q.ErrorRecord.ScriptStackTrace;
        MessageBox.Show("O programa parou. / El programa se detuvo. / The program stopped.\n\n" + e.Message + onde, "Darzek", MessageBoxButtons.OK, MessageBoxIcon.Error);
        return 1;
    }
}
