using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace runner;

internal class Metadata
{
    [JsonProperty(PropertyName = "prompt")]
    public string Prompt;
    [JsonProperty(PropertyName = "title")]
    public string? Title;
    [JsonProperty(PropertyName = "sentences")]
    public List<string> Sentences;
    [JsonProperty(PropertyName = "scenes")]
    public List<JObject> Scenes;
    [JsonProperty(PropertyName = "usage")]
    public LlmUsageStats Usage;

    public Metadata()
    {
    }

    public Metadata(FullGenerationResult result)
    {
        Prompt = result.Prompt;
        Title = result.Title;
        Sentences = result.Sentences;
        Scenes = result.Responses.Select(x => x.Animation).ToList();
        Usage = result.Usage;
    }
}
