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
using System.Windows.Shapes;
using ATOM;
using ATOM.Framework;
using ATOM.DataStructures;
using ATOM.ViewModels;

namespace ATOM.Views.CreatePages
{
    /// <summary>
    /// Interaction logic for CreatePage.xaml
    /// </summary>
    public partial class CreatePage : Window
    {
        public TestTabsViewModel ViewModel { get; }

        private CreateMenu _menu;
        public CreatePage()
        {
            InitializeComponent();
        }

        public CreatePage(TestTabsViewModel viewModel)
        {
            InitializeComponent();
            ViewModel = viewModel;
            _menu = new CreateMenu();
            Grid.SetRow(_menu, 3);
            ((Grid)this.FindName("CreatePageGrid")).Children.Add(_menu);
        }

        private void CreateConfirm(object sender, RoutedEventArgs e)
        {
            TestManager.Instance.AddVersionNumber(1);
            _menu.AddSteps();
            TestCase NewTest = TestManager.Instance.BuildTestCase(ViewModel.ActiveTab.Name);
            NewTest.subFolderName = ViewModel.ActiveTab.Name;
            ViewModel.AddTest(NewTest);
            ATOM.HomePage homePage = new ATOM.HomePage(ViewModel);
            homePage.ViewModel._homepageWindow = homePage;
            homePage.Show();
            this.Close();
        }

        private void CancelConfirm(object sender, RoutedEventArgs e)
        {
            ATOM.HomePage homePage = new ATOM.HomePage(ViewModel);
            homePage.ViewModel._homepageWindow = homePage;
            homePage.Show();
            this.Close();
        }

        private void TestNameTB_TextChanged(object sender, TextChangedEventArgs e)
        {
            String testName = TestNameTB.Text;
            //keep here for now
            //save data to TestCase
            TestManager.Instance.AddName(testName);
        }

        private void Description_TextChanged(object sender, TextChangedEventArgs e)
        {
            String testDescription = DescriptionTB.Text;
            TestManager.Instance.AddDescription(testDescription);
        }

        //private void VersionTB_TextChanged(object sender, TextChangedEventArgs e)
        //{

        //    ushort.TryParse(VersionTB.Text, out ushort VersionNumber);
        //    // Later need to test for outlier cases like if the number is too large or not a number.

        //    //save data to TestCase
        //    TestManager.Instance.AddVersionNumber(VersionNumber);
        //}
    }
}
