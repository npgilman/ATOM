using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Data;
using System.Windows.Documents;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Navigation;
using System.Windows.Shapes;

namespace ATOM.Views.ReportGeneration
{
    /// <summary>
    /// Interaction logic for ReportHistory.xaml
    /// </summary>
    public partial class ReportHistory : Window
    {
        public ReportHistory()
        {
            InitializeComponent();
        }

        internal void NavigateToReportHistory(string reportName)
        {
            // Open the report details window
            var reportWindow = new SingularReportPage(reportName);
            reportWindow.Show();
            this.Close();
        }

        private void BackToHome(object sender, RoutedEventArgs e)
        {
            ATOM.HomePage homepage = new ATOM.HomePage();
            homepage.Show();
            this.Close();
        }
    }
}
