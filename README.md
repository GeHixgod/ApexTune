<div align="center">
  <img src="docs/logo.png" width="84" alt="">
  <h1>ApexTune</h1>
  <p>Tune Windows 11 for games, speed and privacy. See what will change first, and undo most of it later.</p>
  <p><b>English</b> · <a href="README.uk.md">Українська</a></p>
  <p>
  <a href="https://github.com/GeHixgod/ApexTune/releases/latest"><img alt="release" src="https://img.shields.io/github/v/release/GeHixgod/ApexTune?style=flat-square&color=1f9d6b&labelColor=0f1a16&label=release"></a>
  <a href="https://github.com/GeHixgod/ApexTune/releases"><img alt="downloads" src="https://img.shields.io/github/downloads/GeHixgod/ApexTune/total?style=flat-square&color=1f9d6b&labelColor=0f1a16&label=downloads"></a>
  <img alt="Windows 11" src="https://img.shields.io/badge/Windows-11-1f9d6b?style=flat-square&labelColor=0f1a16">
  <a href="LICENSE"><img alt="license: MIT" src="https://img.shields.io/badge/license-MIT-1f9d6b?style=flat-square&labelColor=0f1a16"></a>
  </p>
  <img src="docs/en-home.png" width="860" alt="ApexTune, the Home page">
</div>

## Quick start

Open PowerShell and run (internet required):

```powershell
irm https://apex.hyteplay.workers.dev | iex
```

The command downloads the latest release, checks its SHA-256, unpacks it to `C:\ApexTune` and starts it. Windows will ask for administrator rights. Backups, logs and the `Setup` folder are kept.

Or download `ApexTune.zip` from the [releases page](https://github.com/GeHixgod/ApexTune/releases/latest), unpack it and run `Start.bat`.

## What it can do

- **Tweaks.** More than 70 for games, speed, the interface and privacy. Each one says what it does, who needs it and what may stop working. Telemetry of Firefox, Brave, VS Code, Office, NVIDIA and AMD can be turned off if they are on your PC.
- **Ready-made sets.** Gaming PC, laptop, slow PC, privacy or GeHi, the author's own setup. You see only what will change on your PC and decide what to apply.
- **Undo.** Bring back one item, one run, or everything up to a chosen date.
- **Programs.** Install from a catalog of about 50, update them, uninstall programs and look for leftovers, choose what starts with Windows.
- **Cleanup and drives.** See how much each category takes and delete only what you tick. Check drive health.
- **A fresh Windows.** Drivers, DirectX and Visual C++, with a driver backup before you reinstall.
- **Repair.** Pick what stopped working and see which tweak may be the cause. Repair Windows Update. If there was a blue screen after your changes, ApexTune tells you at start and offers undo.

## Is it safe?

ApexTune changes system settings, so it is built to show its work:

- **Nothing changes without your consent.** First you see the list with possible side effects.
- **A restore point** is offered before the changes.
- **Old values are written down,** so tweaks can be undone from “Change history”. What cannot be undone is marked in advance: for example, removing built-in apps or cleaning files.
- **Every result is read again.** If Windows did not keep a change, you will see it.
- **Downloads are checked.** The quick start and updates compare the SHA-256 of the archive.
- **Defender is never turned off,** and WebView2 stays when you remove Edge.
- **The code is open.** It is plain PowerShell, and you can read it before you run it.

<p align="center"><img src="docs/en-plan.png" width="640" alt="The “What will change” window"></p>

## Screenshots

| Tweaks with explanations | Progress of each item | Program catalog |
|:---:|:---:|:---:|
| <img src="docs/en-games.png" alt="Tweaks with explanations"> | <img src="docs/en-run.png" alt="Progress of each item"> | <img src="docs/en-apps.png" alt="Program catalog"> |

<sub>The PC and the numbers in the pictures are examples.</sub>

## More details

Press a line to open it.

<details>
<summary><b>Language</b></summary>

The globe button at the top right, next to the gear, switches between English and Ukrainian. The choice is remembered. On the first start ApexTune opens in Ukrainian on Ukrainian Windows and in English everywhere else. Undo entries, backups and profiles work the same in both languages.

</details>

<details>
<summary><b>Updating</b></summary>

When a new version is out, the “Home” page shows “Update to …”. ApexTune downloads the archive from GitHub, checks its SHA-256, replaces its own files and opens again. The `Data` and `Setup` folders are not changed. If the replacement fails, the previous version is restored. If the power goes off in the middle, run `Start.bat`: it brings the previous version back by itself. The same happens if the new version does not open.

</details>

<details>
<summary><b>Sections</b></summary>

| Section | What is there |
|---|---|
| Home | A dial with the basic set, how much is applied in each section, the last change, whether a restart is needed, your PC, drives, quick actions and what needs attention |
| Games and speed, System, Privacy | Tweaks. The mark next to each one says “Recommended”, “Optional” or “Careful”, and one line says who needs it |
| Tools | “Cleanup”: disk cleanup. “Drives”: drive health and what takes up space, view only. “Repair and tweaks”: Windows check, PC report, drive tweaks. “After install”: drivers, DirectX and Visual C++ on a fresh Windows, driver backup |
| Programs | “Catalog” installs and updates; “Installed” removes one or several programs, Microsoft Store apps included, and looks for leftovers; “Startup” shows programs and scheduled tasks that start with Windows, with a switch for each entry |
| Problems | Pick what stopped working and see which active tweaks may have caused it; Windows Update repair; system file check |
| Settings (the gear at the top right) | Change history and undo, backups, logs, PC information, “Report a problem” |

Mouse buttons 4 and 5, or Alt+← and Alt+→, move back and forward between sections. Every page opens where you left it.

</details>

<details>
<summary><b>Finding what you need</b></summary>

- Search (Ctrl+F) looks through the whole program: tweaks, pages, tools, problems, settings and the program catalog. Press a result to open it.
- In long sections a row of buttons under the title jumps to a group, for example “UAC” in “System”.
- Point at a tweak or click it: the panel on the right says what it does, who needs it, what will stop working and whether it can be undone.
- “Sets” above the tweaks and “Ready-made sets” on “Home” hold tweaks for a gaming PC, a laptop, a slow PC or privacy, and the author's own GeHi set. “What will change” shows only the tweaks that are not on yet, and you can apply them right there. “All tweaks” shows the whole set. Tweaks marked “Careful”, those that cannot be undone and those that do not suit this PC start unticked; “Tick careful ones too” ticks the first two kinds after a warning. “Only tick them” lets you apply later: a new set replaces the previous one but keeps what you ticked yourself.
- “Select group” ticks a whole group, and Shift+click ticks everything between two cards. Both leave out the same items as “Select all”.
- “Select all” ticks everything in the section except items marked “Careful” and those that cannot be undone.
- Labels on a card say in advance: “Restart”, “Cannot be undone”, “Partly undoable”, “New”.
- The “Filter” button leaves only some of the tweaks: by risk, by restart, only new ones or without those already applied.
- Where Windows allows one option out of several, you choose it in the panel on the right. For example, search on the taskbar can be hidden, an icon, an icon with a label or a box.

</details>

<details>
<summary><b>Disk cleanup</b></summary>

- “Tools” → “Cleanup” shows how much each category takes: temporary files, thumbnails, error reports, update caches, shader cache, memory dumps, the Recycle Bin. Only what you tick is deleted. The Recycle Bin is not ticked at first.
- “Open” starts the standard Windows Disk Cleanup, where you choose yourself, for example the previous version of Windows.
- “Old update files” removes versions of system files that Windows has already replaced. ApexTune does not use `/ResetBase`, so installed updates can still be uninstalled.

</details>

<details>
<summary><b>Edge, Windows AI and Defender</b></summary>

- “Remove Microsoft Edge” removes only the browser. WebView2 always stays. Bookmarks, passwords and history are deleted only with a separate tick, which is off by default. “Bring Edge back” on the same card installs it again.
- The CoreAI package cannot be brought back with ApexTune. If you only want the AI features off, use the other items in the same group.
- Sending file samples and cloud protection are two separate items. If Tamper Protection refuses a change, ApexTune says so and does not bypass it. Defender itself is never turned off.

</details>

<details>
<summary><b>Before you apply</b></summary>

- The program changes system settings. Before applying, it says in plain words what will change and what may stop working, then recommends a restore point and asks whether to create it. The point is made before the changes. Exact registry paths, services and tasks are written to the log.
- “What exactly it changes in Windows” in the panel on the right shows every detail: each value now and after applying, or before ApexTune if it is already applied, and whether a restart is needed.
- ApexTune warns you before applying if the system drive is almost full, Windows is waiting for a restart, or the PC runs on battery.
- If something will stop working because of a tweak, the panel on the right says so in orange before you tick it, and the “What will change” window repeats it.
- Tweaks that do nothing in your edition of Windows are marked “No effect in your Windows”.
- ApexTune opens with the state from last time and checks Windows in the background. If you press “Apply” before that, it checks the items you selected first. “Checked at …” with the “Check again” button is on “Home”.
- After each tweak ApexTune reads the result again. If the change was not kept, you see “Done with remarks” and the reason.
- “Could not check” means Windows did not answer, so the current state is unknown. “No effect on this PC” means the tweak would change nothing here, and says why.
- These cannot be undone: removing built-in apps, OneDrive, the CoreAI package and Edge data, cleaning files.
- “For your PC” in the panel on the right and in “What will change” is about this very computer. For example, not to turn Game Bar off on a Ryzen with two chiplets and 3D V-Cache, or remote desktop while you are connected through it. “Select all” skips such items.
- Temp cleanup does not touch files created or changed within the last day.
- If another account gave the administrator rights, ApexTune warns you: appearance, privacy and startup settings would apply to that profile, not yours.
- If a Windows update reset some settings, “Reset” with their number appears at the top of the window. “Bring all back” applies only them again, with the same options as before.
- If apps you removed with ApexTune are installed again, for example after a Windows update, “Home” tells you and offers to remove them.

</details>

<details>
<summary><b>While the work is running</b></summary>

- The run window shows the list of items with their time, how long the current item takes, when Windows last replied and the total time.
- “Show console” opens the full log with the time of every line; “Copy” copies it. Both stay available after the work ends.
- “Minimize” turns the window into a green button at the top. You can look through the pages meanwhile, but the selection cannot change. The summary appears by itself.
- The bar keeps moving while one long item is running. ApexTune remembers on your PC how long each item took and shows roughly how long is left from the next run on.
- The taskbar icon shows the progress and turns red on an error. If you are in another window, the icon blinks when the work ends.
- “Stop” finishes the current step first, so nothing is left half done.
- If the window closed because of an error, the work goes on. Open ApexTune again: it shows the progress of that work and does not start another one over it.

</details>

<details>
<summary><b>Undo</b></summary>

- “Undo these changes” in the summary, right after applying.
- “Undo section” marks everything ApexTune changed in the open section; nothing happens until you confirm.
- “Settings” → “Change history” keeps every run as a separate line. For each item it shows what was there before, what is there now and what it will be after the undo. You can restore single items, one run, or everything back to a chosen date.
- `.reg` files imported in “After install” are in the history too: ApexTune writes down the old values before the import. Lines it did not recognize cannot be undone, and it says how many there are.
- If you changed a value yourself after ApexTune, it is marked and skipped unless you tick it.
- After the undo ApexTune reads every value again and tells you what was restored, skipped or failed. The run stays in the history, marked as undone.
- If the work was cut off, for example by a power cut, ApexTune says so at the next start and offers to look through the changes and undo them.

</details>

<details>
<summary><b>Before / after</b></summary>

The “Before / after” tile on “Home” compares the Windows start time, used memory and the number of processes before your first tweaks and now. Windows itself measures the start time and keeps it in its log, so the result appears after a restart or two. ApexTune remembers memory and processes before the first time tweaks are applied; “Start the comparison again” remembers the current state. These numbers also depend on open programs, so compare them about the same time after signing in.

</details>

<details>
<summary><b>Moving settings between PCs</b></summary>

In “Settings”, under “Backups”, choose a backup or import one from another PC. “Apply” turns its tweaks on right away, after a short summary. “See the tweaks” opens them tab by tab: each tab shows how many tweaks the backup has there and how many would change, and colors show what will change, what is already on, what your Windows does not support and what you have but the backup does not. A profile loaded in any tweak section opens in the same window.

Turning off what is not in the file is done tweak by tweak and is off by default.

</details>

<details>
<summary><b>Uninstalling programs and leftovers</b></summary>

1. The program's own uninstaller runs first. If you cancel it, ApexTune touches nothing.
2. Then ApexTune looks for leftovers: folders with the exact name of the program, shortcuts and startup entries that lead to deleted files, and its registry keys.
3. You see the list and decide. Folders with settings and data are not ticked at first: they may hold game saves and profiles.
4. Folders and shortcuts go to the Recycle Bin. Very large folders that do not fit there are deleted by Windows right away. Copies of registry keys are in `Data\Backups\Uninstall_…`.

ApexTune skips system and shared folders, folders of other installed programs, and programs that have a second version on the PC. So some leftovers may remain: that is better than deleting too much.

Microsoft Store apps are removed by Windows itself together with their data, so ApexTune does not look for their leftovers.

</details>

<details>
<summary><b>Driver backup before reinstalling Windows</b></summary>

1. In “Tools” → “After install” press “Save drivers…” and choose a USB stick or another drive. The system drive is usually wiped during a reinstall.
2. An `ApexTune` folder appears on the chosen drive: the drivers, the program itself and your files from `Setup`.
3. On the new Windows run `Start.bat` from there and press “Restore drivers” in the same section. No internet is needed. Windows installs only what fits the devices of this PC.

</details>

<details>
<summary><b>The Setup folder</b></summary>

It is not in the archive. ApexTune creates `Setup` with all its subfolders when you press “Start the check” or “Create folders for drivers” in “After install”. The “Folder” button next to each step opens the right one: `2_LAN` for the network, `3_Chipset` for the chipset, `4_GPU` for the graphics card. `Setup\1_Reg` gets `Disable automatic driver installation.reg`, which turns off driver installation through Windows Update. It is imported only if you run that step and agree. Before the import ApexTune shows what every `.reg` file in the folder will add, change and delete, because `.reg` files cannot be undone.

While the steps run, each card shows its state, the elapsed time and the progress of downloads.

</details>

<details>
<summary><b>DirectX and Visual C++</b></summary>

Missing packages are downloaded from official Microsoft servers, and their digital signature is checked before they start. You can put your own installers into `Setup`: they take priority.

</details>

<details>
<summary><b>If something does not work</b></summary>

Open “Problems” and pick the problem. ApexTune shows which active tweaks may have caused it and offers to undo them, one by one or all together.

“Windows Update repair” first shows what is wrong. After your consent it turns the update services on, removes update blocks and clears the update cache. It does not touch network settings. The list of installed updates in Windows Settings becomes empty, but the updates themselves stay.

“Settings” → “Report a problem…” collects logs, versions and the processor and graphics card names into one archive. The program removes user names, the PC name, email and network addresses. It sends nothing itself: look through the archive and attach it to an [issue](https://github.com/GeHixgod/ApexTune/issues/new).

</details>

<details>
<summary><b>Files</b></summary>

- `ApexTune.ps1`, `Start.bat`, `App`: the program itself, the same as in `ApexTune.zip`.
- `App\Lang`: translations, one file per language.
- `Data`: created while you work, holds backups, logs, reports, the last state, how long items took and ready translations (`Cache`). Old logs and automatic backups are removed by a button in “Settings”; undo entries stay.
- `Setup`: your drivers, installers and `.reg` files.
- `get.ps1`: quick start. `Release.ps1`, `RELEASE.md` and `.github`: publishing releases.
- `README.uk.md`, `docs`: the Ukrainian page and the pictures for GitHub. `LICENSE`: the license.

</details>

## Questions and problems

Something stopped working after a tweak? Open “Problems” in ApexTune: it shows the likely cause and offers to undo it.

Found a bug or have an idea? [Open an issue](https://github.com/GeHixgod/ApexTune/issues/new). “Settings” → “Report a problem…” prepares an archive with logs and without your name, email or network addresses.

## License

[MIT](LICENSE) © 2026 GeHi. You may use, change and share the code if you keep the license text.

The license covers the code of ApexTune. Names and icons of the programs in the catalog belong to their owners.

Thanks to [WinUtil](https://github.com/ChrisTitusTech/winutil) (MIT, © CT Tech Group LLC): the way ApexTune removes Edge and the CoreAI package comes from there.
