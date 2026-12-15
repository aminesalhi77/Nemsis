# Required native game foundation

The normal game requires the `NemsisCampaignFX` C/C++ GDExtension at startup,
before opening the main menu. It checks that the native classes needed by the
game are registered; if unavailable or incompatible, it pauses save writes, shows
an error and exits. This is a native foundation, not a rewrite of gameplay or
UI: those systems remain in GDScript. The extension currently implements VFX
sampling in C with C++ Godot bindings. The floating sanctuary's `+` stardust
uses a dedicated C simulation and C++ Node2D renderer, without fallback; the lab remains a separate developer entrypoint with
fallback comparison. Sovereign's Cleave, Voidflame Breath, Faultbreaker and Aetherfall, plus Gravebound's Tombstone Tremor, Abyssal Diver's Hadal Grasp and Ember Serpent's Breath and Black Sun, have dedicated native C/C++
phase code. The Gravebound Grasp prototype also requires its native sampler.
Rebuild the extension after pulling its source changes; an older
binary does not contain the required classes. Direct editor scene launches are not a production startup
path and may have their own checks.

`campaign_fx.gdextension` is the **active, tracked** descriptor. The compiled
`bin/` and the external `vendor/godot-cpp/` checkout are not tracked. Every
player/developer build and every export target must provide its own matching
library. A project checkout without the correct library may show an extension
load error in the editor; the sanctuary cannot be entered until it is built.
The game checks the native stardust renderer before entering or migrating to
the islands. A direct island scene launch fails closed and pauses save writes
if the native implementation is missing or the native node cannot be created.
The live stardust does not read the older ambient sampler arrays; other effects
check their own sampler availability. If startup fails, the dialog now reports
a short diagnostic reason and extension load status.
Back up your saves before testing these safeguards.

The source uses the official Godot C++ bindings at tag `godot-4.4-stable`
(commit `714c9e2c165db2dcb7e6ea57e62a04204d3cfbfa`). Its MIT license is
included in `LICENSE.godot-cpp.txt` and must accompany distributed binaries.
Godot 4.4's native ABI is targeted by this Godot 4.7 project; actual extension
loading and visual behavior on Godot 4.7 have **not** been verified.

## Linux x86-64, fish

Install Git, Python 3, SCons and a C/C++ toolchain first. From the repository
root (skip the clone if the exact vendor checkout already exists):

```fish
git clone --branch godot-4.4-stable --depth 1 https://github.com/godotengine/godot-cpp.git Native/CampaignFX/vendor/godot-cpp
cd Native/CampaignFX
set -gx GODOT_CPP (pwd)/vendor/godot-cpp
scons platform=linux arch=x86_64 target=template_debug build_profile=build_profile.json -j1
and scons platform=linux arch=x86_64 target=template_release build_profile=build_profile.json -j1
```

Restart the Godot editor after a successful build. Build debug for editor/game
debug runs, and release for release exports. Build sequentially: the SCons
targets share intermediate files. The descriptor is already in the project;
**do not copy the `.in` file over it**. If the local editor was open during
the build, restart so it reloads the extension.

## Windows x86-64, PowerShell

With Git, Python 3, SCons and a supported Visual Studio C++ toolchain:

```powershell
git clone --branch godot-4.4-stable --depth 1 https://github.com/godotengine/godot-cpp.git Native/CampaignFX/vendor/godot-cpp
$env:GODOT_CPP = (Resolve-Path Native/CampaignFX/vendor/godot-cpp).Path
Set-Location Native/CampaignFX
scons platform=windows arch=x86_64 target=template_debug build_profile=build_profile.json -j1
if ($LASTEXITCODE -eq 0) { scons platform=windows arch=x86_64 target=template_release build_profile=build_profile.json -j1 }
```

Restart Godot. Android arm64 has entries in the descriptor but still requires
an appropriate Android NDK and separately built matching libraries. Windows,
Android, Godot extension loading, missing-library behavior, save safety and
in-game rendering have not been tested here. Do not export or distribute a
platform until both its required target library and its licensing are verified.

## Offline native sampler check

This tests the C samplers, not GDExtension loading or the Godot UI:

```sh
gcc -std=c11 -O2 -Wall -Wextra -Werror src/ember_kernel.c tests/test_ember_kernel.c -lm -o /tmp/nemsis-ember-test
/tmp/nemsis-ember-test
```

## Linux native linkage check

After building a debug library, from `Native/CampaignFX`, check that the
operating system can resolve all dynamic symbols (this does not start Godot):

```sh
python3 -c 'import ctypes; ctypes.CDLL("bin/libnemsis_campaign_fx.linux.template_debug.x86_64.so"); print("Dynamic library loaded")'
```

The C/C++ boundary can also be checked without Godot or godot-cpp:

```sh
cc -std=c11 -Wall -Wextra -Werror -c src/island_stardust.c -o /tmp/nemsis-stardust.o
c++ -std=c++17 -Wall -Wextra -Werror tests/test_island_stardust_link.cpp /tmp/nemsis-stardust.o -lm -o /tmp/nemsis-stardust-link-test
/tmp/nemsis-stardust-link-test
```
