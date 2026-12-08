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

    
    readonly property string nerdFont:
        Config.theme.fontFamily.length > 0
        ? Config.theme.fontFamily
        : "FiraCode Nerd Font Propo"

    
        
    readonly property string glyphPlay:           "\uf04b"   
    readonly property string glyphPause:          "\uf04c"   
    readonly property string glyphPrev:           "\uf048"   
    readonly property string glyphNext:           "\uf051"   
    readonly property string glyphClose:          "\uf00d"   
    readonly property string glyphPower:          "\uf011"   
    readonly property string glyphQueue:          "\uf03a"   

    
    readonly property string glyphVolumeHigh:     "\uf028"   
    readonly property string glyphVolumeMute:     "\uf026"   
    readonly property string glyphHeadphones:     "\uf025"   
    readonly property string glyphBatteryFull:    "\uf240"   
    readonly property string glyphBatteryQuarter: "\uf243"   
    readonly property string glyphBatteryEmpty:   "\uf244"   
    readonly property string glyphPlug:           "\uf1e6"   
    readonly property string glyphWifi:           "\uf1eb"   
    readonly property string glyphBluetooth:      "\uf293"   
    readonly property string glyphCpu:            "\uf2db"   
    readonly property string glyphMemory:         "\uefc5"   
    readonly property string glyphClock:          "\uf017"   
    readonly property string glyphCalendar:       "\uf073"   
     readonly property string glyphPerformance:   "\uf3fd"  

    readonly property string glyphBell:    "\uf0f3"   
    readonly property string glyphBellOff: "\uf1f6"   
    readonly property string glyphLock: "\uf023"   
    

    readonly property var workspaceIcons: ({
        "1": "\uf121",    
        "2": "\uf269",    
        "3": "\uf120",    
        "4": "\uf075",   
        "5": "\uf039",   
        "6": "\uf11b",    
    })
    readonly property string workspaceDefaultIcon: "\uf111"   

    readonly property string glyphVolumeLow: "\uf027"   
    readonly property string glyphSun:      "\uf185"   
    readonly property string glyphSunLow:   "\uf186"
    readonly property string glyphCoffee: "\uf0f4"   
    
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

    // Palette transition. The raw palette is interpolated once here and every
    // semantic colour below derives from these animated values, so a palette
    // change never stacks one animation per component.
    property int paletteTransitionDuration: 720

    function planPaletteTransition(remainingMs) {
        if (remainingMs > 0 && remainingMs <= 720)
            paletteTransitionDuration = Math.max(80, Math.round(remainingMs))
        else
            paletteTransitionDuration = 720
        paletteResetTimer.restart()
    }

    // The synced duration only applies to the next palette change; return to
    // the full crossfade duration so later external palette edits stay smooth.
    property Timer paletteResetTimer: Timer {
        interval: root.paletteTransitionDuration + 50
        onTriggered: root.paletteTransitionDuration = 720
    }

    property color paletteBackground: Colors.background
    Behavior on paletteBackground {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteForeground: Colors.foreground
    Behavior on paletteForeground {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteCursor: Colors.cursor
    Behavior on paletteCursor {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor0: Colors.color0
    Behavior on paletteColor0 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor1: Colors.color1
    Behavior on paletteColor1 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor2: Colors.color2
    Behavior on paletteColor2 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor3: Colors.color3
    Behavior on paletteColor3 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor4: Colors.color4
    Behavior on paletteColor4 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor5: Colors.color5
    Behavior on paletteColor5 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor6: Colors.color6
    Behavior on paletteColor6 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor7: Colors.color7
    Behavior on paletteColor7 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor8: Colors.color8
    Behavior on paletteColor8 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor9: Colors.color9
    Behavior on paletteColor9 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor10: Colors.color10
    Behavior on paletteColor10 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor11: Colors.color11
    Behavior on paletteColor11 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor12: Colors.color12
    Behavior on paletteColor12 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor13: Colors.color13
    Behavior on paletteColor13 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor14: Colors.color14
    Behavior on paletteColor14 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }
    property color paletteColor15: Colors.color15
    Behavior on paletteColor15 {
        ColorAnimation { duration: root.paletteTransitionDuration; easing.type: Easing.InOutQuad }
    }

    readonly property color background: paletteBackground
    readonly property color foreground: paletteForeground

    readonly property color base:     background
    readonly property color mantle:   paletteColor0
    readonly property color surface0: shade(paletteColor8, 0.2)
    readonly property color surface1: shade(paletteColor8, 0.6)
    readonly property color overlay0: paletteColor8

    readonly property color text:     shade(foreground, 1.5)
    readonly property color subtext0: foreground

    
    readonly property color lavender: shade(paletteColor4, 1.4)
    readonly property color blue:     shade(paletteColor4, 1.4)
    readonly property color sky:      shade(paletteColor6, 1.4)
    readonly property color crust:    paletteColor0

    
    readonly property color red:    "#e06c75"
    readonly property color green:  "#98c379"
    readonly property color yellow: "#e5c07b"
    readonly property color peach:  "#d19a66"

    
    readonly property color pill:       alpha(base, 0.94)
    readonly property color pillHover:  surface0
    readonly property color pillBorder: alpha(text, 0.08)
    readonly property color group:      mantle
    readonly property color groupBorder: alpha(text, 0.05)

    
    readonly property color wsActive:   text
    readonly property color wsActiveBg: alpha(text, 0.10)
    readonly property color wsNormal:   sky
    readonly property color wsEmpty:    surface0
    readonly property color wsUrgent:   red
    readonly property color wsUrgentFg: crust

    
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