import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../theme"
import "../services"

Rectangle {
    id: root
    implicitHeight: 26
    implicitWidth: tempRow.implicitWidth + 14
    radius: 13
    color: (tempHover.containsMouse || PopupManager.isPopupOpen("cpu")) ? Qt.rgba(1, 1, 1, 0.12) : "transparent"

    Behavior on color { ColorAnimation { duration: 150 } }

    Process {
        id: btopProc
        command: ["kitty", "-e", "btop"]
    }

    Process {
        id: wlCopyProc
    }

    SystemMonitor {
        id: sysMon
    }

    RowLayout {
        id: tempRow
        anchors.centerIn: parent
        spacing: 5

        Text {
            text: "󰔏"
            font.family: "Symbols Nerd Font"
            font.pixelSize: 13
            color: sysMon.tempC >= 75 ? Colors.colError : Colors.colPrimary
        }

        Text {
            text: (sysMon.tempC > 0 ? sysMon.tempC + "°C" : "48°C")
            font.family: "Geist"
            font.pixelSize: 12
            font.bold: true
            color: Colors.colText
        }
    }

    MouseArea {
        id: tempHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: PopupManager.openPopup("cpu")
    }

    BarPopup {
        id: sysPopup
        name: "cpu"
        target: root
        bodyWidth: 360
        bodyHeight: 330

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            // Hero Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    width: 32; height: 32; radius: 10
                    color: Qt.rgba(Colors.colPrimary.r, Colors.colPrimary.g, Colors.colPrimary.b, 0.14)
                    Text {
                        anchors.centerIn: parent
                        text: "󰍛"
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: 16
                        color: Colors.colPrimary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: "System"
                        font.family: "Geist"
                        font.pixelSize: 14
                        font.bold: true
                        color: Colors.colText
                    }
                    Text {
                        Layout.fillWidth: true
                        text: sysMon.cpuModel
                        font.family: "Geist"
                        font.pixelSize: 11
                        color: Colors.colTextMuted
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    width: 28; height: 28; radius: 14
                    color: btopMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: "󰓅"
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: 14
                        color: Colors.colTextMuted
                    }
                    MouseArea {
                        id: btopMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            btopProc.running = true
                            PopupManager.closeAll()
                        }
                    }
                }
            }

            // 3-Ring Gauges (CPU, RAM, GPU)
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                StatRing {
                    Layout.fillWidth: true
                    value: sysMon.cpuUsage
                    label: "CPU"
                    detail: Math.round(sysMon.tempC) + "°C"
                    tint: sysMon.tempC >= 80 ? Colors.colError : Colors.colPrimary
                }

                StatRing {
                    Layout.fillWidth: true
                    value: sysMon.memUsage
                    label: "RAM"
                    detail: sysMon.memStr
                    tint: Colors.colPrimary
                }

                StatRing {
                    Layout.fillWidth: true
                    value: sysMon.gpuUsage
                    label: "GPU"
                    detail: sysMon.gpuTemp + "°C • " + Math.round(sysMon.gpuPower) + "W"
                    tint: sysMon.gpuTemp >= 80 ? Colors.colError : Colors.colPrimary
                }
            }

            // VRAM Bar
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "VRAM"; font.family: "Geist"; font.pixelSize: 12; font.bold: true; color: Colors.colText }
                    Item { Layout.fillWidth: true }
                    Text { text: sysMon.gpuMemStr + " (" + Math.round(sysMon.gpuMemPct) + "%)"; font.family: "Geist"; font.pixelSize: 11; color: Colors.colTextMuted }
                }
                Rectangle {
                    Layout.fillWidth: true; height: 7; radius: 3.5; color: Qt.rgba(1, 1, 1, 0.08)
                    Rectangle {
                        height: parent.height; radius: 3.5
                        width: Math.max(6, Math.min(parent.width, (sysMon.gpuMemPct / 100) * parent.width))
                        color: Colors.colPrimary
                        Behavior on width { NumberAnimation { duration: 200 } }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1, 1, 1, 0.07) }

            // Fan Speed + Uptime (one line) & Local IP (one line)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    RowLayout {
                        spacing: 6
                        Text { text: "󰈐"; font.family: "Symbols Nerd Font"; font.pixelSize: 13; color: Colors.colPrimary }
                        Text { text: sysMon.cpuFanRpm + " / " + sysMon.gpuFanRpm + " RPM"; font.family: "Geist"; font.pixelSize: 12; font.bold: true; color: Colors.colText }
                    }

                    Item { Layout.fillWidth: true }

                    RowLayout {
                        spacing: 6
                        Text { text: "󰥔"; font.family: "Symbols Nerd Font"; font.pixelSize: 13; color: Colors.colPrimary }
                        Text { text: sysMon.uptimeStr.replace("up ", ""); font.family: "Geist"; font.pixelSize: 12; color: Colors.colTextMuted }
                    }
                }
            }
        }
    }
}
