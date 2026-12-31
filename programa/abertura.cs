// Tela de abertura em uma linha de execucao so dela: a animacao continua enquanto o programa carrega.
using System;
using System.IO;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Media.Imaging;
using System.Windows.Threading;

namespace Tuner
{
    public static class Abertura
    {
        static Window janela;
        public static bool Aberta { get { return janela != null; } }

        public static void Mostrar(string xaml, byte[] logo)
        {
            ManualResetEvent pronta = new ManualResetEvent(false);
            Thread t = new Thread(delegate()
            {
                try
                {
                    if (!SystemParameters.ClientAreaAnimation) xaml = System.Text.RegularExpressions.Regex.Replace(xaml, "(?s)<Border\\.Triggers>.*?</Border\\.Triggers>", "");
                    Window w = (Window)XamlReader.Parse(xaml); BitmapFrame maior = null;
                    foreach (BitmapFrame f in BitmapDecoder.Create(new MemoryStream(logo), BitmapCreateOptions.None, BitmapCacheOption.OnLoad).Frames) if (maior == null || f.PixelWidth > maior.PixelWidth) maior = f;
                    ((Image)w.FindName("Logo")).Source = maior; w.Show(); janela = w; pronta.Set(); Dispatcher.Run();
                }
                catch (Exception) { }   // sem tela de abertura, o programa abre do mesmo jeito
                finally { janela = null; pronta.Set(); }
            });
            t.SetApartmentState(ApartmentState.STA); t.IsBackground = true; t.Start(); pronta.WaitOne(4000);
        }
        // os textos chegam depois, quando o idioma ja foi lido
        public static void Textos(string abrindo, string calma)
        {
            Window w = janela; if (w == null) return;
            w.Dispatcher.BeginInvoke(new Action(delegate { ((TextBlock)w.FindName("TxAbrindo")).Text = abrindo; ((TextBlock)w.FindName("TxCalma")).Text = calma; }));
        }
        public static void Fechar()
        {
            Window w = janela; if (w == null) return; janela = null;
            w.Dispatcher.BeginInvoke(new Action(delegate { w.Close(); w.Dispatcher.InvokeShutdown(); }));
        }
    }
}
