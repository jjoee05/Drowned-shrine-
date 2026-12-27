using System;
using System.Threading.Tasks;
using Microsoft.UI.Xaml.Controls;
using Microsoft.Web.WebView2.Core;
using Windows.ApplicationModel;
using Windows.UI.Core;
using Windows.UI.Xaml;
using Windows.UI.Xaml.Controls;

namespace DrownedShrine
{
    // Starts the game one step at a time and says which step it is on, so a photograph of the television is a full report.
    public sealed partial class MainPage : Page
    {
        public static MainPage Current;
        private readonly DateTime began = DateTime.Now;
        private readonly DispatcherTimer clock = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
        private string step = "Starting";
        private bool playing, failed;
        private WebView2 view;

        public MainPage()
        {
            InitializeComponent();
            Current = this;
            // B must reach the game as "dodge" rather than closing the app.
            SystemNavigationManager.GetForCurrentView().BackRequested += (s, e) => e.Handled = true;
            clock.Tick += (s, e) => { if (!playing && !failed) Step.Text = step + "   " + (int)(DateTime.Now - began).TotalSeconds + " s"; };
            clock.Start();
            Loaded += Start;
        }

        private void Say(string text) { step = text; if (!failed) Step.Text = text; }
        private void Note(string text) { Log.Text = (Log.Text + "\n" + text).Trim(); }

        public void Fail(string text)
        {
            failed = true; Cover.Visibility = Visibility.Visible;
            Step.Text = "Stopped at: " + step + ". Please photograph this."; Note(text);
        }

        private async void Start(object sender, RoutedEventArgs args)
        {
            Loaded -= Start;
            try
            {
                var v = Package.Current.Id.Version; Note("build " + v.Build);
                Say("1 of 5  Drawing the first picture"); await Task.Delay(400);

                Say("2 of 5  Loading controls");
                Application.Current.Resources.MergedDictionaries.Add(new XamlControlsResources()); await Task.Delay(50);

                Say("3 of 5  Finding the engine");
                try { Note("engine " + CoreWebView2Environment.GetAvailableBrowserVersionString()); }
                catch (Exception ex) { Note("engine version unknown: " + ex.Message); }

                Say("4 of 5  Starting the engine");
                // Sound may start from a controller press, and the console's graphics chip is always used.
                Environment.SetEnvironmentVariable("WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS", "--autoplay-policy=no-user-gesture-required --ignore-gpu-blocklist");
                view = new WebView2 { HorizontalAlignment = HorizontalAlignment.Stretch, VerticalAlignment = VerticalAlignment.Stretch };
                Root.Children.Insert(0, view);
                var ready = view.EnsureCoreWebView2Async().AsTask();
                if (await Task.WhenAny(ready, Task.Delay(45000)) != ready) { Fail("The engine did not answer within 45 seconds."); return; }
                await ready;

                Say("5 of 5  Loading the game");
                var core = view.CoreWebView2;
                core.Settings.AreDefaultContextMenusEnabled = false;
                core.Settings.IsStatusBarEnabled = false;
                core.ProcessFailed += (s, e) => Fail("The engine stopped: " + e.ProcessFailedKind);
                core.NavigationCompleted += (s, e) => { if (e.IsSuccess) Note("page opened"); else Fail("The page could not open: " + e.WebErrorStatus); };
                core.WebMessageReceived += (s, e) =>
                {
                    var m = e.TryGetWebMessageAsString();
                    if (m == "ready") { playing = true; if (!failed) Cover.Visibility = Visibility.Collapsed; view.Focus(FocusState.Programmatic); }
                    else if (m.StartsWith("step ")) Say("5 of 5  " + m.Substring(5));
                    else if (!playing) Fail(m);
                };
                core.SetVirtualHostNameToFolderMapping("game.drownedshrine", Package.Current.InstalledLocation.Path + "\\web", CoreWebView2HostResourceAccessKind.Allow);
                core.Navigate("https://game.drownedshrine/index.html");
                view.Focus(FocusState.Programmatic);
            }
            catch (Exception ex) { Fail(ex.GetType().Name + ": " + ex.Message); }
        }
    }
}
