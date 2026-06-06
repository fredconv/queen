"""Generate Godot .import sidecars for assets/themes/gothic/sprites PNGs."""
from __future__ import annotations

import hashlib
from pathlib import Path

TEMPLATE = """[remap]

importer="texture"
type="CompressedTexture2D"
path="res://.godot/imported/{fname}-{md5}.ctex"
metadata={{
"vram_texture": false
}}

[deps]

source_file="res://assets/themes/gothic/sprites/{fname}"
dest_files=["res://.godot/imported/{fname}-{md5}.ctex"]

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
detect_3d/compress_to=1
"""


def main() -> None:
    sprite_dir = Path(__file__).resolve().parent.parent / "assets" / "themes" / "gothic" / "sprites"
    for png in sorted(sprite_dir.glob("*.png")):
        md5 = hashlib.md5(png.read_bytes()).hexdigest()
        content = TEMPLATE.format(fname=png.name, md5=md5)
        import_path = png.with_suffix(png.suffix + ".import")
        import_path.write_text(content, encoding="utf-8", newline="\n")
        print(f"wrote {import_path.name}")


if __name__ == "__main__":
    main()
