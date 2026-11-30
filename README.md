<h1 align="left">
  <img src="https://github.com/user-attachments/assets/ade39272-fa4d-4e93-8c88-a61c4aa16867" width="78" height="84" alt="foomi"><br>
  foomi
</h1>

foomi is a fb2k mod (and mod loader)

Provides the following:
- A standalone "plugin" system
- Color theming
- UI asset changing
    - Changing play, forward, pause, etc. button assets
- Background config
    - Transparency/image/blur
- Font Customization
    - Custom fonts, size, color
- Discord Rich Presence integration

For layouts, use fb2k's layout feature. \
**foomi does not provide compatibility with .fth/.fcl files.**

```bash
curl https://xi7ea.github.io/foomi/install.sh | sh
```

This script will fully install foomi (feel free to check the script beforehand)

# Building
- Build with ```make```, optionally providing ```FOOBAR_APP_PATH``` (default is /Applications/foobar2000.app)

You can then run fb2k with foomi using ```make run``` or by permanently installing the library (see below)

To interact with foomi, use the **Mods** menu bar item (if you don't see it, unfocus the fb2k window and then focus again, or press on any other menu bar item. It will now pop up). **Open Menu** opens the foomi dashboard, **UI Elements** opens the icon manager, and **Reload Mods** re-applies everything without restarting.

# Project layout
```
src/core              boot sequence, plugin registry, Mods menu
src/lib               shared config + UI helpers
src/plugins           built-in mods
  theming/            window styling, colors, fonts, background
  ui_elements/        replacement interface icons
```

Plugins are registered in `src/plugins/plugins.m`. A plugin is a `FoomiPlugin`
descriptor with `load` (register menu items), `activate` (install hooks once
fb2k's UI is ready) and `reload` (re-apply) callbacks. New integrated mods,
such as `src/plugins/discord_rpc`, can be dropped in next to the existing ones.

The **Plugins** card on the dashboard (also under **Mods ▸ Plugins ▸ Manage
Plugins…**) lists every registered plugin and lets you turn it on or off.
Choices are saved to `~/.config/foomi/plugins.conf` and take effect the next
time foomi is reloaded.


## Installing
To permanently install foomi, run ```make install```

This installs ```foomi.dylib``` to ```fb2k```/Contents/Frameworks and modifies the ```Info.plist``` to hook it on launch using ```DYLD_INSERT_LIBRARIES``` (this won't work if the executable is launched directly - in that case manually set ```DYLD_INSERT_LIBRARIES=path/to/foomi.dylib```)

## Uninstalling
```make uninstall``` or:
```bash
curl https://xi7ea.github.io/foomi/uninstall.sh | sh
```
