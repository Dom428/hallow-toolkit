HALLOW TOOLKIT - one-click PC tune-up, gaming and clean-up tools for Windows 10/11

HOW TO INSTALL
1. Right-click the zip > Properties > tick "Unblock" > OK  (stops Windows blocking the scripts)
2. Right-click the zip > Extract All
3. Open the extracted folder and double-click INSTALL.bat
4. Open "Hallow Toolkit" from your Desktop or Start menu and click Yes on the admin prompt

If Windows shows "Windows protected your PC", click "More info" > "Run anyway".
It's plain PowerShell - you can open any .ps1 file in Notepad to see exactly what it does.

WHAT'S NEW IN 5.23
- A new look: neutral black or clean white, rounder corners, the pages as icons in a slim bar on
  the left (hover for the name). All 17 pages show at once, so nothing hides behind a More menu.
  Find (Ctrl+F) is at the top right of the page. Your theme, accent and light / dark choice stay
  as they were, and every tool works as before.

WHAT'S NEW IN 5.22
- Every Hallow app on the Hallow tab. Under the nine big cards, "More Hallow apps" lists the
  rest of the family - Browser, VPN, Torrents, Tasks, Email, Messages, Files, Find, Capture,
  Display, Net, Gear, Switch, Clock, Notes, Paint, Photos, Fonts, Calculator, Printer, Updates,
  Uninstall, Doctor, Financials, Home and NAS - the ones on this PC first, with Open, Install
  (for you only, no admin, checksum checked), Update when a newer one is out, and GitHub.
  All / On this PC switches the list. The update check only asks about the ones you have.
- Check links covers them too. Apps you open when you need them (Files, Notes, Paint ...) are
  never called "not running" or nagged to start with Windows; a crash this week still shows.
- Find a tool: press Ctrl+F (or Ctrl+K, or the magnifier at the top right) and type - every
  tool, setting, tab and Hallow app is found as you type. Enter takes you there and rings it in
  your accent for a moment; it never runs anything by itself. Ctrl+1 to Ctrl+9 jump to a tab,
  Ctrl+PageDown / Ctrl+PageUp go to the next / previous one.
- Hallow Shield is found in Firefox (signed from addons.mozilla.org, or a temporary add-on -
  Check links says when that one will be gone after a restart), Opera GX and Vivaldi too.
- Hallow Terminal: hallow apps, hallow open and hallow logs know every Hallow app (Tab
  completes them). Click Update on the Hallow tab's Hallow Terminal section to get it.
- The Hallow Shield card's buttons are no longer cut off.

WHAT'S NEW IN 5.21
- Hallow Terminal polish. A third profile, "Hallow PowerShell (Admin)", starts elevated
  (Windows asks first), and an elevated PowerShell or Command Prompt shows a red "admin" in
  its prompt. Every Hallow tab is in your accent; acrylic is off unless you turn on the new
  Acrylic switch (dark look only).
- New commands: hallow apps (every Hallow app at a glance from its status file - running or
  not, version and counts only, nothing private), hallow logs <app> (opens its log folder;
  hallow logs toolkit for the toolkit's) and hallow nas (opens Hallow NAS when it's
  installed). Tab completes them.
- Use in my PowerShell (Hallow tab): adds ONE marked line at the end of your own PowerShell
  profile (and PowerShell 7's, if you have it) so your normal PowerShell windows get the Hallow
  prompt too. It asks first and keeps a copy of the file in the toolkit's backups folder;
  click it again to take the line out - the rest of the file stays exactly as it was.
- Remove profiles takes out everything Hallow Terminal added, that line included. Your
  Windows Terminal settings.json is still never changed.
WHAT'S NEW IN 5.20
- Fixes the Apps page showing the programs running now instead of the app catalogue, and Gaming's
  'apps to close' list and close-ticked-apps reading the wrong list once the Apps page had loaded.
  The same mix-up between the Drivers page's driver updates and the Windows Update history list
  is fixed too.

WHAT'S NEW IN 5.19
- A cleaner, calmer look matching Hallow Hub 2.28: the pages are text tabs along the top (the
  ones that don't fit a narrow window are under MORE), quiet cards without outlines, small grey
  section labels, one accent button per page, slim scroll bars, and a slim status bar at the
  bottom that shows what is running in the background and whether the toolkit has admin.
  Light and dark both. Every tool, tweak and setting does exactly what it did before.

WHAT'S NEW IN 5.18
- Hallow Terminal: your own PowerShell and Command Prompt in the Hallow look. Hallow tab >
  Hallow Terminal > Install adds "Hallow PowerShell" and "Hallow Command Prompt" to Windows
  Terminal, with Hallow Dark / Hallow Light colour schemes in your Hallow accent (light / dark
  follows the Hallow switch, Same as Windows included), the Hallow icon and Cascadia Mono. It uses
  Windows Terminal's fragment folder, so your Terminal settings and PowerShell profile are never
  changed. Make it the default in Terminal: Settings (Ctrl+,) > Startup > Default profile.
- The prompt shows the folder, git branch (a dot when there are changes), Hallow VPN, the game
  you're playing, how long a slow command took and when one failed - in about 4 ms.
- The hallow command: hallow status, hallow vpn on / off / status, hallow torrents pause /
  resume, hallow gear (batteries), hallow open <app>, hallow update, hallow help. Tab completes.
- Update follows a new accent or light / dark; Remove deletes only the Hallow Terminal files.

WHAT'S NEW IN 5.17
- Light mode readability fixes. The Mic page's level number box switches between light
  and dark straight away and no longer shows a red frame; amber / red list cells (mic
  level, Exclusive, Muted) take their readable light colours when you switch; icons and
  text on filled accent buttons stay readable after switching; session charts use the
  current look.

WHAT'S NEW IN 5.16
- Light and dark mode. Hallow tab, next to the Hallow accent: Light / Dark / Same as Windows. It is
  saved in the shared theme.json, so every Hallow app switches straight away (no restart), unless
  that app's own Settings > Look is set to Light or Dark. Same as Windows follows Windows' app
  colour setting live (the toolkit only reads it, it never changes it).
- Tools > Theme > Look: Follow Hallow (default), Light or Dark for the toolkit itself - applied
  straight away. In light mode the accent is darkened for text so it stays readable; filled
  buttons keep your real accent. The title bar and scrollbars follow too.
- Changing the Hallow accent now keeps everything else in theme.json.

WHAT'S NEW IN 5.15
- Gaming > Game-ready check (was Pre-game check, also in the tray menu): besides restarts, RAM,
  drive space, GPU / CPU, hogs, NVIDIA driver age and your Hallow apps, it now looks at Game Mode,
  GPU scheduling (HAGS), the power plan, Xbox Game Bar captures (background recording costs FPS and
  fights Hallow Clips for the video encoder), apps already using the CPU or GPU (a game that is
  running is left out), Discord's hardware acceleration and full-screen optimizations. Read-only:
  a setting changes only when you click its fix (Turn on Game Mode, Turn off Game Bar captures,
  Use Balanced) and say yes. GPU scheduling and Discord get a link / the steps instead.
- Health > Driver check: graphics, chipset, audio and network drivers with version, date and age,
  and a button to the maker's driver page (NVIDIA, AMD, Intel or your board maker). Nothing is
  downloaded - the Drivers tab and Windows Update still do that.
- Health > Drive health: each drive's health, wear, temperature (and hottest seen), hours and
  uncorrected errors, plus how fast each drive is filling up and roughly when it would be full.
  The toolkit keeps one free-space reading per drive per day (disk-history.json, free space only).
- Hallow tab: cards and Check links for Hallow Keys, Hallow Guard (its safety score) and Hallow
  Assist (warns if someone is connected or unattended access is on - never any codes), and Hallow
  Shield, the browser extension: found in Chrome, Edge, Brave or Opera (read-only), with buttons to
  its install steps and newest release. The toolkit never installs browser extensions itself.

WHAT'S NEW IN 5.14
- Tools > Mouse report rate: move the mouse inside the window and see its polling rate (125 to
  8000 Hz), reports per second and the best steady reading. Reads raw mouse input only while that
  window is in front; nothing is saved.
- Tools > Keyboard tester: every key lights up when it registers (left and right Shift/Ctrl/Alt,
  numpad Enter too) and shows how many keys it takes at once - hold W, A, S, D, Shift and Space to
  check for ghosting.
- Tools > Dead pixel test: full-screen red, green, blue, white, black, grey... on the screen the
  toolkit is on. Click or Space for the next colour, Esc to exit.
- Tools > Motion & frame-skip test: moving blocks at three speeds plus a frame-skip row, and a live
  "frames shown vs refresh rate" check that catches a screen running slower than it should.
  Esc to exit.
- Network > Ping graph & route: a live ping graph (loss, jitter, min/avg/max) to your router,
  Cloudflare, Google, any address you type, or the game server Hallow Overlay reports (when its
  "Hide the server's IP" is off). Route shows every hop on the way, so you can see where lag starts.
  One small ping a second - fine to leave open while you play.
- Network > Undo DNS change: puts the DNS back to what you had before the toolkit changed it
  (Use Cloudflare DNS, Use fastest DNS or Reset DNS).
- Gaming > Display refresh rate: every screen's resolution and refresh rate next to the fastest it
  can do. Use max refresh rate switches the selected screen and asks "Keep these settings?" - if you
  don't click Keep within 15 seconds (or the screen goes blank), it goes back by itself.
- Gaming > Shader caches: NVIDIA, AMD, Intel and DirectX shader caches plus Steam's per-game
  shader folders, with sizes. Clear ticked caches only while no game runs; drivers and games
  rebuild them by themselves (the first match afterwards can load a little slower).
- Gaming > Windows gaming settings: Game Mode, GPU scheduling, windowed-game optimizations,
  variable refresh rate, Game Bar background recording, mouse acceleration, power plan and more,
  with a tip for each and a button to the right Settings page. Read-only - nothing is changed.
- Games > Verify files: Steam checks and repairs the selected game in one click; for Epic, EA,
  Ubisoft, Battle.net, Riot and Xbox it opens the launcher and says exactly where to click.

WHAT'S NEW IN 5.13
- Gaming > Background restraint (like Process Lasso's ProBalance, off until you turn it on): when
  a background app keeps using more than 15% of the CPU while a game runs (or at any time, if you
  pick Always), the tray app lowers it to Below normal priority and puts it back to Normal when it
  calms down or the game ends. It never touches games, audio and voice apps (Discord, Voicemeeter,
  Equalizer APO, Hallow Mixer...), Windows, Hallow apps, the app in front or anything running as
  admin. Add your own never-touch apps; a small log shows what it lowered and when.
- Gaming > IdleSaver (off until you turn it on): after 5-60 minutes without mouse or keyboard, the
  tray app switches to the power plan you pick and back the moment you return. Never while a game
  or game session runs, or while sound has played in the last 5 minutes. No admin needed.

WHAT'S NEW IN 5.12
- New System tab: CPU, graphics (memory, driver, screen), every RAM stick with its speed, the
  motherboard and BIOS, Windows build, and each drive's health (temperature, wear and errors when
  the toolkit runs as admin). Copy all puts it on the clipboard.
- Tweaks > Minimal / Gamer / Privacy presets: they switch on a set of the switches on the page so
  you can see exactly what changes - nothing happens until you click Apply changes, and Undo all
  puts every switch back to the Windows default.
- Tweaks > Browser clean-up: cache and/or history for Chrome, Edge, Brave, Vivaldi, Opera and
  Firefox (cache only), with a Preview. Open browsers are skipped; cookies, passwords and
  bookmarks are never touched.

WHAT'S NEW IN 5.11
- Tune-up > App updates (like UniGetUI): Update this app updates just the one you clicked, and
  Ignore hides an update you don't want (Show ignored brings it back). Nothing updates until you
  click. Ignored updates don't count in the pre-game check either.
- Tweaks > Startup apps: an Impact column (High / Medium / Low), worst first. It's an estimate
  from the RAM and CPU each app uses and Windows' own "slowed down startup" events; hover for why.

WHAT'S NEW IN 5.10
- Gaming > Per-game rules (like Process Lasso): pick a game and set its priority, which CPU cores
  it uses (all, first half - the 3D V-Cache cores on most X3D chips -, second half, or all but the
  first core) and a power plan. The tray app applies the rule when the game starts, also to
  anything the game starts later, and puts your power plan back when it closes.

WHAT'S NEW IN 5.9
- Gaming > Pre-game check (also in the tray menu): a quick read-only look before you play -
  Windows updates waiting for a restart, app updates (winget), RAM, free space on your game
  drives, CPU / GPU load and temperature, background apps that get in the way, how old your NVIDIA
  driver is, and whether Hallow Overlay and Clips are running. Each problem has a fix button.
- Tune-up > Scheduled clean-up (off until you turn it on): weekly or monthly at the time you pick,
  with the Quick Clean-up items you tick. If the PC is off then, it runs next time it's on. The
  tray shows what it freed, and the reports are listed under it. Preview shows what it would free
  without deleting anything.

WHAT'S NEW IN 5.8
- Hallow tab > Hallow accent: pick one accent colour for all the Hallow apps (8 colours or your
  own). Apps with "Use the Hallow accent" on switch to it straight away. To use it in the toolkit
  too, pick Tools > Theme > Hallow accent (your current theme stays until you do).
- Crash reports: if the toolkit or its tray app runs into an error nothing else caught, a report
  goes to the crashes folder next to the toolkit (no settings, keys or links in it; newest 20
  kept; nothing is sent anywhere). The next start tells you, with Show details and Open folder.
- Check links: amber "Crashed <when>" with Show for any Hallow app (or the toolkit) that crashed
  in the last 7 days. Older app versions that don't report crashes are simply skipped.

WHAT'S NEW IN 5.7
- Hallow tab > Check links: one green, amber or red line per check for each Hallow app - running,
  answering the other apps (and running the version that's installed), status file fresh, starts
  with Windows, Hallow Mixer's API answers, Overlay can read FPS and the game server, Hub hosts the
  one Hallow icon. One-click fixes where safe: Start it, Turn on Start with Windows (the app's own
  setting), Open settings. Older app versions show amber, never red. No keys or links are shown.
- The tray app runs the same check quietly once a day and pops up only when something is red
  (only if Tray alerts on the Server tab are on).

WHAT'S NEW IN 5.6
- Phone dashboard: when Hallow Remote is installed, a card at the top points to it - Remote is the
  main phone app now (mixer, Hub games with covers, game session, PC stats). The dashboard keeps
  working as before.
- Server tab > Discord posts > Saved clips (off until you turn it on): when Hallow Clips saves a
  clip, the tray app posts it to your channel - the video itself if it's under Discord's 10 MB
  limit, otherwise "<game> - saved a clip". Older clips are never posted, and the webhook link
  stays on this PC.

WHAT'S NEW IN 5.5
- New Hallow tab: a card for each Hallow app (Mixer, Hub, Vault, Overlay, Remote, Clips) that
  shows whether it's installed and running and whether a newer version is out. Open, Install and
  Update get the newest release from GitHub (checksum checked) and install it for you only - no
  admin. Updates are checked at most every 4 hours. The Hallow Mixer card moved here from Server.
- Games > Game save backup: when Hallow Vault is installed it handles your saves - Back up saves
  now offers to open Vault instead and the weekly toolkit backup skips itself. Your older toolkit
  backups are kept.

WHAT'S NEW IN 5.3
- Phone dashboard: a Games section with your recent Hallow Hub games and a Play button for each
  (needs Hallow Hub 1.9 running; games start through Hub, so your Mixer preset and game session apply).

WHAT'S NEW IN 5.2
- Works with Hallow Hub (new app): Hub can turn your game session on when a game starts and off
  when it closes, so Boost apps and High performance power follow your games by themselves.

WHAT'S NEW IN 5.1
- A modern look: rounded tool cards with a soft outline, a rounded highlight with an accent bar
  on the open page in the sidebar, the logo next to the name, and a dark window title bar.

WHAT'S NEW IN 5.0
- A new icon: an orange gear with a tune-up bolt, instead of the plain H. Shortcuts may show
  the old one for a little while until Windows refreshes its icon cache.

WHAT'S NEW IN 4.9
- Phone dashboard: switch Hallow Mixer profiles (needs Hallow Mixer 3.9 with two or more profiles).

WHAT'S NEW IN 4.8
- Server tab > Discord posts: two new switches, both off until you turn them on (needs Hallow
  Mixer 2.7 running). Listening to: posts songs from apps in the mixer's Music channel after 30 s
  of playing (skipped songs and browser videos are never posted). Mic status: posts "Mic muted" /
  "Mic back on" when a change lasts 10 seconds.

WHAT'S NEW IN 4.7
- Phone dashboard: see what's playing on your PC (song or video) with Previous, Play/Pause and
  Next buttons - needs Hallow Mixer 2.5 running.

WHAT'S NEW IN 4.6
- Share your setup now carries your Hallow Mixer settings too: presets, which app goes in which
  channel, ducking, mic mode and your headset and mic EQ. Importing puts the EQ on your own
  headset and mic. Devices, OBS details and saved game levels are never included.

WHAT'S NEW IN 4.5
- Server tab > Hallow Mixer: install (newest release from GitHub, checksum checked) or open
  Hallow Mixer, the free per-app volume mixer - game, chat, music and media on their own faders.
- Phone dashboard: if Hallow Mixer is running, change each channel's level, mute, the mic and
  presets from your phone. The mixer only listens on this PC, behind its own key.

WHAT'S NEW IN 4.4
- Server tab > Discord posts: connect a channel (webhook link) and the tray app posts your game
  sessions and server alerts there. The link stays on your PC and is never shared with your setup.
- Server tab > Phone dashboard: temps, load, what you're playing, servers and drives on your
  phone - read-only, only over Tailscale, behind a private link. The tray app serves it.
- Tray menu > Sleep / shut down timer: 30 min to 3 hours, a warning a minute before, cancel any
  time - and if you're still in a game it waits 15 more minutes.

WHAT'S NEW IN 4.3
- Health tab > Security check (read-only): antivirus on and up to date, firewall, User Account
  Control, old SMB1 file sharing, Remote Desktop, startup programs that are unsigned or run from
  temp folders, programs open to your network, and browser extensions that can read every site.
  Double-click a row to open the right setting. Plus Quick virus scan and Update virus definitions.
- Tools tab > Before / after snapshot: save a list of your apps, startup items, services, scheduled
  tasks and browser extensions, then compare later to see exactly what an installer added.

WHAT'S NEW IN 4.2
- Gaming tab > Game won't launch?: checks for missing runtimes (Visual C++, DirectX, .NET,
  WebView2), switched-off anti-cheat (Easy Anti-Cheat, BattlEye, Vanguard, FACEIT), Windows
  Security's Controlled folder access blocking saves, a pending restart and full drives.
  Fix problems installs or turns back on what's missing.
- Mic tab > Audio switcher: save two setups (e.g. speakers + webcam mic, headset + headset mic) and
  flip between them in one click, from the tray menu, or with Ctrl+Alt+Home.
- Tune-up tab > Windows Update control: pause updates for 7 days, stop Windows replacing your
  drivers, and see update history - what failed and what the error means.
- Games tab > Move Steam games: move games (and their workshop mods) between drives in one go.
- Network tab > Lag under load test: does your ping jump when someone streams or downloads?
  Graded A+ to F, with the fix if it does.
- Clips & screenshots now also finds OBS recordings.

WHAT'S NEW IN 4.1
- Real toggle switches: green = on, grey = off. Every on/off button (weekly clean-up, weekly save
  backup, tray app with Windows, auto update check, server alerts, keep my mic level) shows one,
  and it flips the moment you click.
- Tweaks tab: the tick boxes are now toggle switches showing what's set on this PC right now. A
  switch you've flipped but not applied yet gets a yellow ring and "not applied".
- Tray menu: Game session says when it's ON.

WHAT'S NEW IN 4.0
- Storage tab > Game launcher caches: Steam, Epic, Battle.net, EA, Ubisoft, Riot, GOG, Discord
  and Medal keep web and download caches that grow to GBs. Clear them in one click - games,
  saves, settings and logins are never touched, and open launchers are skipped.
- Gaming tab > Controller check: live buttons, sticks and triggers for Xbox-style controllers,
  stick drift measured at rest, and battery level.
- Tray app: Game priority boost - your game runs at High CPU priority (turn it off in the tray menu).
- Network tab > Saved Wi-Fi passwords: see and copy the password of any network this PC has
  joined. Shown only in that window, never written to the log.
- Fixes: the Mic tab's live meter jumped between empty and full instead of following your voice;
  Monitor CPU/network bars and recorded game-session CPU were rounded to whole numbers.

WHAT'S NEW IN 3.9.1
- Cleaner buttons: the icon sits in its own column with a gap, the title is bold and the
  description is smaller and dimmer underneath.

WHAT'S NEW IN 3.9
- Apps tab: 103 apps (was 65), each with a one-line reason to get it, in gamer-first groups:
  game launchers, game tools, game runtimes, chat & voice, recording & streaming, browsers,
  music & video, images & 3D, everyday tools, remote help, security & privacy, developer.
- New: Rockstar, itch.io, Prism Launcher, CurseForge, Heroic; HWiNFO, CPU-Z, GPU-Z,
  CrystalDiskInfo/Mark, DDU, NVCleanstall, RivaTuner, Moonlight, Parsec; XNA, PhysX, Java 8,
  .NET 9; Mumble; Streamlabs, Medal, Voicemeeter, EarTrumpet; MPC-HC, Plex, Jellyfin, Kodi;
  Flow Launcher, Revo, Obsidian, Ventoy, Google Drive, Dropbox; Proton VPN, Mullvad, WARP, WireGuard.
- Tick starter pack: Steam, Discord, 7-Zip, VLC and the game runtimes that stop most
  "missing .dll" errors - one click for a fresh PC.

WHAT'S NEW IN 3.8
- New Apps tab - like Ninite, built in: tick the apps you want (browsers, game launchers, Discord,
  OBS, 7-Zip, game runtimes and more) and install them all silently in one go, from each maker's
  official installer. See what's already installed or has an update.
- Search every app in winget and install from the results.
- My apps: save your usual set and tick it all again on a new PC in one click. It goes along with
  Share your setup.
- Open on Ninite: opens ninite.com with the same apps ticked, if you prefer Ninite.

WHAT'S NEW IN 3.7
- New look: Font Awesome icons on every tab, button and section (and in the tray menu).
- Themes: Tools tab > Theme. Pick an accent colour (orange, purple, blue, green, red, pink) and a
  background (Hallow dark, Graphite, Navy, OLED black). Your pick is saved and kept across updates.
- New Server tab: is Radarr, Sonarr, Jellyfin, Plex, qBittorrent, Tailscale... running and answering?
  Add your own servers or websites to watch, see free space on every drive, open or restart apps.
- The tray app checks your servers every 5 minutes and pops up if something goes down (and when
  it's back), or a drive is nearly full. Turn it off on the Server tab.
- Health tab > Boot time: how long Windows takes to start, whether it's getting slower, and which
  apps, drivers or services slow it down.
- Crash detective now says which part crashed each game or app (graphics driver, overlay,
  anti-cheat, the game itself...) and what to do about it, plus which programs froze.

Icons: Font Awesome Free (fontawesome.com) - font under SIL OFL 1.1, icons under CC BY 4.0.
See FontAwesome-LICENSE.txt in the toolkit folder.

WHAT'S NEW IN 3.6
- New Mic tab: quiet in games but fine in Discord? One click sets your mic level, makes it the
  default for games AND calls, stops apps locking it, and stops Windows lowering sounds on calls.
- Works with virtual mics like SteelSeries Sonar: keeps Sonar as your default and fixes the real
  mic behind it.
- Pick your own level per mic (e.g. 65% for a mic on a stand), a live meter showing what games
  hear, and a warning when Discord's auto-adjust keeps lowering your mic.
- Tray app can keep your mic at your level (Mic tab > Keep my mic level).
- Fixed the Tools tab "Fixes" header missing (and a startup error).

WHAT'S NEW IN 3.5
- Tools tab > Quick fixes: audio, Bluetooth, Start search, Microsoft Store, icons & thumbnails,
  clock sync and Windows Update reset.
- Drivers tab: back up all drivers, and remove old driver versions Windows keeps around (often GBs).
- Tray app: warns if your GPU runs hot while gaming, and tells you when a toolkit update is out.
- After an auto-update the toolkit shows what's new.

WHAT'S NEW IN 3.4
- System check now checks every monitor: plugged into the graphics card (not the motherboard)
  and running at its fastest refresh rate.
- Gaming tab: pin your games to the graphics card, a PBO + Curve Optimizer BIOS guide for Ryzen,
  and the NVIDIA shader cache size tip.
- Tweaks > Performance: optimizations for windowed games, and stop uploading Windows updates to
  other PCs.

WHAT'S NEW IN 3.3 (3.3.1: fixes Tweaks switches that change a single setting - they now apply and show correctly)
- Tweaks tab: location, online speech and typing personalization off; clipboard history; seconds
  on the clock; taskbar clean-up (Task View, search icon, Start on the left, Widgets); Edge stops
  running in the background; Fast Startup off; Hibernation off.
- Tweaks tab: see which apps used your camera, mic or location and when; Privacy clean wipes
  recent files, jump lists, Explorer history and clipboard history.
- Tools tab: export your setup to a file and import a friend's.

WHAT'S NEW IN 3.2
- Health tab > System check: BIOS, EXPO, Resizable BAR, Secure Boot, TPM, temps, drives and
  hardware errors in one colour-coded list. Runs by itself after a BIOS update.
- Tune-up tab > App updates: see which apps are out of date, tick them, update silently.
- Gaming tab > Game session: one click closes your Boost apps, switches to High performance and
  pauses Windows Update; End puts it all back. Also in the tray menu.

WHAT'S NEW IN 3.1
- Drivers tab: newest motherboard drivers + BIOS straight from the maker (ASUS fully automatic;
  MSI/Gigabyte/ASRock open the support page), plus Windows Update drivers for any brand.
- Auto update: the toolkit checks for a new version when it opens and asks before updating.

WHAT'S NEW IN 3.0
- Tweaks tab: privacy, quality-of-life and gaming switches with Undo all; debloat; startup manager;
  background services helper.
- Dev tab: port killer, dev cache cleaner, git status of all your projects.
- Game session recording with a chart, game save backup (with weekly auto-backup), old clips finder.
- Game server ping, DNS speed test, benchmark with history, sleep & wake doctor, Disk map.
- Opens about a second faster. First shareable zip with INSTALL.bat.

WHAT'S NEW IN 2.0
- Health tab: crash detective, memory test, drive health, driver age check.
- Games tab: every installed game with size, store and last played.
- Uninstall tab (like Revo): uninstall, then sweep up leftovers - files to the Recycle Bin,
  registry backed up first.
- Tray app: Auto Game Boost and the Ctrl+Alt+End panic key.
- Speed test, apps using the internet, Downloads/project/duplicate cleaners, CPU temperature.

VERSION 1.0
- The first Hallow Toolkit: Tune-up, Monitor, Gaming, Network, Storage and Tools tabs - Quick
  Clean-up, health report, app updates, weekly auto clean-up, live monitor, ping test, biggest
  folders and more.

TIPS
- Start with the Tune-up page > Health report. It only reads, changes nothing.
- Anything that deletes or changes settings asks first.
- Deep Uninstall backs up removed registry keys/services to the "backups" folder.
- Make a restore point (Tools page) before big changes.

UNINSTALL
Delete the folder  %USERPROFILE%\HallowToolkit  and the two "Hallow Toolkit" shortcuts.
If you turned on the weekly clean-up or tray app, turn them off in the toolkit first.
