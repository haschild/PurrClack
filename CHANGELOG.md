# Changelog

All notable changes in **PurrClack** (forked from [chanke17/KuroCat](https://github.com/chanke17/KuroCat) `v1.9.1`) are documented in this file.

## [0.2.0] - 2026-12-20

### Added
- **4 Authentic Mechanical Keyboard Sound Packs (`Resources/Sounds/keys/`)**:
  - Bundled 40 Freesound CC0 48kHz WAV samples across 4 switch profiles (`linear`, `tactile`, `clicky`, `mahjong`, 10 samples each covering down/up/wide keys) plus `ATTRIBUTION.txt`, replacing synthesized ~190Hz drum-like thuds.
- **Dedicated Mouse Microswitch Click Audio (`Sources/KeySound.swift`)**:
  - Added distinct left/right mouse microswitch click sounds synced to real mouse presses.
- **5-Cat Personality Face-Off Shift-Change Skit (`Sources/CatPhysics.swift`, `Sources/CatRenderer.swift`)**:
  - Added character-specific face-to-face shift-change skits when switching between the 5 built-in cats, featuring expressive speech bubbles, vector comic symbols, and typing-assisted "taking sides" ult acceleration.

### Improved
- **All-5-Cat Limb & Shoulder Seamless Refactor (`Sources/CatRenderer.swift`)**:
  - Rebuilt limb skeleton and shoulder blending across all 5 built-in cats, eliminating the detached right-shoulder "vertical white pillar" artifact and hard cutoff behind the mouse-holding paw.
- **Anti-Misclick Petting Purr Curve (`Sources/CatPhysics.swift`, `Sources/KeySound.swift`)**:
  - Enforced a `3.0s` petting hold threshold (reset immediately on drag to prevent false triggers), followed by a smooth `3.0s–6.5s` purr crescendo and a `1.2s` fade-out tail.

### Removed
- **Built-in SpongeBob Skin**:
  - Completely removed the experimental SpongeBob built-in skin and its bundled assets to keep PurrClack focused on its 5 cohesive cat characters.

## [0.1.0] - 2026-12-19

### Added
- **Built-in Calico Coat (`calico`, `builtin:4`)**:
  - Added canonical vector coat marks in `scripts/generate-coat-patterns.py`, auto-synced to `Sources/CoatPatterns.swift`, `shared/CoatPatterns.hpp`, and `skins/calico.kurocat`.
  - Features warm cream base (`#F9F3E3`), mismatched amber-orange (`#EB8F46`) and charcoal-black (`#2C2B30`) ears & asymmetric head/body patches, golden amber eyes, and a two-tone orange-to-black tail.
  - Integrated `builtin:4` into sleep-curl physics and menu/overlay switching.
- **Open-Source Cat Creation Kit (`cat-kit/`)**:
  - Added `cat-kit/README.md` with a 3-step guide for creating custom cats (440×392 layout spec, Hex palette system, AI generation, vector conversion, native build & verification).
  - Added `cat-kit/prompts/cat_style_prompt.md` with bilingual (ZH/EN) copy-ready AI image generation prompts, negative-prompt guardrails, and breed palette slots.
  - Added `cat-kit/templates/calico.kurocat`, `cat-kit/references/calico_prototype.png`, and sanitized showcase captures under `cat-kit/showcase/`.
- **Zero-`cmake` Fast Build Mode (`build.sh`)**:
  - Added `KUROCAT_ARM64_ONLY=1` flag for fast Apple Silicon local builds.
  - Gracefully skips `MediaRemoteAdapter` when `cmake` is absent instead of hard-failing, allowing clean fallback compilation on lightweight macOS setups.

### Improved
- **Zero-Drift Anchor & Full-Spine Line of Action (`CatPhysics.swift`, `CatRenderer.swift`)**:
  - Anchored hips in place (`targetShiftX = 0`) when holding the mouse to eliminate horizontal sliding drift.
  - Unified cushion-pivot spine bending (`spineOffset(rx:ry:c:s:)`) driven in real time by `mouseReach` (15°–22° tilt), bending back silhouette, coat marks, sticker outline, shoulders, and head along one continuous arc.
  - Tightened `mouseBaseCenter` and shoulder reach to reduce arm stretch ratio from `1.84×` down to `1.23×`, eliminating rubber-hose arm distortion.
- **3/4 Side-Turn Cylindrical Perspective (`CatPhysics.swift`, `CatRenderer.swift`)**:
  - Added `bodyYaw` spring physics coupled to `mouseReach`.
  - Narrowed left waist contour and expanded right back silhouette during turn, with `cylindricalBodyX` projecting coat patches around the torso cylinder for realistic depth and arm occlusion.

### Changed
- **Full `PurrClack` Brand Consistency**:
  - Updated app bundle name (`PurrClack.app`), bundle ID (`com.haschild.purrclack`), `Resources/Info.plist`, localized `InfoPlist.strings`, menu bar/alerts/settings copy, `README.md`, and LaunchAgent label.
- **Custom Reward QR & About/Support Tab**:
  - Replaced upstream WeChat reward QR (`Sources/RewardQrPng.swift` removed) with `Neo 的赞赏码` (`Resources/neo_reward_qr.png`).
  - Updated the Settings tab to `关于与支持` with a `haschild/PurrClack` Star button and MIT attribution.
- **Auto-Updater Repointed**:
  - Switched update checks from upstream `chanke17/KuroCat` / `kurocat.cc` to `haschild/PurrClack` Releases (`PurrClack-macOS-arm64.zip`).
- **Stable Local Code Signing**:
  - Updated `scripts/create-macos-signing-cert.sh` and `build.sh` to use `PurrClack Code Signing` for persistent macOS Input Monitoring permissions across rebuilds.

### Fixed
- **Shoulder-Seam Blend (`Sources/CatRenderer.swift`)**:
  - Fixed Calico/Siamese shoulder-seam blending artifacts.

### Upstream Attribution
- Based on [chanke17/KuroCat](https://github.com/chanke17/KuroCat) commit `d108b12` (`v1.9.1`), licensed under the MIT License.
