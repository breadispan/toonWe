
## [0.3.8] - 2026-04-22

### Changed

- Updated background layout handling so background entities now use a fixed full-viewport cover layout instead of JSON-driven position and scale.
- Background initialization recenters the image, resets rotation, and computes scale based on viewport size.

### Fixed

- Improved consistency of background rendering by enforcing fullscreen coverage.
- Prevented timeline transformations from affecting background position, scale, and rotation after initialization.

## [0.3.7] - 2026-03-25

### Changed

- Update llm-builder class: medium refactor and support for multiple json file and recurvive calling to LLM
- Renamed LLM_rules/rules.txt to scene_to_script.md (and added some pompt lines) and other txt extensions to md for better understanding
- Added LLM_rules/story_to_scenes.md file. It's the prompt that the LLM recieves to create a detailed story and split in different sentences

## [0.3.5] - 2026-03-25

### Added

- Added compatibility with method-track based animation flow by keeping a stable runtime node structure with an AnimatedSprite2D child.
- Generic atlas pipeline based on a normalized grid definition.
- Internal atlas constants for frame size, grid layout, animation definitions, FPS, and sprite offset.
- Runtime atlas path resolution logic so atlas assets can be resolved directly from assets/atlas before falling back to legacy mapping.
- Generic atlas support for normalized \*\_atlas(.png) single character textures.
- Internal atlas grid definition, animation mapping, FPS, and sprite offset constants
- Direct atlas path resolution from assets/atlas with legacy mapping fallback
- Support for frame-by-frame animation from separate image files through the existing document-driven SpriteFrames builder.
- Sample stories animations

### Changed

- Moved visual actor creation from scene-time assumptions to runtime construction, so animated entities are now instantiated and configured dynamically.
- Refactored entity instantiation so main.gd can choose between animated runtime actors and plain Sprite2D nodes depending on entity needs.
- Improved runtime movement execution so animation switching and movement calls cooperate correctly inside method tracks.
- Reduced hidden coupling by making main.gd the actual owner of animated actor construction, configuration, and execution semantics.
- Consolidated more of the visual runtime contract into code, making behavior easier to reason about and less dependent on scene-side assumptions.
- Expanded runtime entity detection so atlas-driven entities can be recognized by asset naming, not only by legacy walk_loop.

### Removed

- Removed the operational dependency on person.gd by replacing it with a runtime-built animated actor controlled from main.gd.
- Operational dependency on person.gd
- Hidden reliance on scene-side hardcoded character setup
- Cleaned up main.gd and main.tscn so it no longer relies on a prebuilt scene template to provide movement and animation behavior and scene-bound character behavior

### Fixed

- Fixed initialization order issues by deferring position setup when runtime actors are not yet inside the scene tree.
- Autoplay bug where consecutive JSON scenes reused stale nodes with the same entity IDs.
- Kept temporary backward compatibility with the test person_walk atlas while introducing the new generic atlas path.

## [0.2.7] - 2026-03-18

### Added

- Runtime mode selector (UI using CanvasLayer + LineEdit) to choose between replay or new story
- `tale_decided` signal for initialization flow synchronization
- Input validation in `load_prompt` (length and content)
- Execution logs for debugging
- Prompt rules and JSON schema support for rotation and scale animations

### Changed

- `_ready()` no longer triggers automatic story generation, now delegates to `_choose_player_mode`
- `load_prompt()` now uses async callback to continue flow after generation
- Playback flow starts from the latest generated JSON in LLM mode
- Explicit separation between playback and generation modes

### Removed

- Removed dead code

## [0.2.7] - 2026-03-16

### Added

- Update assets collection strategy to now split in 2 different files, one for the llm, another for the player
- added new function in main.gd: get_asset_path

### Changed

- Update the next functions to now open the assets_path.txt file that the player needs (now calls get_asset_path):
  - \_asset_covers_viewport
  - \_make_audio_player_for_asset
  - \_apply_asset_to_sprite

## [0.2.6] - 2026-03-13

### Changed

- Dinamyc background.

## Added

- Frame synchronization before animation load
- Entity instantiation behavior
- Deterministic background layering
- JSON now defines render layering
- Múltiple new assets.

## Removed

- Viewport coverage background heuristic

## [0.2.5.1] - 2026-03-10

### Added

- New module llm-builder.
- LLM_rules directory that has: avaiable assets file and rules for the llm
- new assets located in assets directory
- runs directory that saves the obtained json from the llm in every run

### Changed

- ready() now has 3 more lines that import the llm-builder module
- updated \_collect_animation_files to now open files in runs directory

## [0.2.5] - 2026-03-02

### Added

- Images directory for asset organization.
- Missing assets.

### Changed

- Medium refactor.
- Refactored all hardcoded logic into data-driven
- Added: entity and Viewport: validation
- Added: multiple files loader
- Added: placeholder RefCounted classes for upcoming modules

## [0.2.0] - 2026-02-25

### Added

- Missing assets directory.

### Changed

- Major refactor.
- Replaced main function with smaller functions.
- Fixed incorrect paths.

### Notes

- Still pre-alpha (PoC).
- Not production-ready.
- Contains hardcoded values.
- Further modularization into classes planned.
- Changes will not be significant after the upcoming refactor.

## [0.1.0] - 2026-02-19

# <<<<<<< HEAD

> > > > > > > origin/main

### Added

- Initial version (temporary).
- This version is a placeholder and will change significantly after the upcoming refactor.
