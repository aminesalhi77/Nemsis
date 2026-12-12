# Island art upscale candidate

The selected uncropped island candidate has a source resolution of 1244×864.
`Islands_Upscaled_Candidate.png` is a 2488×1728 **x2 super-resolution
candidate**, not newly authored native-HD artwork. The offline script uses the
vendored Apache-2.0 FSRCNN model and OpenCV's `dnn_superres`. The model's source,
commit, hash, license and training-dataset disclosure are in
`Scripts/tools/models/FSRCNN/`. The original source and previous transparent
candidate remain available. Regenerate with OpenCV contrib 4.12, NumPy and
Pillow installed; the upscaler runs only offline, not in the game.

RGB is upscaled separately from alpha; alpha is enlarged linearly, and hidden
colors are cleaned afterward. The isolated prototype displays the x2 image at
half size so existing trial grid and portal coordinates remain unchanged. The
playable island layout uses this candidate after an opt-in migration. The art model estimates rather than truly
restores detail; blurry or synthetic details, changed edges and halos remain
possible. Numeric tests check dimensions, transparent outer border, strongly
green pixels and sampled grass opacity—not whether the art looks good or the
portal aligns. PC visual and performance review is still required later.
