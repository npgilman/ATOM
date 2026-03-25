using System;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using ATOM.Configuration;
using ATOM.Framework;
using ATOM.ViewModels;

namespace ATOM.Views.HomePage
{
    /// <summary>
    /// Interaction logic for TestControlButtons.xaml
    /// </summary>
    public partial class TestControlButtons : UserControl
    {
        TestTabsViewModel ViewModel { get; }
        public TestControlButtons()
        {
            InitializeComponent();
            TestTabsViewModel viewModel = new TestTabsViewModel();
            ViewModel = viewModel;
        }

        public TestControlButtons(TestTabsViewModel viewModel)
        {
            InitializeComponent();
            ViewModel = viewModel;
        }

        private void PlayPauseClick(object sender, RoutedEventArgs e)
        {
            if (Executor.Instance.state == Executor.ExecutorState.Ready)
            {

                // pass string array to run tests
                string testCaseDirectory = ConfigurationManagement.Config().TestCaseDirectory;
                string[] testPaths = ViewModel.Tabs
                .SelectMany(tab => tab.SelectedTests) // Flatten all SelectedTests from all tabs
                .Select(test => testCaseDirectory + "/" + test.subFolderName + "/" + test.TestMetadata.FileName)
                .ToArray();
                PlayPause.Content = "⏸";
                Executor.Instance.RunTests(testPaths, () => { PlayPause.Content = "▶";});
            }
            else if (Executor.Instance.state == Executor.ExecutorState.Running)
            {
                Executor.Instance.PauseTests();
                PlayPause.Content = "▶";
            }
            else if (Executor.Instance.state == Executor.ExecutorState.Pausing)
            {
                Executor.Instance.ResumeTests();
                PlayPause.Content = "⏸";
            }
        }

        private void StopClick(object sender, RoutedEventArgs e)
        {
            if(Executor.Instance.state == Executor.ExecutorState.Running)
            {
                Executor.Instance.StopTests();
            }
        }

        private void RestartClick(object sender, RoutedEventArgs e)
        {
            if (Executor.Instance.state != Executor.ExecutorState.Ready)
            {
                // if anything other than ready, restart shouldn't be an option
                return;
            }
            // do something here?
            // is this not just the same as the play button?
        }

        private void ControlsLoaded(object sender, EventArgs e)
        {
            // needed for UI
        }
    }
}
