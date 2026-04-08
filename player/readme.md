# PoC: JSON → Animations in Godot

## Objective

Prototype that converts a story into an intermediate JSON format (AnimLang-1.0) and executes it as animations in Godot.

## Flow

Prompt → LLM → JSON (AnimLang-1.0) → check normalize → Godot Runner → Playback → Manual video export

## Components

- main.gd: loads local JSON
- Entities: instantiates Sprite2D / assets.gd
- Animations: builds Animation and tracks per entity
- Supports easing, audio, and walk movement

## Usage

1. Crate an .env file that contains API_KEY from openAI
2. Go to main.gd/ready() and change the line that calls load_prompt with the prompt you wish
3. Run godot and wait
4. Output.json is saved in the specific runs/ directory. The last excecution is the one with the higher run value

## Status

Functional PoC. Not production-ready. Read changelog.md
