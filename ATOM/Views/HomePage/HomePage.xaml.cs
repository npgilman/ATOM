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
using ATOM.Framework;
using ATOM.Views.CreatePages;
using ATOM.ViewModels;
using ATOM.Views.HomePage;
using ATOM.Views.ReportGeneration;
using ATOM.Configuration;

namespace ATOM
{
    /// <summary>
    /// Interaction logic for HomePage.xaml
    /// </summary>
    public partial class HomePage : Window
    {
        public TestTabsViewModel ViewModel { get; }

        public HomePage()
        {
            InitializeComponent();
            ViewModel = new TestTabsViewModel(this);  // Create an instance of the ViewModel

            // Create and configure TestTabs control
            TestTabs testTabs = new TestTabs(ViewModel);
            DataContext = ViewModel;
            TestTabsControl.Content = testTabs;  // Set TestTabs control in XAML via code-behind

            // Create and configure ListOfTests control
            ListOfTests listOfTests = new ListOfTests(ViewModel);
            ListOfTestsControl.Content = listOfTests;  // Set ListOfTests control in XAML via code-behind

            CreateDeleteTestButtons  createDeleteButtons = new CreateDeleteTestButtons(ViewModel);
            CreateDeleteTestControl.Content = createDeleteButtons;

            TestControlButtons testControlButtons = new TestControlButtons(ViewModel);
            TestControlButtons.Content = testControlButtons;

            // Add KeyBinding when DataContext is available
            this.Loaded += (s, e) =>
            {
                if (this.DataContext is TestTabsViewModel _viewModel)
                {
                    KeyBinding copyKeyBinding = new KeyBinding(_viewModel.CopyTestsCommand, Key.C, ModifierKeys.Control);
                    this.InputBindings.Add(copyKeyBinding);
                    KeyBinding pasteKeyBinding = new KeyBinding(_viewModel.PasteTestsCommand, Key.V, ModifierKeys.Control);
                    this.InputBindings.Add(pasteKeyBinding);
                }
            };
        }
        public HomePage(TestTabsViewModel viewModel)
        {
            InitializeComponent();
            ViewModel = viewModel;
            // Create and configure TestTabs control
            TestTabs testTabs = new TestTabs(ViewModel);
            DataContext = ViewModel;
            TestTabsControl.Content = testTabs;  // Set TestTabs control in XAML via code-behind

            // Create and configure ListOfTests control
            ListOfTests listOfTests = new ListOfTests(ViewModel);
            ListOfTestsControl.Content = listOfTests;  // Set ListOfTests control in XAML via code-behind

            CreateDeleteTestButtons createDeleteButtons = new CreateDeleteTestButtons(ViewModel);
            CreateDeleteTestControl.Content = createDeleteButtons;

            TestControlButtons testControlButtons = new TestControlButtons(ViewModel);
            TestControlButtons.Content = testControlButtons;

            // Add KeyBinding when DataContext is available
            this.Loaded += (s, e) =>
            {
                if (this.DataContext is TestTabsViewModel _viewModel)
                {
                    KeyBinding copyKeyBinding = new KeyBinding(_viewModel.CopyTestsCommand, Key.C, ModifierKeys.Control);
                    this.InputBindings.Add(copyKeyBinding);
                    KeyBinding pasteKeyBinding = new KeyBinding(_viewModel.PasteTestsCommand, Key.V, ModifierKeys.Control);
                    this.InputBindings.Add(pasteKeyBinding);
                }
            };
        }

        public void NavigateToReportHistory()
        {
            ReportHistory reportHistory = new ReportHistory();
            reportHistory.Show();
            this.Close();
        }
    }
}
