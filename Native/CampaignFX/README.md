# Optional Arena I native effects

This is an **optional** Godot 4.4+ GDExtension: C computes ambient ember, selected-node spark, campaign boss burst, experimental fire-plume, impact-fragment, projectile-trail, status-mote, secondary status-accent, melee-path, reward-mote, secondary reward-accent, building-mote, breeding-mote, secondary breeding-accent, UI-mote, secondary UI-accent, elemental-impact, elemental-area, ambient and secondary ambient-accent motion, and C++ exposes them to Godot. `Scenes/UI/VFXLab.tscn` tests these paths; see `Docs/VFX_Lab.md`. Rendering remains in Godot; the impact, projectile and status studies are not wired into combat. The Arena I map uses it only when `NemsisCampaignFX` is registered; without an installed extension it uses the original GDScript sampler. The native path does not affect save data, combat, or input. It moves the particle-position calculations to native code, not Godot's drawing calls. No performance improvement is claimed until measured on the target device.

The project does **not** track compiled binaries or the active `.gdextension` descriptor. This avoids breaking Windows, Android or other platforms with missing/incompatible native files. The provided `.gdextension.in` is intentionally not loaded by Godot. To actually use the native path, build for your operating system and target, copy the descriptor as described below, then restart Godot. Without those steps only the fallback runs. Do not ship the descriptor to a platform for which you have not built the matching library.

## Dependency and license

Requires a C/C++ compiler, Python 3, SCons, and the official `godot-cpp` **godot-4.4-stable** tag (`714c9e2c165db2dcb7e6ea57e62a04204d3cfbfa`). This is MIT licensed; its license is included as `LICENSE.godot-cpp.txt` and must accompany binaries distributed with it. The checkout itself is not vendored. The 4.4 API target is intended for this Godot 4.7 project but has not been verified by loading the extension in Godot.

## Example: Windows x86-64 (PowerShell)

From the repository root, with Git, Python, SCons and a supported Visual Studio C++ toolchain installed:

```powershell
git clone --branch godot-4.4-stable --depth 1 https://github.com/godotengine/godot-cpp.git Native/CampaignFX/vendor/godot-cpp
$env:GODOT_CPP = (Resolve-Path Native/CampaignFX/vendor/godot-cpp).Path
Set-Location Native/CampaignFX
scons platform=windows arch=x86_64 target=template_debug build_profile=build_profile.json
scons platform=windows arch=x86_64 target=template_release build_profile=build_profile.json
Copy-Item campaign_fx.gdextension.in campaign_fx.gdextension
```

Build **both** debug and release before exporting both variants. Copy the descriptor only on systems where the correct binary exists, and remove it to return to the fallback. The descriptor and `bin/` are ignored by Git, so each machine or CI build must produce its own binaries. Do not commit the generated vendor checkout or binaries without a separate release policy. Cross-platform exports need the matching binaries for every enabled target. Android arm64 requires a supported Android NDK and the appropriate SCons Android configuration; it has not been built or tested here.

## Linux development build

```sh
export GODOT_CPP="$(realpath Native/CampaignFX/vendor/godot-cpp)"
cd Native/CampaignFX
scons platform=linux arch=x86_64 target=template_debug build_profile=build_profile.json -j2
scons platform=linux arch=x86_64 target=template_release build_profile=build_profile.json -j2
cp campaign_fx.gdextension.in campaign_fx.gdextension
```

For an isolated C-kernel check (no Godot):

```sh
gcc -std=c11 -O2 -Wall -Wextra -Werror src/ember_kernel.c tests/test_ember_kernel.c -lm -o /tmp/nemsis-ember-test
/tmp/nemsis-ember-test
```

Linux debug and release compilation and standalone C checks were performed without running Godot. Windows and Android builds, extension loading, shader compilation, visual appearance and performance still require verification on the intended machines.
