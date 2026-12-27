# FFmpeg for RetroBat

Lightweight Windows x64 builds of FFmpeg for EmulationStation video playback,
audio and thumbnail extraction. GitHub Actions cross-compiles the SDK on Linux
so AppVeyor can use the prebuilt libraries.

## Update RetroBat

1. Download `ffmpeg-VERSION-win64.zip` from the [latest release](https://github.com/Mikhailzrick/batocera-es-ffmpeg-win/releases/latest).
2. Replace `ffmpeg/x64` in `batocera-emulationstation-win32-dependencies` by extracting the ZIP at the repository root.
3. Commit the updated folder and build EmulationStation as usual.

The SDK includes headers in `include`, import libraries in `lib` and five DLLs
in `bin`. AppVeyor only needs to copy the five DLLs from `ffmpeg/x64/bin`
beside `emulationstation.exe`.

To test an existing build, download `ffmpeg-VERSION-win64-runtime.zip`.
Check that all five DLL filenames match, close EmulationStation, back up the
originals and replace them together.

## Publish a new build

1. Update the FFmpeg filename and SHA-256 hash in [SHA256SUMS](SHA256SUMS).
2. Push to `main` and check that the build passes.
3. Open **Actions → Build Windows FFmpeg → Run workflow**, select `main`,
   check **Publish** and run the workflow.

For a new FFmpeg major version, review the DLL versions in [tests/verify.py](tests/verify.py)
and rebuild EmulationStation against the new SDK.

## Build locally

On Debian 13 x64, run `./build.sh --install` once to install the tools and build.
For subsequent builds, run `./build.sh`. The SDK appears in `out/ffmpeg/x64`
and the release ZIPs in `dist/`.

See [flags](flags) for the FFmpeg build options.
