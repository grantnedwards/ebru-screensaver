<h1 align="center">Ebru</h1>

<p align="center"><b>Paint marbling on water, live on your screens.</b><br>
A Windows screensaver: a GPU fluid simulation on every monitor, with pigments that mix like real paint.</p>

<p align="center"><img src="images/hero.webp" width="100%" alt="Drops of pink, orange and blue paint landing on black water and swirling into marbled veins"></p>

## Install

```powershell
irm https://raw.githubusercontent.com/grantnedwards/ebru-screensaver/main/get-ebru.ps1 | iex
```

Paste it into PowerShell (a normal window, not admin) and approve the one admin prompt. Screen Saver Settings then opens with Ebru selected.

## Eight palettes

<img src="images/palettes.jpg" width="100%" alt="The eight palettes: jewel, tropic, sorbet, dusk, meadow, lagoon, ember and peacock">

Each screen starts on a palette of its own, then slowly drifts to new pigments.

## Up close

<img src="images/closeups.jpg" width="100%" alt="Close-ups of marbled spirals and veins at full resolution">

## Uninstall

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/grantnedwards/ebru-screensaver/main/get-ebru.ps1))) -Uninstall
```

<details>
<summary>What the installer changes</summary>

1. It downloads `Ebru.scr` from this repo's release and checks its SHA-256 against the one pinned in [get-ebru.ps1](get-ebru.ps1).
2. It copies it into `C:\Windows\System32`. That's the admin step, since Screen Saver Settings only lists screensavers there.
3. It makes Ebru your screensaver and keeps your current wait (10 minutes if none was set). To set the wait as well, run the uninstall command above with `-Minutes 5` instead of `-Uninstall`.

`Ebru.scr` isn't code-signed, so Windows Defender may scan it the first time it runs.
</details>

**Needs** Windows 10 or 11 (64-bit) and a Direct3D 11 GPU &nbsp;·&nbsp; **Size** 120 KB &nbsp;·&nbsp; **Runs at** your monitors' own refresh rate

Colours mix like real paint thanks to [Mixbox](https://github.com/scrtwpns/mixbox) by [Secret Weapons](https://scrtwpns.com/mixbox), used under [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/), so Ebru is free for non-commercial use.

<sub>AI was used in creating this project.</sub>
