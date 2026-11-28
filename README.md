# foomi
foomi is a fb2k mod

Provides the following:
- Color theming
- UI asset changing
    - Changing play, forward, pause, etc. button assets
- Background config
    - Transparency/image/blur
- Font Customization
    - Custom fonts, size, color

For layouts, use fb2k's layout feature. \
**foomi does not provide compatibility with .fth/.fcl files.**

```bash
curl https://xi7ea.github.io/foomi/install.sh | sh
```

This script will fully install foomi (feel free to check the script beforehand)

# Building
- Build with ```make```, optionally providing ```FOOBAR_APP_PATH``` (default is /Applications/foobar2000.app)

You can then run fb2k with foomi using ```make run``` or by permanently installing the library (see below)

To interact with foomi, use the **Mods** menu bar item (if you don't see it, unfocus the fb2k window and then focus again, or press on any other menu bar item. It will now pop up)


## Installing
To permanently install foomi, run ```make install```

This installs ```foomi.dylib``` to ```fb2k```/Contents/Frameworks and modifies the ```Info.plist``` to hook it on launch using ```DYLD_INSERT_LIBRARIES``` (this won't work if the executable is launched directly - in that case manually set ```DYLD_INSERT_LIBRARIES=path/to/foomi.dylib```)

## Uninstalling
```make uninstall``` or:
```bash
curl https://xi7ea.github.io/foomi/uninstall.sh | sh
```
