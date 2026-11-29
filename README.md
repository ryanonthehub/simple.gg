# simple.gg

Roblox RIVALS script using the supplied Milenium UI library. Gameplay features are limited to ragebot, rapid fire/fire-rate controls, and local cosmetic overrides. Menu appearance, keybinds, and configuration controls are included.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ryanonthehub/simple.gg/refs/heads/main/simple.gg.luau"))()
```

Start in a fresh Roblox session when switching from another full script. **Right Shift** opens or closes the menu. Ragebot defaults to **RightAlt**; other feature binds are under **Settings → Keybinds**.

- **Ragebot:** the supplied readable source's gun camera packet, random-radius/behind-target positioning, equipped-item slot handling, and katana/chainsaw deflection checks, integrated with target filters, player lists, gun/melee plans, and request diagnostics.
- **Fire rate:** optional local cooldown multiplier, shared with ragebot timing. Actual firing rate remains subject to the game's server limits.
- **Skins:** weapon skins, wraps, charms, and finishers where supported by the game's cosmetic schema. Apply a cosmetic, then switch weapons to refresh the model. Changes are local; they do not grant server ownership or purchases.

Existing configs remain in `SimpleHubConfigs`, with session-only fallback when file APIs are unavailable. The first load requires access to GitHub to fetch `Milenium.lua`.

Fresh sessions start with ragebot disabled, the **Source** gun packet, a **0.5 ms** requested interval, and randomized positioning. The scheduler sends at most one attack per Heartbeat. Position and linear/angular velocity restore on the next frame, disable, or unload. Source position bounds are adjustable under **Ragebot → Positioning**.

Existing configs retain their saved settings and use the legacy packet/positioning defaults when the new fields are absent. Choose **Ragebot → Main → Apply source gun preset** to apply the new source settings; the button preserves whether ragebot is enabled or off. Save the config afterward to retain the change.

## Files and sources

- `simple.gg.luau`: the entry point.
- `SimpleHub.luau`: compatibility loader for existing main-branch loadstrings.
- `Milenium.lua`: the user-supplied Milenium library, credited to **@finobe**, with compatibility fixes for this integration. Uses built-in Roblox fonts; includes bounded scrolling cosmetic lists, synchronized toggle state, committed text inputs, and listener cleanup.
- `JewHub-Source.luau`: a byte-for-byte snapshot of the existing JewHub script, retained as a source backup. It is not loaded by simple.gg.

Gameplay modules are adapted from the supplied [JewHub source](https://github.com/ryanonthehub/JewHub). The supplied [Unnamed Enhancements reference](https://raw.githubusercontent.com/SemiLike/Unnamed-Enhancemets/refs/heads/main/Unnamed%20Enhancements.txt) keeps its core logic in custom VM bytecode. Readable settings informed the earlier JewHub improvements; its obfuscated VM and loader are not included or executed here.

The gun packet and random/behind-target positioning are adapted from the user-supplied `RAGEBOT__Keyless___Open_Source_.txt`, credited in its footer to **Srilangish**. This is a direct adaptation of readable code into simple.gg's controls and lifecycle.

## Validation

Luau compilation and local tests cover the ragebot controller/config path, fire-rate restoration and native-call handling, and integration against the supplied Milenium library using modeled Roblox services. These checks do not establish live RIVALS or Opiumware compatibility or confirmed server hits. Game-specific modules may change; read the status labels if a feature reports unavailable.
