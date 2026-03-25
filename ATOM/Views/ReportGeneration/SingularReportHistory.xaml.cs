using System.IO;
using System.Windows;
using System.Windows.Controls;

using ATOM.Configuration;
using ATOM.Framework;
using ATOM.ViewModels;

namespace ATOM.Views.ReportGeneration
{
    /// <summary>
    /// Interaction logic for SingularReportHistory.xaml
    /// </summary>
    public partial class SingularReportHistory : UserControl
    {
        public SingularReportHistory()
        {
            InitializeComponent();
        }

        private void ExportReport(object sender, RoutedEventArgs e)
        {
            SingularReportHistoryViewModel viewModel = (SingularReportHistoryViewModel) DataContext;
            ReportGenerator.Instance.Render(viewModel.ReportName);
            MessageBox.Show($"Exported to {ConfigurationManagement.Config().ReportDirectory}\\{viewModel.ReportName}",
                "Rendered Report",
                MessageBoxButton.OK,
                MessageBoxImage.Information);
        }
    }
}
