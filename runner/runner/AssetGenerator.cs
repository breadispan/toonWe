using Google.GenAI;
using Google.GenAI.Types;

namespace runner;

internal class AssetGenerator
{
    private Configuration _config;
    private readonly List<string> _assetDescriptions;
    private readonly string _assetPrompt;
    private readonly Client _geminiClient;
    private const string Model = "gemini-2.5-flash-image";

    public AssetGenerator(List<string> assetDescriptions, Configuration config)
    {
        _assetDescriptions = assetDescriptions;

        _assetPrompt = System.IO.File.ReadAllText(Path.Join(config.ProjectPath, "LLM_rules/asset_generation.md"));
        
        _config = config;

        _geminiClient = new Client(apiKey: config.GeminiApiKey);
    }
    
    public void Generate(int runIndex)
    {
        Console.WriteLine($"Generating assets...");

        string godotPath = _config.ProjectPath;
        
        string baseDir = Path.Combine(godotPath, "runs");
        Directory.CreateDirectory(baseDir);

        var assetsDirectory = Path.Combine(baseDir, $"run_{runIndex}/assets");
        Directory.CreateDirectory(assetsDirectory);
        
        string referenceImageFilePath = Path.Join(_config.ProjectPath, "LLM_rules/atlas_human_ref.png");
        var referenceImageBytes =  System.IO.File.ReadAllBytes(referenceImageFilePath);

        
        foreach (var asset in _assetDescriptions)
        {
            // Generate image using the Imagen model
            var result = _geminiClient.Models.GenerateContentAsync(
                model: "models/gemini-3.1-flash-image-preview",
                contents: _assetPrompt + referenceImageBytes + "\nDescription: " + asset,
                config: new GenerateContentConfig
                {
                    ResponseModalities = ["IMAGE"],
                    ImageConfig = new ImageConfig
                    {
                        AspectRatio = "1:1",
                        ImageSize = "1K"
                    }
                }
            ).GetAwaiter().GetResult();

            if (result.Candidates![0].Content is Content content)
            {
                foreach (Part part in content.Parts) 
                {
                    if (part.InlineData != null)
                    {
                        byte[] imageBytes = part.InlineData.Data!;
                        var assetName = asset.Split("::")[0];
                        
                        System.IO.File.WriteAllBytes(Path.Combine(assetsDirectory, $"{assetName}.png"), imageBytes);
                    }
                } 
            }
        }
        
        Console.WriteLine($"Asset generation finished. All images are saved in: {assetsDirectory}");

    }
}
