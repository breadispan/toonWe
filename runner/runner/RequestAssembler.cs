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
    private string AssetsFilePath => Path.Join(_config.ProjectPath, "LLM_rules/available_assets.md");

    public RequestAssembler(Configuration config)
    {
        _config = config;
        SystemPrompt1 = File.ReadAllText(StoryToScenesFilePath);
        SystemPrompt2 = BuildSystem1Prompt();
    }

    private string BuildSystem1Prompt()
    {
        var rules = File.ReadAllText(SceneToScriptFilePath);
        var schema = File.ReadAllText(SchemaFilePath);
        var assets = File.ReadAllText(AssetsFilePath);

        return @$"{rules}

JSON schema:
{schema}

This is the assets list, use as much as you need:
{assets}";
    }

    public IEnumerable<ChatMessage> GetStory2SentencesBody(string story)
    {
        yield return new SystemChatMessage(SystemPrompt1);
        yield return new UserChatMessage(story);
    }

    public IEnumerable<ChatMessage> GetSentence2JsonBody(string story)
    {
        yield return new SystemChatMessage(SystemPrompt2);
        yield return new UserChatMessage(story);
    }

}
