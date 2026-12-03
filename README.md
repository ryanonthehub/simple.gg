# simple.gg

Roblox RIVALS script using the best UI Lib that sleepyhub uses😯

Also used AI for bottom cos im a lazy bum

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ryanonthehub/simple.gg/refs/heads/main/simple.gg.luau"))()
```

Right shift to open :)

- **Ragebot:** native weapon reload payloads where supported, Oahtware-derived gun aim frames and hit offsets, property-backed weapon IDs, Revolver quick-shot pacing, preserved JewHub melee packets, physical hitbox selection, weapon-slot handling, target filters, player lists, and request diagnostics. Point-blank movement is off by default, and applying the melee preset leaves combat off.
- **Fire rate:** optional local cooldown multiplier, shared with ragebot timing. Its firing hook is installed only while enabled and removed on disable or unload. Actual firing rate remains subject to the game's server limits.
- **Skins:** weapon skins, wraps, charms, and finishers where supported by the game's cosmetic schema. Skin models use their internal `ViewModelName` where available. If that model fails to load, construction retries once with the weapon's base model and retains the cosmetic payload. The skin status reports this fallback. Apply a cosmetic, then switch weapons to refresh the model. Changes are local; they do not grant server ownership or purchases.
]


Config autoload restores preferences while leaving ragebot, rapid fire and point-blank movement off. Enable features manually each session. Explicitly loading a config still applies its saved enabled states.

Saved source presets migrate to the restored firing settings. **Ragebot → Main → Restore ragebot defaults** resets old filters and leaves point-blank movement off. The main status label shows **native-reload-6**.

Gun aim frames, hit offset and metadata handling were adapted from the readable [Oahtware source](https://github.com/noahwashere-stack/oaht/blob/main/Oahtware.lua). Its full script is not loaded.

Skin model-name resolution and constructor fallback were adapted from the readable [boysDontCry source](https://github.com/ALPHAneegy/boysDontCry/blob/main/hidingTheTearsInMyEyes.lua), credited there to Zosyn and V.Roy. Its full script and custom assets are not loaded.

Native reload argument handling was adapted from the readable [Fake Enhancements source](https://github.com/FakeProducts/Fake-Enhancements/blob/main/Fake%20Rivals.lua). It forwards accepted weapon reload results, preserves sparse argument positions, throttles attempts and reports native rejection or errors. Older item interfaces retain the existing reload fallback. The full source is not loaded.

Compilation and 220 local regression checks pass, including 103 ragebot and 36 skin compatibility checks. Live RIVALS/Opiumware behavior and anticheat compatibility remain unverified; this update does not reverse bans.
