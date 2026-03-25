using System;
using System.Collections.Generic;
using System.Diagnostics;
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
using ATOM.ViewModels;

namespace ATOM.Views.HomePage
{
    /// <summary>
    /// Interaction logic for ListOfTests.xaml
    /// </summary>
    public partial class ListOfTests : UserControl
    {
        public TestTabsViewModel ViewModel { get; }
        public ListOfTests()  // Ensure the constructor is public
        {
            InitializeComponent();
            ViewModel = new TestTabsViewModel(); 
            DataContext = ViewModel;
            Debug.WriteLine($"list of tests using default constructor omg terrible");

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

        // Constructor that accepts the ViewModel
        public ListOfTests(TestTabsViewModel viewModel)
        {
            InitializeComponent();
            ViewModel = viewModel;
            DataContext = ViewModel; // Set the DataContext for binding
            Debug.WriteLine($"List of tests using correct viewmodel YAYYYYY {viewModel.ViewModelName}");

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
    }
}