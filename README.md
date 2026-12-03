# Stunt Rush

An arcade stunt-driving game for Roblox, built with [Rojo](https://rojo.space) in Luau. See `DESIGN.md` for the plan and `PROGRESS.md` for the build log.

## Open in Roblox Studio

1. Install the tools. With [Rokit](https://github.com/rojo-rbx/rokit), run `rokit install` in the repo. Otherwise, install Rojo, StyLua and selene yourself.
2. Install the Rojo plugin in Studio (`rojo plugin install`, or get it from the Creator Store).
3. In the repo, run `rojo serve`.
4. Open a new Baseplate in Studio. In the Rojo plugin, click **Connect**.
5. Press **Play**. The park and your kart are built by code when the server starts.

Before publishing, turn on **Game Settings → Security → Enable Studio Access to API Services** so DataStores work in Studio.

## Layout

| Folder | Syncs to |
| --- | --- |
| `src/server` | `ServerScriptService.Server` |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Client` |
| `src/shared` | `ReplicatedStorage.Shared` (`Config.luau` holds all tuning values) |

## Checks

```bash
stylua src
selene generate-roblox-std && selene src; rm -f roblox.yml
```
