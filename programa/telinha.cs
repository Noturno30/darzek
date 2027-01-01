// Telinhas do visor: um fundo e as pecas que a pessoa escolheu. Desenha em uma linha propria, para a janela nao travar, e serve a previa e o visor.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace Tuner
{
    // X, Y = meio da peca, em uma tela de 480 x 480. Tam = altura da letra, ou raio do anel e do cometa.
    public class Peca
    {
        public string Tipo = "hora", Dado = "cpu", Texto = "", Rotulo = "", Cor = "#E8ECEF";
        public double X = 240, Y = 240, Tam = 60, Grosso = 14, Vel = 1; public bool Fina, Nome = true;
        public double Fase; public Rect Area;
        public bool Redonda { get { return Tipo == "anel" || Tipo == "cometa" || Tipo == "ponteiros" || Tipo == "segundos" || Tipo == "ondas"; } }
        public bool Solta { get { return Tipo != "estrelas" && Tipo != "faiscas" && Tipo != "neve" && Tipo != "chuva" && Tipo != "petalas"; } }   // estes ocupam a tela toda
    }
    // Zoom 1 = o lado menor da foto enche o visor. PX, PY: de -1 a 1, que parte da foto aparece. Contorno: so com foto no fundo.
    public class Cena { public string Cor = "#221854", Arquivo = ""; public double Escuro, Vel = 1, Zoom = 1, PX, PY; public bool Contorno = true; public volatile Peca[] Pecas = new Peca[0]; internal double Fase; }

    public static class Telinha
    {
        const int L = 480; const double M = 240;
        [DllImport("winmm.dll")] static extern uint timeBeginPeriod(uint ms); [DllImport("winmm.dll")] static extern uint timeEndPeriod(uint ms);
        static readonly object Trava = new object(); static Thread fio; static volatile bool roda, soltar; static volatile string porta;
        // Angulo em graus, para a direita: a bomba pode estar torta
        public static volatile Cena Atual = new Cena(); public static volatile byte[] Vista; public static volatile int Angulo, Luz = 80, Conta; public static volatile bool Apagada, Pausada; public static volatile string Erro = ""; public static double Peso;
        public static CultureInfo Cultura = CultureInfo.CurrentCulture; public static string Despedida = "GitHub";
        public static bool Rodando { get { return roda; } }
        public static bool NoVisor { get { return Visor.Ligado; } }

        // ---- fundo com foto ou GIF
        class Filme { public string De; public int W, H; public double Zoom, PX, PY; public BitmapSource[] Q; public double[] Ate; }
        static volatile Filme filme; static volatile string pedindo; public static string ErroFundo = "";
        public static bool Carregando { get { return pedindo != null; } }
        const int Maximo = 160;   // cada quadro ocupa 0,7 MB
        // o quadrado da foto que aparece: canto e lado, em pontos da foto. Com zoom abaixo de 1, passa da borda, e o que sobra fica preto.
        static double[] Recorte(int w, int h, double zoom, double px, double py) { double l = Math.Min(w, h) / zoom; return new double[] { (w - l) * (.5 + px / 2), (h - l) * (.5 + py / 2), l }; }
        // a foto acompanha o mouse: dx e dy em pontos do visor
        public static void Arrastar(Cena c, double dx, double dy)
        {
            Filme f = filme; if (f == null || f.De != c.Arquivo) return; double l = Math.Min(f.W, f.H) / c.Zoom, sx = f.W - l, sy = f.H - l;
            if (Math.Abs(sx) > .5) c.PX = Math.Max(-1, Math.Min(1, c.PX - 2 * dx * l / L / sx)); if (Math.Abs(sy) > .5) c.PY = Math.Max(-1, Math.Min(1, c.PY - 2 * dy * l / L / sy));
        }
        static void Carregar(string arq, double zoom, double px, double py)
        {
            pedindo = arq; ErroFundo = "";
            Thread t = new Thread(delegate()
            {
                try
                {
                    Filme f = new Filme(); f.De = arq; f.Zoom = zoom; f.PX = px; f.PY = py;
                    using (MemoryStream ms = new MemoryStream(File.ReadAllBytes(arq))) using (System.Drawing.Image g = System.Drawing.Image.FromStream(ms))
                    {
                        int n = 1; int[] dur = { 100 }; System.Drawing.Imaging.FrameDimension fd = new System.Drawing.Imaging.FrameDimension(g.FrameDimensionsList[0]);
                        if (fd.Guid == System.Drawing.Imaging.FrameDimension.Time.Guid) { n = g.GetFrameCount(fd); try { byte[] b = g.GetPropertyItem(0x5100).Value; dur = new int[n]; for (int i = 0; i < n; i++) { int d = i * 4 + 4 <= b.Length ? BitConverter.ToInt32(b, i * 4) * 10 : 100; dur[i] = d < 20 ? 100 : d; } } catch (ArgumentException) { dur = new int[n]; for (int i = 0; i < n; i++) dur[i] = 100; } }
                        int pula = (n + Maximo - 1) / Maximo; List<BitmapSource> q = new List<BitmapSource>(); List<double> ate = new List<double>(); double soma = 0; byte[] fica = null; List<byte[]> crus = new List<byte[]>(); f.W = g.Width; f.H = g.Height; double[] r = Recorte(g.Width, g.Height, zoom, px, py); double e = L / r[2];
                        for (int i = 0; i < n; i++)
                        {
                            soma += dur[i % dur.Length] / 1000.0; if (i % pula != 0) { ate[ate.Count - 1] = soma; continue; }
                            if (n > 1) g.SelectActiveFrame(fd, i);
                            using (System.Drawing.Bitmap c = new System.Drawing.Bitmap(L, L, System.Drawing.Imaging.PixelFormat.Format24bppRgb))
                            {
                                using (System.Drawing.Graphics d = System.Drawing.Graphics.FromImage(c)) { d.Clear(System.Drawing.Color.Black); d.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic; d.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.HighQuality; d.DrawImage(g, new System.Drawing.RectangleF((float)(-r[0] * e), (float)(-r[1] * e), (float)(g.Width * e), (float)(g.Height * e)), new System.Drawing.RectangleF(0, 0, g.Width, g.Height), System.Drawing.GraphicsUnit.Pixel); }
                                System.Drawing.Imaging.BitmapData bd = c.LockBits(new System.Drawing.Rectangle(0, 0, L, L), System.Drawing.Imaging.ImageLockMode.ReadOnly, c.PixelFormat); byte[] p = new byte[L * L * 3]; for (int y = 0; y < L; y++) Marshal.Copy(new IntPtr(bd.Scan0.ToInt64() + (long)y * bd.Stride), p, y * L * 3, L * 3); c.UnlockBits(bd);
                                crus.Add(p); ate.Add(soma);
                            }
                        }
                        // chiado do GIF: ponto que quase nao mudou fica como estava, e o visor recebe bem menos. Duas voltas, para a emenda tambem ficar limpa.
                        for (int volta = 0; volta < 2 && crus.Count > 1; volta++) foreach (byte[] p in crus) { if (fica != null) for (int i = 0; i < p.Length; i += 3) if (Math.Abs(p[i] - fica[i]) <= 9 && Math.Abs(p[i + 1] - fica[i + 1]) <= 9 && Math.Abs(p[i + 2] - fica[i + 2]) <= 9) { p[i] = fica[i]; p[i + 1] = fica[i + 1]; p[i + 2] = fica[i + 2]; } fica = p; }
                        foreach (byte[] p in crus) { BitmapSource b = BitmapSource.Create(L, L, 96, 96, PixelFormats.Bgr24, null, p, L * 3); b.Freeze(); q.Add(b); }
                        f.Q = q.ToArray(); f.Ate = ate.ToArray();
                    }
                    if (pedindo == arq) filme = f;
                }
                catch (Exception e) { ErroFundo = e.Message; filme = null; }
                finally { if (pedindo == arq) pedindo = null; ruim = ErroFundo != "" ? arq : null; }
            }); t.IsBackground = true; t.Priority = ThreadPriority.BelowNormal; t.Start();
        }
        static volatile string ruim;

        // ---- desenho
        static readonly Dictionary<string, Brush> Tintas = new Dictionary<string, Brush>();
        static Color Cor(string h) { try { return (Color)ColorConverter.ConvertFromString(h); } catch (Exception) { return Colors.White; } }
        static Brush Tinta(string h, byte a) { string k = h + a; Brush b; if (Tintas.TryGetValue(k, out b)) return b; if (Tintas.Count > 900) Tintas.Clear(); Color c = Cor(h); c.A = a; b = new SolidColorBrush(c); b.Freeze(); return Tintas[k] = b; }
        static Point Em(double x, double y, double r, double g) { double a = g * Math.PI / 180; return new Point(x + r * Math.Sin(a), y - r * Math.Cos(a)); }
        static readonly FontFamily Letra = new FontFamily("Segoe UI, Microsoft YaHei UI, Yu Gothic UI");
        static FormattedText F(string t, double tam, bool fina, Brush c) { return new FormattedText(t, Cultura, FlowDirection.LeftToRight, new Typeface(Letra, FontStyles.Normal, fina ? FontWeights.Light : FontWeights.SemiBold, FontStretches.Normal), tam, c, 1.0); }

        static double cpu, gpu, mem, mhz, temp = -1, tcpu = -1;
        static void Suavizar() { Amostra a = Monitor.Ultima; if (a == null) return; cpu += (Math.Max(0, a.Cpu) - cpu) * .1; gpu += (Math.Max(0, a.Gpu) - gpu) * .1; if (a.MemTotal > 0) mem += (100 * a.MemUso / a.MemTotal - mem) * .1; if (a.Mhz > 0) mhz += (a.Mhz - mhz) * (mhz == 0 ? 1 : .06); temp = a.GpuTemp; tcpu = a.CpuTemp; }
        static double Valor(string d) { return d == "cpu" ? cpu : d == "gpu" ? gpu : d == "mem" ? mem : d == "gputemp" ? Math.Max(0, temp) : d == "cputemp" ? Math.Max(0, tcpu) : 0; }
        public static string Escrito(Peca p, DateTime h)
        {
            switch (p.Tipo)
            {
                case "hora": return h.ToString(p.Dado == "seg" ? "HH:mm:ss" : "HH:mm", CultureInfo.InvariantCulture);
                case "data": return h.ToString(p.Dado == "semana" ? "dddd" : "M", Cultura).ToUpper(Cultura);
                case "texto": return p.Texto;
                default: return p.Dado == "ghz" ? (mhz / 1000).ToString("0.00", Cultura) + " GHz" : p.Dado == "gputemp" || p.Dado == "cputemp" ? (Valor(p.Dado) > 0 ? Math.Round(Valor(p.Dado)) + "\u00B0" : "--") : Math.Round(Valor(p.Dado)) + "%";
            }
        }
        static readonly double[][] Pontos = Sortear();
        static double[][] Sortear() { Random r = new Random(7); double[][] e = new double[46][]; for (int i = 0; i < e.Length; i++) { double a = r.NextDouble() * 6.283, q = 226 * Math.Sqrt(r.NextDouble()); e[i] = new double[] { M + q * Math.Cos(a), M + q * Math.Sin(a), .8 + r.NextDouble() * 1.5, r.NextDouble() * 6.283, .5 + r.NextDouble() * 1.2, r.NextDouble() }; } return e; }

        static void Peca1(DrawingContext d, Peca p, DateTime h, List<Rect> textos)
        {
            if (p.Tipo == "estrelas") { foreach (double[] e in Pontos) { if (Coberto(textos, e[0], e[1])) continue; d.DrawEllipse(Tinta(p.Cor, (byte)(40 + 24 * Math.Round(4 + 4 * Math.Sin(p.Fase * e[4] * 1.4 + e[3])))), null, new Point(e[0], e[1]), e[2] * p.Tam / 60, e[2] * p.Tam / 60); } return; }
            if (p.Tipo == "faiscas")
            {
                for (int i = 0; i < 26; i++) { double[] e = Pontos[i]; double k = (e[5] + p.Fase * (.05 + .05 * e[4])) % 1, y = 470 - 460 * k, x = e[0] + 10 * Math.Sin(p.Fase * e[4] + e[3]); if (Coberto(textos, x, y)) continue; double t = Math.Sin(Math.PI * k); d.DrawEllipse(Tinta(p.Cor, (byte)(20 * Math.Round(3 * t))), null, new Point(x, y), e[2] * 2.2 * p.Tam / 60, e[2] * 2.2 * p.Tam / 60); d.DrawEllipse(Tinta(p.Cor, (byte)(25 * Math.Round(10 * t))), null, new Point(x, y), e[2] * p.Tam / 60, e[2] * p.Tam / 60); }
                return;
            }
            if (p.Tipo == "neve")
            {
                for (int i = 0; i < 38; i++) { double[] e = Pontos[i]; double k = (e[5] + p.Fase * (.04 + .04 * e[4])) % 1, y = 500 * k - 10, x = e[0] + 16 * Math.Sin(p.Fase * e[4] * .8 + e[3]), r = (1 + e[2]) * p.Tam / 60; if (!Coberto(textos, x, y)) d.DrawEllipse(Tinta(p.Cor, (byte)(120 + 50 * e[2])), null, new Point(x, y), r, r); }
                return;
            }
            if (p.Tipo == "chuva")
            {
                for (int i = 0; i < 34; i++) { double[] e = Pontos[i]; double k = (e[5] + p.Fase * (.55 + .3 * e[4])) % 1, y = 540 * k - 30, x = e[0] - 40 * k + 20, c = (10 + 8 * e[2]) * p.Tam / 60; if (!Coberto(textos, x, y)) d.DrawLine(new Pen(Tinta(p.Cor, (byte)(70 + 50 * e[2])), 1 + .4 * e[2]), new Point(x, y), new Point(x - c * .08, y + c)); }
                return;
            }
            if (p.Tipo == "petalas")
            {
                for (int i = 0; i < 18; i++)
                {
                    double[] e = Pontos[i]; double k = (e[5] + p.Fase * (.035 + .035 * e[4])) % 1, y = 520 * k - 20, x = e[0] + 34 * Math.Sin(p.Fase * e[4] * .7 + e[3]), r = (3.2 + 1.6 * e[2]) * p.Tam / 60; if (Coberto(textos, x, y)) continue;
                    d.PushTransform(new RotateTransform(57 * (e[3] + p.Fase * e[4]), x, y)); d.DrawEllipse(Tinta(p.Cor, 225), null, new Point(x, y), r, r * (.35 + .25 * Math.Abs(Math.Sin(p.Fase * e[4] + e[3])))); d.Pop();
                }
                return;
            }
            if (p.Redonda) p.Area = new Rect(p.X - p.Tam, p.Y - p.Tam, 2 * p.Tam, 2 * p.Tam);
            if (p.Tipo == "ondas")
            {
                for (int i = 0; i < 3; i++) { double k = (p.Fase * .22 + i / 3.0) % 1; d.DrawEllipse(null, new Pen(Tinta(p.Cor, (byte)(12 * Math.Round(17 * (1 - k)))), Math.Max(1, p.Grosso * .28)), new Point(p.X, p.Y), p.Tam * k, p.Tam * k); }
                return;
            }
            if (p.Tipo == "segundos")
            {
                for (int i = 0; i < 60; i++) { Point q = Em(p.X, p.Y, p.Tam, i * 6); double r = p.Grosso * (i % 5 == 0 ? .32 : .2); if (foto) d.DrawEllipse(Tinta("#000000", 170), null, q, r + 2, r + 2); d.DrawEllipse(Tinta(p.Cor, i <= h.Second ? (byte)255 : (byte)60), null, q, r, r); }
                return;
            }
            if (p.Tipo == "ponteiros")
            {
                double sg = h.Second + h.Millisecond / 1000.0, mi = h.Minute + sg / 60, ho = h.Hour % 12 + mi / 60; double[][] q = { new double[] { ho * 30, .55, .62 }, new double[] { mi * 6, .84, .42 }, new double[] { sg * 6, .95, .16 } };
                for (int volta = foto ? 0 : 1; volta < 2; volta++) for (int i = 0; i < (p.Dado == "seg" ? 3 : 2); i++) { Pen n = new Pen(volta == 0 ? Tinta("#000000", 200) : Tinta(p.Cor, 255), p.Grosso * q[i][2] + (volta == 0 ? 5 : 0)); n.StartLineCap = n.EndLineCap = PenLineCap.Round; d.DrawLine(n, Em(p.X, p.Y, -p.Tam * .1, q[i][0]), Em(p.X, p.Y, p.Tam * q[i][1], q[i][0])); }
                d.DrawEllipse(Tinta(p.Cor, 255), new Pen(Tinta("#000000", 200), 2), new Point(p.X, p.Y), p.Grosso * .55, p.Grosso * .55); return;
            }
            if (p.Tipo == "anel")
            {
                Point c = new Point(p.X, p.Y); if (foto) d.DrawEllipse(null, new Pen(Tinta("#000000", 150), p.Grosso + 6), c, p.Tam, p.Tam); d.DrawEllipse(null, new Pen(Tinta(p.Cor, 38), p.Grosso), c, p.Tam, p.Tam); double v = Math.Max(.4, Math.Min(99.9, Valor(p.Dado))); StreamGeometry g = new StreamGeometry();
                using (StreamGeometryContext x = g.Open()) { x.BeginFigure(Em(p.X, p.Y, p.Tam, 0), false, false); x.ArcTo(Em(p.X, p.Y, p.Tam, v * 3.6), new Size(p.Tam, p.Tam), 0, v > 50, SweepDirection.Clockwise, true, false); }
                Pen n = new Pen(Tinta(p.Cor, 255), p.Grosso); n.StartLineCap = n.EndLineCap = PenLineCap.Round; d.DrawGeometry(null, n, g); p.Area = new Rect(p.X - p.Tam, p.Y - p.Tam, 2 * p.Tam, 2 * p.Tam); return;
            }
            if (p.Tipo == "cometa")
            {
                if (foto) d.DrawEllipse(null, new Pen(Tinta("#000000", 130), p.Grosso + 4), new Point(p.X, p.Y), p.Tam, p.Tam); d.DrawEllipse(null, new Pen(Tinta(p.Cor, 26), p.Grosso * .5), new Point(p.X, p.Y), p.Tam, p.Tam); double a = p.Fase * 60 % 360, lado = p.Vel < 0 ? -1 : 1; const int N = 60;
                for (int i = 0; i < N; i++) { double t = (i + 1.0) / N, z = a - lado * (N - i) * 1.9; d.DrawLine(new Pen(Tinta(p.Cor, (byte)(250 * t * t)), p.Grosso * (.16 + .55 * t)), Em(p.X, p.Y, p.Tam, z), Em(p.X, p.Y, p.Tam, z + lado * 1.95)); }
                Point f = Em(p.X, p.Y, p.Tam, a); d.DrawEllipse(Tinta(p.Cor, 70), null, f, p.Grosso * 1.05, p.Grosso * 1.05); d.DrawEllipse(Tinta(p.Cor, 255), null, f, p.Grosso * .6, p.Grosso * .6); d.DrawEllipse(Tinta("#FFFFFF", 200), null, f, p.Grosso * .42, p.Grosso * .42); p.Area = new Rect(p.X - p.Tam, p.Y - p.Tam, 2 * p.Tam, 2 * p.Tam); return;
            }
            string s = Escrito(p, h); if (s.Length == 0) s = " "; FormattedText tx = F(s, p.Tam, p.Fina, Tinta(p.Cor, 255)); double w = tx.WidthIncludingTrailingWhitespace, alt = p.Tam * 1.02, topo = p.Y - alt / 2;
            if (p.Tipo == "numero" && p.Nome && p.Rotulo.Length > 0) { double tr = Math.Max(15, p.Tam * .3); FormattedText r = F(p.Rotulo, tr, false, Tinta(p.Cor, foto ? (byte)255 : (byte)165)); double hr = tr * 1.25; topo += hr / 2; Letras(d, r, new Point(p.X - r.Width / 2, topo - hr - tr * .12), tr); Letras(d, tx, new Point(p.X - w / 2, topo - p.Tam * .17), p.Tam); double m = Math.Max(w, r.Width); p.Area = new Rect(p.X - m / 2, topo - hr, m, alt + hr); }
            else { Letras(d, tx, new Point(p.X - w / 2, topo - p.Tam * .17), p.Tam); p.Area = new Rect(p.X - w / 2, topo, w, alt); }
        }
        static bool Coberto(List<Rect> l, double x, double y) { foreach (Rect r in l) if (x > r.X - 26 && x < r.Right + 26 && y > r.Y - 10 && y < r.Bottom + 10) return true; return false; }

        static double ajuste; static int parou; static bool foto;   // foto: ha uma imagem no fundo, e as pecas ganham contorno
        // letra com contorno escuro, para aparecer em cima de qualquer foto
        static void Letras(DrawingContext d, FormattedText t, Point p, double tam)
        {
            if (foto) { Pen c = new Pen(Tinta("#000000", 215), Math.Max(3, tam * .11)); c.LineJoin = PenLineJoin.Round; d.DrawGeometry(null, c, t.BuildGeometry(p)); }
            d.DrawText(t, p);
        }
        static string corFundo; static BitmapSource fundo;
        static BitmapSource Fundo(string cor)
        {
            if (fundo != null && corFundo == cor) return fundo; DrawingVisual v = new DrawingVisual(); using (DrawingContext d = v.RenderOpen())
            {
                d.DrawRectangle(Brushes.Black, null, new Rect(0, 0, L, L)); Color c = Cor(cor); RadialGradientBrush g = new RadialGradientBrush(); g.GradientOrigin = new Point(.32, .24); g.Center = new Point(.38, .32); g.RadiusX = g.RadiusY = .78; g.GradientStops.Add(new GradientStop(c, 0)); g.GradientStops.Add(new GradientStop(Color.FromRgb((byte)(c.R * .32), (byte)(c.G * .32), (byte)(c.B * .42)), .52)); g.GradientStops.Add(new GradientStop(Colors.Black, 1)); d.DrawEllipse(g, null, new Point(M, M), M, M);
            }
            RenderTargetBitmap b = new RenderTargetBitmap(L, L, 96, 96, PixelFormats.Pbgra32); b.Render(v); b.Freeze(); corFundo = cor; return fundo = b;
        }
        public static void Desenhar(RenderTargetBitmap b, Cena c, DateTime h, double passo)
        {
            DrawingVisual v = new DrawingVisual(); using (DrawingContext d = v.RenderOpen())
            {
                Filme f = filme; c.Fase += passo * c.Vel; Rect tudo = new Rect(0, 0, L, L);
                if (c.Arquivo.Length > 0 && f != null && f.De == c.Arquivo) { double t = f.Ate[f.Ate.Length - 1], k = c.Fase % t; int i = 0; while (i < f.Ate.Length - 1 && f.Ate[i] <= k) i++; 
                    // enquanto a pessoa ajusta, estica o que ja esta pronto; parou, refaz com a foto original, para nao perder nitidez
                    double cz = c.Zoom, cx = c.PX, cy = c.PY; double[] tem = Recorte(f.W, f.H, f.Zoom, f.PX, f.PY), quer = Recorte(f.W, f.H, cz, cx, cy); double e = L / quer[2]; d.DrawRectangle(Brushes.Black, null, tudo); d.PushClip(new RectangleGeometry(tudo)); d.DrawImage(f.Q[i], new Rect((tem[0] - quer[0]) * e, (tem[1] - quer[1]) * e, tem[2] * e, tem[2] * e)); d.Pop();
                    if (cz != f.Zoom || cx != f.PX || cy != f.PY) { double marca = cz * 1e6 + cx * 1e3 + cy; if (marca != ajuste) { ajuste = marca; parou = Environment.TickCount; } else if (pedindo == null && Environment.TickCount - parou > 300) Carregar(c.Arquivo, cz, cx, cy); }
                    if (c.Escuro > 0) d.DrawRectangle(Tinta("#000000", (byte)(255 * Math.Min(.9, c.Escuro))), null, tudo); foto = c.Contorno; }
                else { if (c.Arquivo.Length > 0 && pedindo != c.Arquivo && ruim != c.Arquivo) Carregar(c.Arquivo, c.Zoom, c.PX, c.PY); d.DrawImage(Fundo(c.Cor), tudo); foto = false; }
                Peca[] ps = c.Pecas; List<Rect> textos = new List<Rect>(); foreach (Peca p in ps) if (p.Solta && !p.Redonda) textos.Add(p.Area);
                foreach (Peca p in ps) { p.Fase += passo * p.Vel; Peca1(d, p, h, textos); }
            }
            b.Clear(); b.Render(v);
        }
        // a peca de cima que esta neste ponto. Anel e cometa so contam perto da linha.
        public static Peca Achar(double x, double y)
        {
            Peca[] ps = Atual.Pecas; for (int i = ps.Length - 1; i >= 0; i--) if (ps[i].Solta && !ps[i].Redonda) { Rect r = ps[i].Area; r.Inflate(6, 4); if (r.Contains(x, y)) return ps[i]; }
            for (int i = ps.Length - 1; i >= 0; i--) if (ps[i].Redonda && Math.Abs(Math.Sqrt((x - ps[i].X) * (x - ps[i].X) + (y - ps[i].Y) * (y - ps[i].Y)) - ps[i].Tam) < Math.Max(12, ps[i].Grosso)) return ps[i];
            for (int i = ps.Length - 1; i >= 0; i--) if (ps[i].Tipo == "ponteiros" && Math.Sqrt((x - ps[i].X) * (x - ps[i].X) + (y - ps[i].Y) * (y - ps[i].Y)) < ps[i].Tam * .3) return ps[i];   // pelo meio, onde os ponteiros se juntam
            return null;
        }

        // ---- laco: 25 quadros por segundo no visor; so a previa, 20
        // O Windows desligando ou reiniciando: sem isto, o processo morre no meio e o visor, que segue com energia, fica parado na ultima imagem.
        // Em C#, porque o aviso pode chegar em outra linha, onde bloco do PowerShell nao roda. SessionEnded, e nao SessionEnding: este ainda pode ser cancelado.
        static bool ouvindo; static volatile bool desligando;
        public static void Iniciar() { if (!ouvindo) { ouvindo = true; Microsoft.Win32.SystemEvents.SessionEnded += delegate { desligando = true; Parar(); }; } lock (Trava) { if (roda) return; roda = true; Conta = 0; fio = new Thread(Girando); fio.IsBackground = true; fio.SetApartmentState(ApartmentState.STA); fio.Start(); } }
        public static void Ligar(string p) { Erro = ""; soltar = false; porta = p; }
        public static void Desligar() { soltar = true; }
        public static void Parar() { Thread f; lock (Trava) { if (!roda) return; roda = false; f = fio; } if (f != null && f != Thread.CurrentThread) f.Join(4800); filme = null; Vista = null; }
        // a despedida: o logo, o nome e um convite discreto. O texto vem traduzido de quem chama.
        const string LogoCima = "M21.364 80.429 L33.450 20.000 L63.450 20.000 C68.380 20.000 73.056 21.013 77.186 22.975 C81.316 24.938 84.814 27.809 87.461 31.410 C90.109 35.011 91.850 39.265 92.577 43.909 L74.594 53.131 C74.702 50.333 74.126 47.681 72.913 45.391 C71.700 43.101 69.885 41.238 67.615 39.954 C65.345 38.669 62.685 38.000 59.850 38.000 L47.850 38.000 L41.421 70.143 Z", LogoBaixo = "M20.164 86.429 L44.400 74.000 L52.650 74.000 C55.451 74.000 58.345 73.346 61.100 72.091 C63.855 70.835 66.396 69.012 68.521 66.767 C70.646 64.522 72.295 61.918 73.339 59.160 L92.963 49.096 C92.931 56.071 90.754 63.292 86.708 69.852 C82.662 76.411 76.927 82.014 70.226 85.955 C63.524 89.897 56.156 92.000 49.050 92.000 L19.050 92.000 Z";
        public static void DesenharAdeus(RenderTargetBitmap b)
        {
            DrawingVisual v = new DrawingVisual(); using (DrawingContext d = v.RenderOpen())
            {
                d.DrawRectangle(Tinta("#0F172A", 255), null, new Rect(0, 0, L, L));
                d.PushTransform(new MatrixTransform(2.6, 0, 0, 2.6, M - 56 * 2.6, 170 - 56 * 2.6)); d.DrawGeometry(Tinta("#F4F8FA", 255), null, Geometry.Parse(LogoCima)); d.DrawGeometry(Tinta("#3FD6EC", 255), null, Geometry.Parse(LogoBaixo)); d.Pop();
                FormattedText n = F("Darzek", 54, false, Tinta("#F4F8FA", 255)); d.DrawText(n, new Point(M - n.Width / 2, 274));
                double t = 25; FormattedText e = F("\u2605 " + Despedida, t, false, Tinta("#3FD6EC", 255)); while (e.Width > 370 && t > 14) e = F("\u2605 " + Despedida, t -= 1, false, Tinta("#3FD6EC", 255));
                d.DrawText(e, new Point(M - e.Width / 2, 358));
            }
            b.Clear(); b.Render(v);
        }
        static byte[] Adeus(RenderTargetBitmap b) { DesenharAdeus(b); byte[] q = new byte[L * L * 4]; b.CopyPixels(q, L * 4, 0); return Virar(b, q); }
        // o visor e montado deitado: 270 graus e o em pe. De 90 em 90, so troca os pontos de lugar; fora disso, desenha girado.
        static RenderTargetBitmap torto;
        static byte[] Virar(RenderTargetBitmap b, byte[] q)
        {
            int a = ((Angulo % 360) + 360) % 360; if (a % 90 == 0) return Visor.Girar(q, a / 90 + 3);
            if (torto == null) torto = new RenderTargetBitmap(L, L, 96, 96, PixelFormats.Pbgra32); DrawingVisual v = new DrawingVisual(); RenderOptions.SetBitmapScalingMode(v, BitmapScalingMode.HighQuality);
            using (DrawingContext d = v.RenderOpen()) { d.DrawRectangle(Brushes.Black, null, new Rect(0, 0, L, L)); d.PushTransform(new RotateTransform(270 + a, M, M)); d.DrawImage(b, new Rect(0, 0, L, L)); }
            torto.Clear(); torto.Render(v); byte[] r = new byte[L * L * 4]; torto.CopyPixels(r, L * 4, 0); return r;
        }
        // Desenhar aqui faz o WPF criar uma janela escondida nesta linha. Se ela nao responde, o Windows espera 5 segundos ao desligar
        // e mata o programa antes de o aviso chegar a quem mostra a despedida: o visor ficava parado no ultimo quadro (31/12/2026).
        static void Responder() { System.Windows.Threading.Dispatcher.CurrentDispatcher.Invoke(System.Windows.Threading.DispatcherPriority.Background, new ThreadStart(delegate { })); }
        static void Girando()
        {
            RenderTargetBitmap b = new RenderTargetBitmap(L, L, 96, 96, PixelFormats.Pbgra32); byte[] antes = null; long n = 0, mandados = 0; bool ligou = false, escuro = false; torto = null; Stopwatch w = Stopwatch.StartNew(); double ultimo = 0, proximo = 0, olha = 0; timeBeginPeriod(1); Monitor.Iniciar();
            try
            {
                while (roda)
                {
                    Responder();
                    string pt = porta; if (pt != null) { porta = null; if (!Visor.Ligado && Visor.Ligar(pt)) { ligou = true; mandados = 0; Pausada = false; escuro = false; Visor.Brilho(Apagada ? 0 : Luz); } }
                    if (ligou && Visor.Erro != "") { Erro = Visor.Erro; ligou = false; }
                    if (ligou && soltar) { Visor.Desligar(Adeus(b)); ligou = false; }
                    double t = w.Elapsed.TotalSeconds; Suavizar(); Desenhar(b, Atual, DateTime.Now, Math.Min(.2, t - ultimo)); ultimo = t;
                    byte[] q = new byte[L * L * 4]; b.CopyPixels(q, L * 4, 0); if (antes != null) Peso += (Visor.Diferenca(antes, q).Length / 1024.0 - Peso) * .04; antes = q; Vista = q; Conta = (int)++n;
                    if (ligou && escuro != Apagada) { escuro = Apagada; Visor.Brilho(escuro ? 0 : Luz); Visor.Mostrar(escuro ? new byte[L * L * 4] : Virar(b, q)); mandados++; }   // apagada: luz no zero e tela preta, sem enviar mais nada
                    if (ligou && (escuro || Pausada)) { Thread.Sleep(20); if (t > olha) { olha = t + 2; if (OutroPrograma()) { Visor.Desligar(null); ligou = false; Erro = "outro"; } } }
                    else if (ligou)
                    {
                        Visor.Mostrar(Virar(b, q)); mandados++; double ini = w.Elapsed.TotalSeconds; while (Visor.Ligado && Visor.Vistos < mandados - 1 && w.Elapsed.TotalSeconds - ini < 2) Thread.Sleep(1);   // desenha o proximo enquanto o anterior viaja
                        if (t > olha) { olha = t + 2; if (OutroPrograma()) { Visor.Desligar(null); ligou = false; Erro = "outro"; } }
                    }
                    proximo += ligou ? 1 / 25.0 : 1 / 20.0; double falta = proximo - w.Elapsed.TotalSeconds; if (falta < -.2) proximo = w.Elapsed.TotalSeconds; else if (falta > .001) Thread.Sleep((int)(falta * 1000));
                }
            }
            catch (Exception e) { Erro = e.Message; }
            finally { if (ligou) Visor.Desligar(Adeus(b), desligando); timeEndPeriod(1); roda = false; }
        }
        // o programa da fabricante precisa da mesma porta: quando ele abre, este solta
        static bool OutroPrograma() { bool tem = false; foreach (Process p in Process.GetProcesses()) { if (p.ProcessName.Equals("PCYES", StringComparison.OrdinalIgnoreCase)) tem = true; p.Dispose(); } return tem; }
    }
}
