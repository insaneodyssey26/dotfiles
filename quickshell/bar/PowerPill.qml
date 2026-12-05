import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../theme"
import "../services"

Rectangle {
    id: root
    readonly property color powerRed: "#e63946"
    readonly property color powerRedHover: "#ff4d5e"

    implicitHeight: 26
    implicitWidth: 32
    radius: 13
    color: (pwrHover.containsMouse || PopupManager.isPopupOpen("power")) ? Qt.rgba(powerRed.r, powerRed.g, powerRed.b, 0.25) : "transparent"

    Behavior on color { ColorAnimation { duration: 150 } }

    Text {
        anchors.centerIn: parent
        text: "󰐥"
        font.family: "Symbols Nerd Font"
        font.pixelSize: 16
        color: pwrHover.containsMouse ? root.powerRedHover : root.powerRed
    }

    MouseArea {
        id: pwrHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: PopupManager.openPopup("power")
    }

    Process {
        id: powerActionProc
    }

    function runPowerAction(cmd) {
        powerActionProc.command = cmd
        powerActionProc.running = true
        PopupManager.closeAll()
    }

    BarPopup {
        id: pwrPopup
        name: "power"
        target: root
        bodyWidth: 230
        bodyHeight: 224

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 4

            Text {
                text: "SESSION"
                font.family: "Geist"
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 1.2
                color: Colors.colTextMuted
                Layout.leftMargin: 6
                Layout.bottomMargin: 4
            }

            Repeater {
                model: [
                    { glyph: "󰌾", label: "Lock", danger: false, cmd: ["/home/masum/dotfiles/scripts/lock.sh"] },
                    { glyph: "󰤄", label: "Suspend", danger: false, cmd: ["systemctl", "suspend"] },
                    { glyph: "󰜉", label: "Restart", danger: false, cmd: ["systemctl", "reboot"] },
                    { glyph: "󰐥", label: "Power Off", danger: true, cmd: ["systemctl", "poweroff"] }
                ]

                Rectangle {
                    id: actionRow
                    property real holdProgress: 0.0
                    property bool holding: false

                    Layout.fillWidth: true
                    height: 40
                    radius: 10
                    clip: true
                    color: rowMouse.containsMouse
                        ? (modelData.danger ? Qt.rgba(root.powerRed.r, root.powerRed.g, root.powerRed.b, 0.14) : Qt.rgba(1, 1, 1, 0.07))
                        : "transparent"

                    Behavior on color { ColorAnimation { duration: 120 } }

                    // Hold progress fill
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width * actionRow.holdProgress
                        radius: 10
                        color: modelData.danger
                            ? Qt.rgba(root.powerRed.r, root.powerRed.g, root.powerRed.b, 0.35)
                            : Qt.rgba(Colors.colPrimary.r, Colors.colPrimary.g, Colors.colPrimary.b, 0.25)
                    }

                    NumberAnimation {
                        id: holdAnim
                        target: actionRow
                        property: "holdProgress"
                        from: 0.0
                        to: 1.0
                        duration: 3000
                        running: actionRow.holding
                    }

                    Timer {
                        id: holdTimer
                        interval: 3000
                        running: actionRow.holding
                        onTriggered: {
                            actionRow.holding = false
                            actionRow.holdProgress = 0.0
                            root.runPowerAction(modelData.cmd)
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 12

                        Text {
                            text: modelData.glyph
                            font.family: "Symbols Nerd Font"
                            font.pixelSize: 15
                            color: modelData.danger
                                ? root.powerRed
                                : ((actionRow.holding || rowMouse.containsMouse) ? Colors.colPrimary : Colors.colTextMuted)
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: actionRow.holding ? ("Hold (" + Math.ceil(3 * (1 - actionRow.holdProgress)) + "s)...") : modelData.label
                            font.family: "Geist"
                            font.pixelSize: 13
                            font.bold: modelData.danger || actionRow.holding
                            color: modelData.danger ? root.powerRed : (actionRow.holding ? Colors.colPrimary : Colors.colText)
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: {
                            actionRow.holdProgress = 0.0
                            actionRow.holding = true
                        }
                        onReleased: {
                            actionRow.holding = false
                            actionRow.holdProgress = 0.0
                        }
                        onCanceled: {
                            actionRow.holding = false
                            actionRow.holdProgress = 0.0
                        }
                    }
                }
            }
        }
    }
}
