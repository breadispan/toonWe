using Newtonsoft.Json;
using OpenAI.Chat;

namespace runner;

internal class LlmUsageStats
{
    [JsonProperty("input_token_count")]
    public long InputTokenCount;
    [JsonProperty("output_token_count")]
    public long OutputTokenCount;
    [JsonProperty("total_token_count")]
    public long TotalTokenCount;

    public LlmUsageStats()
    {
    }

    public LlmUsageStats(ChatTokenUsage usage)
    {
        InputTokenCount = usage.InputTokenCount;
        OutputTokenCount = usage.OutputTokenCount;
        TotalTokenCount = usage.TotalTokenCount;
    }

    public void Add(ChatTokenUsage usage)
    {
        InputTokenCount += usage.InputTokenCount;
        OutputTokenCount += usage.OutputTokenCount;
        TotalTokenCount += usage.TotalTokenCount;
    }
}
