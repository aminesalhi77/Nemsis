# Project VFX work

Before changing the 100-effect library, read `Docs/Skills/VFX_Quality_Rules.md`,
`Docs/VFX_Library_Roadmap.md`, `Docs/Skills/MGG_Animation_Reference.md`, and
`Docs/Skills/Mutant_Attack_VFX_Rules.md` for mutant attack redesigns.
Follow their project-specific constraints and keep the roadmap's status honest.
The user performs Godot/runtime visual tests later: do not run Godot, including
headless, or capture screenshots. Offline native builds, static checks and tests
are permitted. Do not modify unrelated user changes.

## Mandatory VFX delivery rules

For every VFX change, read `Docs/Skills/VFX_Delivery_Rules.md` and follow it. In
short: finish each VFX in one task, with no phase-by-phase or task-by-task delivery;
trace the real render path first; state clip timing changes; and add a lessons-log
entry when a mistake is found.
