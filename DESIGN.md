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

## Milestones

1. Drivable kart and a test park with a ramp; respawn the kart with R / ButtonY / a mobile button.
2. Airtime and flip detection (server-side, per kart).
3. Trick scoring, combos and a land/crash check, plus a HUD for the current trick and score.
4. Leaderstats (Score, Coins) and DataStore saving with retries.
5. Park expansion: kickers, a half-pipe, a loop and boost pads (all built in code).
6. Air control: pitch and roll input while airborne (server-limited torque).
7. Upgrade shop: buy speed, torque and air-control levels with coins, validated on the server.
8. Kart paint: unlockable colors, saved per player.
9. Global leaderboard board (OrderedDataStore).
10. Timed Stunt Run mode: a 60-second run with a result screen and personal bests.
11. Daily challenges (for example "land 3 backflips") with coin rewards.
12. Polish: built-in sounds, particles on landing and boost, camera shake.
