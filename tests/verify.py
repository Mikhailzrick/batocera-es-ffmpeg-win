"""Inspect the Windows PE files without running Windows code."""
from pathlib import Path
import re
import shutil
import subprocess
import sys

sdk = Path(sys.argv[1])
arch = sys.argv[3]
target, pe = {"x64": ("x86_64", "pei-x86-64"), "x86": ("i686", "pei-i386")}[arch]
objdump = shutil.which(f"{target}-w64-mingw32-objdump") or "objdump"
versions = {"avcodec": 63, "avformat": 63, "avutil": 61, "swresample": 7, "swscale": 10}
expected = {f"{name}-{v}.dll" for name, v in versions.items()}
system = set("kernel32 msvcrt ole32 crypt32 ncrypt secur32 ws2_32 bcrypt user32 advapi32 shell32 gdi32 oleaut32".split())
actual = {p.name.lower() for p in (sdk / "bin").glob("*.dll")}
if expected != actual:
    sys.exit(f"Unexpected or missing DLLs: {actual ^ expected}")

exports = set()
total = 0
for name, version in versions.items():
    stem = f"{name}-{version}"
    dll = sdk / "bin" / (stem + ".dll")
    for path in [sdk / "lib" / (name + ".lib"), sdk / "include" / ("lib" + name) / (name + ".h")]:
        if not path.is_file() or not path.stat().st_size:
            sys.exit(f"Missing SDK file: {path}")
    info = subprocess.check_output([objdump, "-p", dll], text=True)
    if f"file format {pe}" not in info:
        sys.exit(f"Expected {arch} DLL: {dll}")
    imports = set(re.findall(r"DLL Name:\s+(\S+)", info.lower(), re.I))
    extra = imports - expected - {s + ".dll" for s in system}
    if extra or not imports:
        sys.exit(f"Review imports for {dll.name}: {sorted(imports)}")
    # binutils shows either an ordinal alone or an ordinal, base and hint.
    symbols = set(re.findall(r"^\s*\[\s*\d+\]\s+(?:\+base\[\s*\d+\]\s+[\da-fA-F]+\s+)?(\w+)\s*$", info, re.M))
    if name + "_version" not in symbols:
        sys.exit(f"Cannot verify exports from {dll.name}")
    definition = (sdk / "lib" / (stem + ".def")).read_text().splitlines()
    names = {line.split()[0] for line in definition if line.strip() and not line.strip().startswith(("EXPORTS", "LIBRARY", ";"))}
    if names != symbols:
        sys.exit(f"Export list differs from {stem}.def")
    exports.update(symbols)
    total += dll.stat().st_size
    print(dll.name, dll.stat().st_size, "bytes")
required = set(Path(__file__).with_name("es-symbols.txt").read_text().split())
if required - exports:
    sys.exit(f"Missing ES functions: {sorted(required - exports)}")
print(f"{len(required)} ES functions found. Total {total / 2**20:.2f} MiB.")

info = subprocess.check_output([objdump, "-p", sys.argv[2]], text=True)
if f"file format {pe}" not in info:
    sys.exit(f"Expected {arch} test executable")
linked = set(re.findall(r"DLL Name:\s+(\S+)", info.lower(), re.I))
if not expected <= linked:
    sys.exit(f"Missing FFmpeg imports in linked executable: {sorted(expected - linked)}")
print("Verified the five DLL names in the cross-linked executable.")
