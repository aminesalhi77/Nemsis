# Building action dock

Selecting a placed building plays a short presentation-only pop and opens individually spaced diamond actions above the bottom navigation. The existing building actions and conditions remain authoritative: collect, open breeder/splicer, upgrade, finish upgrade, move, and remove path or obstacle. The DNA Splicer uses the same selection flow rather than opening immediately.

Info opens the existing details. Habitats have a Manage Mutants shortcut; Larva Machines have an Incubate shortcut. Both expose their existing assignment/chamber controls in the details area. Other building-specific operations remain inside their existing screens. Narrow viewports can scroll the action row horizontally, and the details panel scrolls vertically. Icons and empty diamond are separate transparent textures in `Assets/UI/BuildingActions/`.

Static parsing and transparency checks do not verify Godot import or playback. On a disposable save, review tap targets, scrolling, disabled states, repeated selection, screen resizing, and all building actions in the running game, including breeding, larva chambers, habitat assignments, placement cancellation and DNA splicing.
