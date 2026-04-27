using Google.GenAI;
using Google.GenAI.Types;
using Newtonsoft.Json.Linq;
using SixLabors.ImageSharp;
using SixLabors.ImageSharp.Processing;

namespace runner;

internal class AssetGenerator
{
    private Configuration _config;
    private readonly List<JObject> _assetDescriptions;
    private string _assetPrompt;
    private readonly Client _geminiClient;
    private const string Model = "gemini-2.5-flash-image";

    public AssetGenerator(List<JObject> assetDescriptions, Configuration config)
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
            string type = asset["type"]?.ToString() ?? "other";

            switch (type)
            { 
                case "character":
                    _assetPrompt = System.IO.File.ReadAllText(Path.Join(_config.ProjectPath, "LLM_rules/generate_character.md"));
                    referenceImageBytes = System.IO.File.ReadAllBytes(Path.Join(_config.ProjectPath, "LLM_rules/character_pose_ref.png"));
                    break;
                case "atlas":
                    _assetPrompt = System.IO.File.ReadAllText(Path.Join(_config.ProjectPath, "LLM_rules/generate_atlas.md"));
                    referenceImageBytes = System.IO.File.ReadAllBytes(Path.Join(_config.ProjectPath, "LLM_rules/atlas_human_ref.png"));
                    break;
                case "object":
                    _assetPrompt = System.IO.File.ReadAllText(Path.Join(_config.ProjectPath, "LLM_rules/generate_object.md"));
                    referenceImageBytes = System.IO.File.ReadAllBytes(Path.Join(_config.ProjectPath, "LLM_rules/object_reference.png"));
                    break;
                case "background":
                    continue;
                default:
                    _assetPrompt = System.IO.File.ReadAllText(Path.Join(_config.ProjectPath, "LLM_rules/asset_generation.md"));
                    referenceImageBytes = System.IO.File.ReadAllBytes(Path.Join(_config.ProjectPath, "LLM_rules/character_pose_ref.png"));
                    break;
            }
            
            // Generate image using the Imagen model
            var result = _geminiClient.Models.GenerateContentAsync(
                model: "models/gemini-3.1-flash-image-preview",
                contents: _assetPrompt + referenceImageBytes + "\nDescription: " + asset.ToString(),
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
            var assetName = asset["name"]?.ToString();
            var assetPath = Path.Combine(assetsDirectory, $"{assetName}.png");

            if (result.Candidates![0].Content is Content content)
            {
                foreach (Part part in content.Parts) 
                {
                    if (part.InlineData != null)
                    {
                        byte[] imageBytes = part.InlineData.Data!;
                        
                        System.IO.File.WriteAllBytes(assetPath, imageBytes);
                    }
                } 
            }
            var assetscale = asset["scale"]?.ToString().Split(":")[1];

            resolveScale(assetPath,int.Parse(assetscale!));
        }
        
        Console.WriteLine($"Asset generation finished. All images are saved in: {assetsDirectory}");

    }

    private void resolveScale(string assetPath, int factor)
    {
        if (factor <= 0)
            throw new Exception($"Scale actor must be > 0");

        using var image = SixLabors.ImageSharp.Image.Load(assetPath);

        int newWidth = image.Width / factor;
        int newHeight = image.Height / factor;

        image.Mutate(x => x.Resize(newWidth, newHeight));

        image.Save(assetPath); 
    }
}
