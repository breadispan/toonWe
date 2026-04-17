# este está fallando
from google import genai
from google.genai import types
from dotenv import load_dotenv
import os,re,base64,glob

load_dotenv()
API_KEY=os.getenv("GEMINI_API_KEY")
if not API_KEY: raise ValueError("Missing GEMINI_API_KEY environment variable")

PRICING={
    "gemini-3.1-flash-image-preview":{"text_in_per_1m":0.30,"text_out_per_1m":2.50,"image_in_per_1m":0.00028,"image_out_per_1m":0.04},
    "gemini-3-pro-image-preview":{"text_in_per_1m":3.00,"text_out_per_1m":15.00,"image_in_per_1m":0.00112,"image_out_per_1m":0.07},
}

def create_client(): return genai.Client(api_key=API_KEY)

def build_prompt(user_prompt:str)->str:
    return f"""{user_prompt}
Recreate second image with 16 individual images
- Use both reference images together
- Poses must fit inside bounding box without extending limbs beyond torso height * 1.2
- Character must be in full body head to toe
- White background only (#FFFFFF)
- Never use gridlines neither subdivision lines. Never use checkered pattern. If is not possible to avoid use white #FFFFFF color for gridlines. 
- PNG RGBA output
- Orthographic, centered, no zoom, no dynamic framing.
- Always include feet and feet expresivity
""".strip()

def load_image(path:str):
    if not os.path.exists(path): return None
    with open(path,"rb") as f: return types.Part.from_bytes(data=f.read(),mime_type="image/png")

def generate_image(client,prompt,image_parts,model_name):
    contents=[]
    if image_parts: contents.extend([img for img in image_parts if img])
    contents.append(prompt)
    return client.models.generate_content(model=model_name,contents=contents,config=types.GenerateContentConfig(response_modalities=["IMAGE"],image_config=types.ImageConfig(aspect_ratio="1:1",image_size="1K")))

def extract_image_bytes(result):
    if hasattr(result,"candidates"):
        for c in result.candidates:
            for p in getattr(c.content,"parts",[]):
                if hasattr(p,"inline_data") and p.inline_data: return p.inline_data.data
    if hasattr(result,"data"):
        for item in result.data:
            if hasattr(item,"b64_json") and item.b64_json: return base64.b64decode(item.b64_json)
    raise ValueError("No image returned from API")

def get_next_index(prefix):
    files=glob.glob(f"{prefix}*.png"); numbers=[]
    for f in files:
        m=re.search(rf"{re.escape(prefix)}(\d+)",os.path.basename(f))
        if m: numbers.append(int(m.group(1)))
    return max(numbers,default=0)+1

def save_image(data:bytes,prefix:str):
    index=get_next_index(prefix); filename=f"{prefix}{index:03d}.png"
    with open(filename,"wb") as f: f.write(data)
    print("saved:",filename); return filename

def estimate_cost(model_name,usage,image_count=2):
    pricing=PRICING[model_name]
    text_in=usage["text_in"]/1_000_000; text_out=usage["text_out"]/1_000_000
    cost=(text_in*pricing["text_in_per_1m"]+text_out*pricing["text_out_per_1m"])*image_count
    return cost

def extract_usage(result):
    usage=getattr(result,"usage_metadata",None)
    if not usage: return {"text_in":0,"text_out":0}
    return {"text_in":getattr(usage,"prompt_token_count",0),"text_out":getattr(usage,"candidates_token_count",0)}

def print_summary(model_name,usage,cost):
    print("\n--- SUMMARY ---")
    print("model:",model_name)
    print("input_tokens:",usage["text_in"])
    print("output_tokens:",usage["text_out"])
    print("estimated_cost_usd:",round(cost,6))

def main():
    model_name="gemini-3.1-flash-image-preview"
    prompt=build_prompt('''
        In the first reference image, char_template.png is the character  original character
        The second reference image is sprite_references.png a POSTURE map with actions that are not useful.
        The result must have the same number of Recreate second image with 16 individual imagess, with only 4 in each row—there are only 4 rows and 4 columns, 16 in total. No details, poses, or emotions from the reference map should be included. The resulting map must not have characteristics of the reference model map. Generate a Recreate second image with 16 individual images texture map like the one provided, but make it for this character.

        Recreate the character from reference image 1 in the form of a Recreate second image with 16 individual images map. Create new full-body poses. You must modify the body poses and body expressions from the second image, as well as the facial expressions, for the following emotions:
        Each Recreate second image with 16 individual images must include full body with minimum 10% vertical padding above head and below feet. Character height must be <= 80% of cell height. No part of the body may touch or cross cell borders.”
        You must modify the body poses and the body and facial expressions for the following actions:
        proud, embarrassed, relieved, disappointed, jealous, nostalgic, anxious, guilty, hopeful, bored, motivated, insecure, grateful, euphoric, indifferent, overwhelmed.
        
        Include feet expresivity, feet must be present and shall be expresive.
        Never crop the legs or the head; the body must be fully visible from feet to head.
        It is mandatory that you DO NOT INCLUDE TEXT. The names of the expressions are not necessary.
        Do not include dividing lines or grids.
        Avoid any of the following means fail: crop body figure, gridlines, text.

        ''')
    client=create_client()
    image_path_1="img/char_template.png"
    image_path_2="img/sprite_references.png"
    image_parts=[load_image(image_path_1),load_image(image_path_2)]
    result=generate_image(client,prompt,image_parts,model_name)
    image_bytes=extract_image_bytes(result)
    filename=save_image(image_bytes,"atlas_sprite_")
    usage=extract_usage(result)
    cost=estimate_cost(model_name,usage,image_count=2)
    print_summary(model_name,usage,cost)
    print("output_file:",filename)

if __name__=="__main__":
    main()