#!/usr/bin/env python3
"""
convert_desktop_png_to_jpg.py

Recursively converts desktop PNG screenshots and cropped region selections
(height <= 1440px) in the current working directory to JPG format,
updates matching sidecar text/JSON files, and removes original PNGs.
"""

import sys
from pathlib import Path
from PIL import Image

# Maximum height for desktop screenshots (including region clips / window crops)
MAX_DESKTOP_HEIGHT = 1440
MAX_DESKTOP_WIDTH = 5120  # Allows full dual 1440p monitor span

WORK_DIR = Path.cwd()


def is_desktop_screenshot(width: int, height: int) -> bool:
    """
    Returns True if dimensions are within desktop/region clip bounds (<= 1440p height).
    Excludes larger smartphone renders or high-res tall mobile captures.
    """
    return height <= MAX_DESKTOP_HEIGHT and width <= MAX_DESKTOP_WIDTH


def main():
    png_files = sorted(list(WORK_DIR.rglob("*.png")))
    if not png_files:
        print(f"No PNG files found in {WORK_DIR}")
        return

    converted_count = 0
    skipped_count = 0

    print(f"Inspecting {len(png_files)} PNG file(s) in {WORK_DIR}...")

    for png_path in png_files:
        try:
            with Image.open(png_path) as img:
                w, h = img.size
                if is_desktop_screenshot(w, h):
                    jpg_path = png_path.with_suffix(".jpg")

                    # Convert and save as JPG
                    img.convert("RGB").save(
                        jpg_path, "JPEG", quality=92, optimize=True
                    )

                    # Update sidecar filenames (e.g. image.png.url.txt -> image.jpg.url.txt)
                    for ext in [".url.txt", ".url.json", ".full.txt"]:
                        sidecar = png_path.parent / f"{png_path.name}{ext}"
                        if sidecar.is_file():
                            new_sidecar = (
                                png_path.parent / f"{jpg_path.name}{ext}"
                            )
                            sidecar.rename(new_sidecar)

                    png_path.unlink()  # Remove original PNG
                    converted_count += 1
                else:
                    skipped_count += 1
        except Exception as e:
            print(f"Error processing '{png_path.name}': {e}", file=sys.stderr)

    print("\n" + "=" * 50)
    print("Conversion Summary:")
    print(f"  Total PNGs Inspected : {len(png_files)}")
    print(f"  Converted to JPG     : {converted_count}")
    print(f"  Skipped (Mobile/Large): {skipped_count}")
    print("=" * 50)


if __name__ == "__main__":
    main()
