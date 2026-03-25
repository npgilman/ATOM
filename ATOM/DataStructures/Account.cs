using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace ATOM.DataStructures
{
    public class Account
    {
        String Name { get; set; }
        String Username { get; set; }
        String Password { get; set; }

        Account(String name, String username, String password)
        {
            this.Name = name;
            this.Username = username;
            this.Password = password;
        }
    }
}
