# Third-party notices

Paraelio Shell does not vendor third-party source code. It runs on and talks to
external software that is distributed separately under its own license:

- [Quickshell](https://quickshell.org) and Qt 6 provide the shell framework and
  the QML runtime.
- Hyprland, PipeWire, NetworkManager, BlueZ and UPower provide the system
  services used through native APIs.
- Optional command-line tools (`cava`, `cliphist`, `wl-clipboard`, `grim`,
  `slurp`, `wf-recorder`, `brightnessctl`, a screen locker and a terminal) are
  installed by the user and are not bundled.
- [LRCLIB](https://lrclib.net), GamerPower, arXiv, Project Euler and the GitHub
  contributions API are network services queried at runtime.

Refer to each project's own distribution for its license terms. Fonts and icon
themes (FiraCode Nerd Font, Noto Sans, Papirus or any other) are likewise
installed separately and are not included in this repository.
