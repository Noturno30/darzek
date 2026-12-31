// Chamadas do Windows que o PowerShell nao tem: variaveis da BIOS, barra de tarefas, moldura escura e volume do som.
using System; using System.Runtime.InteropServices;
public static class FirmwareVar {
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] static extern uint GetFirmwareEnvironmentVariableExW(string n, string g, byte[] b, uint s, out uint a);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] static extern bool SetFirmwareEnvironmentVariableExW(string n, string g, byte[] b, uint s, uint a);
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("advapi32.dll", SetLastError=true)] static extern bool OpenProcessToken(IntPtr p, uint a, out IntPtr t);
    [DllImport("advapi32.dll", CharSet=CharSet.Unicode, SetLastError=true)] static extern bool LookupPrivilegeValueW(string s, string n, out long l);
    [StructLayout(LayoutKind.Sequential, Pack=4)] struct TP { public uint Count; public long Luid; public uint Attr; }
    [DllImport("advapi32.dll", SetLastError=true)] static extern bool AdjustTokenPrivileges(IntPtr t, bool d, ref TP n, uint s, IntPtr p, IntPtr r);
    static void Privilegio() {
        IntPtr t; if (!OpenProcessToken(GetCurrentProcess(), 0x28, out t)) return;
        TP p = new TP(); p.Count = 1; p.Attr = 2;
        if (LookupPrivilegeValueW(null, "SeSystemEnvironmentPrivilege", out p.Luid)) AdjustTokenPrivileges(t, false, ref p, 0, IntPtr.Zero, IntPtr.Zero);
        CloseHandle(t);
    }
    public static byte[] Ler(string nome, string guid, out uint atributos) {
        Privilegio(); byte[] b = new byte[65536];
        uint n = GetFirmwareEnvironmentVariableExW(nome, "{" + guid + "}", b, (uint)b.Length, out atributos);
        if (n == 0) return null; Array.Resize(ref b, (int)n); return b;
    }
    public static int Gravar(string nome, string guid, uint atributos, byte[] b) {
        Privilegio(); return SetFirmwareEnvironmentVariableExW(nome, "{" + guid + "}", b, (uint)b.Length, atributos) ? 0 : Marshal.GetLastWin32Error();
    }
}
namespace Tuner {
    public static class Barra {
        [DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);
        [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr janela, int item, ref int valor, int tamanho);
        [DllImport("user32.dll")] public static extern bool EnableWindow(IntPtr janela, bool liga);
        [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr janela, IntPtr depois, int x, int y, int l, int a, uint opcoes);
        // aplica o volume nas amostras do som, sem mexer no volume do Windows
        public static void Volume(byte[] b, double f) { for (int i = 44; i + 1 < b.Length; i += 2) { short v = (short)((short)(b[i] | (b[i + 1] << 8)) * f); b[i] = (byte)v; b[i + 1] = (byte)(v >> 8); } }
    }
    // telas ligadas em uma placa de video de verdade: largura, altura, frequencia em uso e a maior que o Windows aceita nesta resolucao. So leitura.
    public static class Telas {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Modo { [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Nome; public ushort Spec, Drv, Tam, Extra; public uint Campos; public int X, Y; public uint Giro, Fixo; public short Cor, Duplex, YRes, Tt, Junta; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Forma; public ushort Log; public uint Bits, Larg, Alt, Opcoes, Hz, A, B, C, D, E, F, G, H; }
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Placa { public int Tam; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Nome; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Texto; public uint Estado; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Id; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string Chave; }
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplaySettingsW(string nome, int i, ref Modo m);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplayDevicesW(string nome, uint i, ref Placa p, uint o);
        static bool Le(string nome, int i, out Modo m) { m = new Modo(); m.Tam = (ushort)Marshal.SizeOf(typeof(Modo)); return EnumDisplaySettingsW(nome, i, ref m); }
        public static uint[][] Ler() {
            var r = new System.Collections.Generic.List<uint[]>();
            for (uint k = 0; k < 64; k++) {
                Placa p = new Placa(); p.Tam = Marshal.SizeOf(typeof(Placa)); if (!EnumDisplayDevicesW(null, k, ref p, 0)) break;
                Modo a, q; if ((p.Estado & 1) == 0 || !(p.Id ?? "").StartsWith("PCI", StringComparison.OrdinalIgnoreCase) || !Le(p.Nome, -1, out a) || a.Hz < 2) continue;
                uint max = a.Hz; for (int i = 0; i < 5000 && Le(p.Nome, i, out q); i++) if (q.Larg == a.Larg && q.Alt == a.Alt && q.Hz > max) max = q.Hz;
                r.Add(new uint[] { a.Larg, a.Alt, a.Hz, max });
            }
            return r.ToArray();
        }
    }
    // linha da lista do Modo nerd: como objeto do PowerShell, cada linha que entra na tela custa caro e a rolagem trava
    public class Linha { public string Titulo { get; set; } public string VerTitulo { get; set; } public string Item { get; set; } public string Valor { get; set; } }
}
