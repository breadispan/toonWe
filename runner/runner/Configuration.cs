using Newtonsoft.Json;

namespace runner;

internal class Configuration
{
    [JsonProperty(PropertyName = "api_key", Required = Required.Always)]
    public string ApiKey;
    [JsonProperty(PropertyName = "gemini_api_key", Required = Required.Always)]
    public string GeminiApiKey;
    [JsonProperty(PropertyName = "project_path")]
    private string? _projectPath;
    [JsonProperty(PropertyName = "output_path")]
    private string? _outputPath;
    [JsonProperty(PropertyName = "godot_path")]
    private string? _godotPath;
    [JsonProperty(PropertyName = "llm_url")]
    private string? _llmUrl;
    [JsonProperty(PropertyName = "model_name")]
    private string? _modelName;

    [JsonIgnore]
    public string ProjectPath => _projectPath ?? ".";
    [JsonIgnore]
    public string OutputPath => _outputPath ?? "./output";
    [JsonIgnore]
    public string GodotPath => _godotPath ?? "godot";
    [JsonIgnore]
    public string LlmUrl => _llmUrl ?? "https://api.openai.com/v1";
    [JsonIgnore]
    public string ModelName => _modelName ?? "gpt-4.1-mini";
}
