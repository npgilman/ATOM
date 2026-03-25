using System.IO;
using System.Windows;
using System.Windows.Controls;

using ATOM.ViewModels;
using ATOM.Framework;
using ATOM.Configuration;

namespace ATOM.Views.HomePage
{
    /// <summary>
    /// Interaction logic for TestResultOverview.xaml
    /// </summary>
    public partial class TestResultOverview : UserControl
    {
        public TestResultOverview()
        {
            InitializeComponent();

            // Set DataContext to ViewModel
            var viewModel = new TestResultTabViewModel();
            DataContext = viewModel;
        }

        private void ViewReports(object sender, RoutedEventArgs e)
        {
            var mainWindow = Window.GetWindow(this) as ATOM.HomePage;
            mainWindow?.NavigateToReportHistory();
        }

        // button shouldnt be clickable if there are no testresults in the system
        private void ExportReport(object sender, RoutedEventArgs e)
        {
            ReportGenerator.Instance.Render("TestResults.xml");
            MessageBox.Show($"Exported to {ConfigurationManagement.Config().ReportDirectory}\\TestResults.xml", 
                "Rendered Report",
                MessageBoxButton.OK,
                MessageBoxImage.Information);
        }
    }
}
