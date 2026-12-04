import QtQuick
import QtQuick.Controls

// Asked once, the first time an empty notes folder is opened: start it the
// AI-first way (numbered folders and rules for agents) or the traditional
// way (Daily, Meetings and your own folders), or copy in notes already kept
// in a repository on GitHub or elsewhere, so a new computer joins the same
// history instead of starting its own. Settings can change it later.
Dialog {
    id: root
    objectName: "layoutChoiceDialog"

    property bool darkMode: true
    property color textColor: darkMode ? "#d0d0d0" : "#42464c"
    property color strongTextColor: darkMode ? "#eeeeee" : "#222324"
    property color activeButtonColor: "#428bca"
    property int containerWidth: 520
    property int containerHeight: 420
    property real textScale: 1
    property color mutedColor: darkMode ? "#909191" : "#6b6f75"
    property color fieldColor: root.themeTokens["ui.field"] || (darkMode ? "#202020" : "#f6f6f6")
    property color borderColor: root.themeTokens["ui.border"] || (darkMode ? "#343434" : "#d8d8d8")
    readonly property color errorColor: darkMode ? "#e8a0a0" : "#a03030"
    // The second page: the repository's address, while copying.
    property bool copying: false
    property bool waiting: false
    property string feedback: ""
    readonly property var themeTokens: typeof backend !== "undefined" && backend !== null ? backend.themeTokens : ({})

    // "numbered" or "traditional".
    signal chosen(string layout)

    modal: true
    focus: true
    // One of the two must be picked; there is no wrong answer to dismiss.
    closePolicy: Popup.NoAutoClose

    onOpened: {
        copying = false;
        waiting = false;
        feedback = "";
        aiButton.forceActiveFocus();
    }
    width: Math.min(520, containerWidth - 48)
    x: Math.round((containerWidth - width) / 2)
    y: Math.round((containerHeight - height) / 2)
    padding: 20

    function pick(layout) {
        root.close();
        root.chosen(layout);
    }

    function showCopying() {
        copying = true;
        feedback = "";
        addressInput.forceActiveFocus();
    }

    function copyNotes() {
        if (waiting)
            return;
        feedback = "";
        if (!sync.cloneInto(addressInput.text)) {
            feedback = sync.lastError();
            return;
        }
        waiting = true;
    }

    Connections {
        target: sync
        enabled: root.waiting
        function onSynced(ok, updatedFiles) {
            root.waiting = false;
            if (!ok) {
                root.feedback = sync.message;
                return;
            }
            // The copied notes bring their own folders.
            root.pick(vault.hasNumberedLayout() ? "numbered" : "traditional");
        }
    }

    Shortcut {
        sequence: "Alt+A"
        enabled: root.opened && !root.copying
        onActivated: aiButton.clicked()
    }

    Shortcut {
        sequence: "Alt+T"
        enabled: root.opened && !root.copying
        onActivated: traditionalButton.clicked()
    }

    Shortcut {
        sequence: "Alt+G"
        enabled: root.opened && !root.copying
        onActivated: githubButton.clicked()
    }

    background: Rectangle {
        color: root.themeTokens["ui.raised"] || (root.darkMode ? "#1a1a1a" : "#ffffff")
        border.color: root.themeTokens["ui.border"] || (root.darkMode ? "#343434" : "#d8d8d8")
        radius: 0
    }

    component Body: Label {
        width: parent.width
        color: root.textColor
        wrapMode: Text.Wrap
        textFormat: Text.StyledText
        font.family: Qt.application.font.family
        font.pixelSize: Math.round(13 * root.textScale)
    }

    contentItem: Column {
        spacing: 12

        Label {
            visible: !root.copying
            text: "How should this notes folder start?"
            color: root.strongTextColor
            font.family: Qt.application.font.family
            font.pixelSize: Math.round(16 * root.textScale)
            font.bold: true
        }

        Body {
            visible: !root.copying
            text: "<b>AI-first</b>: numbered folders that you and AI agents both find "
                  + "your way around: 01-system (your rules for agents), 02-context, "
                  + "03-projects (daily and meeting notes go here), 04-outputs and 99-archive."
        }

        Body {
            visible: !root.copying
            text: "<b>Traditional</b>: just your notes. Daily, meeting and literature notes "
                  + "get their own folders the first time you make one, and the rest is up to you."
        }

        Body {
            visible: !root.copying
            text: "<b>My notes are on GitHub</b>: you already keep your notes in a repository, synced from "
                  + "another computer. Copy them into this folder, and this computer joins the same history."
        }

        Body {
            visible: !root.copying
            text: "Settings can change this for new folders later."
            opacity: 0.75
        }

        // ── Copying notes from a repository ─────────────────────────────────
        Label {
            visible: root.copying
            text: "Copy your notes into this folder"
            color: root.strongTextColor
            font.family: Qt.application.font.family
            font.pixelSize: Math.round(16 * root.textScale)
            font.bold: true
        }

        Body {
            visible: root.copying
            text: "The address of the repository that holds your notes, as on the other computer. "
                  + "A private repository needs git to be signed in: git asks, or uses the sign-in you have."
        }

        Rectangle {
            visible: root.copying
            width: parent.width
            height: Math.round(30 * root.textScale)
            color: root.fieldColor
            border.color: addressInput.activeFocus ? root.activeButtonColor : root.borderColor

            TextInput {
                id: addressInput
                objectName: "cloneAddressField"
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                selectByMouse: true
                enabled: !root.waiting
                color: root.textColor
                font.family: Qt.application.font.family
                font.pixelSize: Math.round(13 * root.textScale)
                Keys.onReturnPressed: root.copyNotes()
                Keys.onEnterPressed: root.copyNotes()
                Keys.onEscapePressed: root.copying = false

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: addressInput.text.length === 0
                    text: "https://github.com/you/notes.git"
                    color: root.mutedColor
                    font: addressInput.font
                }
            }
        }

        Body {
            objectName: "cloneFeedback"
            visible: root.copying && (root.waiting || root.feedback.length > 0)
            text: root.waiting ? "Copying your notes…" : root.feedback
            textFormat: Text.PlainText
            color: root.waiting ? root.textColor : root.errorColor
        }
    }

    footer: Item {
        implicitHeight: dialogButtons.implicitHeight + 20

        Row {
            id: dialogButtons
            anchors.right: parent.right
            anchors.rightMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            SquareDialogButton {
                objectName: "cloneBackButton"
                visible: root.copying
                enabled: !root.waiting
                text: "Back"
                darkMode: root.darkMode
                textScale: root.textScale
                labelColor: root.textColor
                onClicked: root.copying = false
            }

            SquareDialogButton {
                objectName: "copyNotesButton"
                visible: root.copying
                enabled: !root.waiting && addressInput.text.trim().length > 0
                text: "Copy notes"
                primary: true
                darkMode: root.darkMode
                textScale: root.textScale
                activeColor: root.activeButtonColor
                onClicked: root.copyNotes()
            }

            SquareDialogButton {
                id: githubButton
                objectName: "notesOnGitHubButton"
                visible: !root.copying
                text: "My notes are on GitHub"
                formattedText: "My notes are on <u>G</u>itHub"
                darkMode: root.darkMode
                textScale: root.textScale
                labelColor: root.textColor
                KeyNavigation.right: traditionalButton
                KeyNavigation.tab: traditionalButton
                onClicked: root.showCopying()
            }

            SquareDialogButton {
                id: traditionalButton
                visible: !root.copying
                objectName: "traditionalLayoutButton"
                text: "Traditional"
                formattedText: "<u>T</u>raditional"
                darkMode: root.darkMode
                textScale: root.textScale
                labelColor: root.textColor
                KeyNavigation.left: githubButton
                KeyNavigation.right: aiButton
                KeyNavigation.tab: aiButton
                onClicked: root.pick("traditional")
            }

            SquareDialogButton {
                id: aiButton
                objectName: "aiFirstLayoutButton"
                visible: !root.copying
                text: "AI-first"
                formattedText: "<u>A</u>I-first"
                primary: true
                darkMode: root.darkMode
                textScale: root.textScale
                activeColor: root.activeButtonColor
                KeyNavigation.left: traditionalButton
                KeyNavigation.tab: githubButton
                onClicked: root.pick("numbered")
            }
        }
    }
}
