#!/usr/bin/env python3
"""Structural checks; the Godot test remains manual and unrun."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
s = (r / 'Scripts/World/IslandMigrationDraft.gd').read_text()
t = (r / 'Scripts/tests/test_island_migration_draft.gd').read_text()
for token in ('if not approved:', 'stale_draft', 'incomplete_proposal', 'modified_proposal', 'records.duplicate(true)', 'Proposal.propose(records, islands)', 'building["island_id"]'):
    assert token in s, token
assert all(token not in s for token in ('FileAccess', 'SaveManager', 'GameManager', 'save_game('))
for token in ('no draft without explicit approval', 'nested records are deep copied', 'changed save rejects draft', 'changed layout rejects draft', 'modified destination rejected'):
    assert token in t, token
world = (r / 'Scripts/Managers/WorldMap.gd').read_text()
assert 'MigrationDraft.prepare_copy' in world and 'confirmed.connect(_confirm_floating_island_migration)' in world
for path in ('Scripts/Managers/SaveManager.gd', 'Scripts/Managers/BuildingManager.gd'):
    assert 'IslandMigrationDraft' not in (r / path).read_text()
print('PASS: approval-gated, stale-safe copied migration draft (static only)')
