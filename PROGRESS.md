# Progress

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
