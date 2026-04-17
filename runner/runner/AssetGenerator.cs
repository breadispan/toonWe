using Google.GenAI;
using Google.GenAI.Types;

namespace runner;

internal class AssetGenerator
{
    private readonly List<string> _assetDescriptions;
    private readonly string _assetPrompt;
    private readonly Client _geminiClient;
    private const string Model = "gemini-2.5-flash-image";

    public AssetGenerator(List<string> assetDescriptions, string geminiApiKey)
    {
        _assetDescriptions = assetDescriptions;

        _assetPrompt =
            "You are a Image LLM generator for cartoon assets, you will get a description and must generate the image";

        _geminiClient = new Client(apiKey: geminiApiKey);
    }
    
    public void Generate(string outputPath, int runIndex)
    {
        Console.WriteLine($"Generating assets...");
        
        string baseDir = Path.Combine(outputPath, "runs");
        Directory.CreateDirectory(baseDir);

        var assetsDirectory = Path.Combine(baseDir, $"run_{runIndex}/assets");
        Directory.CreateDirectory(assetsDirectory);
        
        foreach (var asset in _assetDescriptions)
        {
            // Generate image using the Imagen model
            var result = _geminiClient.Models.GenerateContentAsync(
                model: "models/gemini-3.1-flash-image-preview",
                contents: _assetPrompt + "\nDescription: " + asset,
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
                        
                        System.IO.File.WriteAllBytes(Path.Combine(assetsDirectory, $"{assetName}.jpg"), imageBytes);
                    }
                } 
            }
        }
        
        Console.WriteLine($"Asset generation finished. All images are saved in: {assetsDirectory}");

    }
}
