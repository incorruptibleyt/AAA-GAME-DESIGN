#!/usr/bin/env python3
"""use_engine.py TEMPLATES_DIR SO_DIR: puts our engine files into Godot's Android templates.

TEMPLATES_DIR holds android_release.apk and android_source.zip; SO_DIR holds
libgodot_android.android-arm64.so and libgodot_android.android-arm32.so. Everything else in
the templates stays as Godot made it. Stops with an error if a file has no place to go.
"""
import io
import os
import sys
import zipfile

ABIS = {"arm64-v8a": "arm64", "armeabi-v7a": "arm32", "x86_64": "x86_64"}
SO = "libgodot_android.so"


def swap(data: bytes, libs: dict, done: set, where: str) -> bytes:
    """The zip `data` with every engine file in it (also in the release .aar inside) replaced."""
    out = io.BytesIO()
    with zipfile.ZipFile(io.BytesIO(data)) as src, zipfile.ZipFile(out, "w") as dst:
        for item in src.infolist():
            body = src.read(item)
            parts = item.filename.split("/")
            if parts[-1] == SO and parts[-2] in libs:
                print(f"{where}{item.filename}: {len(body):,} -> {len(libs[parts[-2]]):,} bytes")
                body = libs[parts[-2]]
                done.add(parts[-2])
            elif item.filename.endswith(".aar") and "release" in item.filename:
                body = swap(body, libs, done, item.filename + "!")
            dst.writestr(item, body, compress_type=item.compress_type)
    return out.getvalue()


def main() -> None:
    templates, so_dir = sys.argv[1:3]
    libs = {}
    for abi, arch in ABIS.items():
        path = os.path.join(so_dir, f"libgodot_android.android-{arch}.so")
        if os.path.exists(path):
            libs[abi] = open(path, "rb").read()
    if not {"arm64-v8a", "armeabi-v7a"} <= set(libs):
        sys.exit("engine files missing in " + so_dir)
    for name in ("android_release.apk", "android_source.zip"):
        path = os.path.join(templates, name)
        done: set = set()
        data = swap(open(path, "rb").read(), libs, done, name + ": ")
        if done != set(libs):
            sys.exit(f"{name}: no place for {set(libs) - done}")
        with open(path, "wb") as f:
            f.write(data)
    print("Our engine is in the templates.")


main()
