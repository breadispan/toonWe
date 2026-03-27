using Newtonsoft.Json;
using System.Diagnostics;

namespace runner;

internal class Program
{
    static void RunJson(Configuration config, string path)
    {
        var psi = new ProcessStartInfo(config.GodotPath)
        {
            WorkingDirectory = config.ProjectPath,
            Arguments = $@"-d main.tscn ""{path}""",
            CreateNoWindow = true,
        };

        var process = new Process
        {
            StartInfo = psi,
        };
        process.Start();
        process.WaitForExit();
    }

    static void Main(string[] args)
    {
        if (args.Length == 0)
        {
            Console.WriteLine("Usage: runner <story text>");
            return;
        }

        var config = JsonConvert.DeserializeObject<Configuration>(File.ReadAllText("config.json"));

        var story = args[0];
        var builder = new LLMBuilder(config);
        var jsonPath = builder.Generate(story);
        RunJson(config, jsonPath);
    }
}
