pragma Singleton
import QtQuick

QtObject {
    id: root

    function shade(c, factor) {
        return factor >= 1 ? Qt.lighter(c, factor) : Qt.darker(c, 1 / factor)
    }
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a)
    }

    // ── Nerd Font ───────────────────────────────────
    readonly property string nerdFont: "FiraCode Nerd Font Propo"

    
        // ── Glyphs: controle de mídia ───────────────────
    readonly property string glyphPlay:           "\uf04b"   // fa-play
    readonly property string glyphPause:          "\uf04c"   // fa-pause
    readonly property string glyphPrev:           "\uf048"   // fa-step-backward
    readonly property string glyphNext:           "\uf051"   // fa-step-forward
    readonly property string glyphClose:          "\uf00d"   // fa-times
    readonly property string glyphPower:          "\uf011"   // fa-power-off
    readonly property string glyphQueue:          "\uf03a"   // fa-bars

    // ── Glyphs: sistema ─────────────────────────────
    readonly property string glyphVolumeHigh:     "\uf028"   // fa-volume-up
    readonly property string glyphVolumeMute:     "\uf026"   // fa-volume-off
    readonly property string glyphHeadphones:     "\uf025"   // fa-headphones
    readonly property string glyphBatteryFull:    "\uf240"   // fa-battery-full
    readonly property string glyphBatteryQuarter: "\uf243"   // fa-battery-quarter
    readonly property string glyphBatteryEmpty:   "\uf244"   // fa-battery-empty
    readonly property string glyphPlug:           "\uf1e6"   // fa-plug
    readonly property string glyphWifi:           "\uf1eb"   // fa-wifi
    readonly property string glyphBluetooth:      "\uf293"   // fa-bluetooth-b
    readonly property string glyphCpu:            "\uf2db"   // fa-microchip
    readonly property string glyphMemory:         "\uefc5"   // fa-memory
    readonly property string glyphClock:          "\uf017"   // fa-clock-o
    readonly property string glyphCalendar:       "\uf073"   // fa-calendar
     readonly property string glyphPerformance:   "\uf3fd"  
    // ── Glyphs: workspaces (idênticos ao Waybar) ────
    readonly property var workspaceIcons: ({
        "1": "\uf121",    // fa-code
        "2": "\uf269",    // fa-firefox-browser
        "3": "\uf120",    // fa-terminal
        "4": "\uf075",   // nf-md-music_note (󰝚)
        "5": "\uf039",   // nf-md-… (󰎞)
        "6": "\uf11b",    // fa-gamepad
    })
    readonly property string workspaceDefaultIcon: "\uf111"   // fa-circle


    // ── Escalas globais ─────────────────────────────
    property real fontScale: 1.25
    property real barScale: 1.25

    readonly property int fontXs: Math.round(10 * fontScale)
    readonly property int fontSm: Math.round(11 * fontScale)
    readonly property int fontMd: Math.round(12 * fontScale)
    readonly property int fontLg: Math.round(14 * fontScale)
    readonly property int fontXl: Math.round(18 * fontScale)

    readonly property int barHeight:        Math.round(76 * barScale)
    readonly property int barMargin:        Math.round(10 * barScale)
    readonly property int barEdgeMargin:    Math.round(16 * barScale)
    readonly property int barGap:           Math.round(8 * barScale)
    readonly property int pillHPadding:     Math.round(16 * barScale)
    readonly property int pillVPadding:     Math.round(10 * barScale)
    readonly property int pillSpacing:      Math.round(12 * barScale)
    readonly property int buttonSize:       Math.round(32 * barScale)
    readonly property int coverSize:        Math.round(38 * barScale)
    readonly property int cavaWidth:        Math.round(60 * barScale)
    readonly property int cavaHeight:       Math.round(24 * barScale)
    readonly property int workspaceSize:    Math.round(24 * barScale)
    readonly property int trayIconSize:     Math.round(18 * barScale)

    // ── Base ────────────────────────────────────────
    readonly property color background: Colors.background
    readonly property color foreground: Colors.foreground

    readonly property color base:     background
    readonly property color mantle:   Colors.color0
    readonly property color surface0: shade(Colors.color8, 0.2)
    readonly property color surface1: shade(Colors.color8, 0.6)
    readonly property color overlay0: Colors.color8

    readonly property color text:     shade(foreground, 1.5)
    readonly property color subtext0: foreground

    // ── Accent ──────────────────────────────────────
    readonly property color lavender: shade(Colors.color4, 1.4)
    readonly property color blue:     shade(Colors.color4, 1.4)
    readonly property color sky:      shade(Colors.color6, 1.4)
    readonly property color crust:    Colors.color0

    // ── Status ──────────────────────────────────────
    readonly property color red:    "#e06c75"
    readonly property color green:  "#98c379"
    readonly property color yellow: "#e5c07b"
    readonly property color peach:  "#d19a66"

    // ── Superfícies ─────────────────────────────────
    readonly property color pill:       alpha(base, 0.94)
    readonly property color pillHover:  surface0
    readonly property color pillBorder: alpha(text, 0.08)
    readonly property color group:      mantle
    readonly property color groupBorder: alpha(text, 0.05)

    // ── Workspaces ──────────────────────────────────
    readonly property color wsActive:   text
    readonly property color wsActiveBg: alpha(text, 0.10)
    readonly property color wsNormal:   sky
    readonly property color wsEmpty:    surface0
    readonly property color wsUrgent:   red
    readonly property color wsUrgentFg: crust

    // ── Módulos ─────────────────────────────────────
    readonly property color clockColor:  blue
    readonly property color volColor:    lavender
    readonly property color volMuted:    overlay0
    readonly property color cpuColor:    green
    readonly property color memColor:    sky
    readonly property color netColor:    blue
    readonly property color btColor:     blue
    readonly property color btOff:       surface1
    readonly property color batColor:    green
    readonly property color batWarning:  yellow
    readonly property color batCritical: red
}