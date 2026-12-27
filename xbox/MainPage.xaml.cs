using System;
using Microsoft.Web.WebView2.Core;
using Windows.ApplicationModel;
using Windows.UI.Core;
using Windows.UI.Xaml;
using Windows.UI.Xaml.Controls;

namespace DrownedShrine
{
    public sealed partial class MainPage : Page
    {
        public MainPage()
        {
            InitializeComponent();
            // B must reach the game as "dodge" rather than closing the app.
            SystemNavigationManager.GetForCurrentView().BackRequested += (s, e) => e.Handled = true;
            Loaded += Start;
        }

        private async void Start(object sender, RoutedEventArgs args)
        {
            try
            {
                await View.EnsureCoreWebView2Async();
                var core = View.CoreWebView2;
                core.Settings.AreDefaultContextMenusEnabled = false;
                core.Settings.IsStatusBarEnabled = false;
                core.SetVirtualHostNameToFolderMapping("game.drownedshrine", Package.Current.InstalledLocation.Path + "\\web", CoreWebView2HostResourceAccessKind.Allow);
                core.ProcessFailed += (s, e) => Show("The game stopped: " + e.ProcessFailedKind);
                core.NavigationCompleted += (s, e) => { if (!e.IsSuccess) Show("The game could not load: " + e.WebErrorStatus); };
                core.Navigate("https://game.drownedshrine/index.html");
                View.Focus(FocusState.Programmatic);
            }
            catch (Exception ex) { Show("The game could not start: " + ex.Message); }
        }

        private void Show(string text) { Problem.Text = text; Problem.Visibility = Visibility.Visible; View.Visibility = Visibility.Collapsed; }
    }
}
