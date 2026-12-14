# Nemsis VFX Lab

Open `Scenes/UI/VFXLab.tscn` in Godot and use **Run Current Scene** (F6).
The lab itself does not modify campaign, combat, breeding or inventory, but
project autoloads still start: SaveManager loads and autosaves, including on
focus loss. **Back up your save first**, or test in a separate Godot user-data
profile. Search effects by name to filter the dropdown, choose an effect, press **REPLAY** for one-shots,
and use **Force GDScript fallback** to compare paths. Escape exits the running
scene. The native status probes individual methods; `missing` means the class
or method is unavailable. Shader and Godot drawing are not C++ rendering.

The lab covers ambient embers, level and boss rings, boss ability bursts
(Fury/Second Wind/Rekindle), breeder absorption bubbles, the existing Fight
transition, a native-sampled fire-plume prototype, and the Fight glint.
The new fire prototype uses no flame image: a procedural GPU shader continuously
reshapes and colors turbulent flames while the native sampler moves their
plumes. It is **not installed in the Fight menu**: it is for the player to
review first. The other entries are existing effects, not redesigned animations. The Fight curtain uses a GPU shader; only its spark
sampling uses the optional native backend. The glint is GDScript drawing.
The attack impact timing study is a separate procedural drawing prototype: it
has a 0.30-second windup, a brief contact peak and a 0.60-second decay. It is
not connected to combat. C samples fragment positions, lengths and opacity;
Godot draws those fragments and the other shapes. Toggle forced fallback to
compare. The fire, water, lightning, frost, earth, Aether, Umbra, Mecha and
Prism and Gravebound projectile studies use a native trail
sampler with a GDScript fallback, and distinct procedural drawing for each
style. Their new cast cues and impact endpoint alignment are awaiting visual
review; the fire fallback trail was corrected to match its native path. Healing, shield formation, shield break, damage buff, defense buff and
poison, burning, freeze and stun use a native status-mote sampler with fallback.
These nine status studies now have a secondary native-sampled accent layer with
a fallback, still awaiting visual review; shared grey-ash defeat is unchanged. Ten melee studies
(claw, crescent, cross-cut, thrust, heavy blow, ground stomp, deflection,
armored punch, spinning sweep and falling strike)
use native stroke-path sampling with fallback. A second pass gives each a distinct
windup and adjusts contact accents; these are approximate lab timings, not
synchronized gameplay hit events. Gold, DNA and XP reward studies
use native-sampled motion and do not grant rewards. All ten reward/progression
studies now share an additional C-sampled accent layer with a fallback; the lab
reports its availability. The rendering and appearance are unreviewed. Construction, upgrade and
repair studies animate around a neutral building silhouette without changing the
world; seven further building activity studies share that isolation. All ten
now include distinct secondary activity cues, including a moving mine drill;
these are unreviewed lab drawings, not building integrations. Breeding
and reveal studies, including a completion indicator, do not change breeding or grant larvae; the rarity study is
neutral and does not choose or change the game's rarity colors. All ten have
a second native-sampled accent layer with its own GDScript fallback; the lab
reports whether that newer sampler is available. These remain visual prototypes.
Hover, press, confirmation, tab selection, panel arrival and dismissal are
isolated UI studies using mock controls; unavailable, tooltip, pickup and
placement are additional visual-only UI studies. All ten UI studies now have
a secondary C-sampled accent layer with a GDScript fallback; it is mock-only and
not visually reviewed. Seven progression/reward studies
include existing common, rare and epic colors, plus a neutral mock daily offer, and grant nothing. Ten elemental impact studies sample
motion natively or use the fallback, with distinct procedural primary shapes and a second pass of element-specific follow-through. These additions have not yet been visually reviewed.
Ten area/ultimate studies and ten ambient/transition concepts use separate
native samplers and fallbacks. Area studies have element-specific secondary
motion drawn by Godot and staggered lightning strikes; appearance and timing
remain unreviewed. Ambient concepts are finite lab replays, not yet
production loops. All ten have a second native-sampled accent layer with a
fallback; appearance, timing and real loop behavior remain unreviewed. The shared grey-ash defeat and portals are unchanged. These are experimental, not
combat integration or finished assets. An older extension will use the fallback until rebuilt. See
`Docs/VFX_Library_Roadmap.md` for the proposed whole-game library.

## Rebuild after updating code (fish shell, Linux x86-64)

Close Godot first. From the repository root, with the dependencies and official
`godot-cpp` 4.4-stable already installed as in `Native/CampaignFX/README.md`:

```fish
set -gx GODOT_CPP (pwd)/Native/CampaignFX/vendor/godot-cpp
cd Native/CampaignFX
scons platform=linux arch=x86_64 target=template_debug build_profile=build_profile.json -j1
and scons platform=linux arch=x86_64 target=template_release build_profile=build_profile.json -j1
```

If both finish successfully and the descriptor is not active yet, copy
`campaign_fx.gdextension.in` to `campaign_fx.gdextension`. If it is already
active, no copy is necessary. Restart Godot after rebuilding. Do not activate a
descriptor on an export platform without its matching binaries. Old native
builds lacking `sample_fire_plumes` fall back safely, and the lab shows that
method as missing. Linux debug/release builds and C tests passed offline;
Windows/Android builds and extension loading have not been checked.

Official background: Godot's [GPUParticles2D](https://docs.godotengine.org/en/4.4/classes/class_gpuparticles2d.html)
uses a process material and can render textured particles; the
[2D particles guide](https://docs.godotengine.org/en/stable/tutorials/2d/particle_systems_2d.html)
describes local coordinates, materials and additive blending for black-backed
art. This lab currently uses canvas drawing and shaders, not GPUParticles2D.
None of this demonstrates a performance improvement without device profiling.

## First in-game integration: elemental contact accents

The combat attack director now samples the elemental-impact studies as a small
additional target-side accent, at the authored impact frame. Pyro, Aqua, Terra,
Aether, Umbra, Mecha and Prism select their corresponding impact; explicit
`ranged_ice` and `ranged_lightning` styles select ice and lightning; Gravebound
Umbra selects the grave impact. Unknown styles keep the original effects, and
Rift Bellower is deliberately excluded. Existing delivery, attack effects,
damage and ash defeat are unchanged. The accent stops with the attack director,
so a short recovery may truncate it. Native sampling is optional; the existing
GDScript fallback is used when unavailable.

This is the first batch, not whole-game integration. Lab approval does not
establish in-game scale, layering, timing, performance or native compatibility.
Please test representative melee and ranged attacks on both sides, VFX off/on,
cancelled attacks and native/fallback builds in Godot before considering it
visually approved. Other lab categories remain lab-only.

## In-game integration: world and breeding accents

These one-shot visuals use the studies' native capability checks and fallback;
there is at most one active accent per owner/channel, it is freed after its
bounded duration, and it is also freed with its owner. The reference building
silhouette remains in the lab but is disabled on real buildings.

- Construction: a new non-decoration building is successfully placed (not a
  move or inventory restoration). Builder dispatch: an upgrade starts.
  Upgrade rings: an upgrade succeeds. Mine extraction: gold is collected from
  a gold mine. Resource-ready: a producing building reaches full storage.
- Breeder activation and cancellation run only after their transactions succeed,
  over the station in the breeder menu. The committed result's reveal uses gene
  mixing, larva-arrival and neutral rarity accents at its presentation beats.
  The hatch accent runs after a successful larva-machine collection and save.

These are not proof of good in-context visuals. Check placement, clipping,
stacking with the original effects, cancellation, failure paths, scene closure
and overlapping interactions in Godot, with and without the native extension.
Many other concepts still have no game hook. In particular, a preview of a
status, ultimate, repair, deposit or transition must not be treated as proof
that the game implements that mechanic or event.

## In-game integration: UI and result accents

Inventory filter buttons now use the hover, press and tab-selection studies,
and opening that inventory shows the panel-arrival accent. The studies suppress
their mock button/panel artwork in game. Successful, saved Breed DNA item use
shows the DNA gain accent in either targeted DNA interface. Campaign map node
selection shows its activation accent or a boss warning, attached after the map
rebuilds its selected button. Arena I's result only shows gold reward motion
when the victory claim succeeded and its returned gold amount is positive.
Normal combat victory/defeat result screens use their respective transition
accents behind the result card; the ash defeat animation is unchanged.

Each accent is input-transparent, bounded and owned by the relevant interface;
its native sampling is optional. These uses still need PC checks at narrow and
wide UI sizes, including mouse/touch, disabled controls, quick repeated clicks,
failed claims, replay/defeat, scene closure and missing native extensions. No
engine execution or in-game visual approval has been performed here.

## In-game integration: selected projectile deliveries

Five projectile studies are now additional, restrained layers on explicitly
matched authored moves: Pyro Cinder Cast, Aqua Tidal Surge, Aether Celestial
Gale, Prism Spectrum Fracture and Gravebound Grasp. Each starts at that move's
release socket, aims toward its real target from either side, and advances on
the authored release-to-contact interval. The lab's own charge and impact are
suppressed in this adapter; the existing character VFX and separate contact
accent continue to own those phases. A correction makes the curved native and
fallback trails meet the launch and target baselines. Effects are children of
the existing attack director, stop at contact and disappear on cancellation,
completion or VFX-off. No attack signal or gameplay rule is changed.

These five matches need Godot testing for direction, alignment, opacity and
whether they complement rather than obscure each unique authored move. A
Godot-side nonvisual smoke test is in
`Scripts/tests/test_combat_projectile_library.gd`; it has not been run here.
Ice, lightning and other projectile concepts are not claimed as connected:
their current matching attack styles are absent or would require a separate
character-specific decision. Crow Reactor, Ember Serpent, Rift Bellower and
other bespoke attacks were deliberately not assigned a generic projectile.

## In-game integration: triggered status effects

The combat scene now adds the poison, burn and freeze studies on the matching
start-of-turn status triggers. Actual positive boss healing uses the healing
study, and an actual boss `attack_up` passive uses the damage-buff study. Each
fighter/status pair has at most one short-lived accent; simultaneous different
statuses can coexist. The existing status rules, damage, boss passives and ash
defeat remain unchanged. The visuals use the existing native capability checks
and fallback and follow the selected presentation speed.

These are not general status-application or continuous-status effects. They
need Godot checks for simultaneous triggers, defeated fighters, fast combat,
native/fallback parity, cleanup and readability. Shield, defense buff and stun
are still lab-only until a corresponding live event is established.
