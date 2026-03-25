using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using ATOM.DataStructures;
using ATOM.ViewModels;

namespace ATOM.Views.HomePage
{
    public partial class TestTabs : UserControl
    {
        public TestTabsViewModel ViewModel { get; }

        public TestTabs()
        {
            InitializeComponent();
            ViewModel = new TestTabsViewModel();
            DataContext = ViewModel;
            Debug.WriteLine($"test tabs using default constructor omg terrible");
        }
        public TestTabs(TestTabsViewModel viewModel)
        {
            InitializeComponent();
            ViewModel = viewModel;
            DataContext = ViewModel;
            Debug.WriteLine($"Test tabs using correct viewmodel YAYYYYY {viewModel.ViewModelName}");
        }

        private void OnRightClick(object sender, MouseButtonEventArgs e)
        {
            var contextMenu = new ContextMenu
            {
                DataContext = this.DataContext // Set the ViewModel as the DataContext
            };

            // Create a MenuItem that binds to the RenameTabCommand in the DataContext
            var renameMenuItem = new MenuItem
            {
                Header = "Rename",
                Command = ((TestTabsViewModel)this.DataContext).RenameTabCommand, // Explicitly bind the command here
                CommandParameter = ((Button)sender).DataContext
            };

            contextMenu.Items.Add(renameMenuItem);

            // Open the context menu at the position of the mouse pointer
            contextMenu.PlacementTarget = sender as UIElement; // Set the target to the clicked button/tab
            contextMenu.IsOpen = true; // Display the context menu
        }
    }
}