# Progress

## 2026-12-03 (session 15)

**Done**
- **Milestone 15: daily login streak.**
  - `LoginStreakService` adds to your streak each consecutive UTC day you play and pays 20, 30, 40, 50, 60, 80, then 150 coins (day 7 onward stays at 150). Missing a day resets it to day 1.
  - Saved as `loginDay` and `loginStreak`.
  - `DailyRewardUi` pops up 4 s after joining with the 7-day row and today highlighted.
- **Milestone 16: first-time tutorial hints.**
  - `TutorialHints` runs only for new players (the `NewPlayer` attribute). Each step waits for the real action:
    1. drive faster than 25 studs/s
    2. get airborne
    3. land a trick
    4. Garage tip (8 s)
    5. Stunt Run tip (8 s)
  - Touch players get thumbstick and button wording.
  - When finished it fires `TutorialDone` (no payload, handled once per session), and the server saves `tutorialDone`.

**Next**
- Milestone 17 (Sadra): launch prep. Publish, set up the game icon and thumbnails, create the pass and product ids (see session 14), and playtest everything.

**Manual Studio steps**
- To see the tutorial again, set your saved `tutorialDone` to false. The easy way is to test without API access, where every join counts as a new player.
- The streak popup should appear about 4 s after joining.

## 2026-12-03 (session 14)

**Done**
- **Milestone 14: Robux store.** Nothing sold gives power over other players, and the whole game stays free.
  - **Game passes:**
    - **2x Coins** doubles the coins earned from tricks.
    - **VIP** unlocks 3 neon paints (Neon Pink, Neon Cyan, Neon Lime) for free and adds a gold `[VIP]` chat tag.
  - **Coin packs** (developer products): Pouch 250, Bag 700 ("Popular"), Chest 2,000, Vault 6,000 ("Best value").
  - **Roblox Premium** members get +20% trick coins. That rewards Premium players, and Premium playtime earns you Premium Payouts.
  - `MonetizationService` (server):
    - Checks pass ownership on join with `pcall`, and grants passes bought mid-session through `PromptGamePassPurchaseFinished`. Ownership is mirrored to `Pass_<Name>` attributes.
    - Its `ProcessReceipt` records the PurchaseId in the player's saved `receipts` together with the coins. It only returns `PurchaseGranted` after `PlayerData.saveNow` succeeds; otherwise it returns `NotProcessedYet` so Roblox retries. A retried PurchaseId never grants twice. The 50 most recent receipts are kept.
  - `PlayerData` changes: new `receipts` field, `canSave()`, and `addPoints` takes a coin multiplier (fractions carry over, so +20% isn't lost to rounding).
  - The Garage has a new **Store** tab. It shows real Robux prices when Roblox returns them (otherwise the price hints) and opens Roblox's own purchase prompts. Passes you own show "Owned".
  - Anything without an id shows "Coming soon".

**Next**
- Milestones 15–16: daily login streak, first-time tutorial hints.

**Manual steps (needed to sell anything)**
1. Publish the game: **File → Publish to Roblox**.
2. In the Creator Hub (create.roblox.com → your game → **Monetization**):
   - Create the **2x Coins** and **VIP** passes, and give each an icon and a price.
   - Create 4 **Developer Products** for the coin packs.
3. Paste their ids into `Config.Monetization` (`GamePasses.*.id` and `CoinPacks[*].id`).
4. Test the purchases in Studio. Studio purchases are free test purchases.

## 2026-12-03 (session 13)

**Done**
- **Milestone 13: juice and social.**
  - Karts now have two particle effects:
    - `BoostFlames`, an emitter out the back that the server switches on and off with boosts, so everyone sees it.
    - `LandingDust`, under the chassis, which clients burst on landings.
  - New `CalloutService` (server) uses the `TrickCallout` remote (server→client only) to tell everyone about good landings.
  - New `TrickCallouts` (client) shows floating gold text above *other* players' karts, like "Double Backflip + 360 Spin +2,400". This is the social show-off hook.
  - New `Effects` (client), for your own kart only:
    - trick, landing, crash, boost and coin sounds
    - landing dust
    - an FOV kick to 85 while boosting
    - a short camera shake on crashes
  - All effect values are in `Config.Effects`. Sounds use built-in `rbxasset://sounds/...` files.
  - New `KartFinder` client helper.

**Next**
- Milestone 14: Robux store (2x Coins and VIP passes, coin packs).

**Manual Studio steps**
- Boost over a cyan pad (flames, FOV kick, sound), land a jump (dust and sound), and crash one (shake).
- To see callouts, test with 2 players: **Test → Clients and Servers → 2 Players**.
- The built-in sounds are placeholders. For better ones, pick free audio in the Creator Store and put the `rbxassetid://...` ids in `Config.Effects.Sounds`. If a sound doesn't play, that's the first place to check.

## 2026-12-03 (session 12)

**Done**
- **Milestone 12: daily challenges.**
  - Each UTC day, 3 challenges are picked from a pool of 10 in `Config.Challenges`, the same for every player (day-seeded shuffle). Examples: "Land 3 backflips", "Reach a x3 combo", "Score 3,000 in one Stunt Run", "Land a double flip".
  - `ChallengeService` updates progress from `ScoreService.scored` and `StuntRunService.finished`. Finishing a challenge pays its coins right away. Progress resets when the day changes.
  - Saved in `PlayerData.challenges` (`{ day, progress, claimed }`), which is checked when loaded.
  - Remotes:
    - `GetChallenges` (RemoteFunction) takes no payload and is limited to once per second.
    - `ChallengeEvent` (server→client) pushes the state and any completions.
  - `ChallengesUi` adds a "Daily (C)" button (or DPadUp). It opens a panel with progress bars, rewards and a "New challenges in Xh Ym" countdown, and shows a green toast when a challenge is completed.

**Next**
- Milestone 13: juice and social (sounds, particles, FOV kick, trick callouts).

**Manual Studio steps**
- Press C to see today's 3 challenges, then complete one and check the toast and coins.

## 2026-12-03 (session 11)

**Done**
- **Milestone 11: timed Stunt Run mode.**
  - Press **T** (or L1, or the orange "Stunt Run" button) to start. The server gives you a fresh kart at the spawn, counts down 3 s, then every scored landing for 60 s adds to your run score.
  - At the end you get bonus coins (1 per 200 run points, plus 25 for a new best). `bestRun` is saved, and a second floating board, **Best Stunt Run**, shows the top runs (at (34, 16, 0)).
  - The run is cancelled if you die or leave.
  - Remotes:
    - `StuntRunRequest` (client→server) takes no payload, has a 5 s cooldown, and is refused if a run is already going or data hasn't loaded.
    - `StuntRunEvent` (server→client) sends phase updates.
  - New signals: `ScoreService.scored` (points, multiplier, tricks, raw result) and `ScoreService.crashed`, and `StuntRunService.finished`.
  - `StuntRunUi` shows the countdown, a timer that turns red in the last 10 s, the run score, and a result screen with "Run again".
  - Values are in `Config.StuntRun`.

**Next**
- Milestone 12: daily challenges.

**Manual Studio steps**
- Press T, do some jumps, and check the timer, run score and result screen. The Best Stunt Run board needs Studio API access.

## 2026-12-03 (session 10)

**Done**
- **Milestone 10: global leaderboards.**
  - `LeaderboardService` builds a floating "Top Stunters" board at (-34, 16, 0), up to the left of the spawn. It's a dark Part with a SurfaceGui showing the top 10.
  - Each player's lifetime `score` is written to an OrderedDataStore every 90 s (only when it changed) and when they leave. The top 10 list is read every 60 s, and player names are cached.
  - Every call is wrapped in `pcall`. If DataStores aren't reachable the board says "Leaderboard offline".
  - Boards are set up in `Config.Leaderboards` (a generic `stat` field per board), so the Best Run board in milestone 11 is just one more entry.
  - New `PlayerData.leaving` signal hands over a player's final data before it's dropped.

**Next**
- Milestone 11: timed Stunt Run mode.

**Manual Studio steps**
- With Studio API access on, score some points and wait about 90 s, or leave the game; your name should then show on the board. Without API access it shows "Leaderboard offline", which is expected.
- If the board faces the wrong way, change `gui.Face` in `LeaderboardService.buildBoard`.

## 2026-12-03 (session 9)

**Done**
- **Milestone 9: score sanity checks** (plus two detection fixes).
  - **Fix:** the ground check now casts along the kart's own down as well as world down. Before, driving the loop or a half-pipe wall counted as airborne and would have given free backflips.
  - **Fix:** a landing is clean when the kart's up matches the *surface normal* it landed on, so coming down onto a half-pipe wall no longer counts as a crash.
  - Every flight is checked against physics using `Config.Sanity`. A flight that fails a check earns nothing, resets the combo and logs a server warning. The checks are:
    - upward speed that gravity can't explain (fly or hover hacks)
    - speed above 350 studs/s
    - teleports, measured as movement per frame
    - more than 8 s of airtime
    - more full turns than `MaxSpinRate × airtime` allows
  - Points per landing are capped at 20,000 before the multiplier.
  - Trick-less hops under 0.5 s now score nothing and don't touch the combo, so driving over bumps can't be farmed.

**Next**
- Milestone 10: global leaderboards.

**Manual Studio steps**
- Drive the loop and the half-pipe and check that no fake "Backflip" popups appear.
- Normal jumps should still score. If real jumps get flagged (watch for `[StuntDetector] ... ignored` warnings in Output), loosen the matching `Config.Sanity` value.

## 2026-12-03 (session 8)

**Done**
- **Milestone 8: kart paints.**
  - There are 10 paints in `Config.Paints`: 8 colors and 2 special finishes, Gold and Chrome, which use the shiny Foil material. Red is free; the others cost coins.
  - `PaintService` handles the `PaintAction` RemoteFunction, which takes `("buy" | "equip", id)`. It checks the arguments' types, that the paint exists, a rate limit, and that the player owns the paint or has the coins. Buying equips the paint right away.
  - Karts get painted when they spawn, through the new `KartService.kartSpawned` signal, and when their data loads.
  - `setLockRule` is a hook for VIP-only paints, which arrive with milestone 14.
  - `PlayerData` changes:
    - New saved fields: `paints` (owned set) and `paint` (equipped). Both are checked against `Config` on load.
    - A generic API so new features don't need custom functions: `get`, `update`, `saveNow` and a `loaded` signal.
    - Saves now deep-copy the data.
    - Initial loads are deferred, so every service hears the `loaded` signal.
  - New shared `Signal` and `Paints` modules.
  - The client shop is now the **Garage** window, with an Upgrades tab and a Paint tab (a grid of color swatches with Buy / Equip / Equipped). Shared UI helpers are in `UiKit`. Other modules can add tabs with `ShopUi.addTab`.

**Next**
- Milestone 9: score sanity checks.

**Manual Studio steps**
- Press B, open the Paint tab, and buy and equip a color. The kart should repaint right away. Respawn with R and check it keeps the color.

## 2026-12-03 (playtest notes)

**Done**
- First Studio playtest worked: the kart spawns and drives, and the score and coins update.
- Hid the VehicleSeat's built-in "Speed" bar (`HeadsUpDisplay = false`).

**Next**
- Milestone 8: kart paint colors.

## 2026-12-03 (session 7)

**Done**
- **Milestone 7: upgrade shop.**
  - There are three upgrades, each with 5 levels: Top Speed (+8%/level), Acceleration (+12% motor torque/level) and Air Control (+12%/level). Prices are in `Config.Upgrades`, and the shared math is in `shared/Upgrades.luau`.
  - `PlayerData` saves `upgrades` with the rest of the player data. Saved levels are checked and kept within each upgrade's range when loaded.
  - `PlayerData.buyUpgradeLevel` takes the coins and raises the level together, so a purchase can't half-happen.
  - Levels are mirrored to `Upgrade_<Name>` player attributes for the UI.
  - `UpgradeService` handles the `BuyUpgrade` RemoteFunction. It checks the upgrade name, rejects extra arguments, rate-limits to 0.25 s, and re-checks that data has loaded, the level isn't maxed and the player has enough coins. It returns `(ok, message)`.
  - `KartService` applies the Speed and Torque multipliers, and `AirControl` applies the Air Control multiplier.
  - `ShopUi` (client) adds a Shop button in the bottom-left that also opens with B or ButtonX. Each row shows the level, the current bonus and a buy button that's greyed out when you can't afford it. Server messages appear at the bottom.

**Next**
- Milestone 8: kart paint colors (unlockable, saved per player).

**Manual Studio steps**
- Earn some coins, open the shop with B, buy an upgrade, and check that the kart gets faster.
- Rejoin and check the upgrade levels were saved (needs Studio API access).
- Tune prices and per-level bonuses in `Config.Upgrades`.

## 2026-12-03 (session 6)

**Done**
- **Milestone 6: air control.**
  - Each kart now has a `Torque` constraint (`AirTorque`) in chassis space, which starts at zero.
  - The new `AirControl` module runs on the server every Heartbeat. While the kart is `Airborne` and someone is driving:
    - W/S (the seat's `ThrottleFloat`) pitches it. W tips the nose down for a frontflip.
    - A/D (`SteerFloat`) rolls it. D rolls right.
    - Gamepad and mobile thumbsticks work the same way.
  - The input comes from the VehicleSeat, which the server already receives, so there's no new remote to abuse. The server sets the torque size, which scales with the kart's mass.
  - Torque on an axis stops once the kart is already spinning faster than `MaxRate` in that direction. The torque goes back to zero on landing.
  - Values are in `Config.AirControl`.

**Next**
- Milestone 7: upgrade shop (speed, torque, air control) paid with coins.

**Manual Studio steps**
- Jump the big ramp and hold W or S to flip, and A or D to roll. Check that the server Output and the popup report the trick.
- If flips feel too slow or too twitchy, tune `Config.AirControl.PitchAccel`, `RollAccel` and `MaxRate`. If W flips backwards instead, change the sign in `AirControl.update`.

## 2026-12-03 (session 5)

**Done**
- **Milestone 5: park expansion.**
  - The new `ParkFeatures` module builds everything from Parts, with the layout in `Config.ParkLayout`:
    - 2 kickers at x = -60
    - a big jump (launch and landing ramps) at x = 60
    - a half-pipe made of two curved quarter-pipes at x = -160
    - a vertical loop at x = 160 that shifts sideways as it goes round, so the exit doesn't hit the entry
    - 3 neon boost pads: one in front of the big jump and two in front of the loop
  - `BoostPadService` checks on the server every Heartbeat whether a kart's chassis is over a pad, then calls `KartService.boost`.
  - During a boost the kart drives at full throttle with higher top speed and torque for 1.5 s, and the kart model gets a `Boosting` attribute. Values are in `Config.Boost`.

**Next**
- Milestone 6: air control (pitch and roll input while airborne).

**Manual Studio steps**
- Drive each feature. The loop is the one most likely to need tuning: if karts fall off the top, raise `Config.Boost.SpeedMultiplier`, lower `ParkLayout.Loop.radius`, or add another boost pad.
- If the big jump falls short or overshoots, move `BigJump.landingPosition` along Z.
- If the half-pipe walls look gappy, raise `HalfPipe.segments`.

## 2026-12-03 (session 4)

**Done**
- **Milestone 4: leaderstats and DataStore saving.**
  - `Leaderstats` creates `Score` and `Coins` in the player list.
  - `PlayerData` loads and saves `{ version, score, coins }` per player (key `player_<UserId>`).
    - Every DataStore call is wrapped in `pcall`, with retries and exponential backoff.
    - It saves on `PlayerRemoving`, on `BindToClose` (waiting up to 25 s for pending saves), and every 2 minutes.
    - Loaded data is checked and cleaned up before use.
    - If a load fails, the player can still play, but that session is never saved, so their real data isn't overwritten.
  - Stunt points now go through `PlayerData.addPoints`: score goes up, and every 100 points becomes 1 coin (`Config.Data.PointsPerCoin`). The HUD score now shows the saved lifetime score.
  - All tuning values are in the new `Config.Data`.

**Next**
- Milestone 5: park expansion (kickers, a half-pipe, a loop, boost pads).

**Manual Studio steps**
- Publish the place, then turn on **Game Settings → Security → Enable Studio Access to API Services** so saving works in Studio. Without it you'll see `[PlayerData]` warnings and nothing is saved.
- Test it: score some points, stop, press Play again, and check that Score and Coins come back.

## 2026-12-03 (session 3)

**Done**
- **Milestone 3: trick scoring, combos, land/crash check and HUD.**
  - `TrickScorer` (pure logic) turns a landing into named tricks, e.g. "Double Backflip + 360 Spin + Big Air", and base points from flips, rolls, spins, airtime and the Big Air bonus.
  - `ScoreService` subscribes to `StuntDetector.onLanded`.
    - A clean landing adds points × the combo multiplier to the player's `StuntScore` attribute.
    - Taking off again within `ComboWindow` of a clean landing grows the multiplier, up to `MaxMultiplier`.
    - A crash landing scores nothing and resets the combo.
  - The server sends results to the driver over the new `StuntEvent` remote (server→client only; anything clients send on it is ignored).
  - `StuntHud` (client) shows the score at the top, a live `AIR x.xs` timer, a trick popup (or `CRASHED!`) and a combo label with a countdown bar.
  - All point values are in the new `Config.Scoring`.

**Next**
- Milestone 4: leaderstats (Score, Coins) and DataStore saving.

**Manual Studio steps**
- Play and jump the ramp. Check the popup, combo bar and score. Try flipping or spinning off the ramp; real control of the kart in the air comes with milestone 6.
- Tune `Config.Scoring` to taste.

## 2026-12-03 (session 2)

**Done**
- **Milestone 2: airtime and flip detection.**
  - New `StuntDetector` (server) checks each kart every Heartbeat with a downward raycast to see if it's on the ground.
  - While airborne, it adds up the chassis's frame-to-frame rotation about its own axes, which gives flips (X), spins (Y) and rolls (Z).
  - On landing it reports `{ airtime, flips, rolls, spins, clean }`. Each count is signed: positive is backflip, left roll and left spin. A landing is clean if the kart comes down wheels-first.
  - Other modules can subscribe with `StuntDetector.onLanded(callback)`, which is the hook for scoring in milestone 3.
  - Kart models get an `Airborne` attribute, so the client can read it later for the HUD.
  - `KartService.getKarts()` exposes the live karts.
  - New `Config.Stunts` holds the ground-check distance, minimum airtime (so bumps are ignored), turn tolerance, clean-landing threshold and a `Debug` print flag.

**Next**
- Milestone 3: trick scoring, combos, a land/crash check and a HUD.

**Manual Studio steps**
- Play, jump the ramp and watch the server Output for `[Stunt] ...` lines.
- If small bumps register as jumps, raise `Config.Stunts.MinAirtime`. If landings are missed, raise `GroundCheckDistance`.
- Set `Config.Stunts.Debug = false` once you're happy with it.

## 2026-12-03

**Done**
- Researched current Roblox trends and wrote `DESIGN.md` (concept, core loop, milestones).
- Scaffolded the Rojo project (`default.project.json`, `src/server`, `src/client`, `src/shared`, StyLua and selene config, `rokit.toml`).
- **Milestone 1: drivable kart and park.**
  - `ParkBuilder` builds `workspace.Park`: floor, spawn and a ramp.
  - `KartBuilder` builds a kart from Parts: rear HingeConstraint motors, servo-steered front knuckles and a VehicleSeat. Forward is the chassis -Z.
  - `KartService` gives each player one kart in `workspace.Karts`, maps `ThrottleFloat`/`SteerFloat` to the motors on Heartbeat, and handles `RequestKart` (no payload, 3 s cooldown).
  - Client: R, ButtonY or the mobile "Kart" button respawns your kart.
  - All tuning values are in `src/shared/Config.luau`.

**Next**
- Milestone 2: airtime and flip detection.

**Manual Studio steps**
- Open the project with Rojo (see README) and press Play.
- Check that the kart drives forward with W, steers the right way, and that the ramp's low end faces the spawn. If not, flip the sign in `KartService.driveKart` or the ramp rotation in `ParkBuilder`; these haven't been tested in Studio yet.
- Tune `Config.Kart` (torque, friction, speed) to taste.
