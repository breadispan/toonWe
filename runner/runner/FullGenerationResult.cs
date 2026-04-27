using Newtonsoft.Json.Linq;
using OpenAI.Chat;

namespace runner;

internal class FullGenerationResult
{
    public readonly string Prompt;
    public readonly string Title;
    public readonly List<string> Scenes;
    public readonly List<string> Assets;
    public readonly List<string> AssetsDescription;
    private readonly List<ParsedResponse> _responses = new();
    public readonly LlmUsageStats Usage;
    public IEnumerable<ParsedResponse> Responses => _responses;

    public FullGenerationResult(string prompt, string title, List<string> scenes, List<string> assets, ChatCompletion firstCompletion, List<JObject> assetsDescription)
    {
        Prompt = prompt;
        Title = title;
        Scenes = scenes;
        Assets = assets;
        AssetsDescription = assetsDescription.Select(x => x.ToString()).ToList();
        Usage = new LlmUsageStats(firstCompletion.Usage);
    }

    public void Add(ParsedResponse response)
    {
        _responses.Add(response);
        Usage.Add(response.Completion.Usage);
    }
}