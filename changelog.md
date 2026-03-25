## [0.2.7] - 2026-03-25

### Changed

- Update llm-builder class: medium refactor and support for multiple json file and recurvive calling to LLM
- Renamed LLM_rules/rules.txt to scene_to_script.md (and added some pompt lines) and other txt extensions to md for better understanding
- Added LLM_rules/story_to_scenes.md file. It's the prompt that the LLM recieves to create a detailed story and split in different sentences

## [0.2.6] - 2026-03-16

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

## [0.2.5] - 2026-03-10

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

### Added

- Initial version (temporary).
- This version is a placeholder and will change significantly after the upcoming refactor.
