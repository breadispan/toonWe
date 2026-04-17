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
    private int _runIndex;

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
    private FullGenerationResult FullStoryLoop(string story)
    {
        var outputPath = Path.Combine(_config.OutputPath, "debug");
        ChatCompletion? lastResult = null;
        FullGenerationResult? ret = null;
       
        try
        {
            var result = _chatClient.CompleteChat(_requestAssembler.GetStory2SentencesBody(story));
            lastResult = result.Value;

            var content = result.Value.Content;
            if (content.Count == 0)
                throw new Exception($"Unexpected OpenAI response format: No content");
            var split = new SplitStage1(content);
            var scenes = split.Scenes.ToList();
            var assetsList = split.AssetsNames.ToList();
            var assetsDescription = split.AssetsDescription.ToList();

            ret = new FullGenerationResult(story, split.Title, scenes, assetsList, result.Value, assetsDescription);
            
            var scenestext = string.Join(";;", scenes);
            var assetstext = string.Join(";;", assetsList); 
            
            if (scenes.Count != assetsList.Count)
                throw new Exception($"Sentences and assets count mismatch {scenestext} != {assetstext}");

            var assetGenerator = new AssetGenerator(assetsDescription, _config.GeminiApiKey);
            assetGenerator.Generate(_config.OutputPath, _runIndex);
            foreach (var (sentence, assets) in scenes.Zip(assetsList))
            {
                result = _chatClient.CompleteChat(
                    _requestAssembler.GetSentence2JsonBody(sentence, scenes, assets)
                );
                lastResult = result.Value;

                ret.Add(ParseResponse(result.Value));
            }
            return ret;
        }
        catch (Exception ex)
        {
            SaveState(outputPath, ret, lastResult, ex);
            throw new Exception("Error in FullGenerationLoop. For more details, check the error.txt file in the output/debug/ folder");
        }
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
        string baseDir = Path.Combine(_config.OutputPath, "runs");
        Directory.CreateDirectory(baseDir);

        while (Directory.Exists(Path.Combine(baseDir, $"run_{_runIndex}")))
            _runIndex++;

        var outputDirectory = Path.Combine(baseDir, $"run_{_runIndex}");
        Directory.CreateDirectory(outputDirectory);

        var result = FullStoryLoop(story);
        
        var ret = Path.Combine(outputDirectory, "story.json");

        var array = new JArray(result.Responses.Select(x => x.Animation));

        File.WriteAllText(ret, array.ToString(Formatting.Indented));
        File.WriteAllText(Path.Combine(outputDirectory, "metadata.json"), JsonConvert.SerializeObject(new Metadata(result), Formatting.Indented));

        Console.WriteLine($"Generation finished. Files written to: {outputDirectory}");

        return Path.GetFullPath(ret);
    }
    
    private void SaveState(string outputPath, FullGenerationResult? ret, ChatCompletion? current, Exception ex)
    {
        Directory.CreateDirectory(outputPath);

        var sb = new StringBuilder();

        sb.AppendLine("=== ERROR ===");
        sb.AppendLine(ex.Message);
        sb.AppendLine(ex.StackTrace);
        sb.AppendLine();

        sb.AppendLine("=== LAST LLM RESPONSE ===");
        sb.AppendLine(current?.Content[0].Text ?? "null");
        sb.AppendLine();

        sb.AppendLine("=== COMPLETED RESPONSES ===");

        if (ret != null)
        {
            foreach (var r in ret.Responses)
            {
                sb.AppendLine(r.Content);
                sb.AppendLine("---");
            }
        }

        File.WriteAllText(Path.Combine(outputPath, "error.txt"), sb.ToString());
    }
}
