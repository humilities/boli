import QtQuick
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    layerNamespacePlugin: "glass-term"

    property string mode: "glass"

    Process {
        id: statusProc
        command: ["/home/rugers/.local/bin/glass-mode", "status"]
        stdout: StdioCollector {
            onStreamFinished: root.mode = (text || "glass").trim()
        }
    }

    Process {
        id: toggleProc
        command: ["/home/rugers/.local/bin/glass-mode", "toggle"]
        onExited: statusProc.running = true
    }

    Component.onCompleted: statusProc.running = true

    pillClickAction: (x, y, width, section, screen) => {
        if (!toggleProc.running)
            toggleProc.running = true;
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            DIcon {
                name: root.mode === "glass" ? "blur_on" : "terminal"
                size: root.iconSize
                color: root.mode === "glass" ? Theme.primary : Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                text: root.mode === "glass" ? "玻璃" : "原生"
                font.pixelSize: root.textSize
                color: root.mode === "glass" ? Theme.primary : Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: horizontalBarPill
}
