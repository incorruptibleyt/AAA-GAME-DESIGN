#!/usr/bin/env python3
"""make_apk.py IN.apk OUT.apk LIB_DIR -- ARGS...: the test app made ready for a pretend phone.

LIB_DIR holds x86_64 libraries (the pretend phone's processor); ARGS become the game's
command line ("autoplay" makes the robot play). Sign the result afterwards.
"""
import os
import struct
import sys
import zipfile

src, dst, libs = sys.argv[1:4]
args = sys.argv[sys.argv.index("--") + 1:]


def read_cl(b: bytes) -> list:
    n = struct.unpack_from("<i", b)[0]
    at, out = 4, []
    for _ in range(n):
        size = struct.unpack_from("<i", b, at)[0]
        out.append(b[at + 4:at + 4 + size].decode())
        at += 4 + size
    return out


def write_cl(a: list) -> bytes:
    return struct.pack("<i", len(a)) + b"".join(struct.pack("<i", len(x.encode())) + x.encode() for x in a)


with zipfile.ZipFile(src) as z, zipfile.ZipFile(dst, "w") as o:
    seen = False
    for item in z.infolist():
        name = item.filename
        if name.startswith("META-INF/") or name.startswith("lib/"):
            continue   # (the signature goes; a phone's own libraries are not needed)
        body = z.read(item)
        if name == "assets/_cl_":
            old = read_cl(body)
            print("command line was", old)
            body = write_cl(old + ["--"] + args)
            seen = True
        o.writestr(item, body, compress_type=item.compress_type)
    if not seen:
        o.writestr("assets/_cl_", write_cl(["--"] + args), compress_type=zipfile.ZIP_STORED)
    for f in sorted(os.listdir(libs)):
        o.write(os.path.join(libs, f), "lib/x86_64/" + f, compress_type=zipfile.ZIP_STORED)
        print("library", f, os.path.getsize(os.path.join(libs, f)))
