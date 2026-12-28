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
        private int tries;
        private bool opened;
        private readonly Pads pads = new Pads();
        private static void Swallow(object sender, Windows.UI.Xaml.Input.KeyRoutedEventArgs e) { int k = (int)e.Key; if (k >= 195 && k <= 218) e.Handled = true; }
        private WebView2 view;

        public MainPage()
        {
            InitializeComponent();
            Current = this;
            // B must reach the game as "dodge" rather than closing the app.
            SystemNavigationManager.GetForCurrentView().BackRequested += (s, e) => e.Handled = true;
            clock.Tick += (s, e) => { if (!playing && !failed) Step.Text = step + "   " + (int)(DateTime.Now - began).TotalSeconds + " s"; };
            clock.Start();
            // Every controller key stops here. The game gets its input from Pads instead.
            AddHandler(PreviewKeyDownEvent, new Windows.UI.Xaml.Input.KeyEventHandler(Swallow), true);
            AddHandler(PreviewKeyUpEvent, new Windows.UI.Xaml.Input.KeyEventHandler(Swallow), true);
            Window.Current.CoreWindow.PointerCursor = null;
            Windows.UI.Xaml.Media.CompositionTarget.Rendering += (s, e) => { var c = view?.CoreWebView2; if (c == null || !opened) return; var t = pads.Read(); if (t != null) c.PostWebMessageAsString(t); };
            Loaded += Start;
        }

        private void Say(string text) { step = text; if (!failed) Step.Text = text; }
        private void Note(string text) { Log.Text = (Log.Text + "\n" + text).Trim(); }

        public void Fail(string text)
        {
            failed = true; Cover.Visibility = Visibility.Visible;
            Step.Text = "Stopped at: " + step + ". Please photograph this."; Note(text);
        }

        // Where the engine might live, for the photograph.
        private static string Look()
        {
            var r = "";
            foreach (var d in new[] { @"C:\Program Files (x86)\Microsoft\EdgeWebView\Application", @"C:\Program Files\Microsoft\EdgeWebView\Application", @"C:\Windows\System32\Microsoft-Edge-WebView", @"C:\Program Files (x86)\Microsoft\Edge\Application" })
            {
                try { r += (System.IO.Directory.Exists(d) ? "yes " + string.Join(",", System.IO.Directory.GetDirectories(d)).Replace(d, "") : "no") + " | "; } catch (Exception e) { r += e.GetType().Name + " | "; }
            }
            return "looked: " + r;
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
                ulong mb = Windows.System.MemoryManager.AppMemoryUsageLimit / 1048576;
                ulong os = ulong.Parse(Windows.System.Profile.AnalyticsInfo.VersionInfo.DeviceFamilyVersion);
                Note((mb > 2000 ? "type Game, " : "type App, ") + mb + " MB.  system " + ((os >> 16) & 0xFFFF) + "." + (os & 0xFFFF));
                try { Note("engine " + CoreWebView2Environment.GetAvailableBrowserVersionString()); }
                catch (Exception ex) { Note("engine not listed: 0x" + ex.HResult.ToString("X8")); Note(Look()); }

                Say("4 of 5  Starting the engine");
                // Sound may start from a controller press, and the console's graphics chip is always used.
                Environment.SetEnvironmentVariable("WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS", "--autoplay-policy=no-user-gesture-required --ignore-gpu-blocklist --disable-gpu-watchdog --disable-gpu-process-crash-limit --disable-features=GpuWatchdog");
                view = new WebView2 { HorizontalAlignment = HorizontalAlignment.Stretch, VerticalAlignment = VerticalAlignment.Stretch };
                Exception why = null;
                view.CoreWebView2Initialized += (s, e) => { if (e.Exception != null) why = e.Exception; };
                Root.Children.Insert(0, view);
                var ready = view.EnsureCoreWebView2Async().AsTask();
                if (await Task.WhenAny(ready, Task.Delay(45000)) != ready) { Fail("The engine did not answer within 45 seconds."); return; }
                await ready;
                if (view.CoreWebView2 == null) { Fail("The engine is missing or refused to start: " + (why == null ? "no reason given" : "0x" + why.HResult.ToString("X8") + " " + why.Message)); return; }

                Say("5 of 5  Loading the game");
                var core = view.CoreWebView2;
                core.Settings.AreDefaultContextMenusEnabled = false;
                core.Settings.IsStatusBarEnabled = false;
                core.Settings.IsZoomControlEnabled = false;
                core.Settings.IsPinchZoomEnabled = false;
                core.Settings.IsSwipeNavigationEnabled = false;
                core.Settings.AreBrowserAcceleratorKeysEnabled = false;
                // The graphics part may give up on a long first build. What it finished is kept on the console, so trying again gets further each time.
                core.ProcessFailed += (s, e) =>
                {
                    if (e.ProcessFailedKind == CoreWebView2ProcessFailedKind.GpuProcessExited && !playing && tries < 4)
                    {
                        tries++; Note("graphics restarted at " + (int)(DateTime.Now - began).TotalSeconds + " s, during: " + step.Replace("5 of 5  ", "") + " (" + e.Reason + ", " + e.ExitCode + ")"); core.Navigate("https://game.drownedshrine/index.html?safe=1"); return;
                    }
                    if (e.ProcessFailedKind == CoreWebView2ProcessFailedKind.GpuProcessExited && playing) { playing = false; Cover.Visibility = Visibility.Visible; Note("graphics restarted while playing (" + e.Reason + ")"); core.Navigate("https://game.drownedshrine/index.html?safe=1"); return; }
                    Fail("The engine stopped: " + e.ProcessFailedKind + " " + e.Reason + " " + e.ExitCode);
                };
                core.NavigationCompleted += (s, e) => { if (e.IsSuccess) { opened = true; Note("page opened"); } else Fail("The page could not open: " + e.WebErrorStatus); };
                core.WebMessageReceived += (s, e) =>
                {
                    var m = e.TryGetWebMessageAsString();
                    if (m == "ready") { playing = true; if (!failed) Cover.Visibility = Visibility.Collapsed; Hold.Focus(FocusState.Programmatic); }
                    else if (m.StartsWith("rumble ")) { var q = m.Split(' '); pads.Rumble(int.Parse(q[1]), double.Parse(q[2], System.Globalization.CultureInfo.InvariantCulture), double.Parse(q[3], System.Globalization.CultureInfo.InvariantCulture)); }
                    else if (m.StartsWith("save ")) Keep(m.Substring(5));
                    else if (m.StartsWith("step ")) Say("5 of 5  " + m.Substring(5));
                    else if (!playing) Fail(m);
                };
                core.SetVirtualHostNameToFolderMapping("game.drownedshrine", Package.Current.InstalledLocation.Path + "\\web", CoreWebView2HostResourceAccessKind.Allow);
                var kept = Kept(); if (kept != null) await core.AddScriptToExecuteOnDocumentCreatedAsync("window.__saved=" + Windows.Data.Json.JsonValue.CreateStringValue(kept).Stringify());
                core.Navigate("https://game.drownedshrine/index.html");
                Hold.Focus(FocusState.Programmatic);
            }
            catch (Exception ex) { Fail(ex.GetType().Name + ": " + ex.Message); }
        }

        // The save is a plain file in the app's own folder on the console. Installing a newer build keeps it, removing the app deletes it.
        static string Slot(string name) => System.IO.Path.Combine(Windows.Storage.ApplicationData.Current.LocalFolder.Path, name);
        static void Keep(string text)
        {
            try
            {
                System.IO.File.WriteAllText(Slot("save.new"), text);
                if (Whole("save.json") != null) System.IO.File.Copy(Slot("save.json"), Slot("save.bak"), true);
                System.IO.File.Copy(Slot("save.new"), Slot("save.json"), true);
            }
            catch (Exception) { } // the page keeps its own copy as well
        }
        static string Whole(string name) { try { var t = System.IO.File.ReadAllText(Slot(name)).Trim(); return t.StartsWith("{") && t.EndsWith("}") ? t : null; } catch (Exception) { return null; } }
        static string Kept() => Whole("save.json") ?? Whole("save.bak");
    }
}
