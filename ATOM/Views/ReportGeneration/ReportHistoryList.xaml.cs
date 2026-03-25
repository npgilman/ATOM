using ATOM.Configuration;
using ATOM.Framework;
using ATOM.ViewModels;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;

namespace ATOM.Views.ReportGeneration
{
    /// <summary>
    /// Interaction logic for ReportHistoryList.xaml
    /// </summary>
    public partial class ReportHistoryList : UserControl
    {
        public ReportHistoryList()
        {
            InitializeComponent();
            // Set DataContext to ViewModel
            var viewModel = new ReportHistoryViewModel();
            DataContext = viewModel;
        }

        private void Expander_Expanded(object sender, RoutedEventArgs e)
        {
            if (sender is Expander expander && expander.DataContext is ReportViewModel report)
            {
                var mainWindow = Window.GetWindow(this) as ReportHistory;
                mainWindow?.NavigateToReportHistory(report.ReportID.ToString());
            }
        }

        private void TextBlock_Click(object sender, MouseButtonEventArgs e)
        {
            // Toggle the IsChecked property of the CheckBox
            selectAllCheckBox.IsChecked = !(selectAllCheckBox.IsChecked ?? false);
        }
        
        private void ExportReports(object sender, RoutedEventArgs e)
        {
            var viewModel = (ReportHistoryViewModel)DataContext;
            string reportDir = ConfigurationManagement.Config().ReportDirectory;

            foreach (ReportViewModel r in viewModel.Reports.Where(r => r.IsSelected))
            {
                if (!File.Exists(reportDir + "/" + r.ReportID.ToString() + ".xml"))
                {
                    string errMsg = "Report with ID " + r.ReportID.ToString() + "not found at " + reportDir + "/" + r.ReportID.ToString() + ".xml";
                    throw new FileNotFoundException(errMsg);
                }
                ReportGenerator.Instance.Render(r.ReportID.ToString() + ".xml");
            }
            MessageBox.Show($"Exported to {ConfigurationManagement.Config().ReportDirectory}",
                "Rendered Report",
                MessageBoxButton.OK,
                MessageBoxImage.Information);

        }
    }
}
