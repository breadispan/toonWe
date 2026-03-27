using Newtonsoft.Json.Linq;
using OpenAI.Chat;

namespace runner;

internal class ParsedResponse
{
    public ChatCompletion Completion;
    public string Content;
    public JObject Animation;
}
