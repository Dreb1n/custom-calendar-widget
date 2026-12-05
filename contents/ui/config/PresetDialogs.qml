pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: dialogsRoot

    required property real hostWidth
    required property real hostHeight
    required property var pendingCommands

    signal applyImportRequested(string jsonText)
    signal importFileSelected(url fileUrl)
    signal exportFileSelected(url fileUrl, string jsonText)
    signal auditCancelled()
    signal auditConfirmed(bool keepCommands)

    function openExport(jsonText) {
        exportJsonArea.text = jsonText;
        copyNotification.visible = false;
        exportPresetDialog.title = i18n("Export Design Preset");
        exportPresetDialog.open();
    }

    function markExportSaved() {
        exportPresetDialog.title = i18n("Export Design Preset (Saved!)");
    }

    function openImport() {
        importJsonArea.text = "";
        importPresetDialog.statusMessage = "";
        importPresetDialog.isError = false;
        importPresetDialog.open();
    }

    function setImportText(txt) {
        importJsonArea.text = txt;
    }

    function setImportStatus(msg, isErr) {
        importPresetDialog.statusMessage = msg;
        importPresetDialog.isError = isErr;
    }

    function closeImport() {
        importPresetDialog.close();
    }

    function openSecurityAudit() {
        commandSecurityAuditDialog.open();
    }

    Dialog {
        id: exportPresetDialog

        title: i18n("Export Design Preset")
        modal: true
        anchors.centerIn: parent
        width: Math.min(dialogsRoot.hostWidth * 0.9, 580)
        height: Math.min(dialogsRoot.hostHeight * 0.9, 420)
        standardButtons: Dialog.Close

        ColumnLayout {
            anchors.fill: parent
            spacing: 8

            Label {
                text: i18n("Copy this JSON preset snippet to share your design with others:")
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true

                TextEdit {
                    id: exportJsonArea

                    font.family: "Monospace"
                    font.pixelSize: 12
                    wrapMode: TextEdit.Wrap
                    readOnly: true
                    selectByMouse: true
                    color: Kirigami.Theme.textColor
                }
            }

            RowLayout {
                Layout.fillWidth: true

                Button {
                    text: i18n("📋 Copy to Clipboard")
                    icon.name: "edit-copy"
                    onClicked: {
                        exportJsonArea.selectAll();
                        exportJsonArea.copy();
                        copyNotification.visible = true;
                    }
                }

                Label {
                    id: copyNotification

                    text: i18n("Copied!")
                    color: Kirigami.Theme.positiveTextColor
                    visible: false
                }

                Item {
                    Layout.fillWidth: true
                }

                Button {
                    text: i18n("📂 Save to File...")
                    icon.name: "document-save-as"
                    onClicked: {
                        exportFileDialog.open();
                    }
                }
            }
        }
    }

    Dialog {
        id: importPresetDialog

        property string statusMessage: ""
        property bool isError: false

        title: i18n("Import Design Preset")
        modal: true
        anchors.centerIn: parent
        width: Math.min(dialogsRoot.hostWidth * 0.9, 580)
        height: Math.min(dialogsRoot.hostHeight * 0.9, 420)
        standardButtons: Dialog.Close

        ColumnLayout {
            anchors.fill: parent
            spacing: 8

            Label {
                text: i18n("Paste a JSON preset string below or load from a file:")
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true

                TextEdit {
                    id: importJsonArea

                    font.family: "Monospace"
                    font.pixelSize: 12
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    color: Kirigami.Theme.textColor
                }
            }

            Label {
                text: importPresetDialog.statusMessage
                color: importPresetDialog.isError ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.positiveTextColor
                visible: importPresetDialog.statusMessage.length > 0
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            RowLayout {
                Layout.fillWidth: true

                Button {
                    text: i18n("📂 Load from File...")
                    icon.name: "document-open"
                    onClicked: {
                        importFileDialog.open();
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                Button {
                    text: i18n("🚀 Apply Preset")
                    icon.name: "dialog-ok-apply"
                    highlighted: true
                    onClicked: {
                        dialogsRoot.applyImportRequested(importJsonArea.text);
                    }
                }
            }
        }
    }

    FileDialog {
        id: importFileDialog

        title: i18n("Open Preset File")
        fileMode: FileDialog.OpenFile
        nameFilters: [i18n("JSON Files (*.json)"), i18n("All Files (*)")]
        onAccepted: {
            dialogsRoot.importFileSelected(selectedFile);
        }
    }

    FileDialog {
        id: exportFileDialog

        title: i18n("Save Preset File")
        fileMode: FileDialog.SaveFile
        nameFilters: [i18n("JSON Files (*.json)"), i18n("All Files (*)")]
        onAccepted: {
            dialogsRoot.exportFileSelected(selectedFile, exportJsonArea.text);
        }
    }

    Dialog {
        id: commandSecurityAuditDialog

        title: i18n("⚠️ Security Review: Executable Commands Detected")
        modal: true
        anchors.centerIn: parent
        width: Math.min(dialogsRoot.hostWidth * 0.95, 580)
        height: Math.min(dialogsRoot.hostHeight * 0.95, 450)
        standardButtons: Dialog.NoButton

        ColumnLayout {
            anchors.fill: parent
            spacing: 10

            Label {
                text: i18n("The imported layout contains custom shell commands that will execute when rows are clicked. Please review them carefully:")
                wrapMode: Text.WordWrap
                font.bold: true
                color: Kirigami.Theme.neutralTextColor
                Layout.fillWidth: true
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: auditCommandsListView

                    model: dialogsRoot.pendingCommands
                    clip: true
                    spacing: 6

                    delegate: Rectangle {
                        required property var modelData

                        width: auditCommandsListView.width
                        implicitHeight: col.implicitHeight + 12
                        color: Kirigami.Theme.alternateBackgroundColor
                        border.color: Kirigami.Theme.focusColor
                        radius: 6

                        Column {
                            id: col

                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 4

                            Text {
                                text: "Row " + modelData.rowIndex + " ('" + modelData.fmt + "')"
                                color: Kirigami.Theme.disabledTextColor
                                font.pixelSize: 11
                                font.bold: true
                            }

                            Text {
                                text: modelData.cmd
                                color: Kirigami.Theme.negativeTextColor
                                font.family: "Monospace"
                                font.pixelSize: 12
                                wrapMode: Text.Wrap
                                width: parent.width
                            }
                        }
                    }
                }
            }

            Label {
                text: i18n("Do you trust the author of this preset and want to enable these click commands?")
                wrapMode: Text.WordWrap
                font.pixelSize: 12
                Layout.fillWidth: true
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Button {
                    text: i18n("Cancel Import")
                    icon.name: "dialog-cancel"
                    onClicked: {
                        commandSecurityAuditDialog.close();
                        dialogsRoot.auditCancelled();
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                Button {
                    text: i18n("Import (Strip Commands)")
                    icon.name: "edit-clear"
                    onClicked: {
                        dialogsRoot.auditConfirmed(false);
                        commandSecurityAuditDialog.close();
                    }
                }

                Button {
                    text: i18n("Trust & Enable Commands")
                    icon.name: "security-high"
                    highlighted: true
                    onClicked: {
                        dialogsRoot.auditConfirmed(true);
                        commandSecurityAuditDialog.close();
                    }
                }
            }
        }
    }
}
