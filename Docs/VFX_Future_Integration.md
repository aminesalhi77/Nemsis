# Future VFX integration contracts

These are **prepared, opt-in presentation adapters**, not active game mechanics
or evidence that their visuals work at gameplay size. The current game does not
emit the corresponding events or contain matching attack clips. Do not turn on
an effect for a superficially similar action just to fill a slot. The normal
Godot lab remains available. Respect the player's VFX settings and review every
new use in context on PC, including native/fallback, performance, direction,
interruptions and cleanup.

## Authored combat clips

Add the indicated field to the *specific* attack motion JSON only after the
clip really performs the named action. The existing AttackDirector samples the
adapters from its current release/impact clock, preserves the current body rig,
weapon, damage and other character-specific effects, and owns cleanup. These
fields do not change damage or target count. Unknown names/deliveries are
ignored. Rift Bellower is explicitly excluded. The resulting additive VFX
must be checked at real scale, in both directions and with VFX disabled.

| Slots | JSON field and value | Required delivery | Presentation |
|---|---|---|---|
| 01 | `"library_melee": "claw_rake"` | `melee` | Contact/follow-through |
| 04 | `"library_melee": "cross_cut"` | `melee` | Contact/follow-through |
| 06 | `"library_melee": "ground_stomp"` | `ground_wave` or `leap` | Ground contact/follow-through |
| 07 | `"library_melee": "piercing_thrust"` | `melee` | Contact/follow-through |
| 08 | `"library_melee": "weapon_sweep"` | `melee` | Contact/follow-through |
| 13–15 | `"vfx_style": "ranged_ice"`, `"ranged_lightning"`, or `"ranged_earth"` | `ranged` | Projectile during release-to-impact; the existing generic style also affects the existing composer. |
| 18 | `"library_projectile": "mecha_plasma"` | `ranged` | Projectile during release-to-impact |
| 23–24 | `"library_impact": "ice_fracture"` or `"lightning_contact"` | Any valid attack contact | Target-local impact |
| 31, 33, 34, 38 | `"library_area": "flame_wave"`, `"ice_field"`, `"lightning_storm"`, or `"mecha_salvo"` | `ground_wave` or `leap` | Ground-anchored local follow-through |

The area studies are local to the current target's ground point, **not** an
implementation of a real multihit or area-of-effect attack. Stomp and area
anchors assume the existing ground-wave/leap target is at ground level. A new
skill with different aiming must implement and test a suitable anchor. The ice,
lightning and earth generic projectile names also have impact selection through
`vfx_style`; these tags should not replace a character-specific style blindly.
Use the separate explicit `library_impact` field when preserving that style.

## Future game events

`res://Scripts/UI/VFXFutureEvents.gd` contains visual-only helpers. Do not call
them until the actual corresponding mechanic or offer UI emits a validated
event. The caller owns event validity, VFX settings and any gameplay; these
methods never grant rewards, change a stat or save, or create an offer.

- **10** `armor_deflected(layer, world_contact, size, facing_left)` after a
  real block/deflection, not every hit. Position is world space and the size is
  local canvas units. One instance per layer; finite cleanup.
- **42, 43, 45, 49** `combat_status_event(layer, fighter, event, speed)` only
  for `shield_formed`, `shield_broken`, `defense_buff_applied`, or
  `stun_triggered`, respectively. Freeze is not stun. Unknown events are ignored.
- **57** `building_repaired(building)` only after a successful repair. Uses the
  real building owner, never a preview silhouette. Upgrade is not repair.
- **90** `daily_offer_revealed(overlay)` on a real daily-deal offer
  reveal. It is now called by the shop's daily-offer panel. Supply a regular Control overlay over/behind the actual offer card,
  not a Container; the mock card is suppressed. It returns the finite effect
  so the caller can arrange layering beneath text and buttons.

All event effects are bounded and freed with their owners. Status accents are
anchored at the event time, not persistent shield indicators or attached
status-follow systems. They do not implement future combat mechanics.

## Evidence and remaining work

The 22 studies and their entry points have static checks and native C sampler
tests; optional Godot smoke tests are present but have not been run. No visual,
semantic compilation, UI fitting, effects-off, device performance or gameplay
approval is implied. The current live count is 92 library hooks plus the preserved shared ash defeat
(93/100). The user-approved replacements use all ten former gaps but remove
the last hooks for 03, 12, 18, 20, 22, 30 and 32. Sovereign Drive and Phantom Gallop now opt into 07 and 08. Gold Mine maintenance calls 57 after successful saved repair. Authored opt-ins now use 06, 18 and 31; effects 10, 42, 43, 45 and 49 are now called by provisional campaign
boss mechanics; 90 is called by the daily offer. The remaining adapters are
not counted as live. All remain untested in Godot.

## Latest count

The seven displaced library studies were added alongside their replacement
attacks. All 99 library slots now have code-level hooks plus existing ash
(100/100). The combined effects, timing and performance have not been tested
in Godot. The earlier count above is historical.
