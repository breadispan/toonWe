using Newtonsoft.Json;
using System.ClientModel.Primitives;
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

    static void Prompt(Configuration config)
    {
        Console.WriteLine("Enter the story. It can be a title, or a short narrative.");
        Console.Write(">");
        var story = Console.ReadLine();
        if (story == null)
            return;
        var builder = new LLMBuilder(config);
        var jsonPath = builder.Generate(story);
        RunJson(config, jsonPath);
    }

    static IEnumerable<(string, Metadata)> FindStories(Configuration config)
    {
        var fullPath = Path.GetFullPath(config.OutputPath);
        foreach (var dir in Directory.EnumerateDirectories(Path.Combine(fullPath, "runs")))
        {
            var storyPath = Path.Combine(dir, "story.json");
            if (!File.Exists(storyPath))
                continue;
            var metaPath = Path.Combine(dir, "metadata.json");

            Metadata metadata;
            try
            {
                metadata = JsonConvert.DeserializeObject<Metadata>(File.ReadAllText(metaPath));
                if (metadata.Title == null)
                    metadata.Title = Path.GetFileName(dir);
            }
            catch
            {
                continue;
            }

            yield return (storyPath, metadata);
        }
    }

    static void PlayOld(Configuration config)
    {
        var options = FindStories(config).ToList();

        int i = 0;
        foreach (var (_, meta) in options)
        {
            i++;
            Console.WriteLine($"{i}. {meta.Title}");
        }
        Console.WriteLine();
        int selection;
        while (true)
        {
            Console.Write(">");
            var input = Console.ReadLine();
            if (input == null)
                return;
            var nInput = Convert.ToInt32(input) - 1;
            if (!(0 <= nInput && nInput < options.Count))
                continue;
            selection = nInput;
            break;
        }

        RunJson(config, options[selection].Item1);
    }

    static void Menu(Configuration config)
    {
        while (true)
        {
            Console.WriteLine();
            Console.WriteLine("1. Prompt then play a new story");
            Console.WriteLine("2. Play a previously-prompted story");
            Console.WriteLine("Q. Quit");
            Console.WriteLine();
            Console.Write(">");
            var input = Console.ReadLine()?.Trim()?.ToLower();

            switch (input)
            {
                case "1":
                    Prompt(config);
                    break;
                case "2":
                    PlayOld(config);
                    break;
                case null:
                case "q":
                    return;
            }
        }
    }

    static void Main(string[] args)
    {
        var config = JsonConvert.DeserializeObject<Configuration>(File.ReadAllText("config.json"));
        Menu(config);
    }
}
