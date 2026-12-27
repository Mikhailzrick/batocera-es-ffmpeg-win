# FFmpeg for RetroBat

Lightweight Windows x64 FFmpeg builds for RetroBat's EmulationStation.
Cross-compiled on Linux through GitHub Actions.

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

## Build or publish on GitHub

1. To change versions, update the FFmpeg filename and SHA-256 hash in [SHA256SUMS](SHA256SUMS) and push to `main`.
2. Open **Actions -> Build Windows FFmpeg -> Run workflow** and select `main`.
3. Leave **Publish** unchecked to build and verify the SDK, or check it to also publish a release after verification.
4. Click **Run workflow**. Download the ZIPs from the `windows-release-files` artifact on the completed run.

For a new FFmpeg major version, review the DLL versions in [tests/verify.py](tests/verify.py)
and rebuild EmulationStation against the new SDK.

## Build locally

On Debian 13 x64, run `./build.sh --install` once to install the tools and build.
For subsequent builds, run `./build.sh`. The SDK appears in `out/ffmpeg/x64`
and the release ZIPs in `dist/`.

See [flags](flags) for the FFmpeg build options.
