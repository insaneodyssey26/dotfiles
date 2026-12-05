import QtQuick
import QtQuick.Layouts
import "../theme"
import "../services"

Rectangle {
    id: root
    implicitHeight: 26
    implicitWidth: 28
    radius: 13
    color: (vimHover.containsMouse || PopupManager.isPopupOpen("vim")) ? Qt.rgba(1, 1, 1, 0.12) : "transparent"

    Behavior on color { ColorAnimation { duration: 150 } }

    Text {
        anchors.centerIn: parent
        text: ""
        font.family: "Geist"
        font.pixelSize: 14
        color: (vimHover.containsMouse || PopupManager.isPopupOpen("vim")) ? Colors.colPrimary : Colors.colText
    }

    MouseArea {
        id: vimHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: PopupManager.openPopup("vim")
    }

    BarPopup {
        id: vimPopup
        name: "vim"
        target: root
        bodyWidth: 680
        bodyHeight: 520

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "  Vim Cheatsheet"
                    font.family: "Geist"
                    font.pixelSize: 17
                    font.bold: true
                    color: Colors.colText
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: "Normal / Insert / Visual"
                    font.family: "Geist"
                    font.pixelSize: 13
                    color: Colors.colText
                    opacity: 0.55
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(1, 1, 1, 0.1)
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: 2
                columnSpacing: 20
                rowSpacing: 16

                Repeater {
                    model: [
                        {
                            title: "Motions",
                            items: [
                                ["h j k l", "Left / Down / Up / Right"],
                                ["w / b / e", "Next / Prev / End of word"],
                                ["0 / ^ / $", "Start / First char / End of line"],
                                ["gg / G", "Top / Bottom of file"],
                                ["f<c> / t<c>", "Jump to / before char <c>"],
                                ["% / { }", "Matching bracket / Paragraph"]
                            ]
                        },
                        {
                            title: "Editing (Normal)",
                            items: [
                                ["i / a / o / O", "Insert / Append / New line"],
                                ["dd / D / x", "Delete line / to end / char"],
                                ["db / daw / diw", "Del word back / around / inner"],
                                ["ciw / cw", "Change inner word / to end"],
                                ["yy / p / P", "Yank line / Paste after / before"],
                                ["u / Ctrl+r / .", "Undo / Redo / Repeat last"]
                            ]
                        },
                        {
                            title: "Insert & Visual",
                            items: [
                                ["Ctrl+w", "Delete previous word"],
                                ["Ctrl+u", "Delete to start of line"],
                                ["v / V / Ctrl+v", "Char / Line / Block visual"],
                                ["Esc / Ctrl+[", "Back to Normal mode"]
                            ]
                        },
                        {
                            title: "Search & Files",
                            items: [
                                ["/text  n / N", "Search / Next / Prev match"],
                                ["* / #", "Search word under cursor"],
                                [":%s/a/b/g", "Replace all in file"],
                                [":w / :wq / :q!", "Save / Save+Quit / Force quit"]
                            ]
                        }
                    ]

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        spacing: 7

                        Text {
                            text: modelData.title
                            font.family: "Geist"
                            font.pixelSize: 14
                            font.bold: true
                            color: Colors.colPrimary
                        }

                        Repeater {
                            model: modelData.items
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Rectangle {
                                    implicitWidth: keyText.implicitWidth + 12
                                    implicitHeight: 24
                                    radius: 5
                                    color: Qt.rgba(1, 1, 1, 0.08)
                                    Text {
                                        id: keyText
                                        anchors.centerIn: parent
                                        text: modelData[0]
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 12
                                        color: Colors.colText
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData[1]
                                    font.family: "Geist"
                                    font.pixelSize: 13
                                    color: Colors.colText
                                    opacity: 0.85
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
