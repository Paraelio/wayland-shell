pragma Singleton
import QtQuick
import "../../lib/config.js" as ConfigLib

QtObject {
    id: root

    // Immutable shipped defaults. User overrides live in Config.qml.
    readonly property var value: ConfigLib.defaults()
}
