# Battle chooser fire transition

The Fight button reveals two modes: Arena (classic and Arena I campaign) and
Base Raid (coming soon). The full-screen fire curtain is a canvas shader; its
animated sparks use the shared `CampaignArenaFX` presentation layer. When the
optional `NemsisCampaignFX` GDExtension is installed, that layer samples ember
positions with the existing C kernel exposed through C++; otherwise it uses the
GDScript equivalent. The shader runs on the GPU in either case. No gameplay or
rewards are handled by the effect, and this is not a measured performance claim.

The existing Menu Effects setting skips the curtain and ambient particles when
disabled; changing it during a reveal finishes the reveal immediately. Spark
opacity fades with the curtain. Escape cancels the transition or closes the
chooser. Narrow viewports can scroll the mode cards. Native installation and platform limitations are
explained in `Native/CampaignFX/README.md`; do not ship an active extension
configuration without matching platform binaries.

The GDScript was parsed offline. The shader, native loading, UI layout and
animation have not been tested in Godot and need verification on the player's PC.
