# Updates

Push to `main` on GitHub, and a few minutes later everybody's copy of the game updates itself the next time it starts. This page has a part for friends and a part for the owner.

## For friends

**Install (once).**
1. Download `Install-LastCall.bat` from the [newest release](https://github.com/emilyallerdings/artificial-inebriators-last-call/releases/latest). You need no key and no GitHub account.
2. Double-click the file. Windows may say it doesn't know it: *More info → Run anyway*.
3. Press Enter for the suggested folder.
4. It downloads the game, puts a shortcut on your desktop and starts it. If the download stops, run the file again; it carries on where it was.

**What happens on an update.** You don't have to do anything. The game looks for a new build when it starts, and now and then while it runs, and downloads only what changed. To look right away, press *Check for updates* in the main menu. The main menu shows how far it is. When it is ready you can press the button in the menu to restart into it. If you don't, it installs itself the next time you start the game: a small window says so and the new version opens. It never interrupts a match. Without internet the game just starts as it is.

**Linux (Proton or Wine).** The Windows version runs there and updates itself too, from the first build that has `apply_update.gd` on. The install file doesn't work there: download `LastCall.exe`, `LastCall.pck` and the two `.dll` files from the newest release into one folder, and start the exe with Proton.

**Playing together.** Everybody needs the same build (the number in the main menu). For playing through Steam, Steam must be running; it shows the game as "Spacewar". Controllers work with Steam on; the controller settings Steam has for Spacewar don't matter, unless the game is started from the Steam library. If one still does nothing, switch *Options > Steam* off and start the game again: then it can only be played online through the network.

| The main menu says | Do this |
|---|---|
| "enter the update key" | The game can't be downloaded without a key just now (see below). Ask the owner. |
| "build N didn't start on this computer, so the old one was put back" | Nothing. The next build is tried automatically. Tell the owner. |
| "a file is in use" | Close other copies of the game and start it again. |
| "Not enough disk space" | Free about 1 GB. |
| "Can't write to the game's folder" | Move the game's folder out of Program Files. |

If the game doesn't start at all, run the install file again with the same folder. It checks every file and replaces the broken ones. Settings and key binds are stored elsewhere and stay.

## For the owner

**Patch notes.** The main menu shows them from `src/ui/patch_notes.gd`. Before every release add an entry at the top with `"build": 0` (it shows the number the build gets) and write the real number into the entry before it.

**Releasing.** Push to `main`. That's all. GitHub builds the game (`.github/workflows/build.yml`), starts it once to check it, and publishes it as release *Build N*. Pushes that only touch things outside the game (`docs`, `tests`, `src_art`) are skipped. A newer push replaces a build that is still running. The newest 3 builds are kept.

Players download what changed, in whole files: a few MB for a change to the code. Every build imports the models anew, and Godot numbers their parts differently each time, so `reuse_models.ps1` then puts back the ones of the last release wherever the model hasn't changed. If the build log has a `WARNING` there, that update is over 100 MB, but works.

**It is public** (since 2026-12, the owner's choice), so installing and updating need no key. The game contains clips, music and character models that aren't ours; their owners can have it taken down.

**If it is ever made private again.** The installer and the game then ask for a key by themselves, and each friend needs permission to download:
- **A key from you (recommended).** GitHub → *Settings → Developer settings → Fine-grained tokens → Generate new token*. Only select this repository, permission **Contents: Read-only**, nothing else. Make one per friend, named after them, so you can delete one without disturbing the others. Pick an expiry you can live with: when it runs out, updates stop until you send a new key. The friend doesn't need a GitHub account.
- **As a collaborator.** Then their own GitHub sign-in is used (GitHub CLI or Git for Windows) without a key. But on a personal repository every collaborator may also **push**, and whatever is pushed runs on everybody's computer. GitHub doesn't let collaborators make fine-grained keys for someone else's repository, so don't suggest that to them.

A key can read the whole repository, sources and clips included, not only the builds. Send it privately. The game keeps it as plain text in the friend's own Windows profile and sends it to `api.github.com` only.

**If a build fails.** GitHub sends you an email. Friends keep playing the last good build. Open *Actions*, click the red run and read the step with the cross:
- *Import* or *Build and try it*: something in the project is broken. The lines after `FAIL` say what. `powershell -ExecutionPolicy Bypass -File tools/release/build.ps1 -Build 1` does the same on your PC (that copy is only for trying). Fix it and push again.
- *Download Godot*, *Publish*, or a network error: press *Re-run failed jobs*.
- "usage is blocked" or the run doesn't start: this month's free minutes are used up, see below.

**A bad build went out.** Push a fix or a revert (`git revert`). Builds only go up, so deleting the release doesn't take it back from people who already have it. It does stop others from getting it.

**What it costs.** GitHub Free includes $12 of build time per month for private repositories. A Windows build machine costs $0.010 a minute (prices checked December 2026), so that is about 1200 minutes. Without a payment method GitHub stops building when it runs out; it doesn't charge you. Releases don't count towards the 500 MB artifact limit, so builds aren't stored as artifacts. If the minutes do run out, publish from your own PC, with everything pushed first:

```powershell
powershell -ExecutionPolicy Bypass -File tools/release/import.ps1
powershell -ExecutionPolicy Bypass -File tools/release/reuse_models.ps1
$n = powershell -ExecutionPolicy Bypass -File tools/release/number.ps1
powershell -ExecutionPolicy Bypass -File tools/release/build.ps1 -Build $n -Commit (git rev-parse HEAD)
powershell -ExecutionPolicy Bypass -File tools/release/publish.ps1 -Dir bin/release
```

**Building on your own PC.** `Upload-Build.bat` does all of those steps with one double-click (`tools/release/local.ps1`; about 1:20 plus the upload). Push first: it only sends out what is on GitHub's main, stops if anything in the folder isn't committed or changes meanwhile, and stops GitHub's own build of the same version. `Upload-Build.bat -Try` does everything but the upload.

**Running from a git clone.** `Play.bat` in the project folder pulls the newest version (only when that needs no merging; your own changes are never touched), imports what changed and starts the game. It needs Git and Godot 4.7.2 (set `GODOT` to its path if it isn't found). A game started this way has no build number and doesn't update itself.

**Another repository name.** It is written in one place, `REPO` in `src/update/update_config.gd`. Everything else reads it from there. Installed copies move over with the first build that carries the new name, so publish that one in the old place too.

## How it works

| Part | Role |
|---|---|
| `src/update/updater.gd` | Autoload `Updater`: when all this happens, and what the menu can read and call (listed at the top of the file). |
| `src/update/update_job.gd` | On a thread: finds the newest release, takes unchanged pieces from the installed copy, downloads the others as byte ranges, checks the result's SHA-256. If the pieces don't add up it downloads the whole file. Works in `.update/` inside the game's folder. |
| `src/update/update_access.gd` | Finds the sign-in: environment variable `LAST_CALL_TOKEN`, `gh`, Git's saved login (never asks), the key the player entered. |
| `src/update/update_installer.gd`, `apply_update.ps1` | A running game can't replace itself, so this script waits for it to close, swaps the files, starts the new build and waits for its first screen. If it dies before that, the old files go back and that build is not tried again. Log: `%APPDATA%\ArtificialInebriatorsLastCall\update\apply.log`. |
| `src/update/apply_update.gd` | The same job under Wine and Proton, which have no PowerShell: `update_installer.gd` notices that and starts a windowless copy of the game's exe with only this script in it, from `.update/helper/`. To test it on Windows: set `UPDATE_TEST_OWN=1` before `test_update.ps1`. |
| `tools/release/import.ps1`, `reuse_models.ps1`, `number.ps1`, `build.ps1`, `publish.ps1` | What the workflow runs, in that order. |
| `tools/release/make_manifest.gd` | Writes `manifest.json`: each file (exe, .pck, `steam_api64.dll`, the GodotSteam library), its SHA-256, and the pieces it consists of. A .pck is cut along the files inside it. |
| `tools/release/smoke.ps1` | Starts the built game without a window. It fails if the first screen doesn't come up, a fighter or map doesn't load, a model misses its textures, the Steam library is missing, or the app id isn't 480. |

`build.ps1` writes the build number into the exported project and makes sure the export has a separate .pck and the installer script, whatever `export_presets.cfg` says. Without that file it uses `tools/release/export_presets.cfg`. It changes `project.godot` and `export_presets.cfg` for the length of the export and puts them back.

Trust: builds are only taken from the configured repository over HTTPS, and every file must match the manifest. They aren't signed, so whoever can push to the repository, or gets into the owner's GitHub account, can send code to everyone who plays. Use two-factor sign-in on GitHub.

Upgrading Godot: change the version and hashes in `tools/release/get_godot.ps1`, the version in `tools/release/common.ps1`, and in the workflow (cache keys, paths, template folder).

**Testing.** `godot --headless --path . -s res://tests/update/run.gd` tests the parts against a pretend GitHub. `tools/release/test_update.ps1` does the whole thing with two real builds: update, cut connection, damaged download, damaged disk, and a build that doesn't start. The two builds should differ by a few MB, or the connection is over before it can be cut.
