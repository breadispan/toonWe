using Newtonsoft.Json;

namespace runner;

internal class Program
{
    static async Task Main(string[] args)
    {
        if (args.Length == 0)
        {
            Console.WriteLine("Usage: runner <story‑text>");
            return;
        }

        var config = JsonConvert.DeserializeObject<Configuration>(File.ReadAllText("config.json"));

        string story = args[0];
        var builder = new LLMBuilder(config);
        builder.Generate(story);
    }
}
