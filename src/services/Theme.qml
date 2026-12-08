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

    
    readonly property color background: Colors.background
    readonly property color foreground: Colors.foreground

    readonly property color base:     background
    readonly property color mantle:   Colors.color0
    readonly property color surface0: shade(Colors.color8, 0.2)
    readonly property color surface1: shade(Colors.color8, 0.6)
    readonly property color overlay0: Colors.color8

    readonly property color text:     shade(foreground, 1.5)
    readonly property color subtext0: foreground

    
    readonly property color lavender: shade(Colors.color4, 1.4)
    readonly property color blue:     shade(Colors.color4, 1.4)
    readonly property color sky:      shade(Colors.color6, 1.4)
    readonly property color crust:    Colors.color0

    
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