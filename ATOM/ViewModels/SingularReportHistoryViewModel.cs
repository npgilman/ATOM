using ATOM.Configuration;
using ATOM.DataStructures;
using ATOM.Views.ReportGeneration;
using System;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.ComponentModel;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Input;
using System.Xml.Linq;
using System.Xml.Serialization;

namespace ATOM.ViewModels
{
    internal class SingularReportHistoryViewModel : INotifyPropertyChanged
    {
        private FileSystemWatcher _fileWatcher;
        private string XmlFilePath;
        private string _reportName = "TestResults.xml";
        public string ReportName
        {
            get { return _reportName; }
            set
            {
                _reportName = value;
                OnPropertyChanged(nameof(ReportName));
            }
        }

        private DateTime _startTime;
        public DateTime startTime
        {
            get { return _startTime; }
            set
            {
                _startTime = value;
                OnPropertyChanged(nameof(startTime));
            }
        }
        private ReportData _reportData;
        public ReportData ReportData
        {
            get { return _reportData; }
            set
            {
                _reportData = value;
                OnPropertyChanged(nameof(ReportData));
            }
        }
        public ObservableCollection<TestData> TestResults { get; set; } = new ObservableCollection<TestData>();
        public event PropertyChangedEventHandler PropertyChanged;
        public ICommand DeleteSingularReportCommand { get; }
        private Window _parentWindow;

        public SingularReportHistoryViewModel(string reportName, Window parentWindow)
        {
            _reportName = reportName + ".xml";
            XmlFilePath = Path.Combine(ConfigurationManagement.Config().ReportDirectory, _reportName);
            LoadXmlData();
            WatchFileChanges();

            // Initialize the delete command
            DeleteSingularReportCommand = new RelayCommand<object>(DeleteReport);

            _parentWindow = parentWindow;
        }

        // loads the data from the XML file into the TestResults collection and ReportData variable
        private void LoadXmlData()
        {
            if (!File.Exists(XmlFilePath))
            {
                return;
            }

            try
            {
                XDocument doc = XDocument.Load(XmlFilePath);
                var serializer = new XmlSerializer(typeof(ReportData));

                using (var reader = doc.CreateReader())
                {
                    if (serializer.Deserialize(reader) is ReportData reportData)
                    {
                        Application.Current.Dispatcher.Invoke(() =>
                        {
                            ReportData = reportData;
                            startTime = reportData.TestResults.FirstOrDefault()?.StartTime ?? DateTime.MinValue;
                            TestResults.Clear();
                            foreach (var test in reportData.TestResults)
                            {
                                TestResults.Add(test);
                            }
                        });
                    }
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show($"Error reading XML: {ex.Message}", "Error", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        // watch for changes to the file so the UI can be updated
        private void WatchFileChanges()
        {
            _fileWatcher = new FileSystemWatcher(Path.GetDirectoryName(XmlFilePath), Path.GetFileName(XmlFilePath))
            {
                NotifyFilter = NotifyFilters.LastWrite | NotifyFilters.Size | NotifyFilters.FileName
            };
            _fileWatcher.Changed += (s, e) => LoadXmlData();
            _fileWatcher.EnableRaisingEvents = true;
        }

        private void DeleteReport(object parameter)
        {
            // Show confirmation popup
            MessageBoxResult result = MessageBox.Show(
                "Are you sure you want to delete this report?",
                "Confirm Deletion",
                MessageBoxButton.YesNo,
                MessageBoxImage.Warning);

            if (result == MessageBoxResult.Yes)
            {
                if (File.Exists(XmlFilePath))
                {
                    try
                    {
                        File.Delete(XmlFilePath);

                        // Clear the data in the view model after deletion
                        Application.Current.Dispatcher.Invoke(() =>
                        {
                            ReportData = null;
                            TestResults.Clear();
                        });

                        // Close the window after deletion
                        Application.Current.Dispatcher.Invoke(() =>
                        {
                            OpenReportPage();  // Call method to open the new window
                        });
                        _parentWindow?.Close();
                    }
                    catch (Exception ex)
                    {
                        MessageBox.Show($"Error deleting report: {ex.Message}", "Error", MessageBoxButton.OK, MessageBoxImage.Error);
                    }
                }
                else
                {
                    MessageBox.Show("Report file not found.", "Error", MessageBoxButton.OK, MessageBoxImage.Error);
                }
            }
        }

        private void OpenReportPage()
        {
            ReportHistory reportHistory = new ReportHistory();
            reportHistory.Show();
        }

        protected void OnPropertyChanged(string propertyName) =>
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(propertyName));
    }
}
