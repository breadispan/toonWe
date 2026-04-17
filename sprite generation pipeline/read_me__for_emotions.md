Promts for EMOTION design: needs a image reference in this case is atlas_human_ref.png  located in "image/png"

You must include the image with the character design; it can be anything from a photograph to a doodle, as long as it features a full-body person on a white background. 

also needs another  image reference in this case is called char_template.png"
You must include also the sprite atlas must contain distinct poses with no duplicates, text, or grids, otherwise it will cause an error. Furthermore, you must not mention "atlas" or "atlas sprite" within the prompt, and avoid using "sprite" as much as possible.
The reference atlas should be as neutral as possible, without clothing or hair, and ideally without a face or colors, so the generated version does not inherit them; the current model is an intermediate one and it works.

First part:

Recreate second image with 16 individual images
- Use both reference images together
- Poses must fit inside bounding box without extending limbs beyond torso height * 1.2
- Character must be in full body head to toe
- White background only (#FFFFFF)
- Never use gridlines neither subdivision lines. Never use checkered pattern. If is not possible to avoid use white #FFFFFF color for gridlines. 
- PNG RGBA output
- Orthographic, centered, no zoom, no dynamic framing.
- Always include feet and feet expresivity

Second part:
This is a work in progress. It can probably be reduced quite a bit and it's currently redundant, but it doesn't throw any errors.


'''
        In the first reference image, char_template.png is the character  original character
        The second reference image is sprite_references.png a POSTURE map with actions that are not useful.
        The result must have the same number of Recreate second image with 16 individual imagess, with only 4 in each row—there are only 4 rows and 4 columns, 16 in total. No details, poses, or emotions from the reference map should be included. The resulting map must not have characteristics of the reference model map. Generate a Recreate second image with 16 individual images texture map like the one provided, but make it for this character.

        Recreate the character from reference image 1 a Recreate second image with 16 individual images map. Create new full-body poses. You must modify the body poses and body expressions from the second image, as well as the facial expressions, for the following emotions:
        Recreate second image with 16 individual. 

        Each images must include full body with minimum 10% vertical padding above head and below feet. Character height must be <= 80% of cell height. No part of the body may touch or cross cell borders.”
        
        You must modify the body poses and the body and facial expressions for the following actions:
        proud, embarrassed, relieved, disappointed, jealous, nostalgic, anxious, guilty, hopeful, bored, motivated, insecure, grateful, euphoric, indifferent, overwhelmed.
        
        Include feet expresivity, feet must be present and shall be expresive.
        Never crop the legs or the head; the body must be fully visible from feet to head.
        It is mandatory that you DO NOT INCLUDE TEXT. The names of the expressions are not necessary.
        Do not include dividing lines or grids.
        Avoid any of the following means fail: crop body figure, gridlines, text.

        '''