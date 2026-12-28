# FFmpeg for RetroBat

Lightweight Windows x64 and x86 FFmpeg builds for RetroBat's EmulationStation.
Cross-compiled on Linux through GitHub Actions.

## Update RetroBat

1. Download `ffmpeg-VERSION-windows.zip` from the [latest release](https://github.com/Mikhailzrick/batocera-es-ffmpeg-win/releases/latest).
2. Replace `x64` and `x86` in `batocera-emulationstation-win32-dependencies/ffmpeg/` with the folders from the ZIP.
3. Commit the updated folder and build EmulationStation as usual.

The SDK includes headers in `include`, import libraries in `lib` and five DLLs
in `bin`. AppVeyor only needs to copy the five DLLs from the target architecture's `bin` folder
beside `emulationstation.exe`.

## Build or publish on GitHub

1. To change versions, update the FFmpeg filename and SHA-256 hash in [SHA256SUMS](SHA256SUMS) and push to `main`.
2. Open **Actions -> Build Windows FFmpeg -> Run workflow** and select `main`.
3. Leave **Publish** unchecked to build and verify the SDK, or check it to also publish a release after verification.
4. Click **Run workflow**. Download the ZIPs from the `windows-release-files` artifact on the completed run.

For a new FFmpeg major version, review the DLL versions in [tests/verify.py](tests/verify.py)
and rebuild EmulationStation against the new SDK.

## Build locally

For local Windows testing, run `build.windows.bat` from a Visual Studio Developer Command Prompt.

On Debian 13 x64, run `./build.sh --install` once to install the tools and build.
For subsequent builds, run `./build.sh`. Both SDKs appear in `out/ffmpeg/`
and the release ZIPs in `dist/`.

See [flags](flags) for the FFmpeg build options.
