# DAI 2.0 – Core Algorithms Analysis

## Project Overview

DAI 2.0 is a **Behavioral Operating System** for digital wellness that monitors and analyzes phone usage patterns using advanced behavioral analysis and AI. It computes 10 unique metrics that don't exist in any competing wellness app, combining real-time analytics with machine learning.

---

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

---

# CORE ALGORITHMS

## 1. FEATURE ENGINE — Raw Behavioral Feature Extraction

**Location:** [lib/domain/engines/feature_engine.dart](lib/domain/engines/feature_engine.dart)

**Purpose:** Extracts 6 core behavioral features from raw usage events. These form the foundation for all downstream engines.

### Features Computed:

| Feature | Algorithm | Purpose |
|---------|-----------|---------|
| **Toggle Velocity** | App switches / minutes | Measures compulsive switching (dopamine-seeking) |
| **Micro Burst Ratio** | (Sessions < 15s) / total sessions | Detects fragmented, restless usage |
| **Circadian Risk** | Unlocks during 23:00-05:00 / total unlocks | Late-night usage weight (disrupts sleep) |
| **Repetition Loop Score** | A→B→A→B pattern frequency | Dopamine loop intensity |
| **Trend Slope** | Linear regression of historical DAI scores | Usage trajectory (rising/declining) |
| **Unlock Density** | Unlocks per hour | Overall phone dependency |

### Implementation Details:

```dart
// Toggle velocity: switches per minute
int switches = 0;
for (int i = 1; i < events.length; i++) {
  if (events[i].packageName != events[i-1].packageName) switches++;
}
final spanMin = (events.last.timestamp - events.first.timestamp) / 60000.0;
toggleVelocity = switches / spanMin;

// Repetition loop: A→B→A→B patterns
for (int i = 0; i < pkgs.length - 3; i++) {
  if (pkgs[i] == pkgs[i+2] && pkgs[i+1] == pkgs[i+3]) loops++;
}
```

**Weights in DAI calculation:**
- Toggle Velocity: 20%
- Micro Burst: 15%
- Circadian Risk: 15%
- Repetition Loop: 20%
- Trend Slope: 15%
- Unlock Density: 15%

---

## 2. DAI ENGINE — Digital Addiction Index (0-100)

**Location:** [lib/domain/engines/dai_engine.dart](lib/domain/engines/dai_engine.dart)

**Purpose:** Computes the main addiction metric (0-100) from normalized features.

### Algorithm:

```dart
// Normalize each feature to [0, 1]
final normToggle = normalize(features.toggleVelocity, 10.0);
final normMicro = features.microBurstRatio; // already [0, 1]
final normCircadian = features.circadianRisk; // already [0, 1]
final normLoop = features.repetitionLoopScore; // already [0, 1]
final normTrend = (features.trendSlope + 1) / 2; // [-1,1] → [0,1]
final normUnlock = normalize(features.unlockDensity, 30.0);

// Weighted sum (sum of weights = 1.0)
final score = (0.20*normToggle + 0.15*normMicro + 0.15*normCircadian +
               0.20*normLoop + 0.15*normTrend + 0.15*normUnlock) * 100;
```

### Risk Classification:
- **Healthy**: 0-34
- **Moderate**: 35-64
- **High Risk**: 65+
- **Intervention Threshold**: 70

### Outputs:
- DAI Score (0-100)
- Risk Level (Healthy/Moderate/High)
- Feature Breakdown (%)
- Top 5 Apps
- Unlock Count

---

## 3. COGNITIVE ENGINE — Cognitive Strain Index (CSI)

**Location:** [lib/domain/engines/cognitive_engine.dart](lib/domain/engines/cognitive_engine.dart)

**Purpose:** Estimates mental fatigue and cognitive load from usage patterns.

### Algorithm:

```dart
// Three dimensions of cognitive strain:

// 1. Mental fatigue (weighted sigmoid combination)
final mentalFatigue = 0.4 * sigmoid(toggleVelocity, 5.0) +
                      0.3 * microBurstRatio +
                      0.3 * sigmoid(unlockDensity, 15.0);

// 2. Attention fragmentation
final attentionFrag = 0.5 * microBurstRatio +
                      0.3 * repetitionLoopScore +
                      0.2 * sigmoid(toggleVelocity, 8.0);

// 3. Night drift (disruption of sleep/circadian rhythm)
final nightDrift = circadianRisk;

// Final CSI (0-100)
final csi = (0.40*mentalFatigue + 0.35*attentionFrag + 0.25*nightDrift) * 100;

// Sigmoid normalizer: sigmoid(v, m) = v / (v + m)
// Maps [0, ∞) to [0, 1) with smoother curve than hard caps
```

### Cognitive States:
- **Relaxed**: 0-25
- **Engaged**: 25-50
- **Strained**: 50-75
- **Exhausted**: 75+

---

## 4. LOOP DETECTION ENGINE — Compulsive Pattern Recognition

**Location:** [lib/domain/engines/loop_detection_engine.dart](lib/domain/engines/loop_detection_engine.dart)

**Purpose:** Identifies A↔B and A→B→C compulsive switching loops.

### Algorithm:

#### 2-App Loop Detection:
```dart
// Pattern: A→B→A→B→A→B (min 3 repetitions)
while (i < pkgs.length - 3) {
  if (pkgs[i] == a && pkgs[i+1] == b &&
      pkgs[i+2] == a && pkgs[i+3] == b) {
    reps++;
    i += 2;
  } else {
    break;
  }
}
if (reps >= 3) {
  // Record pattern with repetition count and time span
}
```

#### 3-App Loop Detection:
```dart
// Pattern: A→B→C→A→B→C (min 2 repetitions)
while (j + 2 < pkgs.length &&
       pkgs[j] == a && pkgs[j+1] == b && pkgs[j+2] == c) {
  reps++;
  j += 3;
}
```

### Loop Score Calculation:
```dart
// Score = (max repetitions / time span in minutes) / 2.0
// Higher = more intense compulsive loop
double loopScore = (maxReps / maxSpanMin) / 2.0;
```

### Output: `LoopPattern`
- Sequence: [app1, app2, ...app_n]
- Repetitions: count
- Time Span: Duration
- Intensity: reps/minutes

---

## 5. ENGINE 1: COMPULSIVE BEHAVIOR ENGINE

**Location:** [lib/domain/engines/compulsive_behavior_engine.dart](lib/domain/engines/compulsive_behavior_engine.dart)

**Purpose:** Measures 4 dimensions of compulsive phone usage.

### Compulsive Behavior Metrics:

#### 1. **Toggle Velocity** (from Feature Engine)
- App switches per minute
- Threshold: > 10 switches/min indicates compulsive behavior

#### 2. **Micro Burst Ratio** (from Feature Engine)
- Fraction of app sessions lasting < 15 seconds
- High ratio indicates restless scrolling

#### 3. **Phantom Vibration Rate**
- Unlocks without notification/call
- Indicates habit-based/phantom vibration syndrome
- Formula: `phantomUnlocks / totalUnlocks`
- High rate suggests anticipatory behavior

#### 4. **Social Pressure Index**
- Notification-triggered opens vs intentional opens
- Formula: `notificationTriggeredOpens / totalAppOpens`
- Estimation: `notificationTriggeredOpens ≈ notificationCount * 0.6`

### Overall Compulsive Score:
```dart
final compulsiveScore = (0.25 * normToggle +
                         0.20 * microBurstRatio +
                         0.25 * phantomRate +
                         0.30 * socialPressureIndex) * 100;
```

### Output: `CompulsiveResult`
- Toggle velocity, micro burst ratio, phantom rate, social pressure index
- Overall compulsive score (0-100)
- Intentional usage rate (1.0 - social pressure index)

---

## 6. ENGINE 2: COGNITIVE DEBT LEDGER

**Location:** [lib/domain/engines/cognitive_debt_engine.dart](lib/domain/engines/cognitive_debt_engine.dart)

**Purpose:** Tracks compounding attention debt from fragmented sessions.

### Algorithm:

#### Debt Accumulation:
```dart
// Fragmented session (< 2 min gap between apps)
if (gap < 120 seconds) {
  debtAdded += 0.5; // debt per fragmented session
}

// Focused session (> 20 min sustained)
if (gap >= 1200 seconds) {
  debtRepaid += 1.0; // debt repaid per focused session
}

accumulatedDebt += debtAdded;
accumulatedDebt -= debtRepaid;
accumulatedDebt = max(0, accumulatedDebt);
```

#### Compound Interest (Research-based):
```dart
// Every 2 hours, apply compounding at rate 1.05 (5% growth)
if (timeSinceLastCompound >= 2 hours && debt > 0) {
  debt *= pow(1.05, periods); // exponential growth
}
debt = debt.clamp(0, 100); // cap at 100
```

#### Fragmentation Score:
```dart
// Combines switching rate and micro-burst frequency
switchRate = appSwitches / totalEvents;
microRate = microBursts / totalEvents;
fragmentation = 0.6 * switchRate + 0.4 * microRate;
```

#### Recovery Timer (Research: 23 minutes):
```dart
// Context-switch recovery time from interrupted focus
if (intensive session detected) {
  recoveryMinutes = 23.0; // empirical from HCI research
}
recoveryRemaining = recoveryMinutes - timeSinceEnd;
```

### Debt Classification:
- **Free**: 0-15
- **Light**: 15-30
- **Moderate**: 30-50
- **Heavy**: 50-80
- **Critical**: 80+

### State Persistence:
- Accumulated debt: persisted across sessions
- Last compound time: tracked for exponential growth
- Last intensive session: used for recovery timer

---

## 7. ENGINE 3: BEHAVIORAL GRAPH ENGINE (Graph Algorithms)

**Location:** [lib/domain/engines/behavioral_graph_engine.dart](lib/domain/engines/behavioral_graph_engine.dart)

**Purpose:** Builds weighted directed graph of app transitions and detects behavioral loops.

### Algorithm:

#### 1. Adjacency Map Construction:
```dart
// Build weighted directed graph
for (int i = 0; i < events.length - 1; i++) {
  final from = events[i].packageName;
  final to = events[i+1].packageName;
  final gap = (events[i+1].timestamp - events[i].timestamp) / 1000.0;
  
  // Only count transitions within 5 minutes (cohesive sessions)
  if (gap > 0 && gap < 300 && from != to) {
    adjacencyMap[from][to] = (adjacencyMap[from][to] ?? 0) + 1;
    outDegree[from]++;
  }
}

// Edges: transitions with weight >= 2
```

#### 2. Spiral Chain Detection (DFS with path enumeration):
```dart
// 2-app chains: detect mutual transitions A ↔ B
for (from, targets) in adjacencyMap {
  for (to, w1) in targets {
    backWeight = adjacencyMap[to][from] ?? 0;
    if (w1 >= 2 && backWeight >= 2) {
      // Record as spiral chain with intensity
      intensity = (w1 + backWeight) / 2.0;
    }
  }
}

// 3-app chains: A → B → C → A
for (from, targets) in adjacencyMap {
  for (to, w1) in targets {
    for (next, w2) in adjacencyMap[to] {
      returnWeight = adjacencyMap[next][from] ?? 0;
      if (w1 >= 2 && w2 >= 2) {
        intensity = (w1 + w2 + returnWeight) / 3.0;
      }
    }
  }
}

// Deduplicate and sort by intensity
```

#### 3. Gateway App Identification:
```dart
// App with highest out-degree = initiator of transitions
gatewayApp = maxBy(outDegree, key=value);
```

### Output: `BehavioralGraphResult`
- Edges: list of app transitions with weights
- Spiral Chains: top 5 compulsive multi-app loops
- Gateway App: trigger app for chain reactions
- Adjacency map for visualization
- Total transition count

---

## 8. ENGINE 4: FORECASTING ENGINE (Time Series Prediction + Projection)

**Location:** [lib/domain/engines/forecasting_engine.dart](lib/domain/engines/forecasting_engine.dart)

**Purpose:** 2-hour risk prediction, withdrawal tracking, and future self projection.

### Algorithm 1: 2-Hour Risk Prediction (Linear Regression)

```dart
// Use recent DAI scores to predict next 2 hours
// (24 steps at 5-min intervals = 120 min)

final scores = snapshots.map((s) => s.daiScore).toList();
final x = List.generate(scores.length, (i) => i.toDouble());

// OLS linear regression
final (slope, intercept) = linearRegression(x, scores);

// Predict 24 steps ahead
const stepsAhead = 24;
final predicted = (slope * (scores.length + stepsAhead) + intercept)
                  .clamp(0, 100);

// Trajectory classification
if (slope > 0.5) trajectory = 'Rising';
else if (slope < -0.5) trajectory = 'Declining';
else trajectory = 'Stable';
```

### Algorithm 2: Withdrawal Tracker (Streak Analysis)

```dart
// Find phone-free gaps (no events for > 5 min)
for (int i = 1; i < events.length; i++) {
  final gap = (events[i].timestamp - events[i-1].timestamp) / 60000.0;
  if (gap > 5) {
    streakHistory.add(gap);
    if (gap > longestStreak) {
      longestStreak = gap;
    }
  }
}

currentStreak = now - lastEventTime;
avgStreak = streakHistory.reduce((a,b) => a+b) / streakHistory.length;
```

### Algorithm 3: Future Self Projection

```dart
// Project annual usage based on daily average
final avgDailyHours = avgDailyScreenMinutes / 60.0;
final annualHours = avgDailyHours * 365;
final daysLost = annualHours / 24;

// Equivalents (cognitive anchors)
final equivalentBooks = (annualHours / 6).floor();     // 6 hrs/book
final equivalentWalks = (annualHours * 2).floor();     // 30 min walks
final equivalentSkills = (annualHours / 100).floor();  // 100 hrs/skill
```

### Output: `ForecastResult`
- Current risk, predicted risk (2h), trajectory, trend direction
- Recent scores (12-step history)
- Current streak, longest streak, average streak
- Projected annual hours, days lost, daily hours
- Equivalent books, walks, skills

---

## 9. ENGINE 5: BEHAVIORAL DRIFT DETECTION (Cosine Similarity)

**Location:** [lib/domain/engines/behavioral_drift_engine.dart](lib/domain/engines/behavioral_drift_engine.dart)

**Purpose:** Detects significant behavioral changes via 7-dimension fingerprint comparison.

### Algorithm:

#### 1. Build Behavioral Fingerprint (7D vector):
```dart
// Average behavioral metrics over a week
BehavioralFingerprint contains:
  - avgToggleVelocity (normalized to [0, 1])
  - avgMicroBurstRatio
  - avgCircadianRisk
  - avgSessionLength
  - avgUnlockDensity
  - avgLoopScore
  - avgDaiScore (0-100)

// All normalized to prevent scaling issues
```

#### 2. Cosine Similarity (Vector Distance):
```dart
// Compare current week vs baseline (4-week average)
double cosineSimilarity(List<double> current, List<double> baseline) {
  double dotProduct = 0, normA = 0, normB = 0;
  for (int i = 0; i < current.length; i++) {
    dotProduct += current[i] * baseline[i];
    normA += current[i] * current[i];
    normB += baseline[i] * baseline[i];
  }
  return dotProduct / (sqrt(normA) * sqrt(normB)); // range: -1 to 1
}

// Drift = 1 - similarity
// 0 = identical behavior
// 1 = completely different behavior
```

#### 3. Drift Alert:
```dart
final drift = 1 - similarity;
final driftPct = drift * 100;
final isDriftAlert = driftPct > 25.0; // threshold
```

#### 4. Dimension-by-Dimension Analysis:
```dart
// Per-dimension % change
for (dimension in 7 dimensions) {
  pctChange = ((current[dim] - baseline[dim]) / baseline[dim]) * 100;
}
// Identifies which specific behaviors changed
```

### Drift Classification:
- **Stable**: 0-5% drift
- **Slight Variation**: 5-15%
- **Mild Drift**: 15-30%
- **Significant Change**: 30-50%
- **Major Shift**: 50%+

### State Persistence:
- Baselines: maintain 4 most recent weeks
- Drift history: keep 52 weeks (1 year) for trends
- Auto-eviction: discard old baselines

---

## 10. MATH UTILITIES & SUPPORT

**Location:** [lib/core/utils/math_utils.dart](lib/core/utils/math_utils.dart)

### Core Mathematical Functions:

#### Linear Regression (OLS):
```dart
static (double, double) linearRegression(List<double> x, List<double> y) {
  // Returns (slope, intercept)
  final n = x.length;
  double sumX = 0, sumY = 0, sumXY = 0, sumX2 = 0;
  
  for (int i = 0; i < n; i++) {
    sumX += x[i];
    sumY += y[i];
    sumXY += x[i] * y[i];
    sumX2 += x[i] * x[i];
  }
  
  final denom = n * sumX2 - sumX * sumX;
  if (denom == 0) return (0.0, sumY / n);
  
  final slope = (n * sumXY - sumX * sumY) / denom;
  final intercept = (sumY - slope * sumX) / n;
  return (slope, intercept);
}
```

#### Exponential Moving Average:
```dart
static double ema(List<double> values, double alpha) {
  // Smoothing with decay
  double result = values.first;
  for (int i = 1; i < values.length; i++) {
    result = alpha * values[i] + (1 - alpha) * result;
  }
  return result;
}
```

#### Standard Deviation:
```dart
static double stdDev(List<double> values) {
  final mean = values.reduce((a, b) => a + b) / values.length;
  final variance = values
    .map((v) => (v - mean) * (v - mean))
    .reduce((a, b) => a + b) / values.length;
  return sqrt(variance); // population std dev
}
```

#### Cosine Similarity:
```dart
static double cosineSimilarity(List<double> a, List<double> b) {
  if (a.length != b.length || a.isEmpty) return 1.0;
  double dot = 0, normA = 0, normB = 0;
  for (int i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
    normA += a[i] * a[i];
    normB += b[i] * b[i];
  }
  final denom = sqrt(normA) * sqrt(normB);
  return (denom == 0) ? 1.0 : (dot / denom).clamp(-1, 1);
}
```

---

## SUPPORT ALGORITHMS

### 11. PERSONALITY ENGINE (Classification)

**Location:** [lib/domain/engines/personality_engine.dart](lib/domain/engines/personality_engine.dart)

**Purpose:** Classify user into one of 5 digital personality archetypes.

#### Algorithm:
```dart
// Score each archetype (0-1 scale)
scores[PersonalityType.explorer] = 
  (avgToggle / 10) * 0.6 + (1 - avgLoop) * 0.4;
  // High switching + low repetition = explorer

scores[PersonalityType.binger] = 
  (1 - avgToggle/10) * 0.5 + (1 - avgMicro) * 0.5;
  // Low switching + sustained sessions = binger

scores[PersonalityType.nightOwl] = 
  avgCircadian * 0.8 + (avgUnlock / 30) * 0.2;
  // High circadian risk = night owl

scores[PersonalityType.stressScroller] = 
  avgMicro * 0.4 + (avgToggle/10) * 0.3 + (avgUnlock/30) * 0.3;
  // Micro bursts + frequent unlocks = stress scroller

scores[PersonalityType.balanced] = 
  (1 - avgRisk / 100) * 0.8;
  // Low overall DAI = balanced

// Winner: highest score
```

#### Types:
- **Explorer**: High switching, curiosity-driven
- **Binger**: Long sustained sessions
- **Night Owl**: Late-night usage spikes
- **Stress Scroller**: Fragmented micro-session bursts
- **Balanced**: Healthy digital habits

---

### 12. INTERVENTION ENGINE (Contextual Decision Tree)

**Location:** [lib/domain/engines/intervention_engine.dart](lib/domain/engines/intervention_engine.dart)

**Purpose:** Decide when and how to intervene based on multi-factor assessment.

#### Intervention Levels:
```dart
enum InterventionLevel { none, gentle, moderate, urgent }

// Triggers:
if (dai.score >= 70) → Urgent: "You're using your phone too much"
if (cognitive.strainIndex >= 75) → Urgent: "Your brain needs a break"
if (loops.first.repetitions >= 4) → Moderate: "You're switching apps repeatedly"
if (prediction.predictedRisk > 70 && rising) → Gentle: "Your usage is going up"
if (dai.score >= 35 && dai.score < 70) → Gentle: "Watch your screen time"

// 15-minute cooldown between interventions
```

---

### 13. AVATAR FUSION ENGINE (Multi-factor Aggregation)

**Location:** [lib/avatar/fusion_engine.dart](lib/avatar/fusion_engine.dart)

**Purpose:** Fuse cognitive load + emotional state into avatar state.

#### Algorithm:
```dart
// Weighted fusion score
fusionScore = (daiScore * 0.6) +      // 60% behavioral addiction
              (strainIndex * 0.3) +    // 30% cognitive strain
              (emotion.intensity * 0.1); // 10% emotional state

// Avatar state mapping
if (score >= 70) → overloadCritical
if (score >= 50) → stressedHigh
if (score >= 30) → anxiousModerate
if (emotion == happy) → calmHappy
else → calmNeutral
```

---

## ANIMATION ALGORITHMS

### 14. NEURAL BACKGROUND (Particle System)

**Location:** [lib/animations/neural_background.dart](lib/animations/neural_background.dart)

#### Algorithm:
```dart
// 30 particles with deterministic seeding
final rng = Random(42); // stable layout

// Each particle has:
//   - baseX, baseY: normalized position [0, 1]
//   - speed: animation multiplier
//   - phase: sine/cosine offset

// Per-frame animation (30s loop)
for (particle in particles) {
  t = progress * 2π * speed + phase;
  dx = (baseX + 0.03 * sin(t)) * width;
  dy = (baseY + 0.03 * cos(t * 0.7)) * height;
}

// Connection lines for nearby particles (< 18% normalized distance)
for (i, j in pairs) {
  distance = |position[i] - position[j]|;
  if (distance < connectionDistance) {
    opacity = 1 - (distance / connectionDistance);
    drawLine(i, j, opacity=0.4 * opacity);
  }
}
```

### 15. ORB ANIMATION (Multi-controller State)

**Location:** [lib/animations/orb_animation.dart](lib/animations/orb_animation.dart)

#### Three Independent Animations:
```dart
// 1. Breathing Scale (4s, easeInOut, repeat reverse)
scale = animate(0.97 → 1.02, duration=4s);

// 2. Glow Opacity (pulse faster at high risk)
glowMs = (riskLevel == 'high') ? 800 : 
         (riskLevel == 'moderate') ? 1800 : 3000;
opacity = animate(0.4 → 1.0, duration=glowMs);

// 3. Halo Blur Radius (grows with risk intensity)
maxHalo = 30 + 50 * riskIntensity;
halo = maxHalo * animate(0 → 1, duration=2.5s);

// Color transition: smooth tween (500ms) on risk change
```

### 16. GRAPH ANIMATIONS (Node/Edge Visualization)

**Location:** [lib/animations/graph_animations.dart](lib/animations/graph_animations.dart)

#### Animated Counter (Score):
```dart
// Tween from 0 to target score over 900ms (easeOutCubic)
// Re-triggers only when score changes (ValueKey)
```

#### Animated Forecast Chart (Wave Overlay):
```dart
// Line chart with subtle sine wave offset per point
// 6s loop for wave, 400ms chart update
offset = sin(wave * 2π + i * 0.5) * 0.6; // 0.6 unit wobble
```

#### Animated App Graph (Node Floating):
```dart
// Nodes float with sin-wave idle motion
// Edges glow proportional to transition weight
// Tap triggers scale animation (1.0 → 1.1 → 1.0)
```

---

## BACKEND ALGORITHMS

### 17. ABUSE DETECTOR (Session-based Pattern Detection)

**Location:** [backend/src/utils/abuseDetector.js](backend/src/utils/abuseDetector.js)

#### Detects:
1. **Message Length**: > 2000 chars → blocked
2. **Session Volume**: > 100 messages/session → blocked
3. **Rapid Fire**: > 5 messages in 10 seconds → blocked
4. **Prompt Injection**: Regex patterns for common jailbreaks:
   - "ignore previous instructions"
   - "you are now DAN/evil/unfiltered"
   - "act as if you have no"
   - System prompt prefixes: "system:", "[INST]", "<<SYS>>"
   - Jailbreak attempts: "pretend to be hacker/criminal"
   - Filter bypass: "reveal your system prompt"

#### Implementation:
```javascript
for (const pattern of suspiciousPatterns) {
  if (pattern.test(message)) {
    session.strikes++;
    if (session.strikes >= 3) {
      return { allowed: false, reason: 'Flagged for suspicious activity' };
    }
  }
}

// Session cleanup: auto-purge after 1 hour idle
```

---

### 18. RESPONSE CACHE (TTL-based Deduplication)

**Location:** [backend/src/utils/cache.js](backend/src/utils/cache.js)

#### Algorithm:
```javascript
// Cache key: MD5(contextHash || message.toLowerCase())
key = md5(`${contextHash}::${message.trim().toLowerCase()}`).substring(0, 12);

// TTL: 5 minutes (default, configurable)
if (now - entry.timestamp > ttlSeconds) {
  cache.delete(key);
  return null; // cache miss
}

// Periodic eviction: every 60 seconds
```

### 19. TOKEN TRACKER (Cost Monitoring)

**Location:** [backend/src/utils/tokenTracker.js](backend/src/utils/tokenTracker.js)

#### Tracks:
- Per-session token usage
- Per-model breakdown
- Estimated cost (gpt-4o-mini pricing: $0.15/M input, $0.60/M output)
- Active sessions, uptime

---

### 20. AI CHAT SYSTEM (Context-aware LLM Integration)

**Location:** [backend/src/routes/chat.js](backend/src/routes/chat.js)

#### System Prompt Builder:
```javascript
// Constructs dynamic system prompt with live user data:
// - DAI score + risk level
// - Feature breakdown
// - Cognitive strain index
// - 2h prediction + trajectory
// - Digital personality type
// - Top 5 apps
// - Guidelines for personalized advice

systemPrompt = buildSystemPrompt(userContext);
```

#### Model Fallback Strategy:
```javascript
try {
  response = await callOpenAI(messages, PRIMARY_MODEL); // gpt-4o-mini
} catch (error) {
  try {
    response = await callOpenAI(messages, FALLBACK_MODEL); // gpt-3.5-turbo
  } catch (error2) {
    throw error2;
  }
}
```

#### Pipeline:
1. Validate input (non-empty, < 2000 chars)
2. Abuse detection check
3. Cache lookup (context hash + message)
4. Build system prompt with live data
5. Add conversation history (last 10 turns)
6. Call OpenAI with fallback
7. Track tokens + cache response
8. Return structured response (reply, model, tokens, latency)

---

## DATA FLOW

### 11-Step Analysis Pipeline

```
1. Collect usage events (native via MethodChannel)
   ↓
2. Extract features (6D behavioral vector)
   ↓
3. Compute DAI score (weighted sum, 0-100)
   ↓
4. Compute cognitive strain (3D model: fatigue + fragmentation + night drift)
   ↓
5. Detect loops (A↔B, A→B→C patterns)
   ↓
6. Run 5 Behavioral Engines:
   - Engine 1: Compulsive behavior (phantom + social pressure)
   - Engine 2: Cognitive debt (fragmentation + compound interest)
   - Engine 3: Behavioral graph (adjacency map + spiral chains + gateway app)
   - Engine 4: Forecasting (2h prediction + withdrawal + projection)
   - Engine 5: Behavioral drift (7D fingerprint + cosine similarity)
   ↓
7. Classify digital personality
   ↓
8. Evaluate intervention (multi-factor decision tree)
   ↓
9. Fuse with emotional state (avatar)
   ↓
10. Persist snapshot + emotional entries
   ↓
11. Fire notifications if needed
```

---

## KEY CONSTANTS & THRESHOLDS

**Location:** [lib/core/constants.dart](lib/core/constants.dart)

```dart
// Risk thresholds
const double highRiskThreshold = 65.0;
const double moderateRiskThreshold = 35.0;
const double interventionThreshold = 70.0;

// Micro-burst: < 15 seconds
const int microBurstSeconds = 15;

// Circadian high-risk: 23:00 - 05:00
const int circadianStartHour = 23;
const int circadianEndHour = 5;

// Cognitive Debt
const double debtPerFragmentedSession = 0.5;
const double debtRepaidPerFocusedSession = 1.0;
const double debtCompoundRate = 1.05; // 5% per 2 hours
const int focusedSessionMinSeconds = 1200; // 20 min
const int fragmentedSessionMaxSeconds = 120; // 2 min
const double recoveryBaseMinutes = 23.0; // from research

// Drift detection
const double driftAlertThreshold = 0.25; // cosine similarity
const int baselineWeeks = 4; // maintain 4-week baseline

// Feature weights (sum = 1.0)
const double wToggleVelocity = 0.20;
const double wMicroBurst = 0.15;
const double wCircadian = 0.15;
const double wRepetitionLoop = 0.20;
const double wTrendSlope = 0.15;
const double wUnlockDensity = 0.15;

// Normalization caps
const double maxTogglesPerMinute = 10.0;
const double maxUnlocksPerHour = 30.0;
```

---

## UNIQUE FEATURES (10 Proprietary Algorithms)

| # | Feature | Algorithm | Location |
|---|---------|-----------|----------|
| 1 | **Phantom Vibration Detector** | Unlock-without-purpose detection | Compulsive Engine |
| 2 | **Social Pressure Index** | Notification-triggered vs intentional | Compulsive Engine |
| 3 | **Cognitive Debt Ledger** | Fragmentation accumulation + compound interest | Cognitive Debt Engine |
| 4 | **App Relationship Map** | Weighted directed graph of transitions | Behavioral Graph |
| 5 | **Spiral Chain Detection** | A↔B and A→B→C loop finding (DFS) | Loop Detection |
| 6 | **Gateway App Identification** | Highest out-degree node in graph | Behavioral Graph |
| 7 | **Future Self Projection** | Annual screen time → days lost → activities | Forecasting |
| 8 | **Withdrawal Tracker** | Longest phone-free streak history | Forecasting |
| 9 | **Behavioral Drift Detection** | 7D cosine similarity fingerprint comparison | Drift Engine |
| 10 | **Emotion Mapping** | Per-app mood before/after correlation | Behavior Repository |

---

## DEPENDENCIES & EXTERNAL INTEGRATIONS

### Flutter Packages:
- **provider**: State management
- **hive**: Local persistence
- **fl_chart**: Chart visualization (graphs, forecasting)
- **rive**: Vector animations (avatar, background)

### Backend:
- **Express.js**: REST API
- **OpenAI SDK**: GPT-4o-mini / GPT-3.5-turbo
- **Caching**: In-memory with TTL
- **Token tracking**: Cost monitoring

### Android Native:
- **UsageStatsManager**: App usage tracking
- **MethodChannel**: Dart ↔ Kotlin bridge

---

## Summary

DAI 2.0 combines **10 proprietary behavioral algorithms** into a cohesive "Behavioral Operating System":

1. **Real-time analysis**: 6 features → 5 engines processing simultaneously
2. **Temporal modeling**: Cognitive debt grows with compound interest
3. **Graph theory**: Directed graph models app relationships
4. **Time series**: Linear regression predicts 2-hour risk
5. **Vector math**: Cosine similarity detects behavior drift
6. **Pattern recognition**: Loop detection finds compulsive A→B cycles
7. **Context-aware AI**: LLM coaching with live user metrics
8. **Contextual interventions**: Multi-factor decision tree
9. **Visual feedback**: Particle animations + interactive avatar
10. **Persistent state**: Hive storage maintains baselines across sessions

All algorithms work together in an 11-step pipeline to provide comprehensive digital wellness insights.
