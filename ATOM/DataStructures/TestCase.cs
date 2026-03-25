using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Text;
using System.Xml.Serialization;

namespace ATOM.DataStructures
{
    public class TestCase : INotifyPropertyChanged
    {
        [XmlElement("Metadata")]
        public Metadata TestMetadata {  get; set; }
        [XmlArray("Procedure")]
        public List<Step> TestSteps { get; set; }
        
        public string subFolderName { get; set; }
        private bool _isSelected = false;
        
        [XmlIgnore]
        public bool IsSelected
        {
            get => _isSelected;
            set
            {
                if (_isSelected != value)
                {
                    _isSelected = value;
                    OnPropertyChanged(nameof(IsSelected));
                }
            }
        }

        private bool _isExpanded = false;

        [XmlIgnore]
        public bool IsExpanded
        {
            get => _isExpanded;
            set
            {
                if (_isExpanded != value)
                {
                    _isExpanded = value;
                    OnPropertyChanged(nameof(IsExpanded));
                }
            }
        }
        public TestCase()
        {
            this.TestMetadata = new Metadata();
            TestSteps = new List<Step>();
        }

        // Custom method for deep copying
        public TestCase DeepCopy()
        {
            // Create a new TestCase instance
            var clonedTestCase = new TestCase
            {
                // Copy the simple properties
                subFolderName = this.subFolderName,

                // Deep copy the complex objects (Metadata and List<Step>)
                TestMetadata = new Metadata
                {
                    Name = this.TestMetadata.Name,
                    FileName = this.TestMetadata.FileName,
                    Description = this.TestMetadata.Description,
                    VersionNumber = this.TestMetadata.VersionNumber,
                    DateCreated = this.TestMetadata.DateCreated,
                    LastModified = this.TestMetadata.LastModified
                },

                TestSteps = new List<Step>()
            };
            foreach (var step in this.TestSteps)
            {
                Step temp = new Step
                {
                    StepName = step.StepName,
                    StepAccount = step.StepAccount,
                    StepResource = step.StepResource,
                    StepAction = step.StepAction,
                    StepDescription = step.StepDescription,
                    StepExpectedResult = step.StepExpectedResult,
                    FrameworkName = step.FrameworkName,
                    VariableList = step.VariableList
                };
                clonedTestCase.TestSteps.Add(temp);

            }

            // Deep copy of private fields
            clonedTestCase._isSelected = false;
            clonedTestCase._isExpanded = false;

            return clonedTestCase;
        }

        // Compares test cases (ignoring UUID, subFolder, isSelected, and isExpanded.
        public bool EqualsTo(TestCase other)
        {
            // Check if the other object is null or if it's the same instance
            if (other == null)
            {
                Debug.WriteLine($"Same Instance");
                return false;
            }

            // Compare the non-UUID fields
            // FileName isn't included because it is called after a testcase is created AND is the same as name anyways
            bool isEqual =
                this.TestMetadata.Name == other.TestMetadata.Name &&
                //this.TestMetadata.FileName == other.TestMetadata.FileName &&
                this.TestMetadata.Description == other.TestMetadata.Description;
            //this.TestMetadata.DateCreated == other.TestMetadata.DateCreated;
            //this.TestMetadata.LastModified == other.TestMetadata.LastModified;

            if (!isEqual)
            {
                return isEqual;
            }
            // Compare the TestSteps (you could either compare their contents or the references, depending on the requirement)
            if (this.TestSteps.Count != other.TestSteps.Count)
            {
                return false;
            }

            for (int i = 0; i < this.TestSteps.Count; i++)
            {
                var step1 = this.TestSteps[i];
                var step2 = other.TestSteps[i];

                if (step1.StepName != step2.StepName ||
                    //step1.StepAccount != step2.StepAccount ||
                    //step1.StepResource != step2.StepResource ||
                    step1.StepAction != step2.StepAction ||
                    step1.StepDescription != step2.StepDescription ||
                    step1.StepExpectedResult != step2.StepExpectedResult ||
                    step1.FrameworkName != step2.FrameworkName ||
                    step1.VariableList != step2.VariableList)
                {
                    return false;
                }
            }

            return true;
        }

        public TestCase AddMetadata(Metadata testMetadata)
        {
            this.TestMetadata = testMetadata;
            return this;
        }

        public TestCase AddTestSteps(List<Step> testSteps)
        {
            this.TestSteps = testSteps;
            return this;
        }
        // Override ToString() to output all members of the TestCase
        public override string ToString()
        {
            StringBuilder sb = new StringBuilder();

            sb.AppendLine($"TestCase: {TestMetadata.Name}");
            sb.AppendLine($"Version: {TestMetadata.VersionNumber}");
            sb.AppendLine($"Description: {TestMetadata.Description}");
            sb.AppendLine($"LastModified: {TestMetadata.LastModified}");

            sb.AppendLine("TestSteps:");
            foreach (var step in TestSteps)
            {
                sb.AppendLine($"  Step: {step.ToString()}");
            }

            return sb.ToString();
        }

        public event PropertyChangedEventHandler PropertyChanged;
        public virtual void OnPropertyChanged(string propertyName)
        {
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(propertyName));
        }
    }

    public class Metadata
    {
        public String Name { get; set; }
        public String FileName { get; set; }
        public String Description { get; set; }
        public ushort VersionNumber { get; set; }
        public DateTime DateCreated { get; set;  }
        public DateTime LastModified { get; set; }
    }

    public class Step
    {
        [XmlElement("Name")]
        public String StepName { get; set; }
        [XmlElement("AccountID")]
        public String StepAccount { get; set; }
        [XmlElement("ResourceID")]
        public String StepResource { get; set; }
        [XmlElement("Action")]
        public String StepAction { get; set; } /* String filepath of script to execute (for now) (more to work on) */
        [XmlElement("ActionDescription")]
        public String StepDescription { get; set; }
        [XmlElement("ExpectedResult")]
        public Boolean StepExpectedResult { get; set; } = true;
        [XmlElement("VariableList")]
        public List<Variable> VariableList { get; set; }
        [XmlElement("FrameworkName")]
        public String FrameworkName { get; set; }

        // Override ToString() for TestStep
        public override string ToString()
        {
            StringBuilder sb = new StringBuilder();

            sb.AppendLine($"Step Name: {StepName}");
            sb.AppendLine($"Account ID: {StepAccount}");
            sb.AppendLine($"Resource ID: {StepResource}");
            sb.AppendLine($"Action: {StepAction}");
            sb.AppendLine($"Action Description: {StepDescription}");
            sb.AppendLine($"Expected Result: {StepExpectedResult}");
            sb.AppendLine($"Framework Name: {FrameworkName}");
            sb.AppendLine($"Variables: {VariableList}");

            return sb.ToString();
        }

    }

    public class Variable {
        [XmlAttribute]
        public String Name { get; set; }
        [XmlAttribute]
        public String Value { get; set; }
    }
}
