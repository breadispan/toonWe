using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace runner;

internal class Metadata
{
    [JsonProperty(PropertyName = "prompt")]
    public readonly string Prompt;
    [JsonProperty(PropertyName = "sentences")]
    public readonly List<string> Sentences;
    [JsonProperty(PropertyName = "scenes")]
    public readonly List<JObject> Scenes;
    [JsonProperty(PropertyName = "usage")]
    public readonly LlmUsageStats Usage;

    public Metadata(FullGenerationResult result)
    {
        Prompt = result.Prompt;
        Sentences = result.Sentences;
        Scenes = result.Responses.Select(x => x.Animation).ToList();
        Usage = result.Usage;
    }
}
