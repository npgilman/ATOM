using ATOM.Framework.Serializer;
using ATOM.DataStructures;
using System;
using System.Data;
using System.IO;
using System.Collections.Generic;
using ATOM.Configuration;
using System.Text.RegularExpressions;
using System.Diagnostics;
using System.Xml.Linq;

namespace ATOM.Framework
{
    /// <summary>
    /// Class <c>TestManager</c> handles the creation and modification of TestCases as represented by <c>TestCase.cs</c>
    /// </summary>
    public class TestManager
    {
        private static TestManager _instance;
        private iFileWriter<TestCase> FileWriter;
        private TestCase _testCase = null;
        
        private TestManager()
        {
            FileWriter = XMLFileWriter<TestCase>.Instance;
        }
        public static TestManager Instance
        {
            get
            {
                if (_instance == null)
                {
                    _instance = new TestManager();
                }
                return _instance;
            }
        }

        /// <summary>
        /// Initialize a new test case to create
        /// </summary>
        public void InitTestCase()
        {
            _testCase = new TestCase();
        }

        // Access an existing test case to modify
        public void SetTestCase(TestCase test)
        {
            _testCase = test;
        }

        /// <summary>
        /// Add metadata to the test case being currently built
        /// </summary>
        /// <param name="Name"></param>
         
        public void AddName(String Name)
        {
            _testCase.TestMetadata.Name = Name;
            _testCase.TestMetadata.DateCreated = DateTime.Now;
        }
        /// <param name="FileName"></param>

        public void AddFileName(String FileName)
        {
            _testCase.TestMetadata.FileName = FileName;
        }
        /// <param name="Description"></param>

        public void AddDescription(String Description)
        {
            _testCase.TestMetadata.Description = Description;
        }
        /// <param name="VersionNumber"></param>
        
        public void AddVersionNumber(ushort VersionNumber)
        {
            _testCase.TestMetadata.VersionNumber = VersionNumber;
        }

        //Delete if works
        //public void AddMetadata(String Name, String Description, UInt16 VersionNumber)
        //{
        //    _testCase.TestMetadata = new Metadata
        //    {
        //        Name = Name,
        //        Description = Description,
        //        VersionNumber = VersionNumber,
        //        DateCreated = DateTime.Now,
        //        LastModified = DateTime.Now
        //    };
        //}

        /// <summary>
        /// Add a step to the test case being currently built
        /// </summary>
        /// <param name="Name">Name of the step</param>
        /// <param name="AccountID">ID of the account to use for step execution</param>
        /// <param name="ResourceID">ID of the resource to use for step execution</param>
        /// <param name="scriptPath">Path to the script which should be run for the current step</param>
        /// <param name="expected">Expected result of the script</param>
        public void AddStep(String Name, String AccountID, String ResourceID, String scriptPath, String Description, Boolean expected, String framework, List<Variable> variableList)
        {
            _testCase.TestSteps.Add(new Step
            {
                StepName = Name,
                StepAccount = AccountID,
                StepResource = ResourceID,
                StepAction = scriptPath,
                StepDescription = Description,
                StepExpectedResult = expected,
                FrameworkName = framework,
                VariableList = variableList
            });
        }

        /// <summary>
        ///  Insert a step to the test case being currently built
        /// </summary>
        /// <param name="index">Which index to insert the test at in the TestSteps list</param>
        /// <param name="AccountID">ID of the account to use for step execution</param>
        /// <param name="ResourceID">ID of the resource to use for step execution</param>
        /// <param name="scriptPath">Path to the script which should be run for the current step</param>
        /// <param name="expected">Expected result of the script</param>
        //public void InsertStep(int index, String AccountID, String ResourceID, String scriptPath, String Description, Boolean expected, String framework, List<Variable> variableList)
        //{
        //    _testCase.TestSteps.Insert(index,
        //        new Step
        //        {
        //            StepName = Name,
        //            StepAccount = AccountID,
        //            StepResource = ResourceID,
        //            StepAction = scriptPath,
        //            StepDescription = Description,
        //            StepExpectedResult = expected,
        //            FrameworkName = framework,
        //            VariableList = variableList
        //        });
        //}

        /// <summary>
        /// Removes the step at a given index
        /// </summary>
        /// <param name="index">Index of step to remove</param>
        public void RemoveStep(int index)
        {
            _testCase.TestSteps.RemoveAt(index);
        }

        public void RemoveAllSteps()
        {
            _testCase.TestSteps.Clear();
        }

        /// <summary>
        /// Writes the test case to disk based on the configured test directory.
        /// </summary>
        public TestCase BuildTestCase(string subfolder)
        {
            _testCase.TestMetadata.FileName = _testCase.TestMetadata.Name + ".xml";

            string path = ConfigurationManagement.Config().TestCaseDirectory + "/" + subfolder + "/" + _testCase.TestMetadata.FileName;

            // Check if the file already exists and delete it before writing the new one
            if (File.Exists(path))
            {
                File.Delete(path);
            }

            // Write the test case to the file (this will now always write a fresh version)
            FileWriter.Write(path, _testCase);

            // Save the created test case and clear the original reference
            TestCase createdTestCase = _testCase;
            _testCase = null;

            return createdTestCase;
        }

        internal void ReadTestCase(string path)
        {
            _testCase = FileWriter.Read(path);
        }

        public TestCase GetTestCase()
        {
            return _testCase;
        }
    }
}
