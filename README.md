<p align="center">
  <a href="https://forever.chronicleclassic.com/?utm_source=github&amp;utm_medium=referral&amp;utm_campaign=evergreen&amp;utm_content=readme_logo">
    <img src="assets/ChronicleLogoCenter.svg" alt="Chronicle" width="400" />
  </a>
</p>

# Chronicle Companion Forever

> Automatic combat logging for World of Warcraft: Forever.

Chronicle Companion Forever starts and stops combat logging automatically so your logs are ready to upload to **[Chronicle Forever](https://forever.chronicleclassic.com/?utm_source=github&utm_medium=referral&utm_campaign=evergreen&utm_content=readme_intro)**. No setup is required.

## Features

- Enables combat logging and Advanced Combat Logging when you enter an instance.
- Automatically stops combat logging when you leave the instance.
- Logs dungeons, raids, arenas, scenarios, and other non-battleground instances.
- Does not record battlegrounds.
- Retries after loading screens when WoW Forever temporarily ignores a logging request.
- Shows a green minimap icon while recording and a red icon when not recording.

Combat logs are written to the game's normal `Logs/WoWCombatLog.txt` location.

## Recommended: Chronicle Sidekick

For the most convenient experience, use **[Chronicle Sidekick](https://github.com/Emyrk/chronicle-sidekick)** alongside this addon. The desktop app runs on Windows, macOS, and Linux and helps send your WoW combat logs to the correct Chronicle community.

Download it from the **[Chronicle Sidekick releases page](https://github.com/Emyrk/chronicle-sidekick/releases/latest)**.

## Installation

1. Download the latest release of Chronicle Companion Forever.
2. Extract the addon into your WoW Forever `Interface/AddOns` directory.
3. Ensure the folder is named `ChronicleCompanionForever`.
4. Enable **Chronicle Companion Forever** from the AddOns menu.

No configuration is required.

### Troubleshooting raid logging

- `/clog status` shows the instance, expected logging state, client-reported logging state, and Advanced Combat Logging setting. It cannot verify writes to disk.
- `/clog debug on` shows elapsed time since the zone check began, the initial request and numbered retries, and requested versus actual logging state. After a mismatch, Chronicle checks the state once more a second later without changing it. When supported, the call stack can help identify other addons calling `LoggingCombat`. A request alone does not prove the state changed.
- `/clog debug off` stops tracing. Debugging starts off on each login or UI reload.
- `/clog watchdog off` disables all automatic combat logging changes, including pending retries. Chronicle leaves the current recording and Advanced Combat Logging setting untouched, even when entering or leaving an instance. The minimap and diagnostics still work.
- `/clog watchdog on` resumes management immediately for the current zone. Use `/clog watchdog` to check this account-wide preference (default on).

When enabled, Chronicle retries after zone transitions at 3, 6, 10, 15, 20, and 30 seconds. There is no continuous recovery check.

### Minimap icon

The minimap icon uses the green/red textures from [Chronicle Companion WoTLK](https://github.com/Emyrk/ChronicleCompanionWoTLK). It reflects the actual combat-logging state and updates automatically.

- **Ctrl-click** the icon to hide it without stopping recording.
- Use **`/clog minimap`** to show or hide it again (`/chronicle minimap` also works).
- Visibility is saved across reloads and logins (account-wide).

## Upload Logs

View and upload your logs at **[forever.chronicleclassic.com](https://forever.chronicleclassic.com/?utm_source=github&utm_medium=referral&utm_campaign=log_upload&utm_content=readme_upload)**.

## Releasing to CurseForge

Version tags matching `v*`, such as `v1.0.0`, run the WoW Packager workflow and upload the packaged addon to CurseForge.

The GitHub repository must define an Actions secret. The CurseForge project ID, `1782636`, is configured in the addon TOC file.

The workflow can also be started manually from the GitHub Actions page.

## License

Chronicle Companion Forever is available under the [MIT License](LICENSE).
