using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Collections.ObjectModel;
using ATOM.DataStructures;
using System.ComponentModel;
using System.IO;
using ATOM.Framework.Serializer;
using System.Diagnostics;
using System.Windows;
using System.Windows.Input;
using ATOM.Views.HomePage;
using System.Xml.Linq;
using System.Xml.Serialization;
using ATOM.Configuration;
using System.Threading;

namespace ATOM.ViewModels
{
    public class TestResultTabViewModel : INotifyPropertyChanged
    {
        private FileSystemWatcher _fileWatcher;
        private string XmlFilePath;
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

        public TestResultTabViewModel()
        {
            XmlFilePath = Path.Combine(ConfigurationManagement.Config().ReportDirectory, "TestResults.xml");
            LoadXmlData();
            WatchFileChanges();
        }

        // loads the data from the XML file into the TestResults collection and ReportData variable
        private void LoadXmlData()
        {
            if (!File.Exists(XmlFilePath))
            {
                return;
            }

            const int maxRetries = 5;
            int delay = 500; // Initial delay in milliseconds

            for (int attempt = 0; attempt < maxRetries; attempt++)
            {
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
                                TestResults.Clear();
                                foreach (var test in reportData.TestResults)
                                {
                                    TestResults.Add(test);
                                }
                            });
                        }
                    }

                    // Success, exit loop
                    break;
                }
                catch (IOException)
                {
                    // File might still be locked, retry after a delay
                    if (attempt < maxRetries - 1)
                    {
                        Thread.Sleep(delay);
                        delay *= 2; // Exponential backoff
                    }
                    else
                    {
                        MessageBox.Show("The test results file is currently in use. Please try again later.",
                            "File In Use", MessageBoxButton.OK, MessageBoxImage.Warning);
                    }
                }
                catch (Exception ex)
                {
                    // Other errors (e.g. bad XML), show error and break out
                    MessageBox.Show($"Error reading XML: {ex.Message}", "Error", MessageBoxButton.OK, MessageBoxImage.Error);
                    break;
                }
            }
        }

        // watch for changes to the file so the UI can be updated
        private void WatchFileChanges()
        {
            if (!File.Exists(XmlFilePath))
            {
                return;
            }

            _fileWatcher = new FileSystemWatcher(Path.GetDirectoryName(XmlFilePath), Path.GetFileName(XmlFilePath))
            {
                NotifyFilter = NotifyFilters.LastWrite | NotifyFilters.Size | NotifyFilters.FileName
            };
            _fileWatcher.Changed += (s, e) => LoadXmlData();
            _fileWatcher.EnableRaisingEvents = true;
        }

        protected void OnPropertyChanged(string propertyName) =>
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(propertyName));

    }
}
