# Stunt Rush — Design

## Trend research (Dec 2026)

**What's on top right now.** All-time charts are led by Brookhaven RP, Steal a Brainrot and Blox Fruits. Live concurrent snapshots on Dec 1–2, 2026 show Steal An Egg, Adopt Me!, Brookhaven RP, Blox Fruits and RIVALS at the top. Fast risers are short, punchy, meme-friendly games such as One Block Horrors But Gun and Snipe For Animals.
- https://livecounts.nl/roblox-charts/
- https://trendoday.com/roblox/playing-now/2026/12/02
- https://trendoday.com/roblox/trending/2026/12/02
- https://bloxlarper.com/most-popular-roblox-games
- https://www.cubix.co/blog/top-10-most-popular-roblox-games/

**Genres and retention.** Roleplay, horror and battlegrounds show sustained growth. Retention is tied to things players own and show off (vehicles, pets, cosmetics, personal spaces) and to a steady update cadence.
- https://www.exitlag.com/blog/roblox-game-genres-and-popularity/
- https://rolearn.dev/trend-reports/genre-shift-2026-predictions
- https://www.pcgamesn.com/roblox/state-of-the-game-2026
- https://www.pcgamesn.com/roblox/highest-revenue-jan-2026

**Vehicles on Roblox.** Driving games are a big, proven category (Driving Empire, Vehicle Legends, Car Driving Ultimate, Car Crushers 2). Almost all of them are realistic open-world or racing games, though. DownForce Stunt Driving is about the only dedicated stunt game in the lists, so arcade stunt-scoring is under-served.
- https://www.thespike.gg/roblox/best-roblox-games/best-driving-games
- https://gamerant.com/best-racing-games-on-roblox/
- https://bloxodes.com/articles/roblox-racing-driving-games
- https://www.thespike.gg/roblox/best-roblox-games/games-like-driving-empire

## Concept and why

**Stunt Rush** is an arcade stunt-driving park. You hit ramps, catch air, land flips and spins, chain combos for points, and spend coins on faster, flashier karts.

- **Fun for many players.** Vehicles are a top retention item, and there's a short skill loop that's easy to pick up and hard to master. Big jumps also make good clips.
- **Fills a gap.** Car games are popular, but almost none of them are about arcade tricks and combos.
- **Buildable in small steps.** It's all Parts, constraints and built-in physics, plus code for scoring, UI and saving. It needs no custom meshes or animations.

## Core loop

Drive → launch off a ramp → do tricks in the air (flips, spins, airtime) → land clean to bank the combo → earn score and coins → upgrade or recolor your kart → chase a higher score and the leaderboard.

## Features

- Physics kart built from Parts (motor rear wheels, servo steering, VehicleSeat).
- Stunt park built in code: ramps, kickers, half-pipes, loops, boost pads.
- Server-side trick detection (airtime, flips, barrel rolls, spins) and combos.
- HUD showing the live trick, combo multiplier and score popups.
- Coins and a best score, saved with DataStores.
- Upgrade shop (speed, torque, air control) and kart paint colors.
- Global leaderboard board in the park.
- Timed "Stunt Run" mode and daily challenges.

## Making it great: retention and money (research, Dec 2026)

**Retention**
- Typical Roblox games keep about 10% of players to the next day and about 1.6% to day 7. The top 1% keep about 22% and 9%.
  - https://gamedevreports.substack.com/p/gameanalytics-key-roblox-and-roblox
  - https://create.roblox.com/docs/en-us/production/analytics/retention
- Daily rewards help most when they're tied to *playing*, not just logging in. Social play and goals worth showing off are stronger hooks than streaks alone.
  - https://devforum.roblox.com/t/do-daily-rewards-actually-keep-players-retention/3556728
  - https://rowatcher.com/news/reward-schedules-in-roblox-why-daily-login-bonuses-backfire
  - https://create.roblox.com/docs/resources/feature-packages/engagement-rewards
- So our plan: daily *gameplay* challenges, a small login streak, leaderboards, a timed Stunt Run mode to chase personal bests, and trick callouts that other players can see.

**Monetization**
- Pair game passes (permanent perks) with developer products (consumables).
- Never sell power over other players, and keep the whole game free to play. Sell cosmetics and convenience instead.
- Passes priced around 99–199 Robux do well. Coin packs work best in 3–4 sizes; the middle size sells most.
  - https://medium.com/@andy.a.g/the-complete-guide-to-monetizing-a-roblox-game-in-2026-c5e915a7c778
  - https://rowatcher.com/news/roblox-monetization-strategies-that-actually-work-in-2026
  - https://www.obby.fun/blog/roblox-monetization-guide
  - https://robloxbay.com/blog/roblox-game-monetization-guide
- Our store:
  - **2x Coins** pass (convenience)
  - **VIP** pass (exclusive neon paints and a chat tag; cosmetic only)
  - **coin packs** (developer products)
- Upgrades stay buyable with coins earned by playing.
- Purchases are handled safely: each purchase ID is recorded in the player's saved data before Roblox is told it's done, so retries never grant twice.
  - https://create.roblox.com/docs/en-us/cloud-services/data-stores/player-data-purchasing
  - https://devforum.roblox.com/t/why-save-the-history-of-purchased-developer-products/731829

**Fair play.** The driver's client simulates their own kart, so scores need server-side sanity checks before leaderboards mean anything.

## Milestones

1. Drivable kart and a test park with a ramp; respawn the kart with R / ButtonY / a mobile button.
2. Airtime and flip detection (server-side, per kart).
3. Trick scoring, combos and a land/crash check, plus a HUD for the current trick and score.
4. Leaderstats (Score, Coins) and DataStore saving with retries.
5. Park expansion: kickers, a half-pipe, a loop and boost pads (all built in code).
6. Air control: pitch and roll input while airborne (server-limited torque).
7. Upgrade shop: buy speed, torque and air-control levels with coins, validated on the server.
8. Kart paint: colors bought with coins, saved per player; shop gets tabs.
9. Score sanity checks: cap airtime, rotations and points per landing to what physics allows.
10. Global leaderboards (OrderedDataStore): lifetime score and best Stunt Run.
11. Timed Stunt Run mode: a 60-second run with a result screen and personal bests.
12. Daily challenges (for example "land 3 backflips") with coin rewards.
13. Juice and social: built-in sounds, particles on landing and boost, an FOV kick, and trick callouts above karts that everyone sees.
14. Robux store: 2x Coins and VIP passes, coin packs, and safe receipt handling.
15. Daily login streak reward.
16. First-time player hints (tutorial).
17. Launch prep (Sadra, in Studio): game icon, thumbnails, description, and creating the pass and product IDs. **Manual: automated sessions skip this one.**
18. Ground tricks: drift scoring (sliding sideways at speed) and wheelies (front wheels off the ground), so the combo can continue between jumps.
19. Kart bodies: unlockable cosmetic body shapes built from Parts (buggy, monster truck, retro racer), saved like paints.
20. Mega Ramp zone: a second area with a huge ramp and landing that unlocks at a lifetime score, so there's a goal to work toward.
21. Stunt Battle rounds: every few minutes a 3-minute server-wide round. The top 3 win coin prizes, announced to everyone.
22. Weekly leaderboard that resets each week (OrderedDataStore keyed by week), so new players can reach the top.
23. Analytics: AnalyticsService funnel and custom events for the tutorial, Stunt Runs and store views, to see where players drop off.
