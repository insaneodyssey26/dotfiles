import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../theme"
import "../services"

Rectangle {
    id: root
    implicitHeight: 26
    implicitWidth: batRow.implicitWidth + 14
    radius: 13
    color: (batHover.containsMouse || PopupManager.isPopupOpen("battery")) ? Qt.rgba(1, 1, 1, 0.12) : "transparent"

    Behavior on color { ColorAnimation { duration: 150 } }

    Process {
        id: rogProc
        command: ["rog-control-center"]
    }

    Process {
        id: setBrightProc
    }

    property real brightnessVal: 50.0

    FileView {
        id: brightFile
        path: "/sys/class/backlight/nvidia_0/actual_brightness"
        onLoaded: {
            let val = parseInt(text().trim(), 10)
            if (!isNaN(val)) root.brightnessVal = val
        }
    }

    function setBrightnessPercent(val) {
        let clamped = Math.max(1, Math.min(100, Math.round(val)))
        root.brightnessVal = clamped
        setBrightProc.command = ["brightnessctl", "set", clamped + "%"]
        setBrightProc.running = true
    }

    property real pct: UPower.displayDevice ? (UPower.displayDevice.percentage * 100) : 100
    property bool isPlugged: UPower.onBattery !== undefined ? !UPower.onBattery : (UPower.displayDevice ? (UPower.displayDevice.state === UPowerDeviceState.Charging || UPower.displayDevice.state === UPowerDeviceState.FullyCharged || UPower.displayDevice.state === UPowerDeviceState.PendingCharge) : false)
    property bool initialized: false

    onIsPluggedChanged: {
        if (!root.initialized) {
            root.initialized = true
            return
        }
        let icon = root.isPlugged ? "󱐋" : "󰁹"
        let stateStr = root.isPlugged ? "Connected (" + Math.round(root.pct) + "%)" : "Disconnected (" + Math.round(root.pct) + "%)"
        osdToastProc.command = ["quickshell", "ipc", "-p", "/home/masum/dotfiles/quickshell/shell.qml", "call", "osd", "toast", icon, "Power Adapter", stateStr]
        osdToastProc.running = true
    }

    Process {
        id: osdToastProc
    }

    function getBatteryIcon(pct, isCharging) {
        if (isCharging || root.isPlugged) {
            if (pct >= 95) return "󰂅"
            if (pct >= 80) return "󰂋"
            if (pct >= 60) return "󰂊"
            if (pct >= 40) return "󰂉"
            if (pct >= 20) return "󰂇"
            return "󰢜"
        } else {
            if (pct >= 95) return "󰁹"
            if (pct >= 85) return "󰂂"
            if (pct >= 75) return "󰂁"
            if (pct >= 65) return "󰂀"
            if (pct >= 55) return "󰁿"
            if (pct >= 45) return "󰁾"
            if (pct >= 35) return "󰁽"
            if (pct >= 25) return "󰁼"
            if (pct >= 15) return "󰁻"
            return "󰁺"
        }
    }

    RowLayout {
        id: batRow
        anchors.centerIn: parent
        spacing: 5

        Text {
            text: root.getBatteryIcon(root.pct, root.charging)
            font.family: "Symbols Nerd Font"
            font.pixelSize: 13
            color: root.pct < 20 ? Colors.colError : (root.charging ? Colors.colPrimary : (root.pct >= 80 ? Colors.colPrimary : Colors.colText))
        }

        Text {
            text: Math.round(root.pct) + "%"
            font.family: "Geist"
            font.pixelSize: 12
            font.bold: true
            color: Colors.colText
        }
    }

    MouseArea {
        id: batHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            brightFile.reload()
            PopupManager.openPopup("battery")
        }
    }

    property bool acOnline: false

    FileView {
        id: acFile
        path: "/sys/class/power_supply/ACAD/online"
        onLoaded: {
            root.acOnline = (text().trim() === "1")
        }
    }

    BarPopup {
        id: batPopup
        name: "battery"
        target: root
        bodyWidth: 300
        bodyHeight: 244
        onOpened: {
            brightFile.reload()
            acFile.reload()
        }

        ColumnLayout {
            id: mainBatCol
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            // Hero Battery Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    width: 32
                    height: 32
                    radius: 10
                    color: root.pct < 20
                        ? Qt.rgba(Colors.colError.r, Colors.colError.g, Colors.colError.b, 0.16)
                        : Qt.rgba(Colors.colPrimary.r, Colors.colPrimary.g, Colors.colPrimary.b, 0.14)

                    Text {
                        anchors.centerIn: parent
                        text: root.charging ? "󱐋" : "󰁹"
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: 16
                        color: root.pct < 20 ? Colors.colError : Colors.colPrimary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: "Battery"
                        font.family: "Geist"
                        font.pixelSize: 14
                        font.bold: true
                        color: Colors.colText
                    }
                    Text {
                        text: root.charging ? "Charging" : (root.acOnline ? "Plugged In" : "On Battery")
                        font.family: "Geist"
                        font.pixelSize: 11
                        color: Colors.colTextMuted
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: Math.round(root.pct) + "%"
                    font.family: "Geist"
                    font.pixelSize: 16
                    font.bold: true
                    color: root.pct < 20 ? Colors.colError : Colors.colPrimary
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            // Sleek Battery Bar
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 8
                radius: 4
                color: Qt.rgba(1, 1, 1, 0.08)

                Rectangle {
                    height: parent.height
                    radius: 4
                    color: root.pct < 20 ? Colors.colError : Colors.colPrimary
                    width: Math.max(8, (root.pct / 100) * parent.width)
                    Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Qt.rgba(1, 1, 1, 0.07)
            }

            // Screen Brightness
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: root.brightnessVal > 60 ? "󰃠" : (root.brightnessVal > 30 ? "󰃟" : "󰃞")
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: 14
                        color: Colors.colPrimary
                    }

                    Text {
                        text: "Brightness"
                        font.family: "Geist"
                        font.pixelSize: 12
                        font.bold: true
                        color: Colors.colText
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: Math.round(root.brightnessVal) + "%"
                        font.family: "Geist"
                        font.pixelSize: 12
                        font.bold: true
                        color: Colors.colTextMuted
                    }
                }

                Rectangle {
                    id: brightTrack
                    Layout.fillWidth: true
                    Layout.preferredHeight: 10
                    radius: 5
                    color: Qt.rgba(1, 1, 1, 0.08)

                    Rectangle {
                        height: parent.height
                        radius: 5
                        color: Colors.colPrimary
                        width: Math.min(brightTrack.width, Math.max(0, (root.brightnessVal / 100) * brightTrack.width))
                    }

                    Rectangle {
                        width: 14
                        height: 14
                        radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(brightTrack.width - 14, (root.brightnessVal / 100) * brightTrack.width - 7))
                        color: "#ffffff"
                    }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    preventStealing: true
                    onClicked: (mouse) => {
                        let ratio = Math.max(0.01, Math.min(1, mouse.x / brightTrack.width))
                        root.setBrightnessPercent(ratio * 100)
                    }
                    onPositionChanged: (mouse) => {
                        if (pressed) {
                            let ratio = Math.max(0.01, Math.min(1, mouse.x / brightTrack.width))
                            root.setBrightnessPercent(ratio * 100)
                        }
                    }
                }
            }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                radius: 8
                color: rogHover.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    Text { text: "󰌢"; font.family: "Symbols Nerd Font"; font.pixelSize: 13; color: Colors.colPrimary }
                    Text { text: "ROG Control Center"; font.family: "Geist"; font.pixelSize: 12; font.bold: true; color: Colors.colText }
                }

                MouseArea {
                    id: rogHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        rogProc.running = true
                        PopupManager.closeAll()
                    }
                }
            }
        }
    }
}
