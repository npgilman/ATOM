using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Data;
using System.Windows.Documents;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Shapes;

namespace ATOM.Theme
{
    /// <summary>
    /// Interaction logic for ConfirmMessageBox.xaml
    /// </summary>
    public partial class ConfirmMessageBox : Window
    {
        public bool DialogResultValue { get; private set; }

        public ConfirmMessageBox(string title, string message, string cancelMessage, string confirmMessage)
        {
            InitializeComponent();
            TitleText.Text = title;
            MessageText.Text = message;
            CancelButton.Content = cancelMessage;
            ConfirmButton.Content = confirmMessage;

        }

        private void CancelButton_Click(object sender, RoutedEventArgs e)
        {
            DialogResultValue = false;
            this.DialogResult = false;
            this.Close();
        }

        private void ConfirmButton_Click(object sender, RoutedEventArgs e)
        {
            DialogResultValue = true;
            this.DialogResult = true;
            this.Close();
        }
    }
}
