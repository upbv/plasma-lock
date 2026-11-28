/*
    Small image button used by the Sequoia lock screen.
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Controls

Item {
    id: button

    property url source
    property url hoverSource
    property url pressedSource
    property string text: ""
    property bool enabled: true

    signal clicked()

    implicitWidth: 22
    implicitHeight: 22
    width: implicitWidth
    height: implicitHeight

    Image {
        anchors.fill: parent
        source: {
            if (mouseArea.pressed && String(button.pressedSource) !== "") {
                return button.pressedSource;
            }
            if (mouseArea.containsMouse && String(button.hoverSource) !== "") {
                return button.hoverSource;
            }
            return button.source;
        }
        fillMode: Image.PreserveAspectFit
        opacity: button.enabled ? 1 : 0.4
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: button.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }

    ToolTip.visible: mouseArea.containsMouse && button.text !== ""
    ToolTip.text: button.text
    ToolTip.delay: 500
}
