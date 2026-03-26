using Newtonsoft.Json;

namespace runner;

internal class Configuration
{
    [JsonProperty(PropertyName = "api_key", Required = Required.Always)]
    public string ApiKey;
    [JsonProperty(PropertyName = "resources_path")]
    private string? _resourcesPath;
    [JsonProperty(PropertyName = "output_path")]
    private string? _outputPath;
    [JsonProperty(PropertyName = "llm_url")]
    private string? _llmUrl;
    [JsonProperty(PropertyName = "model_name")]
    private string? _modelName;

    public string ResourcesPath => _resourcesPath ?? "./res";
    public string OutputPath => _outputPath ?? "./output";
    public string LlmUrl => _llmUrl ?? "https://api.openai.com/v1/chat/completions";
    public string ModelName => _modelName ?? "gpt-4.1-mini";
}
