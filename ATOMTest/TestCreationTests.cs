using Microsoft.VisualStudio.TestTools.UnitTesting;
using System.IO;

using ATOM;
using ATOM.Framework;
using ATOM.Configuration;
using ATOM.DataStructures;

namespace ATOMTest
{
    [TestClass]
    public class TestCreationTests
    {
        [TestMethod]
        public void CreateEmptyTest()
        {
            string expectedPath = ConfigurationManagement.Config().TestCaseDirectory + "\\" + ".xml";

            if (File.Exists(expectedPath))
            {
                Assert.Fail(expectedPath + " already exists. Remove it and rerun this test.");
            }

            TestManager.Instance.InitTestCase();
            //TestManager.Instance.BuildTestCase();

            Assert.IsTrue(File.Exists(expectedPath), "Failed to create test case at " + expectedPath);
        }
    }
}
