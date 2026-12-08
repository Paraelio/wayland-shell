# Pickers

Modal overlay panels under `src/components/pickers/`, each backed by a service.

## Wi-Fi

`WifiPicker.qml` + `src/services/system/WifiNetworks.qml`

- Lists networks with `nmcli device wifi list`.
- Reads saved connections from NetworkManager.
- Connects/disconnects; prompts for a password when the network is secured and not saved.
- Supports filtering.

Keys: `↑`/`↓`, `Enter`, `Esc`; password field: `Enter` submit, `Esc` back.

## Bluetooth

`BluetoothPicker.qml` + `src/services/system/BTDevices.qml`

- Lists devices with `bluetoothctl`.
- Scans for 30 seconds via `timeout 30 bluetoothctl scan on`.
- Pairs, connects, and disconnects.
- Supports filtering.

Keys: `↑`/`↓`, `Enter`, `Esc`.

## Clipboard

`ClipboardPicker.qml` + `src/services/system/Clipboard.qml`

- Reads history from `cliphist`.
- Copies an entry through `cliphist decode` + `wl-copy`.
- Deletes single entries.
- Decodes image entries into `/tmp/quickmuse-clipboard`.

Keys: `↑`/`↓`, `Enter` copy, `Delete` remove, `Esc`.

## Wallpaper

`WallpaperPicker.qml`, `WallpaperCard.qml`, and `src/services/system/Wallpapers.qml`.

- Carousel over images in `wallpaper.directory` (default `$XDG_PICTURES_DIR/Wallpapers`).
- Renders images at display size; no thumbnail cache is generated.
- Applies the selected wallpaper to the built-in background surface, or to `wallpaper.applyCommand` when configured.
- Persists the selection in `$XDG_STATE_HOME/quickmuse/wallpaper.json`.
- Preloads nearby cards for smooth navigation.

Keys: `←`/`→`, `Enter` apply, `Esc`.

## IPC

Each picker has its own target: `wifipicker`, `btpicker`, `clipboard`, and `wallpaper`, each with `toggle`, `open`, and `close`.
