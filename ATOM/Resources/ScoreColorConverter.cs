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
    internal class ScoreColorConverter : IValueConverter
    {
        public object Convert(object value, Type targetType, object parameter, CultureInfo culture)
        {
            if (value is string score && !string.IsNullOrEmpty(score))
            {
                // Example of a perfect score (you can adjust based on your logic)
                var parts = score.Split('/');
                if (parts.Length == 2 && int.TryParse(parts[0], out int passed) && int.TryParse(parts[1], out int total))
                {
                    if (passed == total) // Perfect score
                    {
                        return (SolidColorBrush)new BrushConverter().ConvertFrom("#34C759");
                    }
                    else
                    {
                        return (SolidColorBrush)new BrushConverter().ConvertFrom("#D46862"); // Non-perfect score
                    }
                }
            }
            return Brushes.Gray;
        }

        public object ConvertBack(object value, Type targetT, object parameter, CultureInfo culture)
        {
            throw new NotImplementedException();
        }
    }
}
