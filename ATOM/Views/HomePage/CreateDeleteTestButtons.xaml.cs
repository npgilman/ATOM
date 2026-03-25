using System;
using System.Collections.Generic;
using System.Linq;
using System.Diagnostics;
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
using ATOM.Framework;
using ATOM.ViewModels;
using ATOM.Views.CreatePages;
using ATOM.Configuration;

namespace ATOM.Views.HomePage
{
    /// <summary>
    /// Interaction logic for CreateDeleteTestButtons.xaml
    /// </summary>
    public partial class CreateDeleteTestButtons : UserControl
    {
        public TestTabsViewModel ViewModel {get;}
        public CreateDeleteTestButtons()
        {
            InitializeComponent();
            ViewModel = new TestTabsViewModel();
            DataContext = ViewModel;
            Debug.WriteLine($"CreateDeleteButtons using default constructor omg terrible");
        }
        public CreateDeleteTestButtons(TestTabsViewModel viewModel)
        {
            InitializeComponent();
            ViewModel = viewModel;
            DataContext = ViewModel;
            //Allows ViewModel (TestTabsViewModel) to close the home window when opening test editor.
            ViewModel.CloseWindowAction = () => Window.GetWindow(this)?.Close();
            Debug.WriteLine($"CreateDeleteButtons using correct viewmodel yayyyyy {viewModel.ViewModelName}");
        }

        private void TextBlock_Click(object sender, MouseButtonEventArgs e)
        {
            // Toggle the IsChecked property of the CheckBox
            selectAllCheckBox.IsChecked = !(selectAllCheckBox.IsChecked ?? false);
        }

        private void CreateClick(object sender, RoutedEventArgs e)
        {
            //maybe?
            TestManager.Instance.InitTestCase();
            //no file path to create new test.
            CreatePage createpage = new CreatePage(ViewModel);
            createpage.Show();
            // Close the parent window
            Window.GetWindow(this)?.Close();
        }
    }
}
