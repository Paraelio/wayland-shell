import "../lib/transition.js" as TransitionLib
import QtQuick
pragma Singleton

QtObject {
    id: root

    readonly property string nerdFont: Config.theme.fontFamily.length > 0 ? Config.theme.fontFamily : "FiraCode Nerd Font Propo"
    readonly property string bodyFont: "Noto Sans"
    readonly property string glyphPlay: "\uf04b"
    readonly property string glyphPause: "\uf04c"
    readonly property string glyphPrev: "\uf048"
    readonly property string glyphNext: "\uf051"
    readonly property string glyphClose: "\uf00d"
    readonly property string glyphPower: "\uf011"
    readonly property string glyphQueue: "\uf03a"
    readonly property string glyphVolumeHigh: "\uf028"
    readonly property string glyphVolumeMute: "\uf026"
    readonly property string glyphHeadphones: "\uf025"
    readonly property string glyphBatteryFull: "\uf240"
    readonly property string glyphBatteryQuarter: "\uf243"
    readonly property string glyphBatteryEmpty: "\uf244"
    readonly property string glyphPlug: "\uf1e6"
    readonly property string glyphWifi: "\uf1eb"
    readonly property string glyphBluetooth: "\uf293"
    readonly property string glyphCpu: "\uf2db"
    readonly property string glyphMemory: "\uefc5"
    readonly property string glyphClock: "\uf017"
    readonly property string glyphCalendar: "\uf073"
    readonly property string glyphPerformance: "\uf3fd"
    readonly property string glyphBell: "\uf0f3"
    readonly property string glyphBellOff: "\uf1f6"
    readonly property string glyphLock: "\uf023"
    readonly property var workspaceIcons: ({
        "1": "\uf121",
        "2": "\uf269",
        "3": "\uf120",
        "4": "\uf075",
        "5": "\uf039",
        "6": "\uf11b"
    })
    readonly property string workspaceDefaultIcon: "\uf111"
    readonly property string glyphVolumeLow: "\uf027"
    readonly property string glyphSun: "\uf185"
    readonly property string glyphSunLow: "\uf186"
    readonly property string glyphCoffee: "\uf0f4"
    readonly property string glyphSettings: "\uf013"
    readonly property string glyphMonitor: "\uf108"
    readonly property string glyphDownload: "\uf019"
    readonly property string glyphTrash: "\uf1f8"
    readonly property string glyphImage: "\uf03e"
    readonly property string glyphCheck: "\uf00c"
    readonly property string glyphWarning: "\uf071"
    readonly property string glyphRefresh: "\uf021"
    readonly property string glyphUser: "\uf007"
    readonly property string glyphSystem: "\uf109"
    readonly property string glyphPlayCircle: "\uf144"
    property real fontScale: 1.25
    property real barScale: 1.25
    readonly property int fontXs: Math.round(10 * fontScale)
    readonly property int fontSm: Math.round(11 * fontScale)
    readonly property int fontMd: Math.round(12 * fontScale)
    readonly property int fontLg: Math.round(14 * fontScale)
    readonly property int fontXl: Math.round(18 * fontScale)
    readonly property int barHeight: Math.round(76 * barScale)
    readonly property int barMargin: Math.round(10 * barScale)
    readonly property int barEdgeMargin: Math.round(16 * barScale)
    readonly property int barGap: Math.round(8 * barScale)
    readonly property int pillHPadding: Math.round(16 * barScale)
    readonly property int pillVPadding: Math.round(10 * barScale)
    readonly property int pillSpacing: Math.round(12 * barScale)
    readonly property int buttonSize: Math.round(32 * barScale)
    readonly property int coverSize: Math.round(38 * barScale)
    readonly property int cavaWidth: Math.round(60 * barScale)
    readonly property int cavaHeight: Math.round(24 * barScale)
    readonly property int workspaceSize: Math.round(24 * barScale)
    readonly property int trayIconSize: Math.round(18 * barScale)
    // Palette transition. One animation drives the whole raw palette; every
    // semantic colour below derives from it, so no component animates colours
    // on its own. The duration is captured when a transition starts: changing
    // the configuration mid-transition only affects the next one.
    readonly property int configuredPaletteDuration: Config.theme.transitionDuration
    property int paletteTransitionDuration: 0
    property var _paletteFrom: []
    property var _paletteTo: []
    property real _paletteProgress: 1
    property int _plannedRemaining: 0
    property double _plannedAt: 0
    property Connections paletteConnections
    property NumberAnimation paletteAnimation
    readonly property color paletteBackground: mixAt(0)
    readonly property color paletteForeground: mixAt(1)
    readonly property color paletteCursor: mixAt(2)
    readonly property color paletteColor0: mixAt(3)
    readonly property color paletteColor1: mixAt(4)
    readonly property color paletteColor2: mixAt(5)
    readonly property color paletteColor3: mixAt(6)
    readonly property color paletteColor4: mixAt(7)
    readonly property color paletteColor5: mixAt(8)
    readonly property color paletteColor6: mixAt(9)
    readonly property color paletteColor7: mixAt(10)
    readonly property color paletteColor8: mixAt(11)
    readonly property color paletteColor9: mixAt(12)
    readonly property color paletteColor10: mixAt(13)
    readonly property color paletteColor11: mixAt(14)
    readonly property color paletteColor12: mixAt(15)
    readonly property color paletteColor13: mixAt(16)
    readonly property color paletteColor14: mixAt(17)
    readonly property color paletteColor15: mixAt(18)
    readonly property color background: paletteBackground
    readonly property color foreground: paletteForeground
    readonly property color base: background
    readonly property color mantle: paletteColor0
    readonly property color surface0: shade(paletteColor8, 0.2)
    readonly property color surface1: shade(paletteColor8, 0.6)
    readonly property color overlay0: paletteColor8
    readonly property color text: shade(foreground, 1.5)
    readonly property color subtext0: foreground
    readonly property color lavender: shade(paletteColor4, 1.4)
    readonly property color blue: shade(paletteColor4, 1.4)
    readonly property color sky: shade(paletteColor6, 1.4)
    readonly property color crust: paletteColor0
    readonly property color red: "#e06c75"
    readonly property color green: "#98c379"
    readonly property color yellow: "#e5c07b"
    readonly property color peach: "#d19a66"
    readonly property color pill: alpha(base, 0.94)
    readonly property color pillHover: surface0
    readonly property color pillBorder: alpha(text, 0.08)
    readonly property color group: mantle
    readonly property color groupBorder: alpha(text, 0.05)
    readonly property color wsActive: text
    readonly property color wsActiveBg: alpha(text, 0.1)
    readonly property color wsNormal: sky
    readonly property color wsEmpty: surface0
    readonly property color wsUrgent: red
    readonly property color wsUrgentFg: crust
    readonly property color clockColor: blue
    readonly property color volColor: lavender
    readonly property color volMuted: overlay0
    readonly property color cpuColor: green
    readonly property color memColor: sky
    readonly property color netColor: blue
    readonly property color btColor: blue
    readonly property color btOff: surface1
    readonly property color batColor: green
    readonly property color batWarning: yellow
    readonly property color batCritical: red

    function shade(c, factor) {
        return factor >= 1 ? Qt.lighter(c, factor) : Qt.darker(c, 1 / factor);
    }

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    function paletteSource() {
        return [Colors.background, Colors.foreground, Colors.cursor, Colors.color0, Colors.color1, Colors.color2, Colors.color3, Colors.color4, Colors.color5, Colors.color6, Colors.color7, Colors.color8, Colors.color9, Colors.color10, Colors.color11, Colors.color12, Colors.color13, Colors.color14, Colors.color15];
    }

    function mixAt(index) {
        const a = index < _paletteFrom.length ? _paletteFrom[index] : undefined;
        const b = index < _paletteTo.length ? _paletteTo[index] : undefined;
        if (a === undefined)
            return b === undefined ? "#000000" : b;

        if (b === undefined)
            return a;

        const t = _paletteProgress;
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
    }

    function mixedPalette() {
        const out = [];
        for (let i = 0; i < 19; i++) out.push(mixAt(i))
        return out;
    }

    function startPaletteTransition() {
        const current = mixedPalette();
        const target = paletteSource();
        let duration = TransitionLib.resolveDuration(configuredPaletteDuration, _plannedRemaining, _plannedAt, Date.now());
        _plannedRemaining = 0;
        _plannedAt = 0;
        paletteAnimation.stop();
        _paletteFrom = current;
        _paletteTo = target;
        paletteTransitionDuration = duration;
        if (duration <= 0) {
            _paletteProgress = 1;
            return ;
        }
        _paletteProgress = 0;
        paletteAnimation.duration = duration;
        paletteAnimation.start();
    }

    // The wallpaper crossfade reports how much of its transition is left. It
    // only shortens the next theme transition, never extends the configured
    // maximum, and a late palette simply uses the configured duration.
    function planPaletteTransition(remainingMs) {
        _plannedRemaining = Math.max(0, Math.round(remainingMs));
        _plannedAt = Date.now();
    }

    Component.onCompleted: {
        const initial = paletteSource();
        _paletteFrom = initial;
        _paletteTo = initial;
        _paletteProgress = 1;
    }

    paletteConnections: Connections {
        function onPaletteChanged() {
            root.startPaletteTransition();
        }

        target: Colors
    }

    paletteAnimation: NumberAnimation {
        target: root
        property: "_paletteProgress"
        from: 0
        to: 1
        easing.type: Easing.InOutQuad
    }

}
