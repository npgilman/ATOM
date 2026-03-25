using System.Windows;

using ATOM.Framework;

namespace ATOM
{
    /// <summary>
    /// Interaction logic for App.xaml
    /// </summary>
    public partial class App : Application
    {
        public App()
        {
            //Test();
        }

        public void Test()
        {
            ReportGenerator.Instance.Render("report1.xml");
        }
    }
}
