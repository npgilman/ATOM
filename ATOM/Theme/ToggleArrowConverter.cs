using System;
using System.Globalization;
using System.Windows.Data;

namespace ATOM.Theme
{
    public class ToggleArrowConverter : IValueConverter
    {
        public object Convert(object value, Type targetType, object parameter, CultureInfo culture)
        {
            if (value is bool IsChecked)
            {
                return IsChecked ? "▲" : "▼"; // "▲" for up arrow (expanded), "▼" for down arrow (collapsed)
            }
            return "▼"; // Default to down arrow if value is not boolean or is null
        }

        public object ConvertBack(object value, Type targetType, object parameter, CultureInfo culture)
        {
            throw new NotImplementedException();
        }
    }
}
