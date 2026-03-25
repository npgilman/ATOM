using ATOM.Configuration;
using ATOM.DataStructures;
using ATOM.Framework.Serializer;
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Security.Cryptography.X509Certificates;
using System.Threading;
using System.Threading.Tasks;
using System.Windows;

namespace ATOM.Framework
{
    /// <summary>
    /// Class <c>Executor</c> responsible for handling execution of <c>TestCase</c>s and data collection for <c>ReportData</c>
    /// </summary>
    internal class Executor
    {
        /// <summary>
        /// Enum outlining possible Executor states
        /// </summary>
        public enum ExecutorState
        {
            Running,
            Stopping,
            Pausing,
            Ready
        }

        public ExecutorState state = ExecutorState.Ready;

        private static Executor _instance;
        private iFileWriter<ReportData> ReportWriter;
        private iFileWriter<TestCase> TestCaseWriter;

        // pausing variable
        private ManualResetEventSlim _pauseEvent = new ManualResetEventSlim(true); // Initially not paused

        private Executor()
        {
            ReportWriter = XMLFileWriter<ReportData>.Instance;
            TestCaseWriter = XMLFileWriter<TestCase>.Instance;

        }
        public static Executor Instance
        {
            get
            {
                if (_instance == null)
                {
                    _instance = new Executor();
                }
                return _instance;
            }
        }

        /// <summary>
        /// Execute one or more tests
        /// </summary>
        /// <param name="TestIDs">An array of filepaths for the </param>
        public void RunTests(String[] TestIDs, Action value)
        {

            // Allow the tests to run on a separate thread than the UI
            Task.Run(() =>
            {
                state = ExecutorState.Running;
                ReportData reportData = new ReportData
                {
                    ReportID = DateTime.UtcNow.ToString("yyyy-MM-dd_HH-mm-ss"),
                    NumberOfTests = (ushort)TestIDs.Length
                };

                DateTime dateTime = DateTime.Now;
                foreach (String TestCase in TestIDs)
                {
                    if (Instance.state == ExecutorState.Stopping)
                    {
                        Debug.WriteLine("Stopping");
                        break;
                    }
                    TestCase current = TestCaseWriter.Read(TestCase);
                    TestData result = RunTest(current.TestSteps);

                    // add test case data
                    result.Name = current.TestMetadata.Name;
                    result.Description = current.TestMetadata.Description;
                    result.TestID = TestCase;

                    if (result.Success)
                        reportData.NumberOfPasses++;
                    else
                        reportData.NumberOfFailures++;

                    reportData.TestResults.Add(result);
                }
                reportData.Duration = ((ushort)(DateTime.Now - dateTime).TotalMilliseconds);

                // for saving test reports
                ReportWriter.Write(ConfigurationManagement.Config().LogDirectory + "/" + reportData.ReportID + ".xml", reportData);

                // for current test results overview
                ReportWriter.Write(ConfigurationManagement.Config().LogDirectory + "/TestResults.xml", reportData);

                state = ExecutorState.Ready;
                Application.Current.Dispatcher.Invoke(value);
            });
        }

        /// <summary>
        /// Run a single test given a list of <c>Step</c>s defined in the Procedure section of <c>TestCase</c>
        /// </summary>
        /// <param name="steps"></param>
        /// <returns>Struct of data collected for completed test</returns>
        public TestData RunTest(List<Step> steps)
        {
            TestData data = new TestData();
            DateTime dateTime = DateTime.Now;
            Boolean exitedEarly = false;
            foreach (Step step in steps)
            {
                // if _pauseEvent is reset: wait until set.
                _pauseEvent.Wait();
                // this can be moved to whereever we want to enable stopping
                if (Instance.state == ExecutorState.Stopping)
                {
                    Debug.WriteLine("Stopping");
                    break;
                }
                StepData stepData = RunStep(step);
                data.StepResults.Add(stepData);

                if (!stepData.Success)
                {
                    exitedEarly = true;
                    break;
                }
            }
            data.StartTime = dateTime;
            data.Success = !exitedEarly;
            data.Duration = ((ushort)(DateTime.Now - dateTime).TotalMilliseconds);

            return data;
        }

        /// <summary>
        /// Runs a single step and collects the result
        /// </summary>
        /// <param name="step"></param>
        /// <returns>Boolean result of step</returns>
        public StepData RunStep(Step step) {
            StepData stepData = new StepData();
            stepData.Action = step.StepAction;
            String argument = "";
            if (step.VariableList.Count != 0)
            {
                foreach (Variable variable in step.VariableList)
                {
                    Type varType = (variable.Value).GetType();
                    Console.WriteLine("Variable: " + variable.Name + " " + variable.Value + ", " + varType);
                    argument += " -" + variable.Name + " ";
                    argument += "\"" + variable.Value + "\"";
                }
            }
            ProcessStartInfo processStartInfo = new ProcessStartInfo
            {
                FileName = ConfigurationManagement.Config().GetPath(step.FrameworkName),
                // to pass variables, add things like -name \"{name}\" -age {age}
                // where string name = "name" & int age  = 45, etc in here
                // powershell script should include something like the following
                /*
                 *  param(
                        [string]$name,
                        [int]$age
                    )
                 */
                //Arguments = step.StepAction + " ",

                // line below specific to powershell and will be replaced when we can get better parameterization
                Arguments = $"-NoProfile -ExecutionPolicy Bypass -File \"{ConfigurationManagement.Config().ScriptsDirectory + "/" + step.StepAction}\" {argument}",
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                WorkingDirectory = ConfigurationManagement.Config().WorkingDirectory,
            };

            Process process = new Process { StartInfo = processStartInfo };
            process.Start();
            string output = process.StandardOutput.ReadToEnd();
            string errors = process.StandardError.ReadToEnd();
            process.WaitForExit();
            stepData.OutputLogs = output;
            stepData.ErrorLogs = errors;

            if (!string.IsNullOrEmpty(errors))
            {
                Console.WriteLine("Errors:");
                Console.WriteLine(errors);
                stepData.Success = false;
            } else
            {
                stepData.Success = true;
            }
            
            return stepData;
        }

        /// <summary>
        /// Signal the executor to pause
        /// </summary>
        internal void PauseTests()
        {
            if(state == ExecutorState.Running)
            {
                state = ExecutorState.Pausing;
                _pauseEvent.Reset();
            }
            
        }

        internal void ResumeTests()
        {
            if(state == ExecutorState.Pausing)
            {
                state = ExecutorState.Running;
                _pauseEvent.Set();
            }
            
        }

        /// <summary>
        /// Signal the executor to end preemptively
        /// </summary>
        internal void StopTests()
        {
            state = ExecutorState.Stopping;
            _pauseEvent.Set(); //If paused, resume to that tests can exit.
        }
    }
}
