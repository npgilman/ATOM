using ATOM.DataStructures;
using ATOM.Framework.Serializer;

namespace ATOM.Configuration
{
    public class ConfigurationManagement
    {
        private static ConfigurationManagement _instance;
        private iFileWriter<Config> ConfigReader;
        private Config Configuration;
        private string CONFIG_PATH = "../../config.xml";
        private ConfigurationManagement()
        {
            ConfigReader = XMLFileWriter<Config>.Instance;
            Configuration = ConfigReader.Read(CONFIG_PATH);
        }

        public static Config Config()
        {
            return Instance.Configuration;
        }
        public static ConfigurationManagement Instance
        {
            get
            {
                if (_instance == null)
                {
                    _instance = new ConfigurationManagement();
                }
                return _instance;
            }
        }
        
    }
}
