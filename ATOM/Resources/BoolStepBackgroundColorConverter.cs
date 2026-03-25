using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Data;
using System.Windows.Media;

namespace ATOM.Resources
{
    internal class BoolStepBackgroundColorConverter : IValueConverter
    {
        public object Convert(object value, Type targetType, object parameter, CultureInfo culture)
        {
            if (value is bool isPassed)
            {
                return isPassed ? (SolidColorBrush)new BrushConverter().ConvertFrom("#829481") : (SolidColorBrush)new BrushConverter().ConvertFrom("#948281");
            }
            return Brushes.Gray;
        }

        public object ConvertBack(object value, Type targetT, object parameter, CultureInfo culture)
        {
            throw new NotImplementedException();
        }
    }
}
