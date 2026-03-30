using OpenAI.Chat;

namespace runner;

internal class FullGenerationResult
{
    public readonly string Prompt;
    public readonly List<string> Sentences;
    public readonly List<string> Assets;
    private readonly List<ParsedResponse> _responses = new();
    public readonly LlmUsageStats Usage;
    public IEnumerable<ParsedResponse> Responses => _responses;

    public FullGenerationResult(string prompt, List<string> sentences, List<string> assets, ChatCompletion firstCompletion)
    {
        Prompt = prompt;
        Sentences = sentences;
        Assets = assets;
        Usage = new LlmUsageStats(firstCompletion.Usage);
    }

    public void Add(ParsedResponse response)
    {
        _responses.Add(response);
        Usage.Add(response.Completion.Usage);
    }
}