pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "."

QtObject {
    id: root

    // The shipped palette below is the default. An explicitly configured
    // palette wins; otherwise pywal's palette is picked up when it exists.
    // Any JSON with the same shape works, so pywal is optional, not required.
    readonly property string pywalPath:
        Quickshell.env("HOME") + "/.cache/wal/colors.json"
    readonly property string path: Config.theme.externalPalettePath.length > 0
                                     ? Config.expandPath(Config.theme.externalPalettePath)
                                     : pywalPath

    property FileView file: FileView {
        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoadFailed: (error) => {
            if (error !== FileViewError.FileNotFound)
                console.warn("[Colors] palette load failed", FileViewError.toString(error))
        }
    }

    
    
    readonly property var json: {
        try {
            return JSON.parse(file.text() || "{}")
        } catch (e) {
            return {}
        }
    }

    readonly property var special: json.special ?? ({})
    readonly property var colors: json.colors ?? ({})

    readonly property color background: special.background ?? "#1e1e2e"
    readonly property color foreground: special.foreground ?? "#cdd6f4"
    readonly property color cursor: special.cursor ?? "#f5e0dc"

    readonly property color color0:  colors.color0  ?? "#45475a"
    readonly property color color1:  colors.color1  ?? "#f38ba8"
    readonly property color color2:  colors.color2  ?? "#a6e3a1"
    readonly property color color3:  colors.color3  ?? "#f9e2af"
    readonly property color color4:  colors.color4  ?? "#89b4fa"
    readonly property color color5:  colors.color5  ?? "#f5c2e7"
    readonly property color color6:  colors.color6  ?? "#94e2d5"
    readonly property color color7:  colors.color7  ?? "#bac2de"
    readonly property color color8:  colors.color8  ?? "#585b70"
    readonly property color color9:  colors.color9  ?? "#f38ba8"
    readonly property color color10: colors.color10 ?? "#a6e3a1"
    readonly property color color11: colors.color11 ?? "#f9e2af"
    readonly property color color12: colors.color12 ?? "#89b4fa"
    readonly property color color13: colors.color13 ?? "#f5c2e7"
    readonly property color color14: colors.color14 ?? "#94e2d5"
    readonly property color color15: colors.color15 ?? "#bac2de"
}