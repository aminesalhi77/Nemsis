# Placement-only grid visibility

The current playable grounded map draws its tile grid and colored footprint
only while a building ghost is active (new placement or moving an existing
building). `BuildingManager` updates the footprint and clears it on successful
placement or cancellation. Invalid placement keeps the ghost and grid active.
Normal mode no longer draws a hover tile. The grid uses two families of lines,
not an individually filled polygon for each of the 1,681 default cells.
This changes only drawing; placement validity, saves and purchases are unchanged.

The isolated island prototype starts without visible grid lines. Selecting a
trial footprint reveals its separate island grids; Done hides them. Temporary
marker fills remain, representing previously placed test objects. This behavior
is not yet connected to real building placement on the future island map.

Static checks and `gdparse` are not rendering or interaction tests. On PC,
review normal mode, starting placement and moving, confirm, cancellation,
invalid areas, hover, touch, zoom, modal transitions and grid visual contrast.
