using System;
using System.Collections.Generic;

namespace ATOM.DataStructures
{
    public class Config
    {
        public String ReportDirectory { get; set; } = null;
        public String TestCaseDirectory { get; set; } = null;
        public String ScriptsDirectory { get; set; } = null;
        public String LogDirectory { get; set; } = null;
        public String WorkingDirectory { get; set; } = null;
        public List<SupportedFramework> SupportedFrameworks { get; set; } = new List<SupportedFramework>();

        public String GetPath(String FrameworkName)
        {
            foreach (SupportedFramework s in SupportedFrameworks)
            {
                if (s.Name.Equals(FrameworkName))
                {
                    return s.Path;
                }
            }
            return null;
        }
    }

    public class SupportedFramework
    {
        public String Name { get; set; } = null;
        public String Path { get; set; } = null;
    }
}
