# Arena I: disposable-save verification checklist

The campaign is work in progress, not release-approved. No Godot execution was
performed for this checklist. Back up existing saves and use a disposable save;
do not test save failures or interruption on a save you want to keep. Results,
particularly balance and visual quality, require actual play on the target PC.

## Navigation and presentation
- Open Fight with Menu Effects on and off; check the fire reveal, Escape during
the reveal, close button, Arena I and classic Arena. Base Raid must remain locked.
- Enter Arena I, resize the window and test scrolling, touch/mouse and text at
narrow and wide sizes. Verify map nodes, progress, portraits and reward previews.
- Inspect fire, ash, node rings, shader compatibility and legibility with the
optional native extension both installed and absent. Build the matching native
binary before enabling its descriptor; see `Native/CampaignFX/README.md`.

## Combat, progression and rewards
- On a disposable save, play level 1, replay it, attempt a locked level, and
verify the first-clear reward is not repeated. Check classic Arena still works.
- Choose one, two and three available mutants in separate campaign attempts;
no loaners should be added. Confirm the ordinary Arena selector still follows its
original rules. Exclude busy breeding mutants and check unreadable breeding state
fails closed without changing the ordinary Arena squad preference.
- Try a two-wave encounter: damage and defeat allies in wave one and verify
surviving health/status carry through and defeated allies do not return.
Retreat and defeat must not award progress or rewards.
- Play boss levels 5, 10 and 15. Check the displayed passives and their triggers;
test difficulty and reward pacing rather than assuming provisional values work.
- Verify gold, XP, DNA and larva rewards appear once. For a building reward,
check inventory and placement, including Town Hall and building count limits.
- Check busy breeding mutants cannot enter; verify a malformed campaign save is
preserved and blocks entry rather than silently resetting progress.
- Test duplicate or delayed wave results and a failed staged save, failed mirror,
and interruption around the claim only in a controlled disposable environment.
A successful staged copy can count as a commit even when its mirror fails.

## Coverage to record
Record OS/GPU, window size, extension enabled/disabled, level, steps, expected
and actual results. Full release verification still requires all 100 levels,
old-save loading, save recovery, balance, and ordinary combat regression tests.
