using System;
using Windows.ApplicationModel.Activation;
using Windows.UI.ViewManagement;
using Windows.UI.Xaml;
using Windows.UI.Xaml.Controls;

namespace DrownedShrine
{
    sealed partial class App : Application
    {
        public App()
        {
            InitializeComponent();
            RequiresPointerMode = ApplicationRequiresPointerMode.WhenRequested; // no cursor unless something asks for one, and nothing does
            // Any fault is written on the television instead of leaving the logo up for ever.
            UnhandledException += (s, e) => { e.Handled = true; MainPage.Current?.Fail("Fault: " + e.Message); };
        }

        protected override void OnLaunched(LaunchActivatedEventArgs e)
        {
            try { ApplicationView.GetForCurrentView().SetDesiredBoundsMode(ApplicationViewBoundsMode.UseCoreWindow); } catch { }
            try { ApplicationViewScaling.TrySetDisableLayoutScaling(true); } catch { }
            if (!(Window.Current.Content is Frame frame)) { frame = new Frame(); Window.Current.Content = frame; }
            if (frame.Content == null) frame.Navigate(typeof(MainPage));
            Window.Current.Activate();
        }
    }
}
