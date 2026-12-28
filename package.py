"""Package the SDK and matching source archives."""
import hashlib
import re
import sys
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZIP_STORED


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def archive(path, entries, compression=ZIP_DEFLATED):
    with ZipFile(path, "w", compression) as output:
        for file, name in entries:
            if not file.is_file() or not file.stat().st_size:
                sys.exit(f"Missing or empty file: {file}")
            output.write(file, name)
    print(f"{path} ({path.stat().st_size:,} bytes)")
    return path


def sdk_files(sdk, version):
    dlls = sorted((sdk / "bin").glob("*.dll"))
    if len(dlls) != 5:
        sys.exit("Expected exactly five runtime DLLs")
    checks = {name: sha for sha, name in (line.split() for line in (sdk / "DLL-SHA256SUMS.txt").read_text().splitlines())}
    if checks != {"bin/" + p.name: digest(p) for p in dlls}:
        sys.exit("Runtime DLL hashes differ from the verified build")
    if (sdk / "SHA256SUMS").read_bytes() != Path("SHA256SUMS").read_bytes():
        sys.exit("Source pins changed. Rebuild the SDK before packaging.")
    header = (sdk / "include/libavutil/ffversion.h").read_text()
    if not re.search(r'#define\s+FFMPEG_VERSION\s+"' + re.escape(version) + '"', header):
        sys.exit("Unexpected FFmpeg version in SDK headers")
    libraries = []
    for dll in dlls:
        name = dll.stem.split("-")[0]
        libraries.extend([
            sdk / "lib" / (name + ".lib"),
            sdk / "lib" / (dll.stem + ".def"),
            sdk / "lib" / ("lib" + name + ".dll.a"),
        ])
        if not (sdk / "include" / ("lib" + name) / (name + ".h")).is_file():
            sys.exit(f"Missing header for {name}")
    files = dlls + libraries + sorted((sdk / "include").rglob("*.h"))
    files.extend(sdk / name for name in (
        "flags", "SHA256SUMS", "DLL-SHA256SUMS.txt", "configuration.txt",
        "MinGW-notices.txt", "COPYING.LGPLv2.1", "zlib-LICENSE.txt", "dav1d-COPYING.txt"))
    return files


def package():
    pins = {name: sha for sha, name in (line.split() for line in Path("SHA256SUMS").read_text().splitlines())}
    release, = [name for name in pins if name.startswith("ffmpeg-")]
    version = release.removeprefix("ffmpeg-").split(".tar.")[0]
    root = Path("out/ffmpeg")
    files = [file for arch in ("x64", "x86") for file in sdk_files(root / arch, version)]
    prefix = f"ffmpeg-{version}-windows"
    out = Path("dist")
    out.mkdir(exist_ok=True)
    sources = []
    for name, sha in pins.items():
        path = Path("cache") / name
        if digest(path) != sha:
            sys.exit(f"Unexpected source archive: {path}")
        sources.append((path, name))
    sources.append((Path("SHA256SUMS"), "SHA256SUMS"))
    assets = [
        archive(out / f"{prefix}.zip", [(p, p.relative_to(root).as_posix()) for p in files]),
        archive(out / f"ffmpeg-{version}-sources.zip", sources, ZIP_STORED),
    ]
    (out / "SHA256SUMS.txt").write_text("".join(f"{digest(p)}  {p.name}\n" for p in assets), newline="\n")


if __name__ == "__main__":
    package()
