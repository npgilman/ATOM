using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.CompilerServices;
using System.Text;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Data;
using System.Windows.Documents;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Navigation;
using System.Windows.Shapes;
using ATOM.DataStructures;
using ATOM.Framework;
using ATOM.Views.CreatePages;

namespace ATOM.Views.EditPages
{
    /// <summary>
    /// Interaction logic for EditMenu.xaml
    /// </summary>
    public partial class EditMenu : UserControl
    {
        public List<StepMenu> _steps = new List<StepMenu>();
        public EditMenu(TestCase testCase)
        {
            InitializeComponent();

            //shouldn't have to check if testCase != null
            foreach (Step s in testCase.TestSteps)
            {
                var newStep = new StepMenu(s);
                _steps.Add(newStep);
                newStep.Margin = new Thickness(0, 0, 0, 20);

                StepContainer.Children.Insert(StepContainer.Children.Count - 1, newStep);
                setStepNumber();
            }
        }

        private void CreateStep(object sender, RoutedEventArgs e)
        {
            var newStep = new StepMenu(null);
            _steps.Add(newStep);
            newStep.Margin = new Thickness(0, 0, 0, 20);

            StepContainer.Children.Insert(StepContainer.Children.Count - 1, newStep);
            setStepNumber();
        }

        public void AddSteps()
        {
            foreach (var step in _steps)
            {
                step.AddStep();
            }
        }

        private void setStepNumber()
        {
            for (int i = 0; i < StepContainer.Children.Count - 1; i++)
            {
                var currentStep = StepContainer.Children[i] as StepMenu;
                if (currentStep != null)
                {
                    currentStep.updateStepNumber(i + 1);
                }
            }
        }
    }
}
