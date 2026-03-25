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
using ATOM.Theme;
using System.Diagnostics;
using System.Windows.Navigation;

namespace ATOM.Views.EditPages
{
    /// <summary>
    /// Interaction logic for EditPage.xaml
    /// </summary>
    public partial class EditPage : Window
    {
        public TestTabsViewModel ViewModel {  get; }

        private EditMenu _menu;
        private TestCase _initialTestCase;

        private ushort version;
        public EditPage(string filepath)
        {
            InitializeComponent();

            if (string.IsNullOrEmpty(filepath))
            {
                TestManager.Instance.InitTestCase();
            }
            else
            {
                TestManager.Instance.ReadTestCase(filepath);
                version = TestManager.Instance.GetTestCase().TestMetadata.VersionNumber;
                ((TextBox)this.FindName("TestNameTB")).Text = TestManager.Instance.GetTestCase().TestMetadata.Name;
                ((TextBox)this.FindName("VersionNumberTB")).Text = version.ToString();
                ((TextBox)this.FindName("DescriptionTB")).Text = TestManager.Instance.GetTestCase().TestMetadata.Description;

            }

            _menu = new EditMenu(TestManager.Instance.GetTestCase());
            Grid.SetRow(_menu, 3);
            ((Grid)this.FindName("EditPageGrid")).Children.Add(_menu);

            // Save a copy of the initial test case for change detection
            _initialTestCase = TestManager.Instance.GetTestCase().DeepCopy();

            //If editing a test, the test data has already been loaded in, this resets the test so the saved data doesn't appear twice.
            TestManager.Instance.InitTestCase();
            //Since the test name is preloaded, and change is usually registered on a text change, reload the test name.
            TestManager.Instance.AddName(TestNameTB.Text);
            TestManager.Instance.AddDescription(DescriptionTB.Text);
        }

        public EditPage(TestTabsViewModel viewModel, string filepath) : this(filepath)
        {
            ViewModel = viewModel;
        }

        private void SaveConfirm(object sender, RoutedEventArgs e)
        {
            // Prompt the user for overwrite confirmation
            ConfirmMessageBox overwriteMessageBox = new ConfirmMessageBox(
                "Confirm Changes",
                $"Are you sure you want to save these changes?",
                "No, Continue Editing",
                "Yes, Save Changes");
            overwriteMessageBox.Owner = this;
            bool result = overwriteMessageBox.ShowDialog() ?? false; // Will return true for OK, false for Cancel
            if (result)
            {
                foreach(var step in _menu._steps)
                {
                    step.UpdateVariableListFromUI();
                }
                TestManager.Instance.AddVersionNumber((ushort)(version + 1));
                _menu.AddSteps();
                TestCase NewTest = TestManager.Instance.BuildTestCase(ViewModel.ActiveTab.Name);

                // Find the existing test case in the ViewModel
                var existingTest = ViewModel.ActiveTab.TestCases
                    .FirstOrDefault(tc => tc.TestMetadata.Name == NewTest.TestMetadata.Name);

                if (existingTest != null)
                {
                    // Update properties instead of replacing the object reference in ViewModel
                    existingTest.TestMetadata.FileName = NewTest.TestMetadata.FileName;
                    existingTest.TestMetadata.Description = NewTest.TestMetadata.Description;
                    existingTest.TestMetadata.VersionNumber = NewTest.TestMetadata.VersionNumber;
                    existingTest.TestMetadata.LastModified = NewTest.TestMetadata.LastModified;
                    existingTest.TestSteps.Clear();
                    existingTest.TestSteps.AddRange(NewTest.TestSteps);

                    // Notify UI about property changes
                    existingTest.OnPropertyChanged(nameof(existingTest.TestMetadata));
                    existingTest.OnPropertyChanged(nameof(existingTest.TestSteps));
                }
                else
                {
                    // If not found, add as a new test case
                    NewTest.subFolderName = ViewModel.ActiveTab.Name;
                    ViewModel.ActiveTab.TestCases.Add(NewTest);
                }

                ATOM.HomePage homePage = new ATOM.HomePage(ViewModel);
                homePage.ViewModel._homepageWindow = homePage;
                homePage.Show();
                this.Close();
            }
            
        }

        private void CancelConfirm(object sender, RoutedEventArgs e)
        {
            // doesnt work for some odd reason
            _menu.AddSteps();
            if (!_initialTestCase.EqualsTo(TestManager.Instance.GetTestCase())) // If there are recorded changes, show a confirmation
            {
                DeleteMessageBox deleteMessageBox = new DeleteMessageBox(
                    "Unsaved Changes",
                    "You have unsaved changes. Are you sure you want to discard them?",
                    "No, Continue Editing",
                    "Yes, Discard Changes"
                );
                deleteMessageBox.Owner = this;
                bool result = deleteMessageBox.ShowDialog() ?? false;

                if (!result) {
                    TestManager.Instance.RemoveAllSteps();
                    return; // If the user selects "No, Continue Editing", do nothingreturn;
                }
            }

            ATOM.HomePage homePage = new ATOM.HomePage(ViewModel);
            homePage.ViewModel._homepageWindow = homePage;
            homePage.Show();
            this.Close();
        }

        private void TestNameTB_TextChanged(object sender, TextChangedEventArgs e)
        {
            String testName = TestNameTB.Text;
            TestManager.Instance.AddName(testName);
        }

        private void Description_TextChanged(object sender, TextChangedEventArgs e)
        {
            String testDescription = DescriptionTB.Text;
            TestManager.Instance.AddDescription(testDescription);
        }
    }
}
