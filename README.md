# AVGEngine 🎮

A lightweight, data-driven Adventure Game (AVG) engine built with **Godot 4** and **GDScript**.  
Designed for indie developers to create visual novels with minimal coding—just write your story in JSON.

![Godot](https://img.shields.io/badge/Godot-4.0+-blue?logo=godotengine)
![License](https://img.shields.io/badge/License-MIT-green)

<img width="870" height="708" alt="1589385846" src="https://github.com/user-attachments/assets/363667a7-b061-4fac-8a05-6b572102562a" />


# ✨ Features

### 🧠 Core Engine
- **Data-Driven Storytelling**: Write dialogue, choices, and scene transitions in JSON files.
- **Multi-Language Support**: Built-in i18n with `TranslationServer`; switch languages at runtime.
- **Dynamic Effects**: Trigger screen effects (shake, hearts, fade) via `<tag>` syntax in dialogue.
- **External Asset Loading**: Support for runtime-loaded images, Spine animations, and audio.

### 💾 Save & Load System
- **Manual Saves**: 3 user slots + auto-save at key story points.
- **Variable Snapshots**: Preserve game state (affection, flags, energy) across sessions.
- **Save Preview**: Display timestamp, scene ID, and recent dialogue in the load menu.

### 🎮 Player Experience
- **Backlog/History**: Review past dialogue with a scrollable history UI.
- **Skip Mode**: Hold space/mouse to fast-forward through known dialogue.
- **Settings Menu**: Adjust text speed, auto-advance delay, and BGM/SFX/Voice volumes.
- **Audio Fading**: Smooth BGM transitions between scenes.

### 🛠️ Developer Tools
- **JSON Validator**: Built-in script to check story data for syntax errors and missing fields.
- **Resource Fallbacks**: Graceful handling of missing assets (shows placeholder instead of crashing).
- **Modular Architecture**: Clean separation of `SceneManager`, `SceneRouter`, `EffectRouter`, and `UIRouter`.
