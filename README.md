# DAI 2.0 — Behavioral Operating System

## Overview

DAI 2.0 is an advanced Android application that functions as a **Behavioral Operating System** for digital wellness. It monitors digital behaviour patterns in real-time using 5 proprietary behavioral engines, computing addiction metrics, cognitive strain indicators, compulsive patterns, cognitive debt, app relationship graphs, future self projections, and behavioral drift — all features that **do not exist in any other wellness app**.

## Architecture

```
UsageStats (Native) ──► MethodChannel ──► Feature Engine ──► 5 Behavioral Engines ──► UI
                                              │
                                    ┌─────────┼─────────┐
                                    ▼         ▼         ▼
                              DAI Engine  Cognitive  Loop Detection
                                    │         │         │
                      ┌─────────────┼─────────┼─────────┼──────────┐
                      ▼             ▼         ▼         ▼          ▼
               Engine 1        Engine 2   Engine 3   Engine 4   Engine 5
             Compulsive      Cognitive    Behavioral  Forecast   Behavioral
             Behavior        Debt Ledger  Graph Map   + Project  Drift Detect
```

### The 5 Behavioral Engines

| Engine | Name | Purpose |
|--------|------|---------|
| **Engine 1** | Compulsive Behavior | Phantom vibration detection, social pressure index, toggle velocity, micro-burst ratio |
| **Engine 2** | Cognitive Debt Ledger | Compounding attention debt, context-switch recovery timer, fragmentation scoring |
| **Engine 3** | Behavioral Graph Map | App relationship network, spiral chain detection, gateway app identification |
| **Engine 4** | Forecasting + Projection | 2-hour risk prediction, withdrawal/streak tracking, annual projection (days lost, equivalent books/walks/skills) |
| **Engine 5** | Behavioral Drift Detection | 7-dimension behavioral fingerprint, cosine similarity drift comparison, baseline tracking |

### Core Engines (Original)

| Engine | Purpose |
|--------|---------|
| Feature Engine | Extracts 6 behavioural features from raw usage events |
| DAI Engine | Computes Digital Addiction Index (0-100) |
| Cognitive Engine | Computes Cognitive Strain Index (CSI) |
| Loop Detection Engine | Detects compulsive app-switching patterns |
| Intervention Engine | Triggers contextual break suggestions |
| Personality Engine | Classifies digital personality type |

### 10 Unique Features (Not in Any Existing App)

1. **Phantom Vibration Detector** — Detects unlock-without-purpose patterns
2. **Social Pressure Index** — Ratio of notification-triggered opens vs intentional
3. **Cognitive Debt Ledger** — Compounding attention debt with recovery timer
4. **App Relationship Map** — Directed graph of app transition patterns
5. **Spiral Chain Detection** — Multi-app compulsive loops (A→B→C→A)
6. **Gateway App Identification** — The app that triggers chain reactions
7. **Future Self Projection** — Annual screen time → days lost → equivalent activities
8. **Withdrawal Tracker** — Phone-free gap streaks with history visualization
9. **Behavioral Drift Detection** — Cosine similarity fingerprint comparison over weeks
10. **Emotion Mapping** — Before/after mood logging with per-app correlation

### Behavioural Features

- **Toggle Velocity** — App switches per minute
- **Micro Burst Ratio** — Fraction of sessions < 15 seconds
- **Circadian Risk** — Late-night usage weight (11PM-5AM)
- **Repetition Loop Score** — A→B→A→B pattern detection
- **Usage Trend Slope** — Risk growth rate via regression
- **Unlock Density** — Screen unlocks per hour

### Computed Indices

- **Digital Addiction Index (DAI)** — 0-100 weighted score
- **Cognitive Strain Index (CSI)** — Mental fatigue estimator
- **Compulsive Loop Score** — Dopamine-loop intensity
- **Compulsive Behavior Score** — Engine 1 composite (phantom + social + toggle + burst)
- **Cognitive Debt** — Compounding attention debt with Critical/Heavy/Moderate/Light/Free classification
- **Drift Percentage** — Major Shift / Significant Change / Mild Drift / Slight Variation / Stable

### Digital Personality Types

- Explorer — High switching, curiosity-driven
- Binger — Long sustained sessions
- Night Owl — Late-night usage spikes
- Stress Scroller — Fragmented micro-session bursts
- Balanced — Healthy digital habits

## Project Structure

```
lib/
├── core/             # Constants, theme, math utilities (cosineSimilarity)
├── data/
│   ├── models/       # UsageEvent, BehavioralSnapshot, DAIResult, CompulsiveResult,
│   │                 # CognitiveDebtResult, BehavioralGraphResult, ForecastResult,
│   │                 # DriftResult, EmotionEntry, CognitiveResult, DigitalPersonality
│   ├── local/        # Hive storage (snapshots, events, settings, emotions, engine_state)
│   └── services/     # MethodChannel bridge, notifications, PDF, AI chat
├── domain/
│   ├── engines/      # Feature, DAI, Cognitive, Loop, Intervention, Personality,
│   │                 # CompulsiveBehavior, CognitiveDebt, BehavioralGraph,
│   │                 # Forecasting, BehavioralDrift
│   └── repository/   # BehaviorRepository (11-step pipeline orchestrator)
└── presentation/
    ├── providers/    # DashboardProvider, InsightsProvider, EmotionProvider
    ├── screens/      # Home, Behavior, Insights, Prediction, Advanced, Coach, Permission
    └── widgets/      # DAIGauge, CognitiveMeter, CompulsiveCard, CognitiveDebtCard,
                      # BehavioralGraphCard, DriftAlertCard, FutureProjectionCard,
                      # WithdrawalCard, EmotionMappingCard, RiskTrendChart, etc.
```

## Getting Started

```bash
flutter pub get
flutter run
```

## Screens

1. **Dashboard (Home)** — DAI gauge, cognitive meter, risk trend, loop alerts, compulsive card, cognitive debt card, top apps
2. **Behavior** — Deep dive into Engines 1-3: compulsive patterns, debt ledger, app relationship graph
3. **Summary (Insights)** — Digital personality, weekly stats, daily trend
4. **Forecast** — 2-hour risk prediction, future self projection, withdrawal tracker, PDF report
5. **Advanced** — Behavioral drift detection, future projection, withdrawal tracker, emotion mapping
6. **AI Coach** — Conversational guidance, quick actions

## Android Native (Kotlin)

MethodChannel handlers:
- `getUsageStats` — UsageEvents MOVE_TO_FOREGROUND
- `getUnlockCount` — KEYGUARD_HIDDEN events
- `getNotificationCount` — NOTIFICATION_SEEN events
- `getPhantomUnlockCount` — Unlocks with no app open within 10s
- `getDailyScreenTimeMinutes` — Total foreground time today

## Future Integration

- TFLite model replacement for rule-based engines
- WorkManager background service
- Focus Lock mode
- Weekly automated reports
- Heart rate / stress sensor integration
