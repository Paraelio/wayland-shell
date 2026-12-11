<div align="center">

# Paraelio Shell

A desktop shell for Hyprland, written in QML using [Quickshell](https://quickshell.org).

[Installation](docs/installation.md) · [Documentation](docs/README.md) · [Issues](https://github.com/Paraelio/wayland-shell/issues)

![Desktop overview](docs/screenshots/overview.png)

</div>

## Features

- Status bar and control center
- Application and file launcher
- Notification daemon with history and actions
- Fullscreen music overlay with synchronized lyrics and audio visualization
- Wallpaper picker with external theme integration
- Clipboard history
- Screenshots and screen recording
- Optional SDDM login-theme manager with discovery, previews and Polkit-authenticated apply/install/remove
- Volume and brightness OSD
- JSON configuration

## Screenshots

### Control center & launcher

<p align="center">
  <img src="docs/screenshots/command_center.png" width="32%">
  <img src="docs/screenshots/launcher.png" width="42%">
</p>

### Music overlay

![Music overlay](docs/screenshots/overlay.png)

### Wallpaper picker

![Wallpaper picker](docs/screenshots/wallpapers.png)

### Menus

<p align="center">
  <img src="docs/screenshots/power_menu.png" width="49%">
  <img src="docs/screenshots/context_menu.png" width="49%">
</p>

## Installation

Requires Hyprland, Quickshell 0.3.2+ and PipeWire.

```bash
git clone https://github.com/Paraelio/wayland-shell.git ~/.config/quickshell/paraelio-shell

quickshell -c paraelio-shell
```

To launch the shell automatically, add the following to your Hyprland configuration:

```ini
exec-once = quickshell -c paraelio-shell
```

See the [installation guide](docs/installation.md) for dependencies and keybindings.

## Configuration

Paraelio Shell works out of the box. Custom settings can be placed in:

```
~/.config/paraelio-shell/config.json
```

See the [configuration reference](docs/config/README.md) for available options.

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
