# Hallow Toolkit roadmap

## Done

| Version | What it added |
|---|---|
| **3.2** | System check, app updates, game session |
| **3.3** | Privacy and quality-of-life tweaks, Share your setup |
| **3.4** | Display check, games on the RTX, performance switches |
| **3.5** | Quick fixes, driver backup and clean-up, tray alerts |
| **3.6** | Mic tab: fixes a quiet mic in games |
| **3.7** | Font Awesome icons, themes, Server tab, boot time, crash culprits |
| **3.8** | Apps tab: install apps in one go with winget |
| **3.9** | 103 apps with a reason for each, gamer-first groups, starter pack; cleaner tool buttons |
| **4.0** | Launcher cache cleaner, controller check, game priority boost, saved Wi-Fi passwords |
| **4.1** | Real toggle switches that show whether each setting is on |
| **4.2** | Game launch fixer, audio switcher, Windows Update control, Steam mover, lag test |
| **4.3** | Security check and before/after snapshot |
| **4.4** | Discord posts, phone dashboard, sleep/shutdown timer |
| **4.5** | Hallow Mixer card and mixer controls on the phone dashboard |
| **4.6** | Share your setup carries Hallow Mixer settings |
| **4.7** | Now playing on the phone dashboard |
| **4.8** | Discord posts: listening to and mic status (opt-in) |
| **4.9** | Switch Hallow Mixer profiles from the phone dashboard |
| **5.0** | New icon |
| **5.1** | Modern look: rounded nav, dark title bar, new icons |
| **5.2** | Game session modes for Hallow Hub |
| **5.3** | Start Hallow Hub games from the phone dashboard |
| **5.5** | Hallow tab: install, open and update every Hallow app; save backups hand over to Hallow Vault |
| **5.6** | Phone dashboard points to Hallow Remote; Discord posts for saved Hallow Clips clips (opt-in) |
| **5.7** | Check links: is every Hallow app running and linked, with one-click fixes; daily tray check |
| **5.8** | One Hallow accent colour for all the apps; crash reports kept on this PC, crashes in Check links |
| **5.9** | Pre-game check (Gaming tab and tray); scheduled clean-up with reports (opt-in) |
| **5.10** | Per-game rules: priority, CPU cores and power plan while a game runs |
| **5.11** | App updates with per-app Update and Ignore; startup impact |
| **5.12** | System info page; Minimal / Gamer / Privacy tweak presets; browser cache and history clean-up |
| **5.13** | Background restraint (ProBalance style) and IdleSaver, both opt-in |
| **5.14** | Gamer tools: mouse report rate, keyboard tester, dead pixel and motion tests, ping graph + route, Undo DNS, max refresh rate with revert, shader caches, Windows gaming settings, verify files |
| **5.15** | Game-ready check (Game Mode, HAGS, power plan, Game Bar vs Clips, busy apps, Discord, FSO) with fixes behind buttons; read-only driver check; drive health with space trends; Keys, Guard, Assist and the Shield extension on the Hallow tab and in Check links |
| **5.16** | Light and dark mode: Light / Dark / Same as Windows for every Hallow app (theme.json mode, live), the toolkit's own Look override, live recolouring, darkened accent for text |
| **5.17** | Light mode readability fixes: Mic number box switches live and paints in both looks, coloured list cells and accent-button icons follow the switch |
| **5.18** | Hallow Terminal: Windows Terminal fragment with Hallow Dark / Light schemes (accent, light / dark / Same as Windows) and Hallow PowerShell / Command Prompt profiles; fast prompt (git, VPN, game, slow / failed commands); the `hallow` command (status, vpn, torrents, gear, open, update) with Tab completion; Install / Update / Remove on the Hallow tab |
| **5.19** | A cleaner, calmer look: text tabs, quiet cards, one accent button per page, slim scroll bars, status bar |
| **5.20** | The Apps page shows the app catalogue again; Hallow's own wording on everyday screens (5.20.1) |
| **5.21** | Hallow Terminal polish: Hallow PowerShell (Admin) profile (elevate), accent tab colour, acrylic off by default (a switch), admin marker in PowerShell and Command Prompt; `hallow apps` (counts only), `hallow logs <app>`, `hallow nas`; Use in my PowerShell (one marked line in your own profile, after you say Yes; PowerShell 7 too); Remove profiles takes it all out |
| **5.22** | Every Hallow app on the Hallow tab (More Hallow apps: installed first, All / On this PC, Open / Install / Update / GitHub; update check asks only about installed ones); Check links for the whole family (gentle for apps you open when needed); Find a tool (Ctrl+F / Ctrl+K, goes there without running anything); Ctrl+1-9 and Ctrl+PageUp / PageDown for tabs; Hallow Shield in Firefox, Opera GX and Vivaldi; `hallow` knows every app; Shield card buttons no longer cut off |
| **5.23** | A new look (Graphite): neutral black or clean white, rounder corners, the 17 pages as icons in a slim bar on the left (hover for the name); buttons, cards, lists and fields rounded, a visible keyboard focus. Look only: settings, theme.json and the accent are written as before |

## Next

### Fixes from real use
- Whatever comes up with the new look, game sessions from Hub and the phone dashboard

### Gaps vs CCleaner / Revo / Process Lasso
What those tools (and Ninite / UniGetUI, WinUtil, HWiNFO) do that the toolkit didn't, as of 5.9:
- Per-game priority / CPU cores / power plan rules (Process Lasso) - **buildable**: 5.10
- Per-app update list with Ignore (UniGetUI) - **buildable**: 5.11 (the toolkit already lists winget updates and updates ticked apps)
- Startup impact rating (Task Manager / CCleaner) - **buildable**: 5.11, estimated from CPU time and boot-slowdown events
- System summary with RAM sticks, BIOS and drive health (HWiNFO summary) - **buildable**: 5.12
- Debloat / tweak presets (WinUtil) - **buildable**: 5.12, on top of the existing switches and Undo
- Browser cache / history / cookies cleaning (CCleaner) - **buildable**: 5.12 for cache and history; cookies left out on purpose (signs you out everywhere)
- ProBalance - automatically lowering background apps that hog the CPU (Process Lasso) - **buildable**: 5.13, opt-in background restraint; never games, audio/voice apps, Windows, Hallow apps or the app in front
- IdleSaver / power plan switch when you're away (Process Lasso) - **buildable**: 5.13, opt-in; never while a game runs or sound is playing
- Live sensors for every voltage, fan and per-core temperature (HWiNFO) - **not here**: needs a kernel driver; the toolkit shows GPU via nvidia-smi and CPU temp through LibreHardwareMonitor if you install it
- Raw SMART attributes for every drive (HWiNFO / CrystalDiskInfo) - **partly**: Windows only exposes health, wear, temperature and error counters (shown in 5.12; 5.15 rates them green / amber / red and adds free-space trends)
- Install tracing - log everything an installer changes so it can be undone exactly (Revo) - **not here**: needs file-system and registry monitoring while the installer runs; the toolkit's leftover scan covers most of it
- Registry cleaner (CCleaner) - **not building**: little real benefit and a real risk of breaking apps
- Driver updater for every device (CCleaner Pro) - **not here**: no safe public source; the toolkit uses Windows Update drivers and the board maker's (ASUS) list. 5.15 adds a read-only driver check (graphics, chipset, audio and network driver ages with the maker's page)
- Newest GPU driver version from NVIDIA / AMD / Intel (GeForce Experience style) - **later**: needs a lookup on the maker's site per card; the driver check judges by age for now
- Scoop / Chocolatey / pip / npm sources (UniGetUI) - **not building**: winget covers the apps people install; the others need their own package managers
- Windows ISO builder (WinUtil MicroWin) - **not here**: image servicing of a Windows ISO is a different tool

### Getting around
- Find a tool: one search box for every tool, setting, tab and Hallow app - **done in 5.22** (Ctrl+F / Ctrl+K; it only shows the tool, never runs it)
- Keyboard: Ctrl+1-9 and Ctrl+PageUp / PageDown switch tabs - **done in 5.22**

### Hallow Terminal
- `hallow apps` / `open` / `logs` for every Hallow app - **done in 5.22**
- A Hallow look for Windows Terminal from the Hallow tab - **done in 5.18** (fragment: schemes + profiles, prompt, `hallow` command)
- PowerShell 7 profile (the same prompt under pwsh) when PowerShell 7 is installed - **done in 5.21** (Use in my PowerShell adds the line to both profiles)
- An admin profile, accent tab colour, `hallow apps` / `logs` / `nas` - **done in 5.21**
- Setting Hallow PowerShell as Terminal's default profile from the toolkit - **not here**: a fragment can't change the default, and the toolkit doesn't edit Terminal's settings.json (Settings > Startup does it in two clicks)

### Hallow family
- Keys, Guard, Assist and the Shield browser extension on the Hallow tab and in Check links - **done in 5.15**
- Every other Hallow app (Browser, VPN, Files, Notes, Calculator, Printer, NAS ...) on the Hallow tab and in Check links - **done in 5.22**
- Firefox: find Hallow Shield (signed on addons.mozilla.org, or a temporary add-on while Firefox runs); Opera GX and Vivaldi - **done in 5.22**
- Per-app status lines for the newer apps on the Hallow tab (like Hub's cards: counts only) - **later**: each app's status.json fields first need writing down in one place
- Hallow Browser's built-in Shield shown on the Shield card - **later**: Browser doesn't say which Shield version it carries yet

### Later
- Drivers: fully automatic for MSI and Gigabyte boards, like ASUS today
- BIOS 2503 for this PC: on hold
