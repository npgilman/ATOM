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

namespace ATOM.Views.CreatePages
{
    /// <summary>
    /// Interaction logic for CreateMenu.xaml
    /// </summary>
    public partial class CreateMenu : UserControl
    {
        private List<StepMenu> _steps = new List<StepMenu>();
        public CreateMenu()
        {
            InitializeComponent();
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
                if (currentStep != null) {
                    currentStep.updateStepNumber(i + 1);
                }
            }
        }
    }

}
