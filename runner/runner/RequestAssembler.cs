using OpenAI.Chat;
using System.Text;

namespace runner;

internal class RequestAssembler
{
    private Configuration _config;
    private string SystemPrompt1;
    private string SystemPrompt2;

    private string StoryToScenesFilePath => Path.Join(_config.ProjectPath, "LLM_rules/story_to_scenes.md");
    private string SceneToScriptFilePath => Path.Join(_config.ProjectPath, "LLM_rules/scene_to_script.md");
    private string SchemaFilePath => Path.Join(_config.ProjectPath, "LLM_rules/schema.json");
    private string BackgroundsFilePath => Path.Join(_config.ProjectPath, "LLM_rules/backgrounds.json");
    private List<string> _availableAssets;

    public RequestAssembler(Configuration config)
    {
        _config = config;
        SystemPrompt1 = BuildSystem1Prompt();
        SystemPrompt2 = BuildSystem2Prompt();
    }

    private string BuildSystem1Prompt()
    {
        var rules = File.ReadAllText(StoryToScenesFilePath);

        _availableAssets = GetAvailableAssets();

        if (_availableAssets.Count == 0)
        {
            throw new Exception("No assets found in the assets directory");
        }

        var assets = string.Join("\n", _availableAssets);
        var backgrounds = File.ReadAllText(BackgroundsFilePath);

        return @$"{rules}

Backgrounds:
{backgrounds}

This is the assets list, use as much as you need:
{assets}";
    }

    private string BuildSystem2Prompt()
    {
        var rules = File.ReadAllText(SceneToScriptFilePath);
        var schema = File.ReadAllText(SchemaFilePath);

        return @$"{rules}

JSON schema:
{schema}";
    }

    public IEnumerable<ChatMessage> GetStory2SentencesBody(string story)
    {
        yield return new SystemChatMessage(SystemPrompt1);
        yield return new UserChatMessage(story);
    }

    public IEnumerable<ChatMessage> GetSentence2JsonBody(string story, List<String> sentences, string assets)
    {
        var sentencesString = string.Join(Environment.NewLine, sentences);
        var developerPrompt = SystemPrompt2 +
                            $"This is the complete story context, you will have to convert only one scene: {sentencesString}" + 
                            $"This is the assets list needed for the specific scene you have to use them all: {assets}";
        var userPrompt = $"This is the sentence you will have to convert: " + story;
        
        yield return new SystemChatMessage(developerPrompt);
        yield return new UserChatMessage(userPrompt);
    }

    private List<string> GetAvailableAssets()
    {
        var filesList = Directory.EnumerateFiles(Path.Join(_config.ProjectPath, "assets"), "*.png", SearchOption.AllDirectories);

        var assetsList = filesList.
            Where(path => !path.Contains("assets/backgrounds")).
            Select(path => Path.GetFileNameWithoutExtension(path)).
            ToList();

        var assetsPath = filesList.Select(path => 
        {
            var fileName = Path.GetFileNameWithoutExtension(path);
            var relativePath = Path.GetRelativePath(_config.ProjectPath, path);
            return $"{fileName}:{relativePath}";
        });

        File.WriteAllLines(Path.Join(_config.ProjectPath, "LLM_rules/assets_path.txt"), assetsPath);

        return assetsList;
    }

}
