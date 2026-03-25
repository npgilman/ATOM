using ATOM.ViewModels;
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
    /// Interaction logic for SingularReportPage.xaml
    /// </summary>
    public partial class SingularReportPage : Window
    {
        public SingularReportPage(string reportName)
        {
            InitializeComponent();
            DataContext = new SingularReportHistoryViewModel(reportName, this);
        }

        private void BackClicked(object sender, RoutedEventArgs e)
        {
            ReportHistory reportHistory = new ReportHistory();
            reportHistory.Show();
            this.Close();
        }
    }
}
