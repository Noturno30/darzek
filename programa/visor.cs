// Envia imagens para o visor redondo de 2,1 polegadas (480 x 480) de alguns water coolers, pela porta serial USB dele.
// So imagem e brilho: nada e gravado no visor. O jeito de conversar veio do projeto turing-smart-screen-python (GPL-3.0-or-later).
using System;
using System.IO;
using System.IO.Ports;
using System.Text;
using System.Threading;

namespace Tuner
{
    public static class Visor
    {
        public const int Lado = 480;
        static readonly object Trava = new object();
        static readonly AutoResetEvent Sinal = new AutoResetEvent(false);
        static Thread fio; static byte[] quadro; static int brilho = -1; static bool acaba, apaga; static volatile bool ligado; static volatile int quadros, refeitos, vistos;
        public static volatile string Erro = "";   // ocupado, mudo ou caiu
        public static bool Ligado { get { return ligado; } }
        public static int Quadros { get { return quadros; } }
        public static int Vistos { get { return vistos; } }   // quadros ja tratados, iguais ao anterior ou nao
        public static int Refeitos { get { return refeitos; } }

        // quartos de volta para a direita; 4 bytes por ponto
        public static byte[] Girar(byte[] p, int quartos)
        {
            quartos = ((quartos % 4) + 4) % 4; if (quartos == 0) return p;
            byte[] r = new byte[p.Length]; int n = Lado;
            for (int y = 0; y < n; y++) for (int x = 0; x < n; x++)
                {
                    int dx = quartos == 1 ? n - 1 - y : quartos == 2 ? n - 1 - x : y, dy = quartos == 1 ? x : quartos == 2 ? n - 1 - y : n - 1 - x;
                    int de = (y * n + x) * 4, pa = (dy * n + dx) * 4; r[pa] = p[de]; r[pa + 1] = p[de + 1]; r[pa + 2] = p[de + 2]; r[pa + 3] = p[de + 3];
                }
            return r;
        }
        // o visor le blocos de 250: a cada 249 bytes vai um zero
        public static byte[] Juntar(byte[] d)
        {
            MemoryStream m = new MemoryStream(d.Length + d.Length / 249 + 1);
            for (int i = 0; i < d.Length; i += 249) { if (i > 0) m.WriteByte(0); m.Write(d, i, Math.Min(249, d.Length - i)); }
            return m.ToArray();
        }
        // so o trecho de cada linha que mudou: posicao (3 bytes), quantos pontos (2) e as cores. Vazio = nada mudou.
        public static byte[] Diferenca(byte[] antes, byte[] agora)
        {
            MemoryStream m = new MemoryStream();
            for (int y = 0; y < Lado; y++)
            {
                int l = y * Lado * 4, a = -1, b = -1;
                for (int x = 0; x <= Lado; x++)
                {
                    bool fim = x == Lado; int i = l + x * 4;
                    if (!fim && antes[i] == agora[i] && antes[i + 1] == agora[i + 1] && antes[i + 2] == agora[i + 2]) continue;
                    if (a >= 0 && (fim || x - b > 6))   // trechos separados: os pontos iguais do meio nao vao
                    {
                        int onde = y * Lado + a, n = b - a + 1; m.WriteByte((byte)(onde >> 16)); m.WriteByte((byte)(onde >> 8)); m.WriteByte((byte)onde); m.WriteByte((byte)(n >> 8)); m.WriteByte((byte)n);
                        for (int k = a; k <= b; k++) m.Write(agora, l + k * 4, 3);
                        a = -1;
                    }
                    if (!fim) { if (a < 0) a = x; b = x; }
                }
            }
            return m.ToArray();
        }
        // o fim (ef 69) entra na conta dos 249: solto no fim, certos tamanhos fazem o visor parar de aceitar quadros
        public static byte[] Parte(byte[] d) { byte[] f = new byte[d.Length + 2]; Buffer.BlockCopy(d, 0, f, 0, d.Length); f[d.Length] = 0xef; f[d.Length + 1] = 0x69; return Juntar(f); }
        public static byte[] Cabeca(int tamanho, int conta)
        {
            return Hex("ccef6900" + (tamanho + 2).ToString("x6") + "000000" + conta.ToString("x8"));
        }
        static void Mandar(SerialPort s, byte[] m, byte enche)
        {
            int falta = m.Length % 250; if (falta > 0) { byte[] z = new byte[m.Length + 250 - falta]; Buffer.BlockCopy(m, 0, z, 0, m.Length); if (enche != 0) for (int i = m.Length; i < z.Length; i++) z[i] = enche; m = z; }
            s.BaseStream.Write(m, 0, m.Length);
        }
        static string Ouvir(SerialPort s, int quantos, int ms)
        {
            byte[] b = new byte[quantos]; int n = 0; DateTime ate = DateTime.UtcNow.AddMilliseconds(ms);
            while (n < quantos && DateTime.UtcNow < ate) { int ha = s.BytesToRead; if (ha > 0) n += s.Read(b, n, Math.Min(ha, quantos - n)); else Thread.Sleep(2); }
            return Encoding.ASCII.GetString(b, 0, n);
        }
        static byte[] Ordem(string c) { return Hex(c + "ef6900000001"); }
        // em texto: lista de numeros no codigo faz o compilador criar um identificador aleatorio, e o pacote sairia diferente a cada vez
        static byte[] Hex(string h) { byte[] b = new byte[h.Length / 2]; for (int i = 0; i < b.Length; i++) b[i] = Convert.ToByte(h.Substring(i * 2, 2), 16); return b; }

        public static void Mostrar(byte[] bgra) { lock (Trava) { if (!acaba) quadro = bgra; } Sinal.Set(); }
        public static void Brilho(int pct) { lock (Trava) brilho = Math.Max(0, Math.Min(100, pct)); Sinal.Set(); }
        public static bool Ligar(string porta)
        {
            lock (Trava) { if (ligado) return false; ligado = true; acaba = false; apaga = false; quadro = null; quadros = 0; refeitos = 0; vistos = 0; Erro = ""; }
            fio = new Thread(delegate() { Girando(porta); }); fio.IsBackground = true; fio.Start(); return true;
        }
        // termina o envio que estiver no meio e deixa a imagem de despedida, para nao ficar um numero parado.
        // $escuro: o PC esta desligando. O visor segue com energia, entao a luz apaga depois da despedida, e nada fica preso nele.
        public static void Desligar(byte[] ultimo, bool escuro)
        {
            Thread f; lock (Trava) { if (!ligado) return; if (ultimo != null) quadro = ultimo; apaga = escuro; acaba = true; f = fio; }
            Sinal.Set(); if (f != null) f.Join(4500);
        }
        public static void Desligar(byte[] ultimo) { Desligar(ultimo, false); }
        // a tela inteira, conferida: $false se o visor avisou que perdeu um pedaco
        static bool Inteira(SerialPort s, byte[] q)
        {
            Mandar(s, Ordem("86"), 0); Mandar(s, Hex("2c"), 0x2c); Mandar(s, Hex("c8ef69000e100e10"), 0);
            Mandar(s, Juntar(q), 0); Ouvir(s, 1024, 2000); Mandar(s, Ordem("cf"), 0); return !Ouvir(s, 1024, 1000).Contains("needReSend:1");
        }
        static void Girando(string porta)
        {
            SerialPort s = null;
            try
            {
                s = new SerialPort(porta, 115200); s.Handshake = Handshake.RequestToSend; s.DtrEnable = true; s.ReadTimeout = 2000; s.WriteTimeout = 5000; s.WriteBufferSize = 1 << 16;
                try { s.Open(); } catch (UnauthorizedAccessException) { Erro = "ocupado"; return; }
                s.DiscardInBuffer(); Mandar(s, Hex("01ef690000000100" + "0000c5d3"), 0);
                if (!Ouvir(s, 23, 2000).StartsWith("chs_", StringComparison.Ordinal)) { Erro = "mudo"; return; }
                Mandar(s, Ordem("79"), 0); Mandar(s, Ordem("96"), 0); Ouvir(s, 1024, 1500);   // para o video que o visor estiver tocando
                byte[] antes = null; int conta = 0, mudas = 0;
                while (true)
                {
                    byte[] q; int br; bool sai; lock (Trava) { q = quadro; quadro = null; br = brilho; brilho = -1; sai = acaba; }
                    if (br >= 0) Mandar(s, Hex("7bef6900000001000000" + (br * 255 / 100).ToString("x2")), 0);
                    if (q != null)
                    {
                        // a ultima nao tem quadro seguinte para consertar um pedaco perdido: vai inteira, e de novo se for preciso
                        if (sai) { if (!Inteira(s, q)) { refeitos++; Inteira(s, q); } quadros++; }
                        else if (antes == null) { Inteira(s, q); conta = 0; antes = q; quadros++; }
                        else
                        {
                            byte[] d = Diferenca(antes, q); antes = q;
                            if (d.Length > 0)
                            {
                                                                                                Mandar(s, Cabeca(d.Length, conta++), 0); Mandar(s, Parte(d), 0); Mandar(s, Ordem("cf"), 0); string r = Ouvir(s, 1024, 1000); quadros++; if (r.Length == 0) mudas++; else mudas = 0;
                                if (r.Contains("needReSend:1") || mudas > 2) { antes = null; mudas = 0; refeitos++; }   // perdeu um pedaco: o proximo vai inteiro
                            }
                        }
                    }
                    if (q != null) vistos++;
                    if (sai)
                    {
                        bool mais, luz; lock (Trava) { mais = quadro != null; luz = apaga; } if (mais) continue;
                        if (luz) { Thread.Sleep(1500); Mandar(s, Hex("7bef6900000001000000" + "00"), 0); Inteira(s, new byte[Lado * Lado * 4]); }
                        break;
                    }
                    Sinal.WaitOne(500);
                }
            }
            catch (Exception) { if (Erro == "") Erro = "caiu"; }
            finally { try { if (s != null) s.Dispose(); } catch (Exception) { } lock (Trava) ligado = false; }
        }
    }
}
