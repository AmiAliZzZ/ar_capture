<div align="center">

# 🚩 AR Capture

**🪂 Drop in. 🚩 Take the flag. 🏆 Hold the kill lead.**

A standalone zone capture game mode for FiveM with a red and black React interface, parachute drops and an in-game admin panel.

![VMP/FiveM](https://img.shields.io/badge/FiveM-resource-ff1a2b?style=for-the-badge&labelColor=0d0203)
![Version](https://img.shields.io/badge/version-1.0.0-ff1a2b?style=for-the-badge&labelColor=0d0203)
![Lua](https://img.shields.io/badge/Lua-5.4-ff1a2b?style=for-the-badge&labelColor=0d0203)
![React](https://img.shields.io/badge/React-18-ff1a2b?style=for-the-badge&labelColor=0d0203)

👑 **Author:** [AmirALiZzZ](https://github.com/AmirALiZzZ) · 🔧 **Maintained by:** [AmirALiZzZ](https://github.com/AmirALiZzZ)

<img src="preview/parachute-drop.png" alt="Parachute drop into a capture zone" width="900">

</div>

## 📸 Preview

<div align="center">

### 📢 Match start banner
<img src="preview/capture-started.png" alt="Capture Started banner" width="684">

### 🛠️ Admin panel
<img src="preview/admin-panel.png" alt="Capture admin panel" width="800">

### 🗺️ Zone menu
<img src="preview/capture-menu.png" alt="Capture zone menu" width="700">

### 🚩 Capturing the flag
<img src="preview/capturing-flag.png" alt="Capturing the flag with the HUD and timer" width="900">

</div>

## ✨ Features

- 🔌 **Runs anywhere:** automatic bridge for ESX, EssentialMode, QBCore, Qbox, or no framework at all.
- 🛠️ **Admin panel:** create, edit, delete and teleport to zones, choose which ones are in the match, and start or stop it.
- 🪂 **Parachute drop:** players spawn above the flag, the chute opens automatically, and spawn protection covers the landing.
- 🛡️ **Server-side capture timer:** the server decides when a flag is taken.
- 🌍 **Separate worlds:** each zone runs in the routing bucket you give it.
- 🖥️ **Live interface:** HUD, kill feed, scoreboard with a top three podium, death screen and start banner.
- 💾 **Saved setup:** zones and match settings survive restarts.

## 📋 Requirements

- A FiveM server with **OneSync** enabled.
- Weapons from your own server. The resource hands out parachutes and armour, not guns.
- Optional: `es_extended`, `essentialmode`, `qb-core` or `qbx_core`.

No build step is needed. The compiled UI is included.

## 📦 Installation

1. Download or clone this repository into your `resources` folder and name the folder `ar_capture`.
2. Add it to `server.cfg`, after your framework if you use one:

```cfg
set onesync on
ensure ar_capture
```

3. Give yourself admin access (see below).
4. Restart the server.

## 🔐 Admin access

Pick any one of these.

**By identifier**, in `config.lua`:

```lua
Config.AdminIdentifiers = {
    'license:YOUR_LICENSE',
}
```

**By ACE permission**, in `server.cfg`:

```cfg
add_ace group.admin ar_capture.admin allow
add_principal identifier.license:YOUR_LICENSE group.admin
```

**By framework group.** Members of the groups listed in `Config.Access` are accepted. On ESX and EssentialMode, a permission level of `Config.AdminLevel` or higher also works.

Each action (`admin`, `setzone`, `delzone`, `start`, `stop`, `join`) has its own list. A list containing `'user'` is open to everyone. Identifiers and the ACE permission grant every action.

## ⚡ Quick start (admins)

1. Stand exactly where the flag should be.
2. Type `/captureadmin`.
3. Enter a name and a world number, then press **Create zone**.
4. Set the match options at the bottom of the panel.
5. Press **Start capture**. Everyone sees the **Capture Started !!** banner.

| Panel control | What it does |
| --- | --- |
| New zone | Clears the form to create a zone at your position |
| Include in match | Turns a zone on or off for players |
| Move flag to my position | Moves an existing flag when you save |
| Teleport | Takes you to the zone (not while you are in a match) |
| Delete / Confirm delete | Removes a zone, with a second click to confirm |
| Match length | 1 to 600 minutes |
| Capture time | 3 to 120 seconds on the flag |
| Players per zone | 1 to 128 |
| Drop height | 30 to 500 metres above the flag |
| Start capture / Stop capture | Starts or ends the match |
| Close or `Esc` | Closes the panel |

Zones cannot be saved or deleted while a match is running.

## 🎮 How to play

1. Type `/capture` while a match is running.
2. Select a zone (click it or press its number), then press **Drop in** or `Enter`. Double-clicking a zone also works.
3. Land and get to the flag, the small column in the middle of the zone.
4. Stay on it until the timer finishes. Stepping off or dying cancels the capture.
5. Get kills. **The match winner is the player with the most kills.**

Good to know:

- You cannot leave the zone circle during a match.
- You cannot shoot while dropping or while spawn protection is active.
- You start each drop with full armour, and health regenerates after 5 seconds without damage or shooting.
- The **Flag owner** label on the HUD shows the current kill leader. **Held by** in the zone menu shows who last captured that flag.

## 💬 Commands

| Command | Who | Description |
| --- | --- | --- |
| `/captureadmin` | Admin | Opens the admin panel |
| `/capture` | Players | Opens the zone menu during a match |
| `/capleave` | Players | Leaves the match and returns you to where you were |
| `/die` | Players in a match | Respawns you through a 5 second countdown (counts as a death) |

### 🧰 Optional chat and console commands

These are off by default. Set `Config.LegacyCommands = true` to enable them.

| Command | Permission | Description |
| --- | --- | --- |
| `/capsetzone <id> <world> <label>` | setzone | Saves a zone at your position. ID 1 to 999, world 1 to 63000. In-game only |
| `/capdelzone <id>` | delzone | Deletes a zone |
| `/capstart [minutes]` | start | Starts a match |
| `/capstop` | stop | Stops the match |

Example: `/capsetzone 1 300 Docks`

### ⌨️ Keys

| Key | Action |
| --- | --- |
| `E` | Open the zone menu after dying |
| `Q` | Show or hide the scoreboard |
| `F4` | Show or hide the HUD |
| `1` to `9` | Select a zone in the menu |
| `Enter` | Drop into the selected zone |
| `Esc` | Close the menu |

Players can rebind `E`, `Q` and `F4` in the FiveM key binding settings.

## ⚙️ Configuration

Everything lives in `config.lua`.

| Option | Default | Description |
| --- | --- | --- |
| `Framework` | `'auto'` | `auto`, `esx`, `ess`, `qb`, `qbx` or `standalone` |
| `AdminLevel` | `17` | Minimum ESX or EssentialMode permission level |
| `AcePermission` | `'ar_capture.admin'` | ACE that grants every action |
| `Commands` | see file | Command names |
| `Keys` | `E`, `Q`, `F4` | Default key bindings |
| `DefaultMinutes` | `30` | Initial match length |
| `AutoStart` | `false` | Lets `/capture` start a match when none is running |
| `LegacyCommands` | `false` | Enables the optional commands |
| `CaptureSeconds` | `10` | Initial capture time |
| `MaxPlayerInZone` | `32` | Initial zone capacity |
| `ZoneRange` | `350.0` | Zone diameter in metres |
| `SpawnProtection` | `6` | Seconds of protection after landing |
| `SpawnHeight` | `80.0` | Initial drop height |
| `SpawnRadius` | `8.0` | Maximum horizontal distance from the flag at spawn |
| `AutoParachute` | `true` | Opens the parachute automatically |
| `ParachuteOpenHeight` | `65.0` | Height above the flag at which it opens |
| `InfiniteAmmo` | `true` | Refills ammo (disabled when `ox_inventory` is running) |
| `Locale` | English | Server messages |

Match length, capture time, capacity and drop height are saved to `data/settings.json` when you start from the panel. The saved values then take priority over `config.lua`.

## 👨‍💻 For developers

Server exports:

```lua
exports.ar_capture:Start(30)
exports.ar_capture:Stop()
local running = exports.ar_capture:IsActive()
```

Client event, fired when the local player enters or leaves a match:

```lua
AddEventHandler('ar_capture:inCapture', function(inside)
end)
```

Editing the interface: change `ui/src/app.jsx`, then rebuild from the resource folder.

```bash
npm install --no-save react@18.3.1 react-dom@18.3.1 esbuild@0.25.0
npx esbuild ui/src/app.jsx --bundle --minify --jsx=automatic --define:process.env.NODE_ENV='"production"' --target=chrome90 --legal-comments=none --banner:js='/* for more info github.com/AmirALiZzZ AmirALiZzZ */' --outfile=ui/app.js
```

## 📁 Project structure

```text
ar_capture
├── bridge      framework adapters
├── client      drop, zone, combat and NUI logic
├── server      match, permissions and admin logic
├── data        saved zones and settings
├── preview     screenshots
├── ui          React interface
├── config.lua
└── fxmanifest.lua
```

## 🩺 Troubleshooting

| Problem | Fix |
| --- | --- |
| "You do not have permission." | Add your identifier or ACE permission, then restart |
| "No capture is running." | Start a match from `/captureadmin` |
| Start capture is greyed out | Create a zone and tick **Include in match** |
| Drop in is greyed out | Select a zone first |
| Framework not detected | Check the console line `[ar_capture] framework:` and set `Config.Framework` |
| Zones disappear after an update | Keep your own `data/zones.json` when replacing files |

## ❤️ Credits

Created and maintained by **[AmirALiZzZ](https://github.com/AmirALiZzZ)**.

The interface is built with React (MIT, see `ui/REACT_LICENSE.txt`).
