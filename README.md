# SoberSRT

SoberSRT is a Windows x64 launcher for [Vodka](https://github.com/skuza-oss/vodka). It provides a 1440p DLSS Quality profile, separate save and cache folders, and an optional FPS counter.

This source preview includes the launcher, the FPS overlay and an optional RAM management patch. Supply your own game files, runtime and graphics libraries.

## Quick start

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

## Port Comparison

| Prestazioni | Vodka base (stima) | SoberSRT (osservati) |
|---|---:|---:|
| FPS senza FG | 22–30 | **30–40** |
| FPS con FG 2× | 44–60 | **50–60** |
| FPS in città senza FG | 20–28 | **28–38** |
| FPS in scene pesanti senza FG | 18–25 | **30–37** |
| Blocchi | Frequenti | **Meno frequenti con ottimizzazione attiva** |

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
