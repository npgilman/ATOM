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
    internal class ReportHistoryViewModel : INotifyPropertyChanged
    {
        private FileSystemWatcher _fileWatcher;
        private string XmlFilePath;
        public ICommand DeleteReportCommand { get; }
        public ICommand DeleteSelectedReportsCommand { get; }
        public ObservableCollection<ReportViewModel> Reports { get; set; } = new ObservableCollection<ReportViewModel>();
        public event PropertyChangedEventHandler PropertyChanged;
        public string SelectionSummary => $"{Reports.Count(r => r.IsSelected)} / {Reports.Count} Selected";
        private bool _isAllSelected;
        public bool IsAllSelected
        {
            get => Reports.All(r => r.IsSelected);  // Reflects the true state of all checkboxes
            set
            {
                if (value)  // Select All
                {
                    foreach (var report in Reports)
                    {
                        report.IsSelected = true;
                    }
                }
                else  // Deselect All
                {
                    foreach (var report in Reports)
                    {
                        report.IsSelected = false;
                    }
                }

                _isAllSelected = value; // Update the internal state
                OnPropertyChanged(nameof(IsAllSelected));
            }
        }

        public ReportHistoryViewModel()
        {
            XmlFilePath = ConfigurationManagement.Config().ReportDirectory;
            LoadXmlData();
            // Attach SelectionChanged event for each report to track individual changes
            foreach (var report in Reports)
            {
                report.SelectionChanged += UpdateSelectAllState;
            }
            WatchFileChanges();

            // Initialize commands
            DeleteReportCommand = new RelayCommand<ReportViewModel>(DeleteReport);
            DeleteSelectedReportsCommand = new RelayCommand(_ => DeleteSelectedReports());
        }

        private void UpdateSelectAllState()
        {
            OnPropertyChanged(nameof(SelectionSummary)); // Refresh selection count
            OnPropertyChanged(nameof(IsAllSelected));
        }

        // loads the data from the XML report files
        private void LoadXmlData()
        {
            Reports.Clear();
            foreach (var file in Directory.GetFiles(XmlFilePath, "*.xml"))
            {
                ProcessReportFile(file);
            }

            // sort by date
            Reports = new ObservableCollection<ReportViewModel>(Reports.OrderByDescending(r => r.StartTime));
        }

        private void ProcessReportFile(string filePath)
        {
            // Ignore "TestResults.xml"
            if (Path.GetFileName(filePath).Equals("TestResults.xml", StringComparison.OrdinalIgnoreCase))
                return;

            try
            {
                ReportData reportData;
                var serializer = new XmlSerializer(typeof(ReportData));
                using (StreamReader reader = new StreamReader(filePath))
                {
                    reportData = (ReportData)serializer.Deserialize(reader);
                }
                var startTime = reportData.TestResults.FirstOrDefault()?.StartTime ?? DateTime.MinValue;
                var score = $"{reportData.NumberOfPasses}/{reportData.NumberOfTests}";

                Reports.Add(new ReportViewModel
                {
                    ReportID = reportData.ReportID,
                    StartTime = startTime,
                    Score = score
                });
            }
            catch (Exception ex)
            {
                MessageBox.Show($"Error reading XML: {ex.Message}", "Error", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        // watch for changes to the files so the UI can be updated
        private void WatchFileChanges()
        {
            _fileWatcher = new FileSystemWatcher(XmlFilePath, "*.xml")
            {
                NotifyFilter = NotifyFilters.LastWrite | NotifyFilters.Size | NotifyFilters.FileName
            };
            _fileWatcher.Changed += (s, e) => LoadXmlData();
            _fileWatcher.Created += (s, e) => LoadXmlData();
            _fileWatcher.EnableRaisingEvents = true;
        }

        protected void OnPropertyChanged(string propertyName) =>
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(propertyName));

        public void DeleteReport(ReportViewModel report)
        {
            // Show confirmation popup
            MessageBoxResult result = MessageBox.Show(
                "Are you sure you want to delete this report?",
                "Confirm Deletion",
                MessageBoxButton.YesNo,
                MessageBoxImage.Warning);

            if (result == MessageBoxResult.Yes)
            {
                string filePath = Path.Combine(XmlFilePath, $"{report.ReportID}.xml");
                if (File.Exists(filePath))
                {
                    File.Delete(filePath);
                }
                Reports.Remove(report);
                OnPropertyChanged(nameof(SelectionSummary));
            }
        }

        public void DeleteSelectedReports()
        {
            // Show confirmation popup
            MessageBoxResult result = MessageBox.Show(
                "Are you sure you want to delete these report(s)?",
                "Confirm Deletion",
                MessageBoxButton.YesNo,
                MessageBoxImage.Warning);

            if (result == MessageBoxResult.Yes)
            {
                var selectedReports = Reports.Where(r => r.IsSelected).ToList();
                foreach (var report in selectedReports)
                {
                    DeleteReport(report);
                }
            }
        }
    }

    public class ReportViewModel : INotifyPropertyChanged
    {
        private bool _isSelected;

        public bool IsSelected
        {
            get => _isSelected;
            set
            {
                if (_isSelected != value)
                {
                    _isSelected = value;
                    OnPropertyChanged(nameof(IsSelected));
                    SelectionChanged?.Invoke();
                }
            }
        }

        public String ReportID { get; set; }
        public DateTime StartTime { get; set; }
        public string Score { get; set; }

        public event Action SelectionChanged;

        public event PropertyChangedEventHandler PropertyChanged;
        protected void OnPropertyChanged(string propertyName) =>
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(propertyName));
    }
}
