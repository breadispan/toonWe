using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace runner;

internal class Metadata
{
    [JsonProperty(PropertyName = "prompt")]
    public string Prompt;
    [JsonProperty(PropertyName = "title")]
    public string? Title;
    [JsonProperty(PropertyName = "scenes")]
    public List<string> Scenes;
    [JsonProperty(PropertyName = "assets")]
    public readonly List<string> Assets;
    [JsonProperty(PropertyName = "assetsDescription")]
    public readonly List<string> AssetsDescription;
    [JsonProperty(PropertyName = "animation")]
    public List<JObject> Animation;
    [JsonProperty(PropertyName = "usage")]
    public LlmUsageStats Usage;

    public Metadata()
    {
    }

    public Metadata(FullGenerationResult result)
    {
        Prompt = result.Prompt;
        Title = result.Title;
        Scenes = result.Scenes;
        Assets = result.Assets;
        AssetsDescription = result.AssetsDescription;
        Animation = result.Responses.Select(x => x.Animation).ToList();
        Usage = result.Usage;
    }
}
