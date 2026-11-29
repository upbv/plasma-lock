/*
    Apple Sequoia style lock screen for Plasma 6 / kscreenlocker.

    Ported from the SDDM theme "Apple-Sequoia-v1.Plasma6" by zayronxio.
    The visual layout is kept; the SDDM login/session/keyboard API is
    replaced with kscreenlocker's authenticator API and Plasma's
    SessionManagement.

    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Controls
import Qt5Compat.GraphicalEffects

import org.kde.plasma.private.sessions
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.plasma.workspace.dbus as DBus

import "components"

Item {
    id: root

    width: 640
    height: 480

    // Written by kscreenlocker once the greeter is visible.
    property bool viewVisible: false
    // Written by kscreenlocker; kept so it doesn't log a missing property.
    property bool locked: false

    property string message: ""
    property bool awaitingSecret: false
    property string pendingPassword: ""

    readonly property string avatarSource: kscreenlocker_userImage !== ""
        ? "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/")
        : "assets/images/.face.icon"

    TextConstants {
        id: textConstants
    }

    SessionManagement {
        id: sessionManagement
    }

    // Other active sessions. switchUser() changes VT directly (no SDDM);
    // users without a session still need the SDDM greeter.
    SessionsModel {
        id: sessionsModel
        includeUnusedSessions: false
        includeOwnSession: false
        showNewSessionEntry: false
    }

    // All human accounts from AccountsService, shown in the user switcher.
    ListModel {
        id: switchUserModel
    }

    function fileUrl(path) {
        if (!path)
            return ""
        return "file://" + String(path).split("/").map(encodeURIComponent).join("/")
    }

    function refreshUsers() {
        switchUserModel.clear()
        sessionsModel.reload()

        DBus.SystemBus.asyncCall(new DBus.dbusMessage({
            service: "org.freedesktop.Accounts",
            path: "/org/freedesktop/Accounts",
            interface: "org.freedesktop.Accounts",
            member: "ListCachedUsers"
        }), function (reply) {
            const paths = reply.value || []
            for (let i = 0; i < paths.length; ++i) {
                DBus.SystemBus.asyncCall(new DBus.dbusMessage({
                    service: "org.freedesktop.Accounts",
                    path: String(paths[i]),
                    interface: "org.freedesktop.DBus.Properties",
                    member: "GetAll",
                    arguments: ["org.freedesktop.Accounts.User"]
                }), function (propReply) {
                    const p = propReply.value
                    if (!p || p.SystemAccount)
                        return
                    const userName = String(p.UserName || "")
                    if (!userName)
                        return
                    const realName = String(p.RealName || "")

                    let sessionVt = -1
                    for (let j = 0; j < sessionsModel.count; ++j) {
                        const idx = sessionsModel.index(j, 0)
                        if (String(sessionsModel.data(idx, SessionsModel.NameRole)) === userName) {
                            sessionVt = sessionsModel.data(idx, SessionsModel.VtNumberRole)
                            break
                        }
                    }

                    const entry = {
                        userName: userName,
                        displayName: realName || userName,
                        iconPath: String(p.IconFile || ""),
                        sessionVt: sessionVt,
                        isCurrent: userName === kscreenlocker_userName
                    }
                    if (entry.isCurrent)
                        switchUserModel.insert(0, entry)
                    else
                        switchUserModel.append(entry)
                }, function (propReply) {
                    console.warn("AccountsService user query failed:", propReply.error.message)
                })
            }
        }, function (reply) {
            console.warn("AccountsService user list failed:", reply.error.message)
        })
    }

    function openUserSwitcher() {
        refreshUsers()
        switchUserPopup.open()
    }

    // Evaluated at load so a wrong enum path shows up immediately.
    readonly property int skipConfirmation: SessionManagement.ConfirmationMode.Skip

    KeyboardIndicator.KeyState {
        id: capsLockState
        key: Qt.Key_CapsLock
    }

    FontLoader {
        id: fontBold
        source: "assets/fonts/SFUIText-Semibold.otf"
    }

    function submitPassword(password) {
        if (password.length === 0) {
            root.message = textConstants.emptyPassword;
            passwordField.forceActiveFocus();
            return;
        }

        if (root.awaitingSecret) {
            root.awaitingSecret = false;
            authenticator.respond(password);
        } else {
            root.pendingPassword = password;
            authenticator.startAuthenticating();
        }
    }

    Connections {
        target: authenticator

        function onFailed(kind) {
            if (kind != 0) {
                return;
            }
            root.awaitingSecret = false;
            root.pendingPassword = "";
            passwordField.text = "";
            root.message = textConstants.loginFailed;
            shakeAnimation.restart();
            passwordField.forceActiveFocus();
            authenticator.startAuthenticating();
        }

        function onSucceeded() {
            authenticator.stopAuthenticating();
            Qt.quit();
        }

        function onPromptChanged() {
            if (authenticator.prompt.length > 0) {
                root.message = authenticator.prompt;
            }
        }

        function onPromptForSecretChanged() {
            if (authenticator.promptForSecret.length === 0) {
                return;
            }
            if (root.pendingPassword.length > 0) {
                const password = root.pendingPassword;
                root.pendingPassword = "";
                Qt.callLater(() => authenticator.respond(password));
            } else {
                root.awaitingSecret = true;
            }
        }

        function onInfoMessageChanged() {
            if (authenticator.infoMessage.length > 0) {
                root.message = authenticator.infoMessage;
            }
        }

        function onErrorMessageChanged() {
            if (authenticator.errorMessage.length > 0) {
                root.message = authenticator.errorMessage;
            }
        }
    }

    Component.onCompleted: {
        authenticator.startAuthenticating();
        Qt.callLater(() => passwordField.forceActiveFocus());
    }

    onViewVisibleChanged: {
        if (viewVisible) {
            Qt.callLater(() => passwordField.forceActiveFocus());
        }
    }

    // Keep the PAM backend alive while the prompt is on screen.
    Timer {
        interval: 1000
        repeat: true
        running: root.viewVisible && !authenticator.unlocked
        onTriggered: authenticator.startAuthenticating()
    }

    // ---------------------------------------------------------------- clock

    Item {
        id: clockArea
        width: 400
        height: 300
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        z: 1

        Column {
            id: clock
            width: Math.max(dateText.implicitWidth, timeText.implicitWidth)
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2
            opacity: 0.8

            property date now: new Date()

            Timer {
                interval: 1000
                running: true
                repeat: true
                triggeredOnStart: true
                onTriggered: clock.now = new Date()
            }

            Text {
                id: dateText
                width: clock.width
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDateTime(clock.now, "dddd, MMMM d")
                color: "white"
                opacity: 0.5
                font.pointSize: 20
                font.weight: Font.DemiBold
                font.capitalization: Font.Capitalize
                font.family: fontBold.name
            }

            Text {
                id: timeText
                width: clock.width
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDateTime(clock.now, "h:mm")
                color: "white"
                opacity: 0.5
                font.pointSize: 100
                font.bold: true
                font.family: fontBold.name
            }
        }
    }

    // -------------------------------------------------------- top-right UI

    Row {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 15
        anchors.rightMargin: 32
        spacing: 14
        z: 2

        // All accounts from AccountsService. Existing sessions switch
        // directly; users without a session still need the SDDM greeter.
        IconButton {
            id: userButton
            source: Qt.resolvedUrl("assets/images/user.svg")
            hoverSource: Qt.resolvedUrl("assets/images/user-hover.svg")
            pressedSource: Qt.resolvedUrl("assets/images/user-pressed.svg")
            text: switchUserPopup.opened ? "" : qsTr("Switch user")
            enabled: sessionManagement.canSwitchUser
            onClicked: openUserSwitcher()
        }

        IconButton {
            source: Qt.resolvedUrl("assets/images/system-reboot.svg")
            hoverSource: Qt.resolvedUrl("assets/images/system-reboot-hover.svg")
            pressedSource: Qt.resolvedUrl("assets/images/system-reboot-pressed.svg")
            text: textConstants.reboot
            enabled: sessionManagement.canReboot
            onClicked: sessionManagement.requestReboot(root.skipConfirmation)
        }

        IconButton {
            source: Qt.resolvedUrl("assets/images/system-shutdown.svg")
            hoverSource: Qt.resolvedUrl("assets/images/system-shutdown-hover.svg")
            pressedSource: Qt.resolvedUrl("assets/images/system-shutdown-pressed.svg")
            text: textConstants.shutdown
            enabled: sessionManagement.canShutdown
            onClicked: sessionManagement.requestShutdown(root.skipConfirmation)
        }
    }

    Popup {
        id: switchUserPopup
        parent: userButton
        x: -width + userButton.width
        y: userButton.height + 8
        width: 260
        height: Math.min(Math.max(switchUserModel.count, 1) * 52 + 16, 396)
        padding: 8
        modal: false
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        background: Rectangle {
            color: Qt.rgba(0.15, 0.16, 0.19, 0.95)
            radius: 12
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.15)
        }

        contentItem: Item {
            id: userPopupContent

            ListView {
                id: userList
                anchors.fill: parent
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                model: switchUserModel

                delegate: Item {
                    id: userDelegate

                    required property int index
                    required property string userName
                    required property string displayName
                    required property string iconPath
                    required property int sessionVt
                    required property bool isCurrent

                    width: ListView.view.width
                    height: 50

                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: userMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                    }

                    Rectangle {
                        id: userMask
                        anchors.left: parent.left
                        anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 38
                        height: 38
                        radius: 19
                        color: "white"
                        visible: false
                    }

                    Image {
                        id: userIcon
                        anchors.fill: userMask
                        source: fileUrl(iconPath)
                        sourceSize: Qt.size(38, 38)
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        visible: status === Image.Ready
                        layer.enabled: visible
                        layer.effect: OpacityMask {
                            maskSource: userMask
                        }
                    }

                    Rectangle {
                        anchors.fill: userMask
                        radius: 19
                        color: "#4f9e63"
                        visible: userIcon.status !== Image.Ready

                        Text {
                            anchors.centerIn: parent
                            text: displayName ? displayName.charAt(0).toUpperCase() : "?"
                            color: "white"
                            font.pixelSize: 16
                            font.bold: true
                        }
                    }

                    Column {
                        anchors.left: userMask.right
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            width: parent.width
                            text: displayName
                            color: "white"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: isCurrent ? qsTr("Current user")
                                : sessionVt >= 0 ? qsTr("Switch to session")
                                : qsTr("Log in via SDDM")
                            color: Qt.rgba(1, 1, 1, 0.6)
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: userMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            switchUserPopup.close()
                            if (isCurrent) {
                                passwordField.forceActiveFocus()
                                return
                            }
                            if (sessionVt >= 0) {
                                sessionsModel.switchUser(sessionVt, true)
                            } else {
                                sessionManagement.switchUser()
                            }
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: switchUserModel.count === 0
                text: qsTr("Loading users…")
                color: Qt.rgba(1, 1, 1, 0.6)
                font.pixelSize: 12
            }
        }
    }

    // -------------------------------------------------------- login panel

    Item {
        id: loginPanel
        width: 250
        height: 181
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        z: 3

        transform: Translate {
            id: panelTranslate
        }

        SequentialAnimation {
            id: shakeAnimation
            NumberAnimation { target: panelTranslate; property: "x"; from: 0; to: -12; duration: 45; easing.type: Easing.InOutQuad }
            NumberAnimation { target: panelTranslate; property: "x"; from: -12; to: 12; duration: 90; easing.type: Easing.InOutQuad }
            NumberAnimation { target: panelTranslate; property: "x"; from: 12; to: -8; duration: 70; easing.type: Easing.InOutQuad }
            NumberAnimation { target: panelTranslate; property: "x"; from: -8; to: 0; duration: 55; easing.type: Easing.InOutQuad }
        }

        Rectangle {
            id: avatarMask
            width: 80
            height: 80
            radius: width / 2
            color: "white"
            visible: false
        }

        DropShadow {
            anchors.fill: avatar
            source: avatarMask
            radius: 15
            samples: 15
            color: "#50000000"
            visible: avatar.visible
            z: -1
        }

        // The user's avatar is often a transparent GIF. Keep a white disc
        // behind it so transparent pixels read as white, like the original.
        Rectangle {
            id: avatarBackground
            anchors.fill: avatar
            radius: width / 2
            color: "white"
        }

        AnimatedImage {
            id: avatar
            width: 80
            height: 80
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            source: root.avatarSource
            fillMode: Image.PreserveAspectCrop
            playing: visible
            layer.enabled: true
            layer.effect: OpacityMask {
                maskSource: avatarMask
            }
            onStatusChanged: {
                if (status === Image.Error) {
                    source = "assets/images/.face.icon";
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: openUserSwitcher()
            }
        }

        Text {
            id: userNameText
            anchors.top: parent.top
            anchors.topMargin: 100
            anchors.horizontalCenter: parent.horizontalCenter
            text: kscreenlocker_userName
            color: "white"
            font.pixelSize: 20
            font.family: fontBold.name
            font.capitalization: Font.Capitalize
            font.weight: Font.DemiBold
            layer.enabled: true
            layer.effect: DropShadow {
                horizontalOffset: 1
                verticalOffset: 1
                radius: 10
                samples: 25
                color: "#26000000"
            }
        }

        TextField {
            id: passwordField
            width: 250
            height: 32
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 22
            anchors.horizontalCenter: parent.horizontalCenter

            color: "#fff"
            echoMode: TextInput.Password
            focus: true
            font.weight: Font.DemiBold
            placeholderText: ""
            horizontalAlignment: TextInput.AlignHCenter
            // Keep the centered text in the middle of the field while still
            // reserving room for the CapsLock icon on the right.
            leftPadding: 34
            rightPadding: 34
            selectByMouse: true

            onAccepted: root.submitPassword(text)

            background: Rectangle {
                color: "#fff"
                opacity: 0.2
                radius: 15
            }

            // The Breeze TextField style used by the greeter doesn't draw
            // placeholders here, so draw one ourselves. The message is shown
            // inside the field, matching the SDDM theme.
            Text {
                anchors.centerIn: parent
                width: parent.width - 44
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: root.message.length > 0 ? root.message : textConstants.password
                color: root.message.length > 0 ? "#FFFFFF" : "#B3FFFFFF"
                font: passwordField.font
                visible: passwordField.text.length === 0
            }

            Image {
                id: capsLockIcon
                width: 24
                height: 24
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                source: "assets/images/capslock.svg"
                fillMode: Image.PreserveAspectFit
                opacity: capsLockState.locked ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 150 }
                }
            }
        }

        Text {
            id: greetingLabel
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: textConstants.promptPassword
            color: "#fff"
            font.pointSize: 8
            font.bold: true
        }
    }

    // ------------------------------------------------------- background

    Image {
        id: wallpaper
        anchors.fill: parent
        source: "assets/background.jpg"
        fillMode: Image.PreserveAspectCrop
        z: -2
    }

    // Blurred pill behind the password field, matching the SDDM theme.
    FastBlur {
        anchors.fill: parent
        source: wallpaper
        radius: 32
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: blurMask
        }
        z: -1
    }

    Rectangle {
        id: blurMask
        anchors.fill: parent
        color: "transparent"
        visible: false

        Rectangle {
            width: passwordField.width + 8
            height: passwordField.height + 8
            radius: height / 2
            color: "black"
            x: passwordField.mapToItem(root, 0, 0).x - 4
            y: passwordField.mapToItem(root, 0, 0).y - 4
        }
    }
}
