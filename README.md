# SoberSRT

SoberSRT is a Windows x64 launcher for [Vodka](https://github.com/skuza-oss/vodka). It provides a 1440p DLSS Quality profile, separate save and cache folders, and an optional FPS counter.

**[Download SoberSRT 1.1.0 for Windows x64](https://github.com/Ema10ber/SoberSRT/releases/download/v1.1.0/SoberSRT-1.1.0-win-x64.zip)** · [Release notes and checksums](https://github.com/Ema10ber/SoberSRT/releases/tag/v1.1.0)

Extract the entire ZIP into a writable folder and open **SoberSRT.exe**. Keep the **app** folder next to it. The launcher downloads and verifies graphics dependencies on first use. Select your own game executable, check the save and cache folders, then click **Launch game**.

**Upgrading to 1.1.0?** Extract into a fresh folder. Back up your full data folder and select a copy in the launcher. Keep the cache separate. Vodka 0.7.7 changes shader keys, so the first launch may rebuild shaders and pipelines even with an existing cache.

The Windows package includes the patched Vodka runtime. GitHub's automatic source archives are for developers and require a separate build.

**Free distribution only.** You may fork, modify and share the original SoberSRT code for free with credit to Ema10ber. Sales and paid bundles are prohibited under the [current license](LICENSE). See [third-party and earlier license terms](NOTICE.md).

## Core optimizations and fixes vs. stock Vodka

SoberSRT 1.1.0 ships with **Vodka 0.7.7 plus the [lowram2 patch](patches/lowram.patch)**. The patch changes two memory budgets. The launcher also changes the startup defaults and adds its own setup, monitoring and reporting tools.

### Runtime changes

| Component | Stock Vodka 0.7.7 | SoberSRT with adaptive RAM management enabled |
| --- | --- | --- |
| Decompression cache | Uses the configured memory budget. | Shrinks the budget under memory pressure and restores it gradually as memory becomes available. |
| Pipeline write queue | Sizes the queue using available Windows commit space. | Also checks available physical RAM. When both readings exist, the smaller one determines the limit. |

The decompression cache checks memory at most once per second while in use. It uses the lower of available physical RAM and remaining Windows commit space, which is the amount of additional memory Windows can commit.

| Available memory | Decompression cache behavior |
| --- | --- |
| Below 1 GiB | Set the budget to zero and evict cached entries as they become available. |
| 1 to under 2 GiB | Cap the budget at 25% of its configured maximum. |
| 2 to under 3 GiB | Hold the current budget to avoid repeated shrinking and growing. |
| 3 GiB or more | Restore up to 16 MiB per check until the original limit is reached. |

Trimming skips busy cache sections and retries them later. Data already in use stays valid. A smaller cache may require more decompression later. The pipeline write queue keeps Vodka's existing limits of 16–256 MiB and uses one eighth of the available memory within those bounds.

Clear **Adaptive RAM management** before launch to restore stock behavior for both memory budgets. Selective compilation has its own switch.

### Startup and graphics defaults

- **Selective pipeline compilation** is enabled by default in SoberSRT. Vodka still prepares critical pipelines before use. Deferred work can cause a brief stutter on first use.
- **Graphics profile** starts at 2560 × 1440 with DLSS Quality, Series X, a 30 FPS base cap and Frame Generation off. The launcher exposes Series S and optional 2×, 3× and 4× Frame Generation on supported hardware. Ray Reconstruction and automatic mod loading are disabled in this profile.
- DLSS, Frame Generation, selective compilation and the Warm Pipeline Manifest come from Vodka. SoberSRT configures these features through its launcher.

### SoberSRT launcher fixes and additions

- **First launch.** The Windows package checks its core files and downloads missing graphics dependencies. The startup helper explicitly loads the Windows PowerShell module path to fix setup failures when the file hashing command was unavailable.
- **Save and cache selection.** The launcher remembers separate folders, rejects identical or nested paths and warns when the selected save folder contains game assets. Existing profiles can be selected without moving them.
- **Interface.** Explicit UTF-8 handling fixes garbled characters. The English interface groups file paths and game settings separately and improves button contrast.
- **FPS counter.** The compiled PresentMon overlay replaces the earlier SoberSRT counter that waited for five-second log updates. It refreshes every 250 ms, follows the game monitor and lets clicks pass through.
- **Session reports.** Each run records the selected profile, process memory samples and frame-time summaries in a separate log folder.

With SoberSRT 1.0.0 on the 16 GB test PC, the player reported fewer freezes with adaptive RAM management enabled. No controlled comparison has isolated the patch's effect on FPS or loading times.

## Building from source

1. Clone or extract the project into a writable folder. Open Windows PowerShell 5.1 in the project root.
2. Run **.\scripts\Build.ps1**. You need 64-bit Windows and .NET Framework 4.8 with the system C# compiler. The script builds the overlay, tests the FPS calculation and loads the launcher interface.
3. Follow the [runtime setup guide](docs/SETUP.md) to prepare Vodka and its dependencies in **dist**.
4. Open **dist\Start-SoberSRT.cmd**, select the game executable and check your save and cache folders before launching.

## Game settings

- Choose Series X or Series S, a base frame cap of 20, 30, 40 or 60 FPS, and optional Frame Generation.
- The optional PresentMon overlay sits in the top-right corner of the screen and refreshes every 250 ms. It measures the rate of Present calls over roughly one second. With Frame Generation enabled, the reading can differ from both rendered and displayed FPS.
- Adaptive RAM management requires the [optional runtime patch](patches/lowram.patch). The stock runtime ignores the two extra memory settings.

## Pipeline caching and loading times

With SoberSRT 1.0.0 on the test PC, **loading times dropped noticeably after the cache filled up**. The pipeline compilation screen rarely appeared on subsequent launches.

Two features built into Vodka help explain this observation. Selective compilation defers some work until a pipeline is first needed. The Warm Pipeline Manifest helps Vodka identify and reuse compatible pipelines already on disk. A cold cache or a runtime update may require recompilation.

## Earlier performance observations (SoberSRT 1.0.0 only)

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
