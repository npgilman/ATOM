using System;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.ComponentModel;
using System.Xml.Linq;
using System.Xml.Serialization;

namespace ATOM.DataStructures
{
    public class TestTab : INotifyPropertyChanged
    {
        // Class to define groups of tests
        private string _name;
        public string Name
        {
            get => _name;
            set
            {
                if (_name != value)
                {
                    _name = value;
                    OnPropertyChanged(nameof(Name));
                }
            }
        }
        private bool _isActive;

        [XmlArray("Tests")]
        [XmlArrayItem("item")]
        public ObservableCollection<string> TestFileNames { get; set; }    // List of test file names (strings)

        [XmlIgnore]
        public ObservableCollection<TestCase> TestCases { get; set; }   // List of test cases
        [XmlIgnore]
        public ObservableCollection<TestCase> SelectedTests { get; set; } // List of test cases

        public string DeleteButtonContent => SelectedTests.Count > 1 ? "Delete Tests" : "Delete Test";


        public TestTab() {
            Name = "New Tab";
            TestFileNames = new ObservableCollection<string>();
            TestCases = new ObservableCollection<TestCase>();
            SelectedTests = new ObservableCollection<TestCase>();

            TestCases.CollectionChanged += (s, e) => OnPropertyChanged(nameof(TestCases));
            SelectedTests.CollectionChanged += (s, e) =>
            {
                OnPropertyChanged(nameof(SelectedTests));
                OnPropertyChanged(nameof(DeleteButtonContent)); // Ensure UI updates
            };
        }

        
        public TestTab(string name)
        {
            Name = name;
            TestFileNames = new ObservableCollection<string>();
            TestCases = new ObservableCollection<TestCase>();
            SelectedTests = new ObservableCollection<TestCase>();

            TestCases.CollectionChanged += (s, e) => OnPropertyChanged(nameof(TestCases));
            SelectedTests.CollectionChanged += (s, e) =>
            {
                OnPropertyChanged(nameof(SelectedTests));
                OnPropertyChanged(nameof(DeleteButtonContent)); // Ensure UI updates
            };
        }
        [XmlIgnore]
        public bool IsActive
        {
            get => _isActive;
            set
            {
                if (_isActive != value)
                {
                    _isActive = value;
                    OnPropertyChanged(nameof(IsActive));
                }
            }
        }

        private bool _selectAll;
        private bool _isUpdatingSelection; // Prevents re-triggering SelectAll
        [XmlIgnore]
        public bool SelectAll
        {
            get => _selectAll;
            set
            {
                if (_selectAll != value)
                {
                    _selectAll = value;
                    OnPropertyChanged(nameof(SelectAll));

                    if (_isUpdatingSelection) return;  // Prevent recursion

                    _isUpdatingSelection = true;  // Set flag

                    if (_selectAll)
                    {
                        foreach (var testCase in TestCases)
                        {
                            testCase.IsSelected = true;
                        }
                    }
                    else
                    {
                        foreach (var testCase in TestCases)
                        {
                            testCase.IsSelected = false;
                        }
                    }

                    _isUpdatingSelection = false; // Reset flag
                }
            }
        }

        public event PropertyChangedEventHandler PropertyChanged;

        protected virtual void OnPropertyChanged(string propertyName)
        {
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(propertyName));
        }
    }
}
