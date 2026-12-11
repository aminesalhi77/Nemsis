# Grounded map detail pass

The map remains the same grounded composition and uses the same 2730×1536
texture dimensions, scene path, placement calibration, camera limits, and
static obstacle policy. The central buildable grass is preserved; a central
500×500 pixel region is verified byte-for-byte against the previous image.

The original background was downsampled to 1365×768 for input to an offline
4× super-resolution model (an ONNX conversion of Real-ESRGAN Anime 6B), using
overlapping tiles. The output was resampled to 2730×1536 and blended with the
existing image outside a feathered protected grass region. This is an
AI-assisted reconstruction and subtle sharpening, not a new native-resolution
source image; generated details can differ from the original and require
visual review. The model weights and inference dependencies are not bundled.

The portal and rune sprites are cropped again from the final background at the
same coordinates. Their existing shaders and positions are unchanged. The
portal retains its time-driven animation; exact background/overlay crop matching
and placement/camera geometry are checked by `Scripts/tools/verify_map_assets.py`.
No Godot runtime or screen review was performed in this pass.
