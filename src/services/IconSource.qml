pragma Singleton

import QtQuick
import Quickshell

QtObject {
    id: root

    // Converts icon names, absolute paths and URLs into a value accepted by Image.source.
    // Icon names must go through Quickshell.iconPath(); passing a bare name to Image
    // makes Qt resolve it relative to the QML document (for example qrc:/.../librewolf).
    function resolve(icon) {
        if (icon === undefined || icon === null)
            return ""

        const value = icon.toString().trim()
        if (value.length === 0)
            return ""

        if (value.startsWith("file:")
                || value.startsWith("image:")
                || value.startsWith("qrc:")
                || value.startsWith("http:")
                || value.startsWith("https:")
                || value.startsWith("data:"))
            return value

        if (value.startsWith("~/")) {
            const home = Quickshell.env("HOME")
            return home ? root.pathToUrl(home + value.substring(1)) : ""
        }

        if (value.startsWith("/"))
            return root.pathToUrl(value)

        // Returns an empty string when the icon is absent, avoiding repeated load warnings.
        return Quickshell.iconPath(value, true)
    }

    function pathToUrl(path) {
        return "file://" + path
    }
}
