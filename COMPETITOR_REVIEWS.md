# What players hate about the competitor, and what Crash Arena does about it

Source: 1,868 one- and two-star Google Play reviews of a competitor police-chase game
(US, English, January 2024 – December 2026; 1,569 one-star, 299 two-star).
Reviews were grouped into themes by keyword, then read by hand per theme.
A review can fall into more than one theme.

## The data

| File | What it is |
|---|---|
| [competitor_reviews.csv](competitor_reviews.csv) | The raw reviews, one per row. |
| [tool/reviews/analyze_reviews.py](tool/reviews/analyze_reviews.py) | Counts the complaint themes and lists the most-liked reviews. |
| [tool/balance/strategy_check_test.dart](tool/balance/strategy_check_test.dart) | Plays our game with simple robot players (section 3). |

CSV columns: `reviewId`, `userName`, `score` (1–2 stars), `content` (the review text),
`thumbsUpCount` (how many people liked the review), `at` (date), `replyContent` /
`repliedAt` (the developer's reply), `reviewCreatedVersion` / `appVersion`, `country`,
`language`.

The CSV contains reviewers' public names. Nothing here uses them, and it's best not to
share the file outside the team.

To re-run the analysis (for example on a newer export saved over the CSV):

```powershell
python tool/reviews/analyze_reviews.py
```

It prints the theme counts and writes example reviews per theme to
`build/review_themes.json`. To re-run the robot check:

```powershell
flutter test tool/balance/strategy_check_test.dart
```

---

## 1. The short version

**Players like the idea. They hate how it's run.** 311 of these angry reviews still
call the game *fun*, *good* or say they *love* it. The usual pattern is: "fun game,
ruined by ads" or "fun for five minutes, then the same thing over and over".

That is good news for us: the genre works. If we keep the fun and fix the three things
below, we beat them on exactly what their unhappy players are asking for.

| # | Their problem | Share of bad reviews | Where Crash Arena stands |
|---|---|---|---|
| 1 | Too many ads, an ad after every short round | **62%** mention ads | No ads yet. Our plan (Milestone 6) is already much kinder. Keep it that way. |
| 2 | Needs internet even though it's single-player | **9%** (150 reviews) | We work fully offline today. Make sure it stays that way. |
| 3 | Rounds are tiny (10–30 s), the game plays itself, gets boring | **~8%** (short rounds, too easy, repetitive) | Endless survival already, but our own test shows a lazy strategy works too well. **Needs fixing.** |
| 4 | Forced ads even after pressing "No", tricky close buttons, "No Ads" purchase that still shows ads | ~2% but very angry and very liked | Design rule for Milestone 6. |
| 5 | Cars too expensive, upgrades do nothing, no progression | ~4% | We have a garage; make each car feel different and fairly priced. |
| 6 | Lag, freezes, often blamed on ads | ~3% | Keep the 60 FPS target; never load ads during a run. |
| 7 | "Nothing like the ad I saw" | ~1% | Our store video must be real gameplay. |

Ad complaints are steady every year (334 of 440 in 2024, 619 of 817 in 2025,
477 of 611 in 2026). The competitor's developer answers almost every review
(1,700 replies) with the same copy-paste text and never actually changes anything.

---

## 2. What the players said, by theme

### Ads (the big one)
- An ad after **every** round, win or lose, when rounds last 10–30 seconds. Many say
  they spend more time watching ads than playing.
- Ads of 15–30 seconds or longer, often unskippable.
- "Watch an ad to double your reward?" → they press **No** → they get the ad anyway.
  This is the single most-liked complaint (126 likes).
- Close buttons that open the advertised app instead of closing.
- A banner across the bottom covering the game's own buttons.
- Players remember an older version that only showed an ad every 3–4 rounds and liked it.
  This tells us what "acceptable" looks like.
- Several paid for "No Ads" and **still** got ads. Some asked Google for a refund.

### Must be online
- Players turn on airplane mode to dodge ads and the game refuses to start. They read
  this (correctly) as "the internet is only there to show us ads".

### Gameplay: too short, too easy, too samey
- **The chasers kill themselves.** Several players found you can drive in a straight
  line, or in circles, and the AI crashes into each other. "The game plays itself."
- Rounds are so short that missions can't be finished before the chasers are gone.
- No difficulty growth: the same number of chasers every level, levels only change the
  background.
- People asked for: an **endless mode with rising difficulty**, upgrades that make the
  car tougher (more health), and more goals to aim for.

### Money and progress
- Cars cost too much; upgrades "do nothing".
- One player had ~20,000 coins and the shop wouldn't let them buy a car (a bug).
- One bought a vehicle and got a different one (a bug).

### Technical
- Lag even on a top-end phone, often when ads load.
- App won't open or keeps returning to the home screen.

---

## 3. Our own check: does Crash Arena play itself?

We ran the game with "lazy" robot players: 6 full runs each in the Desert, capped at
3 minutes (`tool/balance/strategy_check_test.dart`).

| Robot strategy | Average survival | Average coins | Hits taken in first minute (of 3) |
|---|---|---|---|
| Hold the stick straight up | **53 s** | **46** | 2.5 |
| Don't touch anything | 8 s | 0 | 3 |
| Drive in circles and drift | 22 s | 18 | 3 |
| Zigzag | 21 s | 13 | 3 |

**Good:** standing still dies in 8 seconds, and no robot survives 3 minutes, so the game
does not fully play itself like the competitor's.

**Problem:** holding the stick in one direction is the *best* robot strategy. It
survives twice as long and earns the most coins, because chasers pile up behind you and
crash into each other. That is the start of the same "drive straight, win" complaint.
Real players will discover it. Driving straight should be *survivable* for a while, but
it should never be the best way to play; drifting, turning and using the arena should.

(The robots are not good drivers, so a real player will do much better on all four.
What matters is the comparison between them.)

---

## 4. What we should fix and add

### A. Fix in gameplay now (before ads exist)

1. **Stop "drive straight" from being the best plan.**
   - Make some chasers *cut you off* instead of following your tail: aim at where you
     are going, not where you are. The police car is a natural fit.
   - Spawn some chasers **ahead** of the player's direction of travel, not just from
     random sides, so a long straight line drives into trouble.
   - Put more obstacles in the open the longer you drive in one direction (or a soft
     "arena edge" like a sandstorm, traffic, or snow wall that pushes you back).
   - Then re-run the robot check: circles-and-drift should beat straight-line.
2. **Reward the skilful play more than the lazy play.** Coins for crashes caused
   *while drifting* or *near* the player (a near-miss bonus), so making chasers collide
   on purpose pays more than letting them pile up behind you.
3. **Make the first minute gentler, the later minutes harder.** Our robots lose 2.5–3
   hearts in the first minute. Competitor players who were killed "straight away" and
   then hit with an ad were the angriest. A softer first 30–60 s helps new players learn
   the drift, and a clearer ramp later answers "it never gets harder".

### B. Add, because their players asked for it

4. **Short-term goals during a run**: "Make 3 police crash", "Drift for 5 seconds",
   "Survive 60 s without a hit". Small coin rewards, new set every run.
5. **Daily missions** (already planned in Milestone 7) as the reason to come back.
6. **Upgrades that clearly matter**: one extra heart, longer shield, faster nitro
   recharge. The player should feel the difference in their next run.
7. **Milestone moments inside the endless run** every minute or so: a "Wave 3!" banner,
   a new chaser type, music going up a level. This answers "every level is the same".

### C. Rules for Milestone 6 (ads), written so we never get these reviews

| Rule | Why |
|---|---|
| **No ad after a run unless the run lasted ≥ 60 s**, and at most one every 3 runs and every 3 minutes. Never in the first session or the first 3 runs. | "Ad after every 30-second round" is 62% of their pain. Their old "every 3–4 rounds" was accepted. |
| **"No" means no ad.** Choosing "No thanks" on a reward offer never shows an ad. | Their #1 most-liked complaint. |
| Rewarded ads only for optional extras (revive once, double coins). | Players accept ads they choose. |
| No banner during play, and never over a button. | Covered buttons = accidental clicks = anger (and a Play policy risk). |
| Close buttons only from the ad network, never our own fake ones. | "Closing opens the app" complaints. |
| **Fully playable offline.** No internet = no ads, game still works. | 150 reviews. Costs us a few ad views, earns us a lot of goodwill. |
| "Remove Ads" removes **every** non-rewarded ad, restored automatically on reinstall. Test it before release. | Paid-and-still-got-ads → refunds and 1-star reviews. |
| Don't load ads during a run. | Lag blamed on ads. |
| The store video and ads use **real** gameplay. | "Nothing like the ad". |

### D. Things that cost almost nothing

- **Ask for a rating only after a good moment** (new best score, after a few runs),
  never in the first minutes. Competitor players were asked within 2 minutes.
- **Answer reviews like a person** and actually change things. Their copy-paste replies
  are visible to everyone.
- Use "No forced ads, works offline" in the store listing. It speaks straight to the
  people leaving this competitor.

---

## 5. What to do, in order

Tick each box when it's done and tested on the phone.

### Step 1: Make "drive straight" a bad plan (A1, A2)
- [ ] Police (and later some chasers) aim at where the player is *going*, so they cut
      the player off instead of trailing behind.
- [ ] Some chasers spawn ahead of the player's direction of travel.
- [ ] Bonus coins for crashes caused while drifting or close to the player
      (near-miss bonus), shown in the crash popup.
- [ ] Re-run the robot check. **Done when** "circle + drift" survives longer and earns
      more than "straight line", and "stand still" still dies fast.

### Step 2: Fairer start, clearer ramp (A3, B7)
- [ ] First 30–60 seconds: fewer, slower chasers so new players can learn to drift.
- [ ] A "Wave" moment about every minute: banner on screen, a new chaser type, music
      steps up.
- [ ] **Done when** the robots take fewer than 2 hits in the first minute, but the game
      clearly gets harder after minute 2.

### Step 3: Something to aim for in every run (B4, B6)
- [ ] 3 small goals per run ("Make 3 police crash", "Drift for 5 s",
      "Survive 60 s without a hit"), with coin rewards and a tick on the game-over screen.
- [ ] Upgrades you can feel: extra heart, longer shield, faster nitro recharge,
      bought with coins in the garage.

### Step 4: Ads the player-friendly way (Milestone 6, section C)
- [ ] Ads after a run only if it lasted ≥ 60 s, at most 1 every 3 runs and every
      3 minutes, never in the first session or first 3 runs.
- [ ] "No thanks" never shows an ad.
- [ ] Rewarded ads only for revive once and double coins.
- [ ] Banner only in the main menu, never over a button.
- [ ] Game fully playable offline.
- [ ] "Remove Ads" removes every non-rewarded ad and is restored on reinstall; tested
      before release.

### Step 5: Coming back and the store (Milestone 7, section D)
- [ ] Daily missions.
- [ ] Ask for a rating only after a new best score, never in the first runs.
- [ ] Store listing says "No forced ads, works offline"; video is real gameplay.
- [ ] Reply to reviews personally and fix what they report.
