// Leitura ao vivo de processador, memoria e placa de video, so com o que o proprio Windows informa. Sem driver.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Management;
using System.Runtime.InteropServices;
using System.Threading;

namespace Tuner
{
    public class Amostra
    {
        public double Cpu = -1, Mhz = -1, CpuTemp = -1, MemUso, MemTotal, Gpu = -1, GpuTemp = -1, GpuFan = -1, VramUso = -1, VramTotal = -1, Baixa = -1, Sobe = -1, DiscoUso = -1;
        public double[] Nucleos = new double[0], MhzNucleo = new double[0];   // um valor por thread
        public int[] NucleoDe = new int[0], ClasseDe = new int[0];   // de que nucleo fisico e cada thread, e a classe dele (maior = desempenho)
        public double Ms;   // quanto a leitura custou
    }

    public static class Monitor
    {
        [StructLayout(LayoutKind.Sequential)] struct Mem { public uint Tam; public uint Carga; public ulong Total, Livre, a, b, c, d, e; }
        [DllImport("kernel32.dll")] static extern bool GlobalMemoryStatusEx(ref Mem m);
        [DllImport("pdh.dll", CharSet = CharSet.Unicode)] static extern uint PdhOpenQueryW(string fonte, IntPtr dado, out IntPtr q);
        [DllImport("pdh.dll", CharSet = CharSet.Unicode)] static extern uint PdhAddEnglishCounterW(IntPtr q, string caminho, IntPtr dado, out IntPtr c);   // nome em ingles vale em qualquer idioma do Windows
        [DllImport("pdh.dll")] static extern uint PdhCollectQueryData(IntPtr q);
        [DllImport("pdh.dll")] static extern uint PdhCloseQuery(IntPtr q);
        [DllImport("pdh.dll", CharSet = CharSet.Unicode)] static extern uint PdhGetFormattedCounterArrayW(IntPtr c, uint formato, ref uint bytes, out uint itens, IntPtr buf);
        [StructLayout(LayoutKind.Sequential)] struct Item { public IntPtr Nome; public uint Status; public double Valor; }

        [StructLayout(LayoutKind.Sequential)] struct Luid { public uint Baixo; public int Alto; }
        [StructLayout(LayoutKind.Sequential)] struct Adaptador { public uint H; public Luid L; public uint Fontes; public int Move; }
        [StructLayout(LayoutKind.Sequential)] struct Enum2 { public uint N; public IntPtr P; }
        [StructLayout(LayoutKind.Sequential)] struct Consulta { public uint H; public int Tipo; public IntPtr P; public uint Tam; }
        [StructLayout(LayoutKind.Sequential)] struct Fecha { public uint H; }
        [StructLayout(LayoutKind.Sequential)] struct Tamanhos { public ulong Dedicada, Sistema, Partilhada; }
        // dados que o Gerenciador de Tarefas usa: temperatura em decimos de grau
        [StructLayout(LayoutKind.Sequential, Pack = 8)] struct Perf { public uint Id; public ulong MemFreq, MemMax, MemMaxOc, MemBanda, Pcie; public uint Fan, Potencia, Temp; public byte Estado; }
        [DllImport("gdi32.dll")] static extern int D3DKMTEnumAdapters2(ref Enum2 e);
        [DllImport("gdi32.dll")] static extern int D3DKMTQueryAdapterInfo(ref Consulta c);
        [DllImport("gdi32.dll")] static extern int D3DKMTCloseAdapter(ref Fecha f);

        static readonly object Trava = new object();
        static Thread fio; static volatile bool rodando; static volatile int vez;   // vez: uma leitura antiga, ainda terminando, nao para a nova
        static volatile Amostra ultima;
        public static Amostra Ultima { get { return ultima; } }
        public static string Erro = "";

        public static double[] Memoria() { Mem m = new Mem(); m.Tam = (uint)Marshal.SizeOf(typeof(Mem)); return GlobalMemoryStatusEx(ref m) ? new double[] { m.Total - m.Livre, m.Total } : new double[] { 0, 0 }; }

        public static void Iniciar()
        {
            lock (Trava) { if (rodando) return; rodando = true; ultima = null; int minha = ++vez; fio = new Thread(delegate() { Girar(minha); }); fio.IsBackground = true; fio.Priority = ThreadPriority.BelowNormal; fio.Start(); }
        }
        public static void Parar() { lock (Trava) { rodando = false; } }

        static List<KeyValuePair<string, double>> Ler(IntPtr c)
        {
            List<KeyValuePair<string, double>> r = new List<KeyValuePair<string, double>>(); if (c == IntPtr.Zero) return r;
            uint bytes = 0, n; PdhGetFormattedCounterArrayW(c, 0x200 | 0x8000, ref bytes, out n, IntPtr.Zero); if (bytes == 0) return r;   // double, sem cortar em 100
            bytes += 4096; IntPtr b = Marshal.AllocHGlobal((int)bytes);
            try
            {
                if (PdhGetFormattedCounterArrayW(c, 0x200 | 0x8000, ref bytes, out n, b) != 0) return r;
                int t = Marshal.SizeOf(typeof(Item));
                for (int i = 0; i < n; i++) { Item x = (Item)Marshal.PtrToStructure(new IntPtr(b.ToInt64() + i * t), typeof(Item)); if (x.Status <= 1) r.Add(new KeyValuePair<string, double>(Marshal.PtrToStringUni(x.Nome), x.Valor)); }
            }
            finally { Marshal.FreeHGlobal(b); }
            return r;
        }
        static bool Pergunta(uint h, int tipo, object o, out object volta)
        {
            int t = Marshal.SizeOf(o); IntPtr p = Marshal.AllocHGlobal(t); volta = null;
            try { Marshal.StructureToPtr(o, p, false); Consulta c = new Consulta(); c.H = h; c.Tipo = tipo; c.P = p; c.Tam = (uint)t; if (D3DKMTQueryAdapterInfo(ref c) != 0) return false; volta = Marshal.PtrToStructure(p, o.GetType()); return true; }
            finally { Marshal.FreeHGlobal(p); }
        }
        // a placa com mais memoria propria e a que interessa em PC com video integrado
        static void Video(Amostra a, out string luid)
        {
            luid = null; Enum2 e = new Enum2(); if (D3DKMTEnumAdapters2(ref e) != 0 || e.N == 0) return;
            int t = Marshal.SizeOf(typeof(Adaptador)); IntPtr p = Marshal.AllocHGlobal(t * (int)e.N); e.P = p;
            try
            {
                if (D3DKMTEnumAdapters2(ref e) != 0) return;
                for (int i = 0; i < e.N; i++)
                {
                    Adaptador d = (Adaptador)Marshal.PtrToStructure(new IntPtr(p.ToInt64() + i * t), typeof(Adaptador)); object o;
                    if (Pergunta(d.H, 3, new Tamanhos(), out o)) { double v = ((Tamanhos)o).Dedicada; if (v > a.VramTotal && v > 0) { a.VramTotal = v; luid = String.Format("luid_0x{0:X8}_0x{1:X8}", d.L.Alto, d.L.Baixo); object q; if (Pergunta(d.H, 62, new Perf(), out q)) { Perf f = (Perf)q; a.GpuTemp = f.Temp > 0 ? f.Temp / 10.0 : -1; a.GpuFan = f.Fan; } else { a.GpuTemp = -1; a.GpuFan = -1; } } }
                    Fecha x = new Fecha(); x.H = d.H; D3DKMTCloseAdapter(ref x);
                }
            }
            finally { Marshal.FreeHGlobal(p); }
        }
        [DllImport("kernel32.dll", SetLastError = true)] static extern bool GetLogicalProcessorInformationEx(int relacao, IntPtr buf, ref uint bytes);
        // grupo * 1000 + thread -> { nucleo fisico, classe }
        static Dictionary<int, int[]> Topologia()
        {
            Dictionary<int, int[]> r = new Dictionary<int, int[]>(); uint t = 0; GetLogicalProcessorInformationEx(0, IntPtr.Zero, ref t); if (t == 0) return r;
            IntPtr b = Marshal.AllocHGlobal((int)t);
            try
            {
                if (!GetLogicalProcessorInformationEx(0, b, ref t)) return r;
                for (int i = 0, n = 0; i < t; n++)
                {
                    IntPtr p = new IntPtr(b.ToInt64() + i); int tam = Marshal.ReadInt32(p, 4); if (tam <= 0) break;
                    for (int g = 0; g < Marshal.ReadInt16(p, 30); g++)
                    {
                        int o = 32 + g * (IntPtr.Size + 8); ulong m = IntPtr.Size == 8 ? (ulong)Marshal.ReadInt64(p, o) : (uint)Marshal.ReadInt32(p, o); int gr = Marshal.ReadInt16(p, o + IntPtr.Size);
                        for (int k = 0; k < 64; k++) if (((m >> k) & 1) != 0) r[gr * 1000 + k] = new int[] { n, Marshal.ReadByte(p, 9) };
                    }
                    i += tam;
                }
            }
            finally { Marshal.FreeHGlobal(b); }
            return r;
        }
        static Dictionary<string, double> Mapa(IntPtr c) { Dictionary<string, double> r = new Dictionary<string, double>(); foreach (KeyValuePair<string, double> x in Ler(c)) r[x.Key] = x.Value; return r; }
        static double Mhz(Dictionary<string, double> p, Dictionary<string, double> f, string k) { double a, b; return p.TryGetValue(k, out a) && f.TryGetValue(k, out b) && a > 0 && b > 0 ? a * b / 100 : -1; }
        // Temperatura do processador, perguntada a BIOS da placa-mae pela funcao de leitura que a Gigabyte oferece ao Windows (a mesma do gigabyte-wmi, do Linux). Sem driver.
        // A classe tem outras funcoes, que gravam: daqui so sai esta. Sensor = -1 em placa que ninguem conferiu.
        public static volatile int Sensor = -1; static volatile int placa = -1;
        public static int Grau(int valor) { int g = (sbyte)(byte)valor; return g >= 5 && g <= 115 ? g : -1; }   // zero = sensor que nao existe
        static void LerPlaca(int minha)
        {
            try
            {
                using (ManagementObjectSearcher b = new ManagementObjectSearcher(@"root\wmi", "SELECT * FROM GSA1_ACPIMethod"))
                    foreach (ManagementObject o in b.Get())
                    {
                        while (rodando && minha == vez)
                        {
                            using (ManagementBaseObject e = o.GetMethodParameters("ZFCGetCurrentTemp")) { e["id"] = (byte)Sensor; using (ManagementBaseObject r = o.InvokeMethod("ZFCGetCurrentTemp", e, null)) placa = Grau(Convert.ToInt32(r["value"])); }
                            for (int i = 0; i < 10 && rodando && minha == vez; i++) Thread.Sleep(100);
                        }
                        o.Dispose(); break;
                    }
            }
            catch (Exception) { }   // sem administrador, ou a placa nao respondeu: fica sem leitura
            finally { if (minha == vez) placa = -1; }
        }
        static double Soma(List<KeyValuePair<string, double>> l) { double s = l.Count > 0 ? 0 : -1; foreach (KeyValuePair<string, double> x in l) s += x.Value; return s; }

        static void Girar(int minha)
        {
            IntPtr q = IntPtr.Zero;
            try
            {
                if (PdhOpenQueryW(null, IntPtr.Zero, out q) != 0) { Erro = "PDH"; return; }
                IntPtr cpu, perf, freq, gpu, vram, baixa, sobe, disco;
                PdhAddEnglishCounterW(q, @"\Processor Information(*)\% Processor Time", IntPtr.Zero, out cpu); PdhAddEnglishCounterW(q, @"\Processor Information(*)\% Processor Performance", IntPtr.Zero, out perf); PdhAddEnglishCounterW(q, @"\Processor Information(*)\Processor Frequency", IntPtr.Zero, out freq);
                PdhAddEnglishCounterW(q, @"\GPU Engine(*)\Utilization Percentage", IntPtr.Zero, out gpu); PdhAddEnglishCounterW(q, @"\GPU Adapter Memory(*)\Dedicated Usage", IntPtr.Zero, out vram);
                PdhAddEnglishCounterW(q, @"\Network Interface(*)\Bytes Received/sec", IntPtr.Zero, out baixa); PdhAddEnglishCounterW(q, @"\Network Interface(*)\Bytes Sent/sec", IntPtr.Zero, out sobe); PdhAddEnglishCounterW(q, @"\PhysicalDisk(_Total)\% Idle Time", IntPtr.Zero, out disco);
                PdhCollectQueryData(q); placa = -1; if (Sensor >= 0) { Thread p = new Thread(delegate() { LerPlaca(minha); }); p.IsBackground = true; p.Priority = ThreadPriority.BelowNormal; p.Start(); }
                Dictionary<int, int[]> topo = Topologia();
                while (rodando && minha == vez)
                {
                    for (int i = 0; i < 10 && rodando && minha == vez; i++) Thread.Sleep(100);
                    if (!rodando || minha != vez) break;
                    Stopwatch w = Stopwatch.StartNew(); Amostra a = new Amostra(); PdhCollectQueryData(q);
                    double[] m = Memoria(); a.MemUso = m[0]; a.MemTotal = m[1];
                    SortedDictionary<int, double> nuc = new SortedDictionary<int, double>();
                    foreach (KeyValuePair<string, double> x in Ler(cpu)) { if (x.Key == "_Total") a.Cpu = Math.Min(100, x.Value); else { string[] s = x.Key.Split(','); int g, k; if (s.Length == 2 && Int32.TryParse(s[0], out g) && Int32.TryParse(s[1], out k)) nuc[g * 1000 + k] = Math.Max(0, Math.Min(100, x.Value)); } }
                    a.Nucleos = new double[nuc.Count]; nuc.Values.CopyTo(a.Nucleos, 0);
                    Dictionary<string, double> pe = Mapa(perf), fr = Mapa(freq); a.Mhz = Mhz(pe, fr, "_Total"); a.CpuTemp = placa;
                    a.MhzNucleo = new double[nuc.Count]; a.NucleoDe = new int[nuc.Count]; a.ClasseDe = new int[nuc.Count]; int ix = 0; bool sei = true;
                    foreach (int k in nuc.Keys) if (!topo.ContainsKey(k)) sei = false;   // sem o mapa, cada thread aparece sozinha
                    foreach (int k in nuc.Keys) { a.MhzNucleo[ix] = Mhz(pe, fr, (k / 1000) + "," + (k % 1000)); a.NucleoDe[ix] = sei ? topo[k][0] : ix; a.ClasseDe[ix] = sei ? topo[k][1] : 0; ix++; }
                    string luid; Video(a, out luid);
                    if (luid != null)
                    {
                        // como o Gerenciador de Tarefas: soma os programas em cada motor e mostra o motor mais ocupado
                        Dictionary<string, double> mot = new Dictionary<string, double>();
                        foreach (KeyValuePair<string, double> x in Ler(gpu)) { if (x.Key.IndexOf(luid, StringComparison.OrdinalIgnoreCase) < 0) continue; string k = x.Key.Substring(x.Key.IndexOf("_phys", StringComparison.Ordinal)); double v; mot.TryGetValue(k, out v); mot[k] = v + x.Value; }
                        foreach (double v in mot.Values) a.Gpu = Math.Max(a.Gpu, Math.Min(100, v));
                        foreach (KeyValuePair<string, double> x in Ler(vram)) if (x.Key.IndexOf(luid, StringComparison.OrdinalIgnoreCase) >= 0) a.VramUso = Math.Max(0, a.VramUso) + x.Value;
                    }
                    a.Baixa = Soma(Ler(baixa)); a.Sobe = Soma(Ler(sobe)); double oc = Soma(Ler(disco)); if (oc >= 0) a.DiscoUso = Math.Max(0, 100 - oc);
                    a.Ms = w.Elapsed.TotalMilliseconds; ultima = a;
                }
            }
            catch (Exception e) { Erro = e.Message; }
            finally { if (q != IntPtr.Zero) PdhCloseQuery(q); lock (Trava) { if (minha == vez) rodando = false; } }
        }
    }
}
