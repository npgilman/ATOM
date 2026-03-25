using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Xml.Serialization;

namespace ATOM.DataStructures
{
    [XmlRoot("ReportData")]
    public class ReportData
    {
        public String ReportID { get; set; }
        public UInt16 NumberOfTests { get; set; }
        public UInt16 NumberOfPasses { get; set; }
        public UInt16 NumberOfFailures { get; set; }
        public UInt16 Duration { get; set; }

        [XmlArray("TestResults")]
        [XmlArrayItem("TestData")]
        public List<TestData> TestResults { get; set; } = new List<TestData>();
    }

    public class TestData
    {
        public String TestID { get; set; }
        public String Name { get; set; }
        public String Description { get; set; }
        public UInt16 Duration { get; set; }
        public Boolean Success { get; set; }
        public DateTime StartTime { get; set; }
        public List<StepData> StepResults { get; set; } = new List<StepData>();
    }

    public class StepData
    {
        public String Action { get; set; }
        public String OutputLogs { get; set; }
        public String ErrorLogs { get; set; }
        public Boolean Success { get; set; }
    }
}
