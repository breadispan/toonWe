#character designer
from google import genai
from google.genai import types
from dotenv import load_dotenv
import os
import re
import base64
import glob

load_dotenv()

API_KEY = os.getenv("GEMINI_API_KEY")

if not API_KEY:
    raise ValueError("Missing GEMINI_API_KEY environment variable")

PRICING = {
    "gemini-3.1-flash-image-preview": {
        "text_in_per_1m": 0.30,
        "text_out_per_1m": 2.50,
        "image_in_per_1m": 0.00028,
        "image_out_per_1m": 0.04,
    },
    "gemini-3-pro-image-preview": {
        "text_in_per_1m": 3.00,
        "text_out_per_1m": 15.00,
        "image_in_per_1m": 0.00112,
        "image_out_per_1m": 0.07,
    }
}

def create_client():
    return genai.Client(api_key=API_KEY)

def build_prompt(user_prompt: str) -> str:
    return f"""
{user_prompt}
Recreate sprite atlas style image.
- Preserve structure
- White background only (#FFFFFF)
- No gridlines
- PNG RGBA output
""".strip()

def load_image(path: str):
    if not os.path.exists(path):
        return None

    with open(path, "rb") as f:
        return types.Part.from_bytes(
            data=f.read(),
            mime_type="image/png"
        )

def generate_image(client, prompt, image_part, model_name):
    contents = []

    if image_part:
        contents.append(image_part)

    contents.append(prompt)

    return client.models.generate_content(
        model=model_name,
        contents=contents,
        config=types.GenerateContentConfig(
            response_modalities=["IMAGE"],
            image_config=types.ImageConfig(
                aspect_ratio="1:1",
                image_size="1K",
            ),
        ),
    )

def extract_image_bytes(result):
    if hasattr(result, "candidates"):
        for c in result.candidates:
            parts = getattr(c.content, "parts", [])
            for p in parts:
                if hasattr(p, "inline_data") and p.inline_data:
                    return p.inline_data.data

    if hasattr(result, "data"):
        for item in result.data:
            if hasattr(item, "b64_json") and item.b64_json:
                return base64.b64decode(item.b64_json)

    raise ValueError("No image returned from API")
#image storage
def get_next_index(prefix):
    files = glob.glob(f"{prefix}*.png")
    numbers = []

    for f in files:
        match = re.search(rf"{re.escape(prefix)}(\d+)", os.path.basename(f))
        if match:
            numbers.append(int(match.group(1)))

    return max(numbers, default=0) + 1
def save_image(data: bytes, prefix: str):
    index = get_next_index(prefix)
    filename = f"{prefix}{index:03d}.png"

    with open(filename, "wb") as f:
        f.write(data)

    print("saved:", filename)
    return filename
#cost calculator
def estimate_cost(model_name, usage):
    pricing = PRICING[model_name]

    text_in = usage["text_in"] / 1_000_000
    text_out = usage["text_out"] / 1_000_000

    cost = (
        text_in * pricing["text_in_per_1m"] +
        text_out * pricing["text_out_per_1m"]
    )

    return cost
def extract_usage(result):
    usage = getattr(result, "usage_metadata", None)

    if not usage:
        return {"text_in": 0, "text_out": 0}

    return {
        "text_in": getattr(usage, "prompt_token_count", 0),
        "text_out": getattr(usage, "candidates_token_count", 0),
    }

def print_summary(model_name, usage, cost):
    print("\n--- SUMMARY ---")
    print("model:", model_name)
    print("input_tokens:", usage["text_in"])
    print("output_tokens:", usage["text_out"])
    print("estimated_cost_usd:", round(cost, 6))

def main():
    model_name = "gemini-3.1-flash-image-preview"
    prompt = '''
    Change the character for:
    Red, the Tex Avery Showgirl
 She is a stunning, short height petite small tiny girl, with and exceptionally slender figure with an extreme hourglass silhouette, characterized by an impossibly narrow waist and short, shapely legs. Her skin is a pristine, porcelain ivory. Her face is defined by large, expressive almond-shaped eyes Light blue eyeshadow and very long eyelashes, with very light blue eyes that are almost gray, with heavy, drooping lids that give her a permanent "sultry" gaze, framed by long, thick, individual black eyelashes and thin, high-arched eyebrows. Her upper lip is thin and subtle her lower lip is big and generous in comparission, ina gesture of pouting.
Her hairstyle is a 1940 chignon  with Victory Rolls on top is her most striking feature: a brilliant, voluminous mane of vibrant ginger-red hair.
She is dressed in her most famous attire: a shimmering, short tight strapless dress with a smal tutu  that reveals her thigh, and a , sweetheart neckline that emphasizes her curves and matching red high-heeled pumps.
    '''
    client = create_client()
    image_part = load_image("img/atlas_human_ref.png")
    result = generate_image(client, prompt, image_part, model_name)
    image_bytes = extract_image_bytes(result)
    filename = save_image(image_bytes, "atlas_sprite_")
    usage = extract_usage(result)
    cost = estimate_cost(model_name, usage)
    print_summary(model_name, usage, cost)
    print("output_file:", filename)

if __name__ == "__main__":
    main()