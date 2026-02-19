# PoC: JSON → Animations in Godot

## Objective
Prototype that converts a story into an intermediate JSON format (AnimLang-1.0) and executes it as animations in Godot.

## Flow
Prompt → LLM → JSON (AnimLang-1.0) → check normalize → Godot Runner → Playback → Manual video export

Architecture:
MainFlow → Entities → Animations

## Components
- main.gd: loads local JSON
- Entities: instantiates Sprite2D / assets.gd
- Animations: builds Animation and tracks per entity
- Supports easing, audio, and walk movement

## Usage
1. Place valid JSON in configured path
2. Run main scene
3. Export video manually from Godot

### Files to Edit

To make changes to the project, only two files need to be edited:
- `main.gd`
- `person.gd`

The rest of the files are dependencies or internal configurations.


## Status
Functional PoC. Not production-ready. Read changelog.md


┌────────────────────────────────────────────────────┐
│                Curent flow: PoC                    │
├────────────────────────────────────────────────────┤
│ Prompt (story)                                     │
│    │                                               │
│    ▼                                               │
│ LLM generates intermediate JSON (AnimLang-1.0)     │
│    │                                               │
│    ▼                                               │
│ Godot Runner (PoC)                                 │
│  ├─ main.gd loads local JSON                       │
│  ├─ instantiates entities (Sprite2D / asset.gd)    │
│  ├─ builds Animation + tracks per entity           │
│  ├─ easing + audio + walk movement                 │
│  └─┐                                               │
│    │                                               │
│    ▼                                               │
│ Playback in Godot + manual video export            │
└────────────────────────────────────────────────────┘