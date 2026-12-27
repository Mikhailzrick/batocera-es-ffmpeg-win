# FFmpeg for EmulationStation on Windows x64

Build a lightweight Windows x64 SDK for the Batocera and RetroBat EmulationStation
FFmpeg player. The entire build runs on Linux using MinGW-w64. Normal ES builds
use the prebuilt SDK. AppVeyor does not need to compile FFmpeg.

## Use a release

Download **ffmpeg-VERSION-win64.zip** from this repository's Releases page.
Extract it at the root of `batocera-emulationstation-win32-dependencies`.
Replace the previous `ffmpeg/x64` directory as a unit to avoid mixing releases.

```text
ffmpeg/x64/
  bin/       Five Windows DLLs
  include/   FFmpeg headers
  lib/       .lib and .dll.a import libraries, plus .def export definitions
```

The ES FFmpeg branch looks for this layout. For a standalone SDK, set
`-DFFMPEG_ROOT=C:/path/to/ffmpeg/x64` when configuring ES. Use a fresh CMake
build directory when changing SDKs. Copy the five DLLs from `bin` beside
`emulationstation.exe`. AppVeyor only needs to stage these runtime files.

The **-runtime.zip** contains the same five DLLs at its root for testing an
existing compatible x64 executable. Close ES, back up the original five files
and replace them together. Check theme playback, audio, looping, rapid navigation
and thumbnails. Restore the backup to roll back. Check DLL major versions before
swapping libraries. VLC builds require the ES FFmpeg changes first.

## Build or publish from GitHub

1. Push the repository to GitHub or fork it. Enable Actions on the fork if prompted.
2. Open **Actions → Build Windows FFmpeg → Run workflow** on the default branch.
3. Leave **Publish** unchecked for a test run. Download **windows-release-files**
   from the completed run. Extract that artifact to get the SDK and runtime ZIPs.
4. To publish, run again with **Publish** checked. The release is created in
   the repository running the job, using its built-in GitHub token. Only the
   release job requests write access. No personal token is needed.

Pushing to `main` also builds and verifies the SDK. Pushing a matching tag such as
`v9.0.3` publishes automatically after verification. Use one publishing method
per version. The workflow does not replace existing releases. Release assets
also include the upstream source archives and SHA-256 checksums. GitHub's
automatically generated source downloads contain this project's build scripts.

## Update FFmpeg

Edit the FFmpeg line in `SHA256SUMS`. Change the archive filename and the
corresponding SHA-256 digest together. Use a verified [FFmpeg release](https://ffmpeg.org/releases/)
or the hash from Batocera's pinned Buildroot package. Commit and push the change.
The build derives download URLs, filenames and release tags from that file.
No workflow edits are needed for a compatible patch release.

For a major ABI change, review the DLL list in `tests/verify.py` and the functions in
`tests/es-symbols.txt`. Rebuild ES against the new SDK. Review the build
configuration and notices when updating dependencies.

## Build locally on Linux

The GitHub workflow uses Debian 13 on x86-64 with the POSIX variant of
MinGW-w64 GCC. The reference build used GCC 14.2.0, binutils 2.44 and NASM
2.16.03. Package revisions can change, so binary hashes can vary between builds.
From the repository root on Debian 13, run the following.

```sh
./build.sh --install
```

This installs the cross-compiler and tools (using sudo when needed), then builds. Run
`./build.sh` on subsequent builds. Set `JOBS=4` to limit parallel jobs.
`./build.sh --version` prints the pinned version. `./build.sh --fetch-only`
downloads and checks the source archives in `cache/`. To work offline, put
the exact archives listed in `SHA256SUMS` in that directory first.

The SDK is in `out/ffmpeg/x64` and the ZIPs are in `dist/`.

## Import libraries and Visual Studio

FFmpeg invokes GNU `dlltool` to generate the five `.lib` files. The build moves
them from `bin` to `lib`. It cross-links a small Windows executable explicitly
against those files and checks the DLL names with `objdump`. This validates
MinGW linking. Microsoft `link.exe` compatibility still needs confirmation
with a native ES build. A successful DLL swap checks runtime compatibility only.

If a linker rejects the import libraries, keep the DLLs and regenerate the
libraries from the bundled definitions. From `ffmpeg/x64/lib` on Linux with
LLVM installed, run:

```bash
for def in *-*.def; do
    llvm-dlltool -m i386:x86-64 -d "$def" -D "${def%.def}.dll" -l "${def%-*}.lib"
done
```

Alternatively, from the same directory in an x64 Visual Studio Native Tools
Command Prompt, run:

```bat
for %F in (*-*.def) do @for /f "tokens=1 delims=-" %L in ("%~nF") do lib.exe /nologo /machine:x64 /name:%~nF.dll /def:"%F" /out:"%L.lib"
```

## Build profile

The pinned build uses FFmpeg's available built-in decoders and demuxers,
dav1d for AV1 and zlib. It retains networking with Schannel, D3D11VA and
DXVA2 support. ES must explicitly enable hardware decoding to use it. Encoding,
muxing, avfilter, capture devices, command-line programs and debug symbols are
disabled. See `flags` and the generated `configuration.txt`.

The build checks x64 architecture, DLL dependencies, export definitions,
the functions used by ES commit `c2d31e7cf`, and the five import libraries.
No Windows runner or playback tests are required. Keep the matching notices,
build recipe and upstream source archives available when distributing binaries.
