using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace ATOM.Framework.Serializer
{
    internal interface iFileWriter<T>
    {
        T Read(string path);
        void Write(string path, T value);
    }
}
