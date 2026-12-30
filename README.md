[![M1 OverClocking Lab for the M1 MacBook Air. Watch the 46-second demo.](Media/README/Menu-Bar.png)](https://youtu.be/VxQJFwM2Ark)

<p align="center">
  <strong><a href="https://github.com/Krrish2004/M1-OverClocking-Lab/releases/latest/download/M1-OverClocking-Lab.dmg">Download the DMG</a></strong>
  &nbsp; · &nbsp; <a href="https://github.com/Krrish2004/M1-OverClocking-Lab/releases/download/v0.1.0/M1-OverClocking-Lab.pkg">Download the PKG</a>
  &nbsp; · &nbsp; <a href="#watch-the-demo">Watch the demo</a>
  &nbsp; · &nbsp; <a href="Media/Screenshots">All screenshots</a>
  &nbsp; · &nbsp; <a href="#build-and-test">Build from source</a>
</p>

# M1 OverClocking Lab

**How fast does your M1 MacBook Air cool down after a build?** Watch CPU, GPU and battery temperatures in the macOS menu bar. Open the dial for live clock speeds, GPU power draw and 60 seconds of temperature history.

[▶ Watch the 46-second demo on YouTube](https://youtu.be/VxQJFwM2Ark) · [Try the cooldown calculator in your browser](https://verace-pvt-ltd.github.io/research-notes/m1-air.html#cooldown)

Monitoring works without changing power settings. The experimental controls can request a GPU power limit. **Above-stock speeds remain unverified.**

If the monitor helps you understand your Mac, **star this repository** to find it again.

[Latest release](https://github.com/Krrish2004/M1-OverClocking-Lab/releases/latest) · [DMG checksum](Releases/SHA256SUMS) · [PKG checksum](https://github.com/Krrish2004/M1-OverClocking-Lab/releases/download/v0.1.0/M1-OverClocking-Lab.pkg.sha256) · [Apache 2.0](LICENSE)

## Watch the demo

[Download MP4 · 1080p](https://raw.githubusercontent.com/Krrish2004/M1-OverClocking-Lab/main/Media/M1-OverClocking-Lab.mp4) · [View the recording on GitHub](Media/M1-OverClocking-Lab.mp4)

The demo uses automated navigation and live measurements. The profile shots preview the controls. The GPU-only sequence shows a real **10 W** limit and restoration to **19.74 W**. Optimize found no new settings to apply. The installer wait is shortened.

## Compare two workloads

1. Leave power settings at their defaults. Choose one sensor, such as CPU temperature.
2. Run a familiar task. Record the temperature when it ends and 30 seconds later using [History](Media/Screenshots/06-History.png).
3. Repeat under similar conditions. [Compare the two temperature drops](https://verace-pvt-ltd.github.io/research-notes/m1-air.html#cooldown) alongside how long each task took.

## Get started

1. Open the [disk image](https://github.com/Krrish2004/M1-OverClocking-Lab/releases/latest/download/M1-OverClocking-Lab.dmg) and drag **M1 OverClocking Lab** into **Applications**. Eject the disk and launch the installed app.
2. Click the **M1 dial** in the menu bar. Choose **Open App** for the dashboard or select a profile to review its settings.
3. Choose **Quit to Menu Bar** to hide the dashboard and Dock icon. Monitoring continues. Active power controls, tests and installer tasks keep running.

The optional macOS installer is unsigned and unnotarized. It installs the app into `/Applications` without running Optimize. Choose **Quit Completely** before upgrading. Use either the PKG or the DMG to avoid duplicate copies.

The app is ad-hoc signed and unnotarized. It uses private macOS interfaces and has been tested on the M1 MacBook Air. Compatibility with other Macs and macOS releases is unverified.

| Menu bar action | What happens |
| --- | --- |
| **Open App** | Returns to the dashboard in the same session. |
| **Quit to Menu Bar** · ⌘Q | Keeps the dial available. Closing the window with ⌘W also leaves monitoring active. |
| **Restore Power Settings** | Requests the original GPU limit and package budget while a session is active. |
| **Quit Completely** · ⌥⌘Q | Stops monitoring and requests restoration. To verify the result first, choose **Restore now** in the dashboard and check the live values. |

Allow macOS notifications to receive profile status updates while the app runs. Thermal cutoffs remain active in the background.

<details>
<summary><strong>Get the installer from GitHub Packages</strong></summary>

The [public package](https://github.com/users/Krrish2004/packages/container/package/m1-overclocking-lab) contains the same macOS installer and SHA-256 checksum as the release. It is an OCI artifact. Use [ORAS](https://oras.land/) in an empty folder to download and verify it.

```sh
oras pull ghcr.io/krrish2004/m1-overclocking-lab:0.1.0
shasum -a 256 -c M1-OverClocking-Lab.pkg.sha256
```

Open `M1-OverClocking-Lab.pkg` in Finder to install. The `latest` tag also points to the current release.

</details>

## Power profiles

Select a profile, review all four controls, then choose **Apply settings**. Eco and Power require administrator approval. Choose **Restore now** before switching an active profile.

| Profile | P-core target | E-core target | GPU limit | Package ceiling |
| --- | ---: | ---: | ---: | ---: |
| [<img src="Art/EcoBadge.png" width="36" alt=""> **Eco**](Media/Screenshots/03-Eco.png) | 1,956 MHz | 1,332 MHz | 6 W | 6 W |
| [<img src="Art/PowerBadge.png" width="36" alt=""> **Power**](Media/Screenshots/02-Power.png) | 3,204 MHz | 2,064 MHz | 19 W | 12 W |
| [<img src="Art/CustomBadge.png" width="36" alt=""> **Custom**](Media/Screenshots/03b-Custom.png) | Your target | Your target | Your limit | Your ceiling |

**Save custom** stores one profile on this Mac. **Update custom** replaces it after confirmation. Saving leaves the current power settings unchanged and does not enable automatic application at login.

CPU targets share an adaptive package budget. Actual speeds can differ from the targets. Independent E-core locking, above-stock clock speeds and battery savings remain unverified.

## Screenshots

| [Dashboard](Media/Screenshots/01-Dashboard.png) | [Menu bar gauge](Media/Screenshots/03c-Menu-Bar.png) |
| --- | --- |
| [![Live clocks and temperatures](Media/Screenshots/01-Dashboard.png)](Media/Screenshots/01-Dashboard.png) | [![Gauge with Open App and Quit to Menu Bar](Media/Screenshots/03c-Menu-Bar.png)](Media/Screenshots/03c-Menu-Bar.png) |
| [Stress test](Media/Screenshots/05-Stress-Test.png) | [Temperature history](Media/Screenshots/06-History.png) |
| [![CPU and GPU test controls](Media/Screenshots/05-Stress-Test.png)](Media/Screenshots/05-Stress-Test.png) | [![Expanded 60-second temperature graph](Media/Screenshots/06-History.png)](Media/Screenshots/06-History.png) |

## Before using Optimize

**Optimize** immediately downloads and runs the [pinned MacM1-Upgrade installer](https://github.com/Krrish2004/MacM1-Upgrade/blob/eff6a60603b721b5faf2375a1cdd2b1cb9608615/install.sh). Review it before clicking. It can change Dock preferences and restart the Dock. **Restore now** and **Quit Completely** do not undo installer changes.

[View the installer console](Media/Screenshots/07-Optimize.png) · [View the GPU limit in use](Media/Screenshots/04-GPU-Cap.png)

## Build and test

On an Apple Silicon Mac with Xcode Command Line Tools installed, run these commands from the project root.

```sh
./build.sh
./Tests/run.sh
```

The build creates an ad-hoc signed app without installing or launching it. Tests cover profile selection, custom profile persistence and installer success, failure and cancellation using local scripts.

Launch the build with

```sh
open ".build.noindex/M1 OverClocking Lab.app"
```

<details>
<summary><strong>Project layout</strong></summary>

| Directory | Contents |
| --- | --- |
| Sources/App | SwiftUI dashboard, menu bar gauge, notifications and optimizer |
| Sources/Hardware | Objective-C sensor and power interfaces |
| Sources/Workers | CPU and Metal workloads and the power control helper |
| Resources | Optimizer launcher and Three.js license |
| Art | 3D sources, prebuilt artwork, app icon and DMG assets |
| Tests | Offline optimizer and profile checks |
| Media | Product demo, animated tour and screenshots |
| Releases | macOS disk image |

The app builds from the included artwork. Node, Python and modeling tools are only needed to regenerate assets.

</details>


## License

M1 OverClocking Lab is licensed under the [Apache License 2.0](LICENSE). See [NOTICE](NOTICE) for attribution. The bundled Three.js code retains its [MIT license](Resources/Three-LICENSE.txt).
