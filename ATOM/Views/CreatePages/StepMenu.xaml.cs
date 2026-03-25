using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Security.Cryptography;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Effects;
using ATOM.Configuration;
using ATOM.DataStructures;
using ATOM.Framework;

namespace ATOM.Views.CreatePages
{
    /// <summary>
    /// Interaction logic for StepMenu.xaml
    /// </summary>
    public partial class StepMenu : UserControl
    {
        //Step step = new Step();
        String StepName;
        String StepAccount;
        String StepResource;
        String StepAction;
        String StepDescription;
        String FrameworkName;
        Boolean StepExpectedResult;
        List<Variable> VariableList = new List<Variable>();

        Dictionary<string, string> vars = new Dictionary<string, string>();

        Boolean _addStep = true;
        public StepMenu(Step s)
        {
            InitializeComponent();

            // if the step object being passed in isn't null
            if (s != null)
            {
                StepName = s.StepName;
                StepAccount = s.StepAccount;
                StepResource = s.StepResource;
                StepAction = s.StepAction;
                StepDescription = s.StepDescription;
                FrameworkName = s.FrameworkName;
                StepExpectedResult = s.StepExpectedResult;

                ((TextBox)this.FindName("StepNameTB")).Text = StepName;
                ((TextBox)this.FindName("ActionDescription")).Text = StepDescription;
                ((ComboBox)this.FindName("MachineBox")).Text = StepAccount.ToString(); // account combo gbox
                Console.WriteLine(StepAccount.ToString());
                ((ComboBox)this.FindName("ResourceBox")).Text = StepResource.ToString(); // resource combo gbox
                Console.WriteLine(StepResource.ToString());
                ((Button)this.FindName("FileSelect")).Content = StepAction;
                //((TextBox)this.FindName("StepDescriptionTB")).Text = StepDescription;
                //((TextBox)this.FindName("FrameworkName")).Text = FrameworkName;
                ((ComboBox)this.FindName("ExpectedResultBox")).Text = StepExpectedResult ? "Pass" : "Fail";

                if (s.VariableList != null)
                {
                    StackPanel varPanel = ((StackPanel)this.FindName("VarsPanel"));
                    varPanel.Children.Clear();

                    foreach (Variable variable in s.VariableList)
                    {
                        StackPanel varInput = new StackPanel
                        {
                            Orientation = Orientation.Horizontal,
                            HorizontalAlignment = HorizontalAlignment.Stretch,
                            Margin = new Thickness(0, 5, 0, 5)
                        };

                        TextBlock title = new TextBlock
                        {
                            Text = variable.Name + ":",
                            FontSize = 18,
                            Width = 120,
                            TextWrapping = TextWrapping.Wrap,
                            VerticalAlignment = VerticalAlignment.Center
                        };

                        TextBox input = new TextBox
                        {
                            FontSize = 16,
                            TextWrapping = TextWrapping.Wrap,
                            Width = 200,
                            VerticalAlignment = VerticalAlignment.Center,
                            Foreground = Brushes.White,
                            Background = Brushes.Transparent,
                            BorderBrush = Brushes.Transparent,
                            Text = variable.Value
                        };

                        Border inputBorder = new Border
                        {
                            Width = 200,
                            Height = 40,
                            Background = (Brush)new BrushConverter().ConvertFromString("#555355"),
                            BorderBrush = Brushes.Transparent,
                            CornerRadius = new CornerRadius(20),
                            Padding = new Thickness(10, 0, 10, 0),
                            Child = input,
                            Effect = new DropShadowEffect
                            {
                                Color = Colors.Black,
                                Direction = 270,
                                ShadowDepth = 4,
                                BlurRadius = 6,
                                Opacity = 0.18
                            }
                        };

                        varInput.Children.Add(title);
                        varInput.Children.Add(inputBorder);

                        // Live updates to value
                        input.TextChanged += (senderL, eL) => variable.Value = input.Text;

                        varPanel.Children.Add(varInput);
                    }
                }
            }
        }

        public void AddStep()
        {
            // only add the step if hasn't been deleted
            if (_addStep)
            {
                foreach (KeyValuePair<string, string> var in vars)
                {
                    VariableList.Add(new Variable { Name = var.Key, Value = var.Value });
                }
                TestManager.Instance.AddStep(StepName, StepAccount, StepResource, StepAction, StepDescription, StepExpectedResult, FrameworkName, VariableList);
            }
        }

        public void updateStepNumber(int number)
        {
            StepNumber.Text = "Step " + number.ToString() + ":";
        }

        private void setStepNumber(StackPanel parent)
        {

            for (int i = 0; i < parent.Children.Count - 1; i++)
            {
                var currentStep = parent.Children[i] as StepMenu;
                if (currentStep != null)
                {
                    currentStep.updateStepNumber(i + 1);
                }
            }
        }
        private void StepName_TextChanged(object sender, TextChangedEventArgs e)
        {
            StepName = ((TextBox)sender).Text;
        }
        private void DeleteStepClick(object sender, RoutedEventArgs e)
        {
            var parent = this.Parent as StackPanel;
            parent?.Children.Remove(this);
            _addStep = false;
            setStepNumber(parent);
        }

        private void SelectFile(object sender, RoutedEventArgs e)
        {
            try
            {
                Microsoft.Win32.OpenFileDialog openFileDlg = new Microsoft.Win32.OpenFileDialog();
                Nullable<bool> result = openFileDlg.ShowDialog();
                if (result == true)
                {
                    String file = System.IO.Path.GetFileName(openFileDlg.FileName);
                    FileSelect.Content = file;
                    StepAction = file;

                    // set framework based on extention: add extentions for new frameworks here!
                    switch (System.IO.Path.GetExtension(file))
                    {
                        case ".ps1":
                            FrameworkName = "PowerShell";
                            break;
                        default:
                            FrameworkName = "Unfamiliar Framework";
                            break;
                    }

                    // Grab parameters from specified script
                    Dictionary<string, (object, string)> res = Utils.GetScriptParameters(openFileDlg.FileName);

                    // Create dynamic UI fields for each param
                    StackPanel varPanel = ((StackPanel)this.FindName("VarsPanel"));
                    varPanel.Children.Clear();

                    foreach (KeyValuePair<string, (object, string)> kp in res)
                    {
                        StackPanel varInput = new StackPanel
                        {
                            Orientation = Orientation.Horizontal,
                            HorizontalAlignment = HorizontalAlignment.Stretch,
                            Margin = new Thickness(0, 5, 0, 5)
                        };

                        // param name
                        TextBlock title = new TextBlock
                        {
                            Text = kp.Key + ":",
                            FontSize = 18,
                            Width = 120,
                            TextWrapping = TextWrapping.Wrap,
                            VerticalAlignment = VerticalAlignment.Center
                        };

                        // text input
                        TextBox input = new TextBox
                        {
                            FontSize = 16,
                            TextWrapping = TextWrapping.Wrap,
                            Width = 200,
                            VerticalAlignment = VerticalAlignment.Center,
                            Foreground = Brushes.White,
                            Background = Brushes.Transparent,
                            BorderBrush = Brushes.Transparent
                        };

                        if (kp.Value.Item1 != null)
                        {
                            input.Text = kp.Value.Item1.ToString();
                            UpdateParamValue(kp.Key, input.Text);
                        }

                        // border for textbox
                        Border inputBorder = new Border
                        {
                            Width = 200,
                            Height = 40,
                            Background = (Brush)new BrushConverter().ConvertFromString("#555355"),
                            BorderBrush = Brushes.Transparent,
                            CornerRadius = new CornerRadius(20),
                            Padding = new Thickness(10, 0, 10, 0),
                            Child = input,
                            Effect = new DropShadowEffect
                            {
                                Color = Colors.Black,
                                Direction = 270,
                                ShadowDepth = 4,
                                BlurRadius = 6,
                                Opacity = 0.18
                            }
                        };

                        varInput.Children.Add(title);
                        varInput.Children.Add(inputBorder);

                        input.TextChanged += (senderL, eL) => UpdateParamValue(kp.Key, input.Text);

                        varPanel.Children.Add(varInput);
                    }

                }
            }
            catch (Exception ex)
            {
                MessageBox.Show($"Error: {ex.Message}");
            }
        }

        private void AccountBox_SelectionChanged(object sender, SelectionChangedEventArgs e)
        {
            ComboBoxItem accountItem = (ComboBoxItem)MachineBox.SelectedItem;
            StepAccount = accountItem?.Content?.ToString() ?? String.Empty;
        }

        private void ResourceBox_SelectionChanged(object sender, SelectionChangedEventArgs e)
        {
            ComboBoxItem resourceItem = (ComboBoxItem)ResourceBox.SelectedItem;
            StepResource = resourceItem?.Content?.ToString() ?? String.Empty;
        }

        private void ExpectedResultBox_SelectionChanged(object sender, SelectionChangedEventArgs e)
        {
            ComboBoxItem resultItem = (ComboBoxItem)ExpectedResultBox.SelectedItem;
            string result = resultItem.Content.ToString();
            if (result == "Pass")
            {
                StepExpectedResult = true;
            }
            else
            {
                StepExpectedResult = false;
            }
        }

        private void ActionDescription_TextChanged(object sender, TextChangedEventArgs e)
        {
            StepDescription = ((TextBox)sender).Text;
        }

        private void UpdateParamValue(string key, string value)
        {
            vars[key] = value;
        }
        public void UpdateVariableListFromUI()
        {
            Debug.WriteLine($"{StepName}");

            StackPanel varPanel = ((StackPanel)this.FindName("VarsPanel"));
            if (varPanel == null || VariableList == null)
            {
                return;
            }

            // Assuming each child is a StackPanel with two children: a TextBlock and a Border with a TextBox child.
            foreach (var child in varPanel.Children)
            {
                if (child is StackPanel stack)
                {
                    // Get the name from the TextBlock (if you stored it there), and then the TextBox value.
                    if (stack.Children.Count >= 2)
                    {
                        // TextBlock is at index 0 and Border containing the TextBox is at index 1.
                        TextBlock tb = stack.Children[0] as TextBlock;
                        Border border = stack.Children[1] as Border;
                        if (tb != null && border != null && border.Child is TextBox input)
                        {
                            // Remove the colon if it's appended.
                            string variableName = tb.Text.TrimEnd(':');
                            // add the variable name and value to the map
                            vars[variableName] = input.Text;                           
                        }
                    }
                }
            }
        }
    }


        
}
