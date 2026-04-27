# DAI Brain Character — Rive Design Guide

## Overview

The DAI app expects a Rive animation file at `assets/rive/brain_character.riv`.  
When the file is **missing**, the app falls back to a **procedural CustomPaint Bitmoji-style character** that reacts to cognitive load and emotion — so the app is fully functional without a .riv file.

---

## 1. Create the Rive File

1. Open [rive.app](https://rive.app) and create a new file.
2. Design a **full-body character** (head, torso, arms, legs) in a Bitmoji/cartoon style.
3. Give the character expressive eyes, mouth, eyebrows, and optional hair/accessories.

---

## 2. State Machine Setup

Create a **State Machine** named exactly:

```
BrainStateMachine
```

### Numeric Inputs

| Input Name      | Type   | Range  | Purpose                              |
|-----------------|--------|--------|--------------------------------------|
| `daiValue`      | Number | 0–100  | Cognitive load / DAI score           |
| `emotionValue`  | Number | 0–4    | Current user emotion (see mapping)   |

### daiValue Mapping

| Range   | Visual State        | Suggested Animations                     |
|---------|---------------------|------------------------------------------|
| 0–25    | **Calm**            | Slow breathing, relaxed posture, smile   |
| 26–50   | **Moderate**        | Slightly alert, subtle fidgeting         |
| 51–75   | **High Strain**     | Tense shoulders, furrowed brow, pacing   |
| 76–100  | **Overload**        | Shaking, red glow, distressed expression |

### emotionValue Mapping

| Value | Emotion     | Suggested Expression                      |
|-------|-------------|-------------------------------------------|
| 0     | **Neutral** | Resting face, gentle blink loop           |
| 1     | **Happy**   | Big smile, bright eyes, bouncy idle       |
| 2     | **Anxious** | Wide eyes, lip bite, subtle tremor        |
| 3     | **Stressed**| Clenched jaw, narrowed eyes, tense neck   |
| 4     | **Sad**     | Drooping mouth, half-closed eyes, slouch  |

---

## 3. Blend States (Recommended)

Use **Blend States** in the state machine so that `daiValue` and `emotionValue` drive smooth interpolation between poses:

1. Create a **1D Blend State** driven by `daiValue` with keyframes at 0, 25, 50, 75, 100.
2. Create a **1D Blend State** driven by `emotionValue` with keyframes at 0, 1, 2, 3, 4.
3. Layer both blend states so they combine (e.g., a happy character under high cognitive load looks like smiling but tense).

---

## 4. Artboard

- Name the artboard anything you like — the code uses the **default** (first) artboard.
- Recommended artboard size: **400 × 600 px** (portrait) or **400 × 400 px** (square).
- The widget will scale the artboard to fit the available space.

---

## 5. Export

1. **File → Export → .riv** (binary format).
2. Save the file as `brain_character.riv`.
3. Place it at:
   ```
   assets/rive/brain_character.riv
   ```

---

## 6. Code Integration (Already Done)

The following files are already wired up:

| File | Role |
|------|------|
| `lib/avatar3d/character_state_mapper.dart` | Maps AvatarState/EmotionState → Rive input values |
| `lib/avatar3d/rive_controller.dart` | Wraps `RiveWidgetController`, provides `setDai()` / `setEmotion()` |
| `lib/avatar3d/brain_character.dart` | Widget: tries Rive → falls back to procedural character |
| `lib/providers/avatar_provider.dart` | Reactive state: emotion + DAI score → fused AvatarState |
| `lib/avatar/fusion_engine.dart` | Weighted score: `(DAI×0.6) + (Strain×0.3) + (Emotion×0.1)` |

Once you drop the `.riv` file into `assets/rive/`, **hot restart** the app and the Rive character will appear automatically.

---

## 7. Testing Without Rive

The procedural fallback character:
- Draws a full Bitmoji-style body with `CustomPaint`.
- Reacts to all 5 emotions (facial expressions change).
- Reacts to cognitive load (glow color, breathing speed, shake).
- Animates continuously (breathing, blinking, glow pulsing).

This means the app is **fully functional** for development and testing without a `.riv` file.

---

## 8. Tips

- Use **Rive's data binding** (preferred over deprecated state machine inputs) for production.
- Keep the .riv file under **2 MB** for fast cold-start loading.
- Test state transitions in Rive Editor's preview before exporting.
- The character renders inside a `SizedBox` of `size × size` pixels (default 300).
