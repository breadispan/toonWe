using System.Text;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace runner;

internal class LLMBuilder
{
    private Configuration _config;
    private string _developerPrompt;

    public LLMBuilder(Configuration config)
    {
        _config = config;
        _developerPrompt = BuildDeveloperPrompt();
    }

    private string RulesFilePath => Path.Join(_config.ProjectPath, "LLM_rules/rules.txt");
    private string SchemaFilePath => Path.Join(_config.ProjectPath, "LLM_rules/schema.json");
    private string AssetsFilePath => Path.Join(_config.ProjectPath, "LLM_rules/available_assets.txt");

    private string BuildDeveloperPrompt()
    {
        string rules = File.ReadAllText(RulesFilePath, Encoding.UTF8);
        string schema = File.ReadAllText(SchemaFilePath, Encoding.UTF8);
        string assets = File.ReadAllText(AssetsFilePath, Encoding.UTF8);

        // Same concatenation as the GDScript
        var sb = new StringBuilder();
        sb.Append(rules).Append("\n\nJSON schema:\n")
            .Append(schema).Append("\n\nThis is the assets list, use as much as you need\n")
            .Append(assets).Append("\n\n");

        return sb.ToString();
    }

    private string GetRequestBody(string story)
    {
        var body = new JObject
        {
            ["model"] = _config.ModelName,
            ["messages"] = new JArray
            {
                new JObject
                {
                    ["role"]    = "developer",
                    ["content"] = _developerPrompt,
                },
                new JObject
                {
                    ["role"]    = "user",
                    ["content"] = story,
                }
            },
        };

        return body.ToString(Formatting.Indented);
    }

    /*
     * Convert a story prompt into a response. If multiple calls to an LLM are
     * necessary, do them all here.
     */
    private ParsedResponse FullStoryLoop(string story)
    {
        var jsonBody = GetRequestBody(story);

        using var client = new HttpClient();
        client.DefaultRequestHeaders.Add("Authorization", $"Bearer {_config.ApiKey}");

        var response = client.PostAsync(_config.LlmUrl, new StringContent(jsonBody, Encoding.UTF8, "application/json")).GetAwaiter().GetResult();
        var ret = response.Content.ReadAsStringAsync().GetAwaiter().GetResult();

        if (!response.IsSuccessStatusCode)
            throw new Exception($"OpenAI returned HTTP {(int)response.StatusCode}: {ret}");

        return ParseResponse(ret);
    }

    private class ParsedResponse
    {
        public JObject Root;
        public string Content;
        public JObject Animation;
    }

    private ParsedResponse ParseResponse(string responseText)
    {
        JObject parsedRoot;
        try
        {
            parsedRoot = JsonConvert.DeserializeObject<JObject>(responseText);
        }
        catch (Exception ex)
        {
            throw new Exception($"Failed to parse JSON from OpenAI: {ex.Message}");
        }

        string content;
        try
        {
            content = parsedRoot["choices"][0]["message"]["content"].Value<string>();
        }
        catch
        {
            throw new Exception($"Unexpected OpenAI response format: {responseText}");
        }

        try
        {
            return new ParsedResponse
            {
                Root = parsedRoot,
                Content = content,
                Animation = JsonConvert.DeserializeObject<JObject>(content),
            };
        }
        catch (Exception ex)
        {
            throw new Exception($"Failed to parse inner JSON: {ex.Message}");
        }
    }

    public string Generate(string story)
    {
        var fullPrompt = _developerPrompt + story;

        var response = FullStoryLoop(story);

        string baseDir = Path.Combine(_config.OutputPath, "runs");
        Directory.CreateDirectory(baseDir);

        int runIndex = 1;
        while (Directory.Exists(Path.Combine(baseDir, $"run_{runIndex}")))
            runIndex++;

        string runFolder = Path.Combine(baseDir, $"run_{runIndex}");
        Directory.CreateDirectory(runFolder);

        var title = response.Animation["metadata"]?["title"]?.Value<string>();
        title = title?.Replace(' ', '_');

        string ret = Path.Combine(runFolder, $"{title}.json");
        File.WriteAllText(ret, response.Content, Encoding.UTF8);

        var usageNode = response.Root["usage"];
        var promptTokens = usageNode?["prompt_tokens"]?.Value<int>();
        var completionTokens = usageNode?["completion_tokens"]?.Value<int>();
        var totalTokens = usageNode?["total_tokens"]?.Value<int>();

        string tokenLog = $"prompt_tokens: {promptTokens}\n" +
                          $"completion_tokens: {completionTokens}\n" +
                          $"total_tokens: {totalTokens}\n";

        File.WriteAllText(Path.Combine(runFolder, "tokens.txt"), tokenLog, Encoding.UTF8);
        File.WriteAllText(Path.Combine(runFolder, "prompt.txt"), fullPrompt, Encoding.UTF8);

        Console.WriteLine($"Generation finished. Files written to: {runFolder}");

        return Path.GetFullPath(ret);
    }
}
