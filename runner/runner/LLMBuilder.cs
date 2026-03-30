using System.ClientModel;
using System.Diagnostics;
using System.Runtime.CompilerServices;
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
    private static readonly char[] _newlines = new[] { '\n', '\r' };

    private enum LlmList
    {
        Scenes,
        Assets,
    }

    public LLMBuilder(Configuration config)
    {
        _config = config;
        _chatClient = new ChatClient(_config.ModelName, new ApiKeyCredential(_config.ApiKey), new OpenAIClientOptions
        {
            Endpoint = new Uri(_config.LlmUrl)
        });
        _requestAssembler = new RequestAssembler(_config);
    }

    private static IEnumerable<string?> ProcessSentences(ChatMessageContent content)
    {
        var split = content[0].Text
            .Split(_newlines, StringSplitOptions.RemoveEmptyEntries)
            .Select(x => x.Trim());
        bool returning = false;
        bool getTitle = false;
        string? title = null;
        foreach (var s in split)
        {
            if (s.Contains("Title:"))
            {
                getTitle = true;
                continue;
            }
            if (s.Contains("Scenes:"))
            {
                returning = true;
                continue;
            }

            if (getTitle)
            {
                title = s;
                getTitle = false;
                continue;
            }
            if (returning)
                yield return s;
        }
        yield return title;
    }
    
    /*
     * Convert a story prompt into a response. If multiple calls to an LLM are
     * necessary, do them all here.
     */
    private FullGenerationResult FullStoryLoop(string story)
    {
        var result = _chatClient.CompleteChat(_requestAssembler.GetStory2SentencesBody(story));
        var content = result.Value.Content;
        if (content.Count == 0)
            throw new Exception($"Unexpected OpenAI response format: No content");
        var sentences = ProcessSentences(content).ToList();
        Debug.Assert(sentences.Count > 0);
        var title = sentences[^1];
        sentences = sentences.Take(sentences.Count - 1).ToList();
        
        var ret = new FullGenerationResult(story, title, sentences, assetsList, result.Value);
        if (sentences.Count != assetsList.Count)
            throw new Exception("Sentences and assets count mismatch");

        for (int i = 0; i < sentences.Count; i++)
        {
            var sentence = sentences[i];
            var assets = assetsList[i];

            result = _chatClient.CompleteChat(
                _requestAssembler.GetSentence2JsonBody(sentence, sentences, assets)
            );

            ret.Add(ParseResponse(result.Value));
        }
        return ret;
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
            throw new Exception($"Failed to parse inner JSON: {ex.Message}\nJSON:\n{content}");
        }
    }

    public string Generate(string story)
    {
        var result = FullStoryLoop(story);

        string baseDir = Path.Combine(_config.OutputPath, "runs");
        Directory.CreateDirectory(baseDir);

        int runIndex = 1;
        while (Directory.Exists(Path.Combine(baseDir, $"run_{runIndex}")))
            runIndex++;

        var outputDirectory = Path.Combine(baseDir, $"run_{runIndex}");
        Directory.CreateDirectory(outputDirectory);

        var ret = Path.Combine(outputDirectory, "story.json");

        var array = new JArray(result.Responses.Select(x => x.Animation));

        File.WriteAllText(ret, array.ToString(Formatting.Indented));
        File.WriteAllText(Path.Combine(outputDirectory, "metadata.json"), JsonConvert.SerializeObject(new Metadata(result), Formatting.Indented));

        Console.WriteLine($"Generation finished. Files written to: {outputDirectory}");

        return Path.GetFullPath(ret);
    }
}
