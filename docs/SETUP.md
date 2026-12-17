# Local setup

Keep the game in a separate folder. Build SoberSRT first as described in the [README](../README.md).

## Stock runtime

1. Download vodka-win64.zip and SHA256SUMS.txt from [Vodka 0.7.7](https://github.com/skuza-oss/vodka/releases/tag/v0.7.7). Compare the ZIP digest from Get-FileHash with the published checksum.
2. Extract the verified distribution into dist. Place vodka.exe and shader-replace beside Launcher.ps1. Follow the release instructions for D3D12, DLSS and SDL3. Add Streamline for Frame Generation.
3. Register the runtime from the project root. The following SHA-256 digest identifies the executable extracted from the 0.7.7 archive used for development.

    .\scripts\Register-Runtime.ps1 -ExpectedSha256 185F9C0A669D08FD0C0A15D0C1CEE5BC3661D1EEAE5AAADB870FB01C43A14185

4. For the optional counter, download the [PresentMon 2.6.1 x64 console](https://github.com/GameTechDev/PresentMon/releases/tag/v2.6.1) and save it as dist\telemetry\PresentMon.exe.
5. Choose separate data and cache folders. To try existing saves, use a copy of the data root containing the title folder. Older caches may need rebuilding.

## Optional RAM patch

Start with a clean [Vodka checkout](https://github.com/skuza-oss/vodka). From its root, run the following commands, adjusting the patch path as needed.

    git checkout --detach 6a4f304a73eb96a7ba3504a956ec93f4d6527614
    git apply --check ../SoberSRT/patches/lowram.patch
    git apply ../SoberSRT/patches/lowram.patch
    cargo test --locked -p larp-hle --lib inflate_cache
    cargo test --locked -p larp-gpu --lib pipeline::blobs::tests
    cargo build --locked --release -p larp

Follow the upstream Rust, MSVC and DXC build requirements. Copy your newly built vodka.exe into dist and register its SHA-256 digest with Register-Runtime.ps1. Registration checks for later changes to the executable. Use matching runtime dependencies and shaders.
