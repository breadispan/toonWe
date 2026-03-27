using System.ClientModel;
using System.Text;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using OpenAI;
using OpenAI.Chat;

namespace runner;

internal class LLMBuilder
{
    private Configuration _config;
    private ChatClient _chatClient;
    private RequestAssembler _requestAssembler;

    public LLMBuilder(Configuration config)
    {
        _config = config;
        _chatClient = new ChatClient(_config.ModelName, new ApiKeyCredential(_config.ApiKey), new OpenAIClientOptions
        {
            Endpoint = new Uri(_config.LlmUrl)
        });
        _requestAssembler = new RequestAssembler(_config);
    }

    /*
     * Convert a story prompt into a response. If multiple calls to an LLM are
     * necessary, do them all here.
     */
    private ParsedResponse FullStoryLoop(string story)
    {
        var result = _chatClient.CompleteChat(_requestAssembler.GetSentence2JsonBody(story));
        return ParseResponse(result.Value);
    }

    private class ParsedResponse
    {
        public ChatCompletion Completion;
        public string Content;
        public JObject Animation;
    }

    private ParsedResponse ParseResponse(ChatCompletion response)
    {
        if (response.Content.Count < 1)
            throw new Exception($"Unexpected OpenAI response format: No content");

        var content = response.Content[0].Text;

        try
        {
            return new ParsedResponse
            {
                Completion = response,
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
        var response = FullStoryLoop(story);

        string baseDir = Path.Combine(_config.OutputPath, "runs");
        Directory.CreateDirectory(baseDir);

        int runIndex = 1;
        while (Directory.Exists(Path.Combine(baseDir, $"run_{runIndex}")))
            runIndex++;

        var outputDirectory = Path.Combine(baseDir, $"run_{runIndex}");
        Directory.CreateDirectory(outputDirectory);

        var title = response.Animation["metadata"]?["title"]?.Value<string>();
        title = title?.Replace(' ', '_');

        var ret = Path.Combine(outputDirectory, $"{title}.json");
        File.WriteAllText(ret, response.Content);

        var tokenLog = $@"prompt_tokens: {response.Completion.Usage.InputTokenCount}
completion_tokens: {response.Completion.Usage.OutputTokenCount}
total_tokens: {response.Completion.Usage.TotalTokenCount}
";

        File.WriteAllText(Path.Combine(outputDirectory, "tokens.txt"), tokenLog);
        File.WriteAllText(Path.Combine(outputDirectory, "prompt.txt"), $"{_requestAssembler.SystemPrompt}\n{story}");

        Console.WriteLine($"Generation finished. Files written to: {outputDirectory}");

        return Path.GetFullPath(ret);
    }
}
