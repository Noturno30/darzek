// O .exe: guarda todas as partes do programa dentro dele e roda o motor (os .ps1 deste repositorio) sem abrir o PowerShell.
// Nao extrai codigo para o disco: o que roda como administrador e so o que veio dentro deste arquivo.
using System;
using System.Collections.Generic;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Reflection;
using System.Text;
using System.Threading;
using System.Windows.Forms;

// DLL do Windows so do proprio Windows, nunca uma com o mesmo nome ao lado do .exe
[assembly: System.Runtime.InteropServices.DefaultDllImportSearchPaths(System.Runtime.InteropServices.DllImportSearchPath.System32)]

namespace Tuner
{
    public static class Exe
    {
        static readonly Assembly Eu = Assembly.GetExecutingAssembly();
        public static readonly string Arquivo = Eu.Location;
        public static readonly string Pasta = Path.GetDirectoryName(Eu.Location).TrimEnd('\\');

        // a letra fica dentro do .exe, e as telas a encontram por este endereco
        public static string Letra { get { return System.IO.Packaging.PackUriHelper.UriSchemePack + "://application:,,,/" + Eu.GetName().Name + ";component/fontes/#Figtree"; } }
        public static byte[] Ler(string nome)
        {
            using (Stream s = Eu.GetManifestResourceStream(nome))
            {
                if (s == null) throw new FileNotFoundException("Falta uma parte do programa: " + nome);
                byte[] b = new byte[s.Length]; int n = 0, r;
                while (n < b.Length && (r = s.Read(b, n, b.Length - n)) > 0) n += r;
                return b;
            }
        }
        public static string[] Lista(string prefixo)
        {
            List<string> l = new List<string>();
            foreach (string n in Eu.GetManifestResourceNames()) if (n.StartsWith(prefixo, StringComparison.Ordinal)) l.Add(n);
            l.Sort(StringComparer.Ordinal); return l.ToArray();
        }

        [STAThread]
        static int Main(string[] args)
        {
            // so estes argumentos existem: nada que venha de fora vira comando
            bool novidades = Array.IndexOf(args, "-Novidades") >= 0, saindo = Array.IndexOf(args, "-Desinstalando") >= 0, entrar = Array.IndexOf(args, "-EntrarNaBios") >= 0, telinha = Array.IndexOf(args, "-SoTelinha") >= 0;
            if (!saindo && !telinha) Abertura.Mostrar(Encoding.UTF8.GetString(Ler("telas/carregando.xaml")).TrimStart('\uFEFF').Replace("Segoe UI Variable Text, Segoe UI", Letra + ", Segoe UI"), Ler("darzek.ico"));
            using (Mutex aberto = saindo || telinha ? null : new Mutex(false, "BIOS1ClickTuner"))   // o desinstalador usa para saber que esta aberto
            {
                try
                {
                    InitialSessionState inicio = InitialSessionState.CreateDefault();
                    // vale so para este processo: os modulos do Windows (discos, rede) sao scripts, e a regra padrao do PC barraria
                    inicio.ExecutionPolicy = Microsoft.PowerShell.ExecutionPolicy.RemoteSigned;
                    using (Runspace r = RunspaceFactory.CreateRunspace(inicio))
                    {
                        r.ApartmentState = ApartmentState.STA; r.ThreadOptions = PSThreadOptions.UseCurrentThread; r.Open(); Runspace.DefaultRunspace = r;
                        // como administrador, so modulos do proprio Windows: a pasta de modulos da pessoa pode ser trocada por qualquer programa
                        Environment.SetEnvironmentVariable("PSModulePath", Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\Modules"));
                        using (PowerShell p = PowerShell.Create())
                        {
                            p.Runspace = r; p.AddScript(Encoding.UTF8.GetString(Ler("programa.ps1")).TrimStart('\uFEFF'), false);
                            if (novidades) p.AddParameter("Novidades"); if (saindo) p.AddParameter("Desinstalando"); if (entrar) p.AddParameter("EntrarNaBios"); if (telinha) p.AddParameter("SoTelinha");
                            // a mensagem sai com o motor ainda aberto: os relogios da tela rodam enquanto ela espera
                            try { p.Invoke(); } catch (Exception e) { Runspace.DefaultRunspace = r; return Parou(e); }   // o Invoke tira o motor da linha ao sair
                        }
                    }
                    return 0;
                }
                catch (Exception e) { return Parou(e); }
            }
        }
        static int Parou(Exception e)
        {
            RuntimeException q = e as RuntimeException; string onde = q == null || q.ErrorRecord == null ? "" : "\n\n" + q.ErrorRecord.ScriptStackTrace;
            Abertura.Fechar(); MessageBox.Show("O programa parou. / El programa se detuvo. / The program stopped.\n\n" + e.Message + onde, "Darzek", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}
