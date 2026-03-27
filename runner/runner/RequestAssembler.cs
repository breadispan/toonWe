using OpenAI.Chat;
using System.Text;

namespace runner;

internal class RequestAssembler
{
    private Configuration _config;
    public string SystemPrompt
    {
        get;
        private set;
    }

    private string RulesFilePath => Path.Join(_config.ProjectPath, "LLM_rules/rules.txt");
    private string SchemaFilePath => Path.Join(_config.ProjectPath, "LLM_rules/schema.json");
    private string AssetsFilePath => Path.Join(_config.ProjectPath, "LLM_rules/available_assets.txt");

    public RequestAssembler(Configuration config)
    {
        _config = config;
        SystemPrompt = BuildDeveloperPrompt();
    }

    private string BuildDeveloperPrompt()
    {
        var rules = File.ReadAllText(RulesFilePath);
        var schema = File.ReadAllText(SchemaFilePath);
        var assets = File.ReadAllText(AssetsFilePath);

        return @$"{rules}

JSON schema:
{schema}

This is the assets list, use as much as you need:
{assets}";
    }

    public IEnumerable<ChatMessage> GetSentence2JsonBody(string story)
    {
        yield return new SystemChatMessage(SystemPrompt);
        yield return new UserChatMessage(story);
    }

}
