# Progress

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
