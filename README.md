# SoberSRT

SoberSRT is a Windows x64 launcher for [Vodka](https://github.com/skuza-oss/vodka). It provides a 1440p DLSS Quality profile, separate save and cache folders, and an optional FPS counter.

**[Download SoberSRT 1.0.0 for Windows x64](https://github.com/Ema10ber/SoberSRT/releases/download/v1.0.0/SoberSRT-1.0.0-win-x64.zip)** · [Release notes and checksums](https://github.com/Ema10ber/SoberSRT/releases/tag/v1.0.0)

Extract the entire ZIP into a writable folder and open **SoberSRT.exe**. Keep the **app** folder next to it. The launcher downloads and verifies graphics dependencies on first use. Select your own game executable, check the save and cache folders, then click **Launch game**.

The Windows package includes the patched Vodka runtime. GitHub's automatic source archives are for developers and require a separate build.

**Free distribution only.** You may fork, modify and share the original SoberSRT code for free with credit to Ema10ber. Sales and paid bundles are prohibited under the [current license](LICENSE). See [third-party and earlier license terms](NOTICE.md).

## Building from source

1. Clone or extract the project into a writable folder. Open Windows PowerShell 5.1 in the project root.
2. Run **.\scripts\Build.ps1**. You need 64-bit Windows and .NET Framework 4.8 with the system C# compiler. The script builds the overlay, tests the FPS calculation and loads the launcher interface.
3. Follow the [runtime setup guide](docs/SETUP.md) to prepare Vodka and its dependencies in **dist**.
4. Open **dist\Start-SoberSRT.cmd**, select the game executable and check your save and cache folders before launching.

## Game settings

- Choose Series X or Series S, a base frame cap of 20, 30, 40 or 60 FPS, and optional Frame Generation.
- Selective pipeline compilation reduces startup work. New pipelines may cause brief stutters on first use.
- The optional PresentMon overlay sits in the top-right corner of the screen and refreshes every 250 ms. It measures the rate of Present calls over roughly one second. With Frame Generation enabled, the reading can differ from both rendered and displayed FPS.
- Adaptive RAM management requires the [optional runtime patch](patches/lowram.patch). The stock runtime ignores the two extra memory settings.

## Pipeline caching and loading times

On the test PC, **loading times dropped noticeably after the cache filled up**. The pipeline compilation screen rarely appeared on subsequent launches.

Two features built into Vodka help explain this observation. Selective compilation defers some work until a pipeline is first needed. The Warm Pipeline Manifest helps Vodka identify and reuse compatible pipelines already on disk. A cold cache or a runtime update may require recompilation.

SoberSRT enables selective compilation by default. Its optional RAM patch adjusts the decompression cache and the pipeline write queue. The effect of that patch on loading times has not been measured separately with equivalent cache conditions.

## Performance comparison

**Test PC** · Intel Core i5-11400F · GeForce RTX 5060 Ti (16 GB VRAM) · 16 GB system RAM

**Settings** · 2560 × 1440 · Series X profile · DLSS Quality

| Metric | Stock Vodka 0.6.3 | SoberSRT (lowram1) |
| --- | --- | --- |
| FPS without Frame Generation | 22–30 (estimated) | **30–40** |
| FPS with Frame Generation 2× | 44–60 (estimated) | **50–60** |
| City FPS without Frame Generation | 20–28 (estimated) | **28–38** |
| FPS in demanding scenes without Frame Generation | 18–25 (estimated) | **30–37** |
| Freezes during play | Frequent | **Less frequent with adaptive RAM management enabled** |

The SoberSRT ranges and freeze frequency for both builds are player observations. Stock Vodka FPS ranges are rough estimates. No matched benchmark has established the size of any performance gain.

## Repository layout

| Directory | Contents |
| --- | --- |
| launcher | WPF interface, launch scripts and session summaries |
| overlay | C# source for the FPS counter |
| patches | Optional Vodka changes and the upstream license |
| scripts | Build, runtime registration and pre-publication checks |
| dist | Local build output, excluded from Git |

Automated checks cover the build, simulated FPS samples and interface loading. They do not measure gameplay performance.

See the [publishing notes](docs/PUBLISH.md) and [third-party credits](NOTICE.md).
