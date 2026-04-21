using OpenAI.Chat;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace runner;

internal class SplitStage1
{
    public string Title
    {
        get;
        private set;
    }
    private List<string> _scenes = new();
    private List<string> _assetsnames = new();
    private List<string> _assetsdescription = new();
    public IEnumerable<string> Scenes => _scenes;
    public IEnumerable<string> AssetsNames => _assetsnames;
    public IEnumerable<string> AssetsDescription => _assetsdescription;
    private static readonly char[] _newlines = new[] { '\n', '\r' };

    private enum State
    {
        Initial,
        ReadTitle,
        ReadScenes,
        ReadAssets,
    }

    public SplitStage1(ChatMessageContent content)
    {
        var split = content[0].Text
            .Split(_newlines, StringSplitOptions.RemoveEmptyEntries)
            .Select(x => x.Trim());

        var jsonResponse = JsonConvert.DeserializeObject<JObject>(content[0].Text);
        
        Title = jsonResponse["title"]?.ToString();
        
        _scenes = jsonResponse["scenes"]
            ?.Children<JObject>()
            .Select(scene => scene["text"]?.ToString())
            .Where(text => text != null)
            .ToList()!;
        
        if (_scenes == null)
        {
            throw new Exception($"Obtained Json does not contain any scenes\nJSON:\n{jsonResponse}");
        }
        
        _assetsnames = jsonResponse["scenes"]
            ?.Children<JObject>()
            .Select(scene => string.Join(", ", scene["assets"]?.Values<string>() ?? Enumerable.Empty<string>()))
            .ToList()!;
        
        if (_assetsnames == null)
        {
            throw new Exception($"Obtained Json does not contain any assets in the scenes\nJSON:\n{jsonResponse}");
        }
        
        _assetsdescription = jsonResponse["assets"]
            ?.Children<JObject>()
            .Select(asset => $"{asset["name"]}::{asset["description"]}")
            .ToList()!;
        
        if (_assetsdescription == null)
        {
            throw new Exception($"Obtained Json does not contain any assets \nJSON:\n{jsonResponse}");
        }
        
    }

    private static State ChangeState(State state, string s)
    {
        if (s.Contains("Title:"))
            return State.ReadTitle;
        if (s.Contains("Scenes:"))
            return State.ReadScenes;
        if (s.Contains("Assets:"))
            return State.ReadAssets;
        return state;
    }

}
