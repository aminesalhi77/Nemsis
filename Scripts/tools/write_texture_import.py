#!/usr/bin/env python3
"""Write a Godot 4 `.png.import` sidecar for art added outside the editor.

Godot regenerates these on first open, but committing them keeps the resource
UIDs (and therefore every scene/preload that points at the art) stable between
machines and CI. The values mirror what `ResourceImporterTexture` writes:

  * `uid`      : the texture's own UID, derived from the res:// path
  * `path`     : .godot/imported/<file>-<md5 of path>.ctex
  * `dest_files`: same, in the [deps] block

Usage:
  python Scripts/tools/write_texture_import.py Assets/UI/Theme/Foo.png [...]
"""
from __future__ import annotations

import hashlib
import os
import sys

# Godot encodes UIDs in base 35 using these 35 characters, and prefixes the
# result so the first character carries the most significant digit.
UID_CHARS = "abcdefghijklmnopqrstuvwxy0123456789"
UID_BASE = len(UID_CHARS)

TEMPLATE = """[remap]

importer="texture"
type="CompressedTexture2D"
uid="{uid}"
path="{ctex}"
metadata={{
"vram_texture": false
}}

[deps]

source_file="{source}"
dest_files=["{ctex}"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""


def encode_uid(value: int) -> str:
    """Base-35 encode, matching ResourceUID::id_to_text()."""
    if value == 0:
        return UID_CHARS[0]
    out = ""
    while value > 0:
        out = UID_CHARS[value % UID_BASE] + out
        value //= UID_BASE
    return out


def texture_uid(res_path: str) -> str:
    """Deterministic UID for a texture, derived from its res:// path."""
    digest = hashlib.sha1(res_path.encode("utf-8")).digest()
    # Godot uses the first 8 bytes as a big-endian int, then drops the top bit so
    # the encoded form stays comfortably inside int64.
    raw = int.from_bytes(digest[:8], "big") & 0x7FFFFFFFFFFFFFFF
    return "uid://" + encode_uid(raw)


def write_import(png_path: str) -> str:
    png_path = png_path.replace("\\", "/").lstrip("./")
    source = "res://" + png_path
    filename = os.path.basename(png_path)
    # Godot hashes the full res:// source URI, not the relative disk path.
    digest = hashlib.md5(source.encode("utf-8")).hexdigest()
    ctex = f"res://.godot/imported/{filename}-{digest}.ctex"

    body = TEMPLATE.format(uid=texture_uid(png_path), ctex=ctex, source=source)
    out_path = png_path + ".import"
    with open(out_path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(body)
    return out_path


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print(__doc__)
        return 2
    for path in argv[1:]:
        if not os.path.isfile(path):
            print(f"skip (missing): {path}", file=sys.stderr)
            continue
        written = write_import(path)
        print(f"wrote {written}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
