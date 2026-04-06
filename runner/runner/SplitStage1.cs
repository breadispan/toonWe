using OpenAI.Chat;

namespace runner;

internal class SplitStage1
{
    public string Title
    {
        get;
        private set;
    }
    private List<string> _sentences = new();
    private List<string> _assets = new();
    public IEnumerable<string> Sentences => _sentences;
    public IEnumerable<string> Assets => _assets;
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
        var state = State.Initial;

        foreach (var s in split)
        {
            state = ChangeState(state, s);
            switch (state)
            {
                case State.Initial:
                    break;
                case State.ReadTitle:
                    Title = s;
                    state = State.Initial;
                    continue;
                case State.ReadScenes:
                    if (s.Contains("Scenes:"))
                        break;
                    _sentences.Add(s);
                    break;
                case State.ReadAssets:
                    if (s.Contains("Assets:"))
                        break;
                    _assets.Add(s);
                    break;
                default:
                    throw new ArgumentOutOfRangeException();
            }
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
