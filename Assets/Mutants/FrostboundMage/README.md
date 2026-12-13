# Frostbound Mage — experimental idle

This is an **idle study**, not a playable game mutant or a finished visual signoff. It does not replace an existing mutant and adds no Godot runtime dependency.

## Test the idle on PC

Open `FrostboundMage_Idle_Preview.html` in a WebGL-capable browser. It is a self-contained Bone 2D player: it should loop automatically, and includes pause, scrub, and background controls. The browser player has not been interactively tested here. If the player is blank or displays an error, report it along with the browser/OS and a screenshot.

To edit it, run the editor in `Tools/Bone2D`, open `FrostboundMage_Idle.bone2d`, switch to Animate mode, select `idle`, and press Space. The .bone2d file embeds its seven layer images. `FrostboundMage_LayerStudy.ora` is the corresponding provisional OpenRaster art study; it does not contain a rig or motion.

## What was authored

The 6.4-second loop has 20 explicitly chosen channel keys: torso translation for breath and weight, delayed head rotation, and slow cape rotation, with eased interpolation. Hands, arms, staff and legs stay stationary; this avoids pretending the independently generated hands are properly rigged to the staff. The clip was authored as a Bone 2D data project using code, not by manually posing the editor, and is not 115 individually hand-authored drawings.

Bone 2D's file validator and pose solver were run offline: the project needed no repairs, the middle pose differs, and the start/end pose matches. Those checks do not establish how it looks or feels. No animation has been reviewed in Godot, no runtime game integration exists, and playback in the HTML page has not been visually checked here.

## Known quality limits

The art consists of independently generated components arranged together. There are visible compromises: the neck and collar do not naturally meet, the hands do not convincingly wrap around the staff, shoulders may expose seams, and colored matte fringe is possible. There are no separately animated eyes, beard, fingers or detailed cloth deformations. The AI-generated parts may not match the concept and require manual painting and rig refinement to reach a professional result. This study is for evaluating the approach, not a claim of MGG-quality animation.

The optional editor is pinned as a Git submodule under `Tools/Bone2D`; setup instructions are in `Tools/Bone2D_SETUP.md`. The editor and included standalone preview player are MIT-licensed. Spine runtime licensing is separate; no Spine runtime was added to Nemsis. No MGG art or animation data was copied.
