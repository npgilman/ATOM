using System;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.Collections;
using System.Management.Automation;
using System.Text.RegularExpressions;
using System.IO;

namespace ATOM.Framework
{
    public class Utils
    {
        public static Dictionary<string, (object, string)> GetScriptParameters(string scriptPath)
        {
            var parameterMap = new Dictionary<string, (object, string)>();

            // Read script file
            string scriptContent = File.ReadAllText(scriptPath);

            // Match the first param() block
            Match paramBlockMatch = Regex.Match(scriptContent, @"^\s*param\s*\(([^)]*)\)", RegexOptions.Singleline | RegexOptions.IgnoreCase);
            if (!paramBlockMatch.Success)
            {
                Console.WriteLine("No param() block found at the top of the script.");
                return parameterMap; // Return empty dictionary if no param block is found
            }

            string paramBlock = paramBlockMatch.Groups[1].Value; // Extract inside of param()

            // Regular expression to match parameters inside the param() block
            string pattern = @"\[([^\]]+)\]\s*\$(\w+)(?:\s*=\s*([^\r\n,]+))?";
            Regex regex = new Regex(pattern);

            // Find matches within the extracted param() block
            MatchCollection matches = regex.Matches(paramBlock);
            foreach (Match match in matches)
            {
                if (match.Groups.Count >= 3)
                {
                    string paramType = match.Groups[1].Value.Trim();
                    string paramName = match.Groups[2].Value.Trim();
                    string paramValue = match.Groups[3].Success ? match.Groups[3].Value.Trim() : null; // Null if no default

                    // Convert value based on type if a default exists
                    object typedValue = paramValue != null ? ConvertValue(paramValue, paramType) : null;

                    parameterMap[paramName] = (typedValue, paramType);
                }
            }

            return parameterMap;
        }

        public static object ConvertValue(string value, string type)
        {
            try
            {
                switch (type)
                {
                    case "int":
                    case "System.Int32":
                        return int.Parse(value);

                    case "string":
                    case "System.String":
                        return value.Trim('"'); // Remove quotes

                    case "bool":
                    case "System.Boolean":
                        return bool.Parse(value);

                    case "double":
                    case "System.Double":
                        return double.Parse(value);

                    default:
                        return value; // Return as string if type is unknown
                }
            }
            catch
            {
                return value; // Return as string if conversion fails
            }
        }
    }
}
