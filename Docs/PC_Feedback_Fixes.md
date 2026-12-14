# PC feedback fixes — pending runtime review

This pass responds to user-supplied PC screenshots. No Godot session or visual
capture was run by the assistant; the screenshots are the evidence of the issues,
not evidence that the fixes work in-engine.

- Campaign progress captions and the inventory empty-state label have readable
  minimum widths. Inventory item buttons also have a minimum column width.
- Larva shop purchases use the existing save-backed inventory transaction;
  the shop reports success/failure and the owned count. The separate legacy daily
  egg deal also now stores a larva instead of directly creating a roster mutant,
  and atomically saves its gems, inventory and deal state. The larva machine's
  Add Larva action opens the LARVAE inventory tab targeting that machine. Adding
  a larva still uses the existing transactional chamber logic. Previously missing
  purchases cannot safely be reconstructed or refunded without save evidence.
- Non-mutant shop card names are in the upper frame; mutant cards retain rarity.
- Building action close button is hidden; outside-tap behavior remains. Dock
  fades in/out when Menu Effects are enabled; details remain available via Info.
- Original generated fire texture is layered into the reveal shader; the native
  ember sampler remains optional. Active breeding gets larger, descending bubbles
  with an optional native sampler and a GDScript fallback.
- The floating-island portal overlay is adjusted without altering its shader or
  map coordinates. Combat zoom stays centered; procedural root movement follows
  the floor while the rig supplies animation. These placements need PC review.
- The requested expansion of actual placement coverage is NOT enabled. Existing
  v1 saves, path restrictions and placement coordinates are deliberately left
  unchanged: the existing v2 expansion is a color-derived candidate, not proof
  that cells avoid paths, cliffs and scenery. It needs visual calibration and a
  disposable-save migration/placement test before making it live.

Retest purchased larvae on a disposable save, including reopening the game,
selecting Add Larva, full/unavailable chambers and backup-save failure. Check
small screens, closing/reopening the dock mid-fade, shop card text, all three
breeder building levels, effects enabled/disabled, portal alignment and melee,
leap and ranged attacks. No speedup is claimed without profiling.
