using System.Collections.ObjectModel;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Input;
using ATOM.DataStructures;
using ATOM.ViewModels;
using ATOM.Views.HomePage;
using System;
using ATOM.Framework.Serializer;
using System.Xml.Serialization;
using System.Collections.Generic;
using static System.Net.Mime.MediaTypeNames;
using System.Windows.Data;
using Microsoft.VisualBasic;


using ATOM.Configuration;
using ATOM.Framework;
using ATOM.Views.CreatePages;
using ATOM.Views.EditPages;
using ATOM.Theme;

namespace ATOM.ViewModels
{
    public class TestTabsViewModel : INotifyPropertyChanged
    {
        public Window _homepageWindow;
        public string ViewModelName { get; set; } // view model name
        private string _testCaseDirectory; // saves config testcase directory
        private TestTab _activeTab; // tracks active tab
        public ObservableCollection<TestTab> Tabs { get; set; } // collection to keep track of all tabs
        public string SelectedSummary { get; set; } // line to display x of y selected tests
        public ObservableCollection<TestCase> CopiedTests { get; set; } // list of tests copied

        // TestTab variable to keep track of the active tab
        public TestTab ActiveTab
        {
            get => _activeTab;
            set
            {
                if (_activeTab != value)
                {
                    if (_activeTab != null)
                    {
                        _activeTab.SelectedTests.CollectionChanged -= SelectedTests_CollectionChanged;
                    }

                    _activeTab = value;

                    if (_activeTab != null)
                    {
                        _activeTab.SelectedTests.CollectionChanged += SelectedTests_CollectionChanged;
                    }

                    OnPropertyChanged(nameof(ActiveTab));
                    OnPropertyChanged(nameof(ActiveTab.Name));
                    OnPropertyChanged(nameof(ActiveTab.TestCases));
                    OnPropertyChanged(nameof(ActiveTab.SelectedTests));

                    SelectedSummary = $"{_activeTab.SelectedTests.Count} of {_activeTab.TestCases.Count} Selected";
                    OnPropertyChanged(nameof(SelectedSummary));
                }
            }
        }

        // method to track selected summary changes
        private void SelectedTests_CollectionChanged(object sender, System.Collections.Specialized.NotifyCollectionChangedEventArgs e)
        {
            SelectedSummary = $"{_activeTab.SelectedTests.Count} of {_activeTab.TestCases.Count} Selected";
            OnPropertyChanged(nameof(SelectedSummary));
        }

        // variable to track if an expander item (test) is expanded
        private bool _isExpanded;
        public bool IsExpanded
        {
            get => _isExpanded;
            set
            {
                _isExpanded = value;
                OnPropertyChanged(nameof(IsExpanded));
            }
        }
        public RelayCommand ToggleExpandCommand { get; }
        private void ToggleExpand(TestCase testCase)
        {
            if (testCase != null)
            {
                testCase.IsExpanded = !testCase.IsExpanded;
            }
        }

        public RelayCommand EditTestCommand { get; }
        public Action CloseWindowAction { get; set; }
        private void EditTest(TestCase testCase)
        {
            //same code as creating test but passing in a pre-existing TestCase.
            TestManager.Instance.InitTestCase();
            //pass in the binded test case
            EditPage editpage = new EditPage(this, ConfigurationManagement.Config().TestCaseDirectory + "/" + testCase.subFolderName + "/" + testCase.TestMetadata.FileName);
            editpage.Show();
            // Close the parent window
            CloseWindowAction?.Invoke();
        }


        public ICommand AddTabCommand { get; }
        public ICommand SelectTabCommand { get; }
        public ICommand DeleteTabCommand { get; }
        public ICommand DeleteTestCommand { get; }
        public ICommand DeleteMultipleTestsCommand { get; }
        public ICommand CopyTestsCommand { get; }
        public ICommand PasteTestsCommand { get; }

        public ICommand RenameTabCommand { get; }

        public event PropertyChangedEventHandler PropertyChanged;

        // empty constructor
        public TestTabsViewModel()
        {
            Tabs = new ObservableCollection<TestTab>();
            CopiedTests = new ObservableCollection<TestCase>();

            AddTabCommand = new RelayCommand(param => AddTab());
            SelectTabCommand = new RelayCommand(param => SelectTab(param as TestTab));
            ToggleExpandCommand = new RelayCommand(param => ToggleExpand(param as TestCase));
            DeleteTabCommand = new RelayCommand(param => DeleteTab(param as TestTab));
            DeleteTestCommand = new RelayCommand(param => DeleteTest(param as TestCase));
            DeleteMultipleTestsCommand = new RelayCommand(param => DeleteMultipleTests());
            EditTestCommand = new RelayCommand(param => EditTest(param as TestCase));
            CopyTestsCommand = new RelayCommand(param => CopyTests());
            PasteTestsCommand = new RelayCommand(param => PasteTests());
            RenameTabCommand = new RelayCommand(param => RenameTab(param as TestTab));

            _testCaseDirectory = ConfigurationManagement.Config().TestCaseDirectory;
            LoadTabsFromDirectory();

            foreach (var test in ActiveTab.TestCases)
            {
                test.PropertyChanged -= TestCase_PropertyChanged;
                test.PropertyChanged += TestCase_PropertyChanged;
            }

            SelectedSummary = $"{_activeTab.SelectedTests.Count} of {_activeTab.TestCases.Count} Selected";
        }

        // main constructor
        public TestTabsViewModel(Window Homepage)
        {
            _homepageWindow = Homepage;
            Debug.WriteLine($"View model name: {ViewModelName}");
            Tabs = new ObservableCollection<TestTab>();
            CopiedTests = new ObservableCollection<TestCase>();

            AddTabCommand = new RelayCommand(param => AddTab());
            SelectTabCommand = new RelayCommand(param => SelectTab(param as TestTab));
            ToggleExpandCommand = new RelayCommand(param => ToggleExpand(param as TestCase));
            DeleteTabCommand = new RelayCommand(param => DeleteTab(param as TestTab));
            DeleteTestCommand = new RelayCommand(param => DeleteTest(param as TestCase));
            DeleteMultipleTestsCommand = new RelayCommand(param => DeleteMultipleTests());
            EditTestCommand = new RelayCommand(param => EditTest(param as TestCase));
            CopyTestsCommand = new RelayCommand(param => CopyTests());
            PasteTestsCommand = new RelayCommand(param => PasteTests());
            RenameTabCommand = new RelayCommand(param => RenameTab(param as TestTab));

            _testCaseDirectory = ConfigurationManagement.Config().TestCaseDirectory;
            LoadTabsFromDirectory();

            foreach (var test in ActiveTab.TestCases)
            {
                test.PropertyChanged -= TestCase_PropertyChanged;
                test.PropertyChanged += TestCase_PropertyChanged;
            }
            SelectedSummary = $"{_activeTab.SelectedTests.Count} of {_activeTab.TestCases.Count} Selected";
        }
        // loads tabs and tests from testcase directory
        private void LoadTabsFromDirectory()
        {

            if (!Directory.Exists(_testCaseDirectory))
            {
                Debug.WriteLine($"Test case directory not found: {_testCaseDirectory}");
                return;
            }

            try
            {
                Tabs.Clear(); // Clear existing tabs first

                // Get subdirectories for tabs
                var tabDirectories = Directory.GetDirectories(_testCaseDirectory);

                foreach (var tabDir in tabDirectories)
                {
                    string tabName = Path.GetFileName(tabDir);
                    Debug.WriteLine($"Tab (folder): {tabName}");

                    TestTab tab = new TestTab
                    {
                        Name = tabName
                    };

                    ObservableCollection<TestCase> testCases = new ObservableCollection<TestCase>();

                    // Get xml files in subdirectory as test cases
                    var testCaseFiles = Directory.GetFiles(tabDir, "*.xml");

                    Debug.WriteLine($"Number of TestCases: {testCaseFiles.Length}");

                    foreach (var testCaseFile in testCaseFiles)
                    {
                        Debug.WriteLine($"Test case file path: {testCaseFile}");

                        if (File.Exists(testCaseFile))
                        {
                            iFileWriter<TestCase> testFileWriter = XMLFileWriter<TestCase>.Instance;
                            TestCase testCase = testFileWriter.Read(testCaseFile); // Read the test case XML file
                            testCase.subFolderName = tabName;
                            //Debug.WriteLine($"Test case loaded: {testCase.TestMetadata.Name}, UUID: {testCase.UUID}");

                            testCases.Add(testCase);
                        }
                        else
                        {
                            Debug.WriteLine($"Test case file not found: {testCaseFile}");
                        }
                    }

                    tab.TestCases = testCases;
                    Tabs.Add(tab); // Add the tab with its loaded test cases
                }
                if (Tabs.Count == 0)
                {
                    AddTab();
                }
                // Set the first tab as active if any tabs are loaded
                if (Tabs.Count > 0)
                {
                    Tabs[0].IsActive = true;
                    ActiveTab = Tabs[0];
                    Debug.WriteLine($"Active tab is: {Tabs[0].Name}");
                }
            }
            catch (Exception ex)
            {
                Debug.WriteLine($"Error loading tabs from folder structure: {ex.Message}");
            }
        }

        // selects tab by changing the active tab and attaching event handlers
        private void SelectTab(object param)
        {
            if (param is TestTab selectedTab)
            {
                // Deactivate other tabs
                foreach (var tab in Tabs)
                {
                    tab.IsActive = false;
                }
                selectedTab.IsActive = true;
                Debug.WriteLine($"Tab '{selectedTab.Name}' Selected.");

                // Update active tab
                ActiveTab = selectedTab;
                Debug.WriteLine($"Active tab is now '{ActiveTab.Name}'");


                // Reattach the event handlers for the new active tab
                foreach (var test in ActiveTab.TestCases)
                {
                    test.PropertyChanged -= TestCase_PropertyChanged;
                    test.PropertyChanged += TestCase_PropertyChanged;
                }
            }
        }

        // rename tab
        private void RenameTab(object param)
        {
            Debug.WriteLine("Rename tab triggered");

            if (param is TestTab tab)
            {
                var dialog = new RenameTab(tab.Name);
                if (dialog.ShowDialog() == true)
                {
                    string newName = dialog.NewTabName;
                    Debug.WriteLine($" {dialog.NewTabName}");
                    if (!string.IsNullOrWhiteSpace(newName) && newName != tab.Name)
                    {
                        string oldFolderPath = Path.Combine(_testCaseDirectory, tab.Name);
                        string newFolderPath = Path.Combine(_testCaseDirectory, newName);

                        try
                        {
                            // Rename folder on disk
                            if (Directory.Exists(oldFolderPath))
                            {
                                Directory.Move(oldFolderPath, newFolderPath);
                                Debug.WriteLine($"Renamed folder: {oldFolderPath} -> {newFolderPath}");
                            }
                            else
                            {
                                Debug.WriteLine($"Old folder does not exist: {oldFolderPath}");
                            }

                            // Update tab name in UI
                            tab.Name = newName;

                            foreach(var test in tab.TestCases)
                            {
                                Debug.WriteLine($"og name test: {test.subFolderName}");
                                test.subFolderName = newName;
                                Debug.WriteLine($"renamed test: {test.subFolderName}");
                            }
                        }
                        catch (Exception ex)
                        {
                            Debug.WriteLine($"Error renaming folder from '{oldFolderPath}' to '{newFolderPath}': {ex.Message}");
                        }
                    }
                }
            }
        }


        // creates new tab 
        private void AddTab()
        {
            // new tab name is default to 'Tab #'
            string newTabName = $"Tab {Tabs.Count + 1}";

            // Create the folder path for the new tab
            string newTabFolderPath = Path.Combine(_testCaseDirectory, newTabName);

            try
            {
                // Check if folder already exists (just in case)
                if (!Directory.Exists(newTabFolderPath))
                {
                    Directory.CreateDirectory(newTabFolderPath);
                    Debug.WriteLine($"Created folder for tab: {newTabFolderPath}");
                }
                else
                {
                    Debug.WriteLine($"Folder already exists for tab: {newTabFolderPath}");
                }

                // Create TestTab object and add it to Tabs
                var newTab = new TestTab
                {
                    Name = newTabName,
                    TestCases = new ObservableCollection<TestCase>()
                };

                Tabs.Add(newTab);
                SelectTab(newTab);
            }
            catch (Exception ex)
            {
                Debug.WriteLine($"Error creating folder for tab '{newTabName}': {ex.Message}");
            }
        }
        // adds test to the correct tab
        public void AddTest(TestCase newTest)
        {
            if (ActiveTab == null || newTest == null)
            {
                Debug.WriteLine("No active tab or test case is null.");
                return;
            }

            newTest.PropertyChanged += TestCase_PropertyChanged;

            // Add the test to the active tab and select it by default
            _activeTab.TestCases.Add(newTest);
            newTest.IsSelected = true;
            Debug.WriteLine($"Added test '{newTest.TestMetadata.Name}' to '{ActiveTab.Name}'");
        }

        // delete tab folder and all its testcases
        public void DeleteTab(TestTab tab)
        {
            DeleteMessageBox deleteMessageBox = new DeleteMessageBox(
                        "Delete Tab?",
                        $"Are you sure you want to delete \"{tab.Name}\" and all its contents?",
                        "No",
                        "Yes, Delete Tab");
            deleteMessageBox.Owner = _homepageWindow;
            bool result = deleteMessageBox.ShowDialog() ?? false; // Will return true for OK, false for Cancel

            if (result)
            {
                string folderPath = ConfigurationManagement.Config().TestCaseDirectory + "/" + tab.Name; // get the subfolder path
                if (Directory.Exists(folderPath))
                {
                    try
                    {
                        Directory.Delete(folderPath, true); //delete all folder contents recursively
                        Debug.WriteLine($"Deleted folder and all contents: {folderPath}");
                    }
                    catch (Exception ex)
                    {
                        Debug.WriteLine($"Error deleting folder: {folderPath}. Exception: {ex.Message}");
                    }
                }
                else
                {
                    Debug.WriteLine($"Folder not found: {folderPath}");
                }

                //setting new active tab incase deleted tab was previously active
                if (ActiveTab == tab)
                {
                    ActiveTab = Tabs.FirstOrDefault();
                    Debug.WriteLine($"ActiveTab updated to: {(ActiveTab != null ? ActiveTab.Name : "null")}");
                    SelectTab(Tabs.FirstOrDefault());
                }

                Tabs.Remove(tab);
                tab.TestCases.Clear();
                tab.SelectedTests.Clear();
            }
            
        }

        // deletes a singular test using icon in test case
        public void DeleteTest(TestCase test)
        {
            Debug.WriteLine($"Trying to delete: {test.TestMetadata.Name}");
            DeleteMessageBox deleteMessageBox = new DeleteMessageBox(
                        "Delete Test?",
                        $"Are you sure you want to delete \"{test.TestMetadata.Name}\"?",
                        "No",
                        "Yes, Delete Test");
            deleteMessageBox.Owner = _homepageWindow;
            bool result = deleteMessageBox.ShowDialog() ?? false; // Will return true for OK, false for Cancel
            if (result)
            {
                if (test != null && ActiveTab.TestCases.Contains(test))
                {
                    //delete test case.xml from folder
                    String FilePath = Path.Combine(ConfigurationManagement.Config().TestCaseDirectory, test.subFolderName, test.TestMetadata.FileName);
                    File.Delete(FilePath);

                    // update lists in active tab
                    ActiveTab.TestCases.Remove(test);
                    ActiveTab.SelectedTests.Remove(test);

                }
            }
        }

        // delete test(s) using the delete test button in the create delete section
        public void DeleteMultipleTests()
        {

            var selectedTestsCopy = ActiveTab.SelectedTests.ToList();

            if (ActiveTab.SelectedTests.Count > 1)
            {
                DeleteMessageBox deleteMessageBox = new DeleteMessageBox(
                        "Delete Tests?",
                        $"Are you sure you want to delete {ActiveTab.SelectedTests.Count} tests?",
                        "No",
                        "Yes, Delete Tests");
                deleteMessageBox.Owner = _homepageWindow;
                bool result = deleteMessageBox.ShowDialog() ?? false; // Will return true for OK, false for Cancel
                if (result)
                {
                    foreach (var test in selectedTestsCopy)
                    {
                        if (test != null && ActiveTab.TestCases.Contains(test))
                        {
                            //delete test case.xml from folder
                            String FilePath = Path.Combine(ConfigurationManagement.Config().TestCaseDirectory, test.subFolderName, test.TestMetadata.FileName);
                            File.Delete(FilePath);

                            // update lists in active tab
                            ActiveTab.TestCases.Remove(test);
                            ActiveTab.SelectedTests.Remove(test);

                        }
                    }
                }
            }
            else
            {
                foreach (var test in selectedTestsCopy)
                {
                    DeleteTest(test);
                }
            }
        }
        private void CopyTests()
        {
            CopiedTests.Clear(); // Resetting clipboard from previousely copied tests
            foreach(TestCase testCase in ActiveTab.SelectedTests)
            {
                // a copy of the test case being copied, so it doesn't use the same reference
                TestCase temp = testCase.DeepCopy();
                CopiedTests.Add(temp);
            }
            Debug.WriteLine($"Number of TestCases copied: {CopiedTests.Count}");
        }

        private void PasteTests()
        {
            foreach (TestCase testCase in CopiedTests)
            {
                var sourceFilePath = ConfigurationManagement.Config().TestCaseDirectory + "/" + testCase.subFolderName + "/" + testCase.TestMetadata.FileName;
                var destinationFilePath = ConfigurationManagement.Config().TestCaseDirectory + "/" + ActiveTab.Name + "/" + testCase.TestMetadata.FileName;

                // if the test case being pasted is identical to the one that exists, skip
                if (testCase.EqualsTo(ActiveTab.TestCases.FirstOrDefault(t => t.TestMetadata.FileName == testCase.TestMetadata.FileName)))
                    continue;

                if (File.Exists(destinationFilePath))
                {
                    // Prompt the user for overwrite confirmation
                    ConfirmMessageBox overwriteMessageBox = new ConfirmMessageBox(
                        "Test Already Exists", 
                        $"The test \"{testCase.TestMetadata.Name}\" already exists.\nDo you want to overwrite it?",
                        "No, Skip Test Case", 
                        "Yes, Overwrite Test Case");
                    overwriteMessageBox.Owner = _homepageWindow;
                    bool result = overwriteMessageBox.ShowDialog() ?? false; // Will return true for OK, false for Cancel
                    if (result)
                    {
                        // User chose to overwrite the file
                        try
                        {
                            // Open the source file and destination file using FileStream
                            using (FileStream sourceStream = new FileStream(sourceFilePath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
                            {
                                using (FileStream destinationStream = new FileStream(destinationFilePath, FileMode.Create, FileAccess.Write))
                                {
                                    sourceStream.CopyTo(destinationStream);  // Copies data from source to destination
                                }
                            }

                            // Remove testcase from active tab's test cases/ selected test cases bc it already exists in the collections
                            var existingTestCase = ActiveTab.TestCases.FirstOrDefault(t => t.TestMetadata.FileName == testCase.TestMetadata.FileName);
                            var existingSelectedTestCase = ActiveTab.SelectedTests.FirstOrDefault(t => t.TestMetadata.FileName == testCase.TestMetadata.FileName);
                            ActiveTab.TestCases.Remove(existingTestCase);
                            ActiveTab.SelectedTests.Remove(existingSelectedTestCase);

                            // Add copied testcase to list of test cases and selected tests
                            testCase.PropertyChanged += TestCase_PropertyChanged;
                            testCase.subFolderName = ActiveTab.Name;
                            ActiveTab.TestCases.Add(testCase);
                            ActiveTab.SelectedTests.Add(testCase);
                            testCase.IsSelected = true;
                            OnPropertyChanged(nameof(SelectedSummary));
                        }
                        catch (IOException ex)
                        {
                            Debug.WriteLine($"Error while copying file: {ex.Message}");
                        }
                    }
                    else
                    {
                        // User chose to skip the file
                        Debug.WriteLine($"Skipped copying file: {testCase.TestMetadata.FileName}");
                    }
                }
                else
                {
                    // File doesn't exist, proceed with copy
                    try
                    {
                        // Open the source file and destination file using FileStream
                        using (FileStream sourceStream = new FileStream(sourceFilePath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
                        {
                            using (FileStream destinationStream = new FileStream(destinationFilePath, FileMode.Create, FileAccess.Write))
                            {
                                sourceStream.CopyTo(destinationStream);  // Copies data from source to destination
                            }
                        }
                        testCase.PropertyChanged += TestCase_PropertyChanged;
                        testCase.subFolderName = ActiveTab.Name;
                        ActiveTab.TestCases.Add(testCase);
                        ActiveTab.SelectedTests.Add(testCase);
                        testCase.IsSelected = true;
                        OnPropertyChanged(nameof(SelectedSummary));
                    }
                    catch (IOException ex)
                    {
                        Debug.WriteLine($"Error while copying file: {ex.Message}");
                    }
                }
            }
        }

        // select/deselect tests and update selected tests list
        private void TestCase_PropertyChanged(object sender, PropertyChangedEventArgs e)
        {
            if (e.PropertyName == nameof(TestCase.IsSelected))
            {
                // Handle directly when IsSelected changes
                if (sender is TestCase test)
                {
                    if (test.IsSelected)
                    {
                        if (!_activeTab.SelectedTests.Contains(test))
                        {
                            _activeTab.SelectedTests.Add(test);
                            Debug.WriteLine($"Added test: {test.TestMetadata.Name} to selected tests");
                            // Update the SelectAll checkbox based on whether all TestCases are selected
                            if (_activeTab.SelectedTests.Count == _activeTab.TestCases.Count)
                            {
                                _activeTab.SelectAll = true;
                            }
                        }
                    }
                    else
                    {
                        bool temp = _activeTab.SelectAll;
                        if (temp)
                        {
                            _activeTab.SelectAll = false;
                            _activeTab.SelectedTests.Remove(test);
                            foreach (var testcase in _activeTab.TestCases)
                            {
                                if (testcase != test)
                                    testcase.IsSelected = true;
                            }
                        }
                        _activeTab.SelectedTests.Remove(test);

                        Debug.WriteLine($"Removed test: {test.TestMetadata.Name} from selected tests");
                    }
                }



                Debug.WriteLine($"Number of tests in selected tests for: {_activeTab.Name} = {_activeTab.SelectedTests.Count} ");
            }
        }
        protected virtual void OnPropertyChanged(string propertyName)
        {
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(propertyName));
        }
    }
}
