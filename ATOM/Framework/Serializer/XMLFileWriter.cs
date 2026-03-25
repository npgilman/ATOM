using System.IO;
using System.Xml.Serialization;

namespace ATOM.Framework.Serializer
{
    internal class XMLFileWriter<T> : iFileWriter<T>
    {
        private static XMLFileWriter<T> _instance;

        private XmlSerializer serializer;
        private XMLFileWriter() { 
            serializer = new XmlSerializer(typeof(T));
        }
        public static XMLFileWriter<T> Instance
        {
            get
            {
                // Lazy initialization of the singleton instance
                if (_instance == null)
                {
                    _instance = new XMLFileWriter<T>();
                }
                return _instance;
            }
        }

        public T Read(string path)
        {
            using (FileStream fileStream = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.Read))
            {
                return (T)serializer.Deserialize(fileStream);
            }
        }

        public void Write(string path, T value)
        {
            using (FileStream fileStream = new FileStream(path, FileMode.Create))
            {
                serializer.Serialize(fileStream, value);
            }
        }
    }
}
