using ATOM.Configuration;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Xml.Xsl;

namespace ATOM.Framework
{
    public class ReportGenerator
    {
        private static ReportGenerator _instance;
        private XslCompiledTransform xslt;

        private ReportGenerator() {
            xslt = new XslCompiledTransform();
            xslt.Load("..\\..\\Theme\\ReportStyleSheets\\report.xsl");
        }

        public static ReportGenerator Instance
        {
            get
            {
                if (_instance == null)
                {
                    _instance = new ReportGenerator();
                }
                return _instance;
            }
        }


        public void Render(string reportXml)
        {
            string reportDir = ConfigurationManagement.Config().ReportDirectory;
            if (!File.Exists(reportDir + "/" + reportXml))
                throw new FileNotFoundException(reportDir + "/" + reportXml + " not found.");
            
            string name = reportXml.Substring(0, reportXml.LastIndexOf('.'));

            xslt.Transform(reportDir + "/" + reportXml, reportDir + "/" + name + ".html");
        }


    }
}
