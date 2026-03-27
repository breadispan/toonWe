using OpenAI.Chat;

namespace runner;

internal class FullGenerationResult
{
    public readonly string Prompt;
    public readonly string Title;
    public readonly List<string> Sentences;
    private readonly List<ParsedResponse> _responses = new();
    public readonly LlmUsageStats Usage;
    public IEnumerable<ParsedResponse> Responses => _responses;

    public FullGenerationResult(string prompt, string title, List<string> sentences, ChatCompletion firstCompletion)
    {
        Prompt = prompt;
        Title = title;
        Sentences = sentences;
        Usage = new LlmUsageStats(firstCompletion.Usage);
    }

    public void Add(ParsedResponse response)
    {
        _responses.Add(response);
        Usage.Add(response.Completion.Usage);
    }
}