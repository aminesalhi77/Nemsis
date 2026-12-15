# VFX Delivery Rules (mandatory)

These rules come from the user and from mistakes made on this project. Follow them
for every VFX change, whatever the attack.

## Delivery
1. **One task, one pass.** Finish the whole VFX in a single task: dispatch, every
   layer, animation clip data, constants, docs, and tests. Do not ship it phase by
   phase, part by part, or task by task. Do not end the turn on a partial result.
2. **Replace, don't stack.** When redoing a VFX, remove the old path in the same
   change. Do not leave the old version alongside the new one.
3. **Attack-specific layers only.** Every added layer must read as this attack
   (for example Crownfall: crowns, shards, fissures, embers). No generic filler.
4. **Say what is not verified.** Godot is not run in this sandbox. Static parsing
   (`gdparse`) and tests prove syntax and logic only, not appearance or timing.
   Label every claim accordingly.

## Trace the real render path before writing VFX
Before writing any effect, confirm it is actually reached in game:
- `Scripts/Mutants/AttackVFX.gd` `sample()`: the composer runs only when
  `_replacement.is_empty()`. Any entry in `Scripts/Mutants/CombatVFXReplacements.gd`
  silently disables the composer for that identity and motion. Check it first.
- Native gates in `AttackVFX.gd` `setup()` (`_is_native_*`) and the matching
  `_configure_*`/`_sample_*` gates. A native gate also disables the composer.
- Identity: the composer uses `context["identity"]` (the sheet prefix), and
  `_king` means `SkeletonKing`. Confirm the spec's `vfx_style` matches the code.

## Timing and clip data
- Duration comes from `frames / fps` (`AttackDirector.gd`, `MutantRig.gd`). Changing
  `frames` changes combat time for every move that uses that clip. Find every user
  of the clip (`Data/mutants.json`, `Data/game_data.json`, the Motion JSON) and state
  the timing change to the user.
- Keep `release` and `impact` (contact) fixed unless the user asks to move them.
  Drive everything from one contact-based age, and tie fades to the clip end.
- Cap growing shapes (rays, rings, light, arcs, shard flight) so they don't grow off
  screen for the whole clip.
- Pose tracks must reach the final `frames` value; the last pose should be at the clip end.

## Before opening a PR
- `gdparse` on every changed `.gd` file.
- `git diff --check` on the changed paths.
- Grep for the old names and mappings you removed. Make sure nothing else uses them.
- Update the attack's doc in `Docs/animations/` with reason, timeline, what was
  removed, and what is unverified.
- Commit explicit paths only, push to the current branch, open a PR to `main`, merge
  (`gh pr merge <n> --merge`) when the user's standing instructions say so.

## Lessons log (add an entry whenever a mistake is found)
- **Composer silently skipped.** A library area replacement for
  `SkeletonKing:attack_terra` made the new composer never run, so the old crown
  rupture kept showing. Fix: check replacements and gates first (see above).
- **Parse-only checks are not runtime checks.** `gdparse` passed while the new code
  was unreachable. Trace the path, then report the result honestly.
- **Clip length is shared.** Changing `frames` changed the Skeleton King's attack lock
  from 2.5 s to 4.0 s. Find all users and state it before changing it.
- **Growing effects run off screen.** Rays, rings, light, and shards that grew with
  age reached far past the screen. Cap them and fade them.
- **Plan merged before approval.** A docs-only plan PR was merged before the user approved
  it. Fix: merge a plan PR only after the user approves it, even if the PR is docs-only.
- **Configure-time gates.** A native flag must gate both the sample call and the
  `_configure_*` library builders. Check the builders too, or the old study still builds.
- **Backups follow the repo convention.** Use `Backups/<Name>_PreNative/` with `.txt`
  snapshots and a README. Do not invent a new folder shape.
- **Shared motions hide other mutants.** `attack_aqua` is used by AbyssalDiver. Before
  you key a native gate or mapping guard on a motion name, check every sheet that uses
  it. Gate on `sheet_prefix` plus `motion`, and on a `vfx_style` only after checking that
  no other sheet uses that style.
- **Dead helpers after a gate.** Removing the identity branch that called a helper left
  it unreachable. Remove the helper too, and grep for it.
- **Legacy motions keep identity branches alive.** An identity-scoped composer branch can still serve an inline legacy motion with no `vfx_style` (Aether's `attack`). Before you delete it, list every motion key on the sheet, not just the attack. Gate the native motion only, and keep the identity branch.
- **Style-gated helpers die with their motion.** A branch gated on `vfx_style` plus identity is dead once the native gate skips that motion. Remove the branch and its helper, and grep for both. Keep the identity-only branches that legacy motions still use.
- **Light roles follow the contract.** Light commands must use `windup`, `travel` or `impact`, and no `impact` tag may appear before the authored contact frame. Tag pre-contact lights `windup` even when the caller passes `impact`, and test the role of every light before contact.
