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
1. Place valid JSON in animations Dir
2. Run main scene
3. Export video manually from Godot


## Status
Functional PoC. Not production-ready. Read changelog.md

