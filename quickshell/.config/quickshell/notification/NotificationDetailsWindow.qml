pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets

import "../libs"
import "../services"
import "../theme"
import "../ui"

ModalDialog {
    id: root

    readonly property int entryId: ShellState.notificationDetailsEntryId
    readonly property int totalCount: NotificationStore.historyModel.count
    readonly property int currentIndex: (totalCount > 0 && entryId > 0) ? NotificationStore.findHistoryIndex(entryId) : -1
    readonly property bool hasPrev: currentIndex > 0
    readonly property bool hasNext: currentIndex >= 0 && currentIndex < totalCount - 1

    readonly property var entry: entryId > 0 ? NotificationStore.getEntryData(entryId) : null
    readonly property Notification liveNotification: entryId > 0 ? NotificationStore.getNotification(entryId) : null
    readonly property bool isCritical: entry ? entry.urgency === NotificationUrgency.Critical : false
    readonly property bool isLow: entry ? entry.urgency === NotificationUrgency.Low : false
    readonly property var catInfo: entry ? NotificationStore.categoryMeta(entry.category) : ({ label: "", icon: "" })

    // Slide transition state
    property int _slideDir: 1 // +1 = next (older), -1 = prev (newer)
    property int _pendingEntryId: -1

    function switchToEntry(targetId, direction) {
        if (targetId <= 0 || targetId === root.entryId)
            return;
        root._slideDir = direction >= 0 ? 1 : -1;
        root._pendingEntryId = targetId;

        if (Theme.reducedMotion) {
            ShellState.notificationDetailsEntryId = targetId;
            detailsFlick.contentY = 0;
            detailsReply.text = "";
            slideTransform.x = 0;
            slideContent.opacity = 1.0;
            return;
        }

        if (slideAnim.running) {
            slideAnim.stop();
            slideTransform.x = 0;
            slideContent.opacity = 1.0;
        }
        slideAnim.start();
    }

    function goPrev() {
        if (!root.hasPrev)
            return;
        let targetId = NotificationStore.getEntryIdAt(root.currentIndex - 1);
        if (targetId > 0)
            root.switchToEntry(targetId, -1);
    }

    function goNext() {
        if (!root.hasNext)
            return;
        let targetId = NotificationStore.getEntryIdAt(root.currentIndex + 1);
        if (targetId > 0)
            root.switchToEntry(targetId, 1);
    }

    function dismissCurrent() {
        let id = root.entryId;
        if (id <= 0)
            return;

        if (root.totalCount > 1 && root.currentIndex >= 0) {
            let nextIdx = (root.currentIndex < root.totalCount - 1) ? (root.currentIndex + 1) : (root.currentIndex - 1);
            let nextId = NotificationStore.getEntryIdAt(nextIdx);
            let dir = (nextIdx > root.currentIndex) ? 1 : -1;
            if (nextId > 0) {
                // Switch entryId before dismissing so NotificationStore._removeCompletely does not close the dialog
                ShellState.notificationDetailsEntryId = nextId;
                NotificationStore.dismissNotification(id);
                detailsFlick.contentY = 0;
                detailsReply.text = "";
                if (!Theme.reducedMotion) {
                    root._slideDir = dir;
                    slideInOnlyAnim.restart();
                }
                return;
            }
        }

        ShellState.closeNotificationDetails();
        NotificationStore.dismissNotification(id);
    }

    open: entryId > 0 && entry !== null
    screen: ShellState.resolveScreen(ShellState.activeScreen)
    dialogWidth: 560

    onOpenChanged: {
        if (open) {
            slideTransform.x = 0;
            slideContent.opacity = 1.0;
            detailsFlick.contentY = 0;
            closeBtn.forceActiveFocus();
        } else {
            slideAnim.stop();
            slideInOnlyAnim.stop();
            root._pendingEntryId = -1;
            slideTransform.x = 0;
            slideContent.opacity = 1.0;
        }
    }

    onDismissed: ShellState.closeNotificationDetails()

    SequentialAnimation {
        id: slideAnim

        ParallelAnimation {
            NumberAnimation {
                target: slideTransform
                property: "x"
                to: -root._slideDir * 36
                duration: Math.max(1, Math.round(Theme.animFast * 0.6))
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: slideContent
                property: "opacity"
                to: 0.0
                duration: Math.max(1, Math.round(Theme.animFast * 0.6))
                easing.type: Easing.InCubic
            }
        }

        ScriptAction {
            script: {
                if (root._pendingEntryId > 0) {
                    ShellState.notificationDetailsEntryId = root._pendingEntryId;
                    root._pendingEntryId = -1;
                }
                detailsFlick.contentY = 0;
                detailsReply.text = "";
                slideTransform.x = root._slideDir * 36;
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: slideTransform
                property: "x"
                to: 0
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: slideContent
                property: "opacity"
                to: 1.0
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }
    }

    ParallelAnimation {
        id: slideInOnlyAnim

        NumberAnimation {
            target: slideTransform
            property: "x"
            from: root._slideDir * 36
            to: 0
            duration: Theme.animNormal
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: slideContent
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: Theme.animNormal
            easing.type: Easing.OutCubic
        }
    }

    ColumnLayout {
        id: dialogRootCol
        Layout.fillWidth: true
        spacing: Theme.spaceMd

        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                ShellState.markKeyboardNav();
                return;
            }
            if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                ShellState.closeNotificationDetails();
                return;
            }

            let replyFocused = detailsReply.inputItem.activeFocus;
            let altHeld = (event.modifiers & Qt.AltModifier) !== 0;
            if (!replyFocused || altHeld) {
                if (event.key === Qt.Key_Left || event.key === Qt.Key_PageUp) {
                    event.accepted = true;
                    root.goPrev();
                } else if (event.key === Qt.Key_Right || event.key === Qt.Key_PageDown) {
                    event.accepted = true;
                    root.goNext();
                }
            }
        }

        // Top navigation bar (stationary during notification slide)
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm

            Text {
                text: "NOTIFICATION DETAILS"
                font.family: Theme.fontSans
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
                color: Theme.textMuted
                Layout.fillWidth: true
            }

            RowLayout {
                visible: root.totalCount > 0
                spacing: Theme.spaceXs

                IconButton {
                    id: prevBtn
                    icon: "󰅁"
                    iconSize: 13
                    buttonSize: 24
                    iconColor: Theme.textPrimary
                    disabled: !root.hasPrev
                    onClicked: root.goPrev()
                }

                Rectangle {
                    implicitWidth: navCountText.implicitWidth + 14
                    implicitHeight: 22
                    radius: Theme.radiusPill
                    color: Theme.subtleBg
                    border.width: 1
                    border.color: Theme.borderSubtle

                    Text {
                        id: navCountText
                        anchors.centerIn: parent
                        text: (root.currentIndex >= 0 ? (root.currentIndex + 1) : 1) + " / " + Math.max(1, root.totalCount)
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.Medium
                        color: Theme.textSecondary
                    }
                }

                IconButton {
                    id: nextBtn
                    icon: "󰅂"
                    iconSize: 13
                    buttonSize: 24
                    iconColor: Theme.textPrimary
                    disabled: !root.hasNext
                    onClicked: root.goNext()
                }
            }
        }

        // Clipped sliding viewport for the previewed notification
        Item {
            id: slideViewport
            Layout.fillWidth: true
            implicitHeight: slideContent.implicitHeight
            clip: true

            ColumnLayout {
                id: slideContent
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: Theme.spaceMd

                transform: Translate {
                    id: slideTransform
                    x: 0
                }

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceMd

                    Rectangle {
                        implicitWidth: 38
                        implicitHeight: 38
                        radius: Theme.radiusMd
                        color: root.isCritical ? Theme.dangerSubtle : Theme.subtleBg
                        border.width: 1
                        border.color: root.isCritical ? Theme.dangerBorder : Theme.borderSubtle

                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 24
                            visible: root.entry && root.entry.appIcon && root.entry.appIcon.length > 0
                            source: (root.entry && root.entry.appIcon) ? LibIcon.getIconPath(root.entry.appIcon) : ""
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !root.entry || !root.entry.appIcon || root.entry.appIcon.length === 0
                            text: root.catInfo.icon.length > 0 ? root.catInfo.icon : "󰂚"
                            font.family: Theme.fontIcon
                            font.pixelSize: 18
                            color: root.isCritical ? Theme.dangerHover : Theme.textSecondary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: root.entry ? root.entry.appName : ""
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontMd
                            font.weight: Font.DemiBold
                            color: Theme.textPrimary
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: root.entry
                                ? (Qt.formatDateTime(new Date(root.entry.receivedAtMs), "ddd, MMM d · HH:mm:ss")
                                   + " (" + NotificationStore.formatRelativeTime(root.entry.receivedAtMs, null) + ")")
                                : ""
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontXs
                            color: Theme.textMuted
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    // Category badge
                    Rectangle {
                        visible: root.catInfo.label.length > 0
                        implicitWidth: detCatRow.implicitWidth + 12
                        implicitHeight: 22
                        radius: Theme.radiusPill
                        color: Theme.subtleBg
                        border.width: 1
                        border.color: Theme.borderSubtle

                        RowLayout {
                            id: detCatRow
                            anchors.centerIn: parent
                            spacing: 4

                            Text {
                                text: root.catInfo.icon
                                font.family: Theme.fontIcon
                                font.pixelSize: 11
                                color: Theme.textSecondary
                            }

                            Text {
                                text: root.entry && root.entry.category ? root.entry.category : root.catInfo.label
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.fontXs
                                color: Theme.textSecondary
                            }
                        }
                    }

                    // Urgency badge
                    Rectangle {
                        implicitWidth: detUrgLabel.implicitWidth + 12
                        implicitHeight: 22
                        radius: Theme.radiusPill
                        color: root.isCritical ? Theme.dangerSubtle : Theme.subtleBg
                        border.width: 1
                        border.color: root.isCritical ? Theme.dangerBorder : Theme.borderSubtle

                        Text {
                            id: detUrgLabel
                            anchors.centerIn: parent
                            text: root.isCritical ? "Critical" : (root.isLow ? "Low" : "Normal")
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontXs
                            font.weight: Font.DemiBold
                            color: root.isCritical ? Theme.dangerHover : (root.isLow ? Theme.textMuted : Theme.textSecondary)
                        }
                    }
                }

                Separator {
                    Layout.fillWidth: true
                }

                // Scrollable title, image, and full body
                Flickable {
                    id: detailsFlick
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(320, Math.max(100, detailsCol.implicitHeight))
                    contentWidth: width
                    contentHeight: detailsCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: detailsCol
                        width: parent.width
                        spacing: Theme.spaceMd

                        Text {
                            visible: root.entry && root.entry.summary.length > 0
                            Layout.fillWidth: true
                            text: root.entry ? root.entry.summary : ""
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontLg
                            font.weight: Font.DemiBold
                            color: Theme.textPrimary
                            wrapMode: Text.Wrap
                        }

                        ClippingRectangle {
                            visible: root.entry && root.entry.image && root.entry.image.length > 0
                            Layout.alignment: Qt.AlignLeft
                            implicitWidth: Math.min(260, detailsCol.width)
                            implicitHeight: 150
                            radius: Theme.radiusMd
                            color: Theme.surfaceRaised

                            Image {
                                anchors.fill: parent
                                source: (root.entry && root.entry.image) ? Qt.url(root.entry.image) : ""
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                smooth: true
                            }
                        }

                        Text {
                            visible: root.entry && root.entry.body.length > 0
                            Layout.fillWidth: true
                            text: root.entry ? NotificationStore.formatBody(root.entry.body) : ""
                            textFormat: Text.StyledText
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontMd
                            color: Theme.textSecondary
                            linkColor: Theme.accentHover
                            wrapMode: Text.Wrap
                            lineHeight: 1.4

                            onLinkActivated: function (link) {
                                Qt.openUrlExternally(link);
                            }
                        }
                    }
                }

                // Notification actions (kept completely separate from opening details)
                Flow {
                    visible: (root.liveNotification && root.liveNotification.actions && root.liveNotification.actions.length > 0) || false
                    Layout.fillWidth: true
                    spacing: Theme.spaceSm

                    Repeater {
                        model: root.liveNotification ? root.liveNotification.actions : []

                        delegate: ActionButton {
                            required property NotificationAction modelData
                            text: modelData.text || modelData.identifier
                            compact: true
                            variant: "secondary"
                            onClicked: modelData.invoke()
                        }
                    }
                }

                // Inline reply inside details window if supported
                RowLayout {
                    visible: root.entry ? root.entry.hasInlineReply : false
                    Layout.fillWidth: true
                    spacing: Theme.spaceSm

                    TextFieldBox {
                        id: detailsReply
                        Layout.fillWidth: true
                        placeholderText: root.entry ? root.entry.inlineReplyPlaceholder : "Write a reply…"
                        onAccepted: sendDetailsReply()
                        onEscapePressed: ShellState.closeNotificationDetails()

                        function sendDetailsReply() {
                            let msg = detailsReply.text.trim();
                            if (msg.length === 0 || !root.liveNotification)
                                return;
                            root.liveNotification.sendInlineReply(msg);
                            detailsReply.text = "";
                        }
                    }

                    ActionButton {
                        text: "Send"
                        variant: "primary"
                        disabled: detailsReply.text.trim().length === 0
                        onClicked: detailsReply.sendDetailsReply()
                    }
                }
            }
        }

        Separator {
            Layout.fillWidth: true
        }

        // Footer: Dismiss & Close (stationary during notification slide)
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm

            ActionButton {
                text: "Dismiss Notification"
                icon: "󰆴"
                variant: "ghost"
                onClicked: root.dismissCurrent()
            }

            Item {
                Layout.fillWidth: true
            }

            ActionButton {
                id: closeBtn
                text: "Close"
                variant: "secondary"
                onClicked: ShellState.closeNotificationDetails()
            }
        }
    }
}
