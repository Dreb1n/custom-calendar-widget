import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import "../WidgetHelpers.js" as WidgetHelpers

Frame {
    id: delegateFrame

    property bool isItemShape: (model.isShape === true || model.isShape === "true") && (model.format === undefined || model.format === "")
    readonly property var fillTypeModel: [i18n("None"), i18n("Solid Color"), i18n("Media File (Image/GIF/Video)")]
    readonly property int effFillType: model.fillType !== undefined ? parseInt(model.fillType, 10) : 1
    readonly property int rowIndex: index
    readonly property var effectsList: {
        let _ej = model.effectsJson;
        let _e = model.effect;
        let _ec = model.effectColor;
        let _es = model.effectSize;
        let _eo = model.effectOpacity;
        let _g = model.glow;
        return WidgetHelpers.resolveRowEffects(model);
    }

    function setEffectsArray(arr) {
        let rIdx = delegateFrame.rowIndex;
        let clean = [];
        for (let i = 0; i < arr.length; i++) {
            let it = arr[i];
            if (!it || !it.type || it.type === "none")
                continue;
            clean.push({
                "type": String(it.type),
                "color": it.color !== undefined ? String(it.color) : "",
                "size": it.size !== undefined ? Number(it.size) : 2,
                "opacity": it.opacity !== undefined ? Number(it.opacity) : 1,
                "speed": (it.speed !== undefined && !isNaN(it.speed)) ? Number(it.speed) : 1.0
            });
        }
        rowsModel.setProperty(rIdx, "effectsJson", JSON.stringify(clean));
        if (clean.length > 0) {
            rowsModel.setProperty(rIdx, "effect", clean[0].type);
            rowsModel.setProperty(rIdx, "effectColor", clean[0].color);
            rowsModel.setProperty(rIdx, "effectSize", clean[0].size);
            rowsModel.setProperty(rIdx, "effectOpacity", clean[0].opacity);
            rowsModel.setProperty(rIdx, "glow", clean.some(function(x) { return x.type === "glow"; }));
            rowsModel.setProperty(rIdx, "showEffect", true);
        } else {
            rowsModel.setProperty(rIdx, "effect", "none");
            rowsModel.setProperty(rIdx, "effectColor", "");
            rowsModel.setProperty(rIdx, "effectSize", 2);
            rowsModel.setProperty(rIdx, "effectOpacity", 1);
            rowsModel.setProperty(rIdx, "glow", false);
            rowsModel.setProperty(rIdx, "showEffect", false);
        }
        rowsModel.saveToJson();
    }

    function applyAddOption(val) {
        const rIdx = delegateFrame.rowIndex;
        if (val === "scriptCommand") {
            rowsModel.setProperty(rIdx, "scriptCommand", delegateFrame.isItemShape ? "echo 'Status OK'" : "date +%S");
            rowsModel.setProperty(rIdx, "scriptInterval", delegateFrame.isItemShape ? 5000 : 1000);
            rowsModel.setProperty(rIdx, "scriptPrefix", "");
            rowsModel.setProperty(rIdx, "scriptSuffix", "");
            rowsModel.setProperty(rIdx, "scriptRegex", "");
            rowsModel.setProperty(rIdx, "showScriptCommand", true);
        } else if (val === "timeZone") {
            rowsModel.setProperty(rIdx, "timeZone", "UTC");
            rowsModel.setProperty(rIdx, "showTimeZone", true);
        } else if (val === "locale") {
            rowsModel.setProperty(rIdx, "locale", "ja_JP");
            rowsModel.setProperty(rIdx, "showLocale", true);
        } else if (val === "clickCommand") {
            rowsModel.setProperty(rIdx, "clickCommand", "kcalc");
            rowsModel.setProperty(rIdx, "showClickCommand", true);
        } else if (val === "fontFamily") {
            rowsModel.setProperty(rIdx, "fontFamily", sharedFontModel.count > 1 ? sharedFontModel.get(1).fontName : "Sans Serif");
            rowsModel.setProperty(rIdx, "showFontFamily", true);
        } else if (val === "weight") {
            rowsModel.setProperty(rIdx, "weight", "700");
            rowsModel.setProperty(rIdx, "showWeight", true);
        } else if (val === "align") {
            rowsModel.setProperty(rIdx, "align", "left");
            rowsModel.setProperty(rIdx, "showAlign", true);
        } else if (val === "opacity") {
            rowsModel.setProperty(rIdx, "opacity", 0.8);
            rowsModel.setProperty(rIdx, "showOpacity", true);
        } else if (val === "offsets") {
            rowsModel.setProperty(rIdx, "offsetWidth", 10);
            rowsModel.setProperty(rIdx, "offsetX", 10);
            rowsModel.setProperty(rIdx, "offsetHeight", -10);
            rowsModel.setProperty(rIdx, "topMargin", -10);
            rowsModel.setProperty(rIdx, "showOffsets", true);
        } else if (val === "rotation") {
            rowsModel.setProperty(rIdx, "rotation", 45);
            rowsModel.setProperty(rIdx, "showRotation", true);
        } else if (val === "letterSpacing") {
            rowsModel.setProperty(rIdx, "letterSpacing", 2);
            rowsModel.setProperty(rIdx, "showLetterSpacing", true);
        } else if (val === "effect") {
            delegateFrame.setEffectsArray([{
                "type": "glow",
                "color": "",
                "size": 2,
                "opacity": 1
            }]);
            return;
        } else if (val === "overlay") {
            rowsModel.setProperty(rIdx, "overlayType", 1);
            rowsModel.setProperty(rIdx, "overlayColor", "#000000");
            rowsModel.setProperty(rIdx, "overlayOpacity", 0.5);
            rowsModel.setProperty(rIdx, "overlayFile", "");
            rowsModel.setProperty(rIdx, "showOverlay", true);
        }
        rowsModel.saveToJson();
    }

    function updateEffectAt(effIdx, patch) {
        let list = delegateFrame.effectsList.slice();
        if (effIdx < 0 || effIdx >= list.length)
            return;
        let cur = list[effIdx];
        let updated = {
            "type": patch.type !== undefined ? patch.type : cur.type,
            "color": patch.color !== undefined ? patch.color : cur.color,
            "size": patch.size !== undefined ? patch.size : cur.size,
            "opacity": patch.opacity !== undefined ? patch.opacity : cur.opacity
        };
        if (updated.type === "none")
            list.splice(effIdx, 1);
        else
            list[effIdx] = updated;
        setEffectsArray(list);
    }

    Layout.fillWidth: true
    padding: 8

    ColumnLayout {
        // --- Dynamic Optional Setting Rows (Only visible when set) ---

        anchors.fill: parent
        spacing: 6

        // Header Row (Row title + Reorder & Remove controls)
        RowLayout {
            Layout.fillWidth: true

            Label {
                text: delegateFrame.isItemShape ? (i18n("Shape ") + (index + 1)) : (i18n("Row ") + (index + 1))
                font.bold: true
            }

            Label {
                text: i18n("ID:")
                leftPadding: 6
            }

            TextField {
                id: rowIdInput
                Layout.preferredWidth: 90
                placeholderText: delegateFrame.isItemShape ? i18n("e.g. icon") : i18n("e.g. temp")
                onTextEdited: {
                    if (configPage.isLoaded) {
                        rowsModel.setProperty(index, "rowId", text);
                        rowsModel.saveToJson();
                    }
                }

                Binding on text {
                    value: model.rowId !== undefined ? String(model.rowId) : ""
                }
            }

            Item {
                Layout.fillWidth: true
            }

            Button {
                text: i18n("▲")
                enabled: index > 0
                onClicked: {
                    rowsModel.moveRow(index, index - 1);
                }
            }

            Button {
                text: i18n("▼")
                enabled: index < rowsModel.count - 1
                onClicked: {
                    rowsModel.moveRow(index, index + 1);
                }
            }

            Button {
                text: i18n("Duplicate")
                icon.name: "edit-copy"
                onClicked: {
                    rowsModel.duplicateRow(index);
                }
            }

            Button {
                text: i18n("Remove")
                enabled: rowsModel.count > 1
                onClicked: {
                    rowsModel.removeRow(index);
                }
            }

        }

        // Shape Always-Visible Controls
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: delegateFrame.isItemShape

            Label {
                text: i18n("Shape:")
            }

            ComboBox {
                id: shapeCombo

                textRole: "text"
                valueRole: "value"
                model: shapeTypesModel
                currentIndex: {
                    let st = model.shapeType || "circle";
                    for (let s = 0; s < shapeTypesModel.count; s++) {
                        if (shapeTypesModel.get(s).value === st)
                            return s;

                    }
                    return 0;
                }
                onActivated: function(sIdx) {
                    if (sIdx >= 0 && sIdx < shapeTypesModel.count) {
                        rowsModel.setProperty(index, "shapeType", shapeTypesModel.get(sIdx).value);
                        rowsModel.saveToJson();
                    }
                }
            }

            Label {
                text: i18n("W:")
            }

            SpinBox {
                from: 1
                to: 1000
                stepSize: 5
                value: model.shapeWidth || 100
                onValueModified: {
                    rowsModel.setProperty(index, "shapeWidth", value);
                    rowsModel.saveToJson();
                }
            }

            Label {
                text: i18n("H:")
            }

            SpinBox {
                from: 1
                to: 1000
                stepSize: 5
                value: model.shapeHeight || 100
                onValueModified: {
                    rowsModel.setProperty(index, "shapeHeight", value);
                    rowsModel.saveToJson();
                }
            }

            Label {
                text: i18n("Fill Type:")
            }

            ComboBox {
                id: shapeFillTypeCombo

                Layout.preferredWidth: 160
                model: delegateFrame.fillTypeModel
                onActivated: function(fIdx) {
                    if (configPage.isLoaded) {
                        rowsModel.setProperty(index, "fillType", fIdx);
                        rowsModel.saveToJson();
                    }
                }

                Binding on currentIndex {
                    value: delegateFrame.effFillType
                }
            }

            Label {
                text: i18n("Color:")
                visible: delegateFrame.effFillType !== 2
            }

            Rectangle {
                visible: delegateFrame.effFillType !== 2
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                radius: 4
                color: model.color || "#3b82f6"
                border.color: Kirigami.Theme.disabledTextColor
                border.width: 1

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        configPage.openColorPicker(model.color || "#3b82f6", function(hex) {
                            if (configPage.isLoaded) {
                                rowsModel.setProperty(index, "color", hex);
                                rowsModel.saveToJson();
                            }
                        });
                    }
                }
            }

            TextField {
                visible: delegateFrame.effFillType !== 2
                Layout.preferredWidth: 80
                placeholderText: "#3b82f6"
                onTextEdited: {
                    if (configPage.isLoaded) {
                        rowsModel.setProperty(index, "color", text);
                        rowsModel.saveToJson();
                    }
                }

                Binding on text {
                    value: model.color || "#3b82f6"
                }
            }

            ComboBox {
                id: addShapeOptionCombo

                textRole: "text"
                model: [{
                    "text": i18n("+ Add Option..."),
                    "value": ""
                }, {
                    "text": i18n("Inline Script Polling"),
                    "value": "scriptCommand"
                }, {
                    "text": i18n("Click Command"),
                    "value": "clickCommand"
                }, {
                    "text": i18n("Alignment"),
                    "value": "align"
                }, {
                    "text": i18n("Opacity"),
                    "value": "opacity"
                }, {
                    "text": i18n("Offsets (X/Y)"),
                    "value": "offsets"
                }, {
                    "text": i18n("Rotation (°)"),
                    "value": "rotation"
                }, {
                    "text": i18n("Shape Effect"),
                    "value": "effect"
                }, {
                    "text": i18n("Overlay Layer"),
                    "value": "overlay"
                }]
                currentIndex: 0
                onActivated: function(idx) {
                    if (idx <= 0)
                        return ;

                    delegateFrame.applyAddOption(addShapeOptionCombo.model[idx].value);
                    currentIndex = 0;
                }
            }

        }

        // Core Always-Visible Controls (Format, Font Size, Text Color, + Add Option...)
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: !delegateFrame.isItemShape

            Label {
                text: i18n("Format:")
            }

            TextField {
                Layout.fillWidth: true
                placeholderText: "e.g. dddd, do [of] mmm yyy, H:i"
                onTextEdited: {
                    if (configPage.isLoaded) {
                        rowsModel.setProperty(index, "format", text);
                        rowsModel.saveToJson();
                    }
                }

                Binding on text {
                    value: model.format || ""
                }

            }

            Label {
                text: i18n("Size:")
            }

            SpinBox {
                from: 1
                to: 1000
                value: model.fontSize || 24
                onValueModified: {
                    rowsModel.setProperty(index, "fontSize", value);
                    rowsModel.saveToJson();
                }
            }

            Label {
                text: i18n("Fill Type:")
            }

            ComboBox {
                id: rowFillTypeCombo

                Layout.preferredWidth: 160
                model: delegateFrame.fillTypeModel
                onActivated: function(fIdx) {
                    if (configPage.isLoaded) {
                        rowsModel.setProperty(index, "fillType", fIdx);
                        rowsModel.saveToJson();
                    }
                }

                Binding on currentIndex {
                    value: delegateFrame.effFillType
                }
            }

            Label {
                text: i18n("Color:")
                visible: delegateFrame.effFillType !== 2
            }

            Rectangle {
                visible: delegateFrame.effFillType !== 2
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                radius: 4
                color: model.color || "#ffffff"
                border.color: Kirigami.Theme.disabledTextColor
                border.width: 1

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        configPage.openColorPicker(model.color || "#ffffff", function(hex) {
                            if (configPage.isLoaded) {
                                rowsModel.setProperty(index, "color", hex);
                                rowsModel.saveToJson();
                            }
                        });
                    }
                }
            }

            TextField {
                visible: delegateFrame.effFillType !== 2
                Layout.preferredWidth: 80
                placeholderText: "#ffffff"
                onTextEdited: {
                    if (configPage.isLoaded) {
                        rowsModel.setProperty(index, "color", text);
                        rowsModel.saveToJson();
                    }
                }

                Binding on text {
                    value: model.color || "#ffffff"
                }
            }

            ComboBox {
                id: addOptionCombo

                textRole: "text"
                valueRole: "value"
                model: [{
                    "text": i18n("+ Add Option..."),
                    "value": ""
                }, {
                    "text": i18n("Inline Script Polling"),
                    "value": "scriptCommand"
                }, {
                    "text": i18n("Timezone"),
                    "value": "timeZone"
                }, {
                    "text": i18n("Locale"),
                    "value": "locale"
                }, {
                    "text": i18n("Click Command"),
                    "value": "clickCommand"
                }, {
                    "text": i18n("Font Family"),
                    "value": "fontFamily"
                }, {
                    "text": i18n("Font Weight"),
                    "value": "weight"
                }, {
                    "text": i18n("Alignment"),
                    "value": "align"
                }, {
                    "text": i18n("Opacity"),
                    "value": "opacity"
                }, {
                    "text": i18n("Offsets (X/Y)"),
                    "value": "offsets"
                }, {
                    "text": i18n("Rotation (°)"),
                    "value": "rotation"
                }, {
                    "text": i18n("Letter Spacing"),
                    "value": "letterSpacing"
                }, {
                    "text": i18n("Text Effect"),
                    "value": "effect"
                }, {
                    "text": i18n("Overlay Layer"),
                    "value": "overlay"
                }]
                currentIndex: 0
                onActivated: function(idx) {
                    if (idx <= 0)
                        return ;

                    delegateFrame.applyAddOption(addOptionCombo.model[idx].value);
                    currentIndex = 0;
                }
            }

        }

        // Fill Media Input Row (Appears directly underneath the Fill Type dropdown when Media File is selected)
        RowLayout {
            Layout.fillWidth: true
            visible: delegateFrame.effFillType === 2
            spacing: 8

            Label {
                text: i18n("Fill Media:")
            }

            TextField {
                id: rowFillFileInput

                Layout.fillWidth: true
                placeholderText: i18n("Select local image, GIF, or video for text/shape fill...")
                onTextEdited: {
                    if (configPage.isLoaded) {
                        rowsModel.setProperty(index, "fillFile", text);
                        rowsModel.saveToJson();
                    }
                }

                Binding on text {
                    value: model.fillFile || ""
                }
            }

            Button {
                text: i18n("Browse...")
                icon.name: "document-open"
                onClicked: {
                    configPage.activeRowIndexForFileDialog = index;
                    fillFileDialog.open();
                }
            }
        }

        // 9. Rotation
        RowLayout {
            Layout.fillWidth: true
            visible: model.showRotation === true
            spacing: 8

            Label {
                text: i18n("Rotation (°):")
            }

            SpinBox {
                from: -360
                to: 360
                stepSize: 5
                value: model.rotation !== undefined ? model.rotation : 0
                onValueModified: {
                    if (configPage.isLoaded) {
                        rowsModel.setProperty(index, "rotation", value);
                        rowsModel.saveToJson();
                    }
                }
            }

            Slider {
                Layout.fillWidth: true
                from: -180
                to: 180
                stepSize: 1
                value: model.rotation !== undefined ? model.rotation : 0
                onMoved: {
                    if (configPage.isLoaded) {
                        let v = Math.round(value);
                        rowsModel.setProperty(index, "rotation", v);
                        rowsModel.saveToJson();
                    }
                }
            }

            Button {
                text: "✕"
                onClicked: {
                    rowsModel.setProperty(index, "rotation", 0);
                    rowsModel.setProperty(index, "showRotation", false);
                    rowsModel.saveToJson();
                }
            }

        }

        // 1. Timezone
        ColumnLayout {
            Layout.fillWidth: true
            visible: !delegateFrame.isItemShape && (rowsModel.get(index) ? (rowsModel.get(index).showTimeZone === true || rowsModel.get(index).showTimeZone === "true") : false)
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Label {
                    text: i18n("Timezone:")
                }

                ComboBox {
                    id: tzCombo

                    property string currentTzVal: (index >= 0 && index < rowsModel.count && rowsModel.get(index)) ? (rowsModel.get(index).timeZone || "") : ""

                    function getIndexForValue(val) {
                        let clean = (val || "").trim().toUpperCase();
                        for (let k = 0; k < configPage.timezoneOptions.length - 1; k++) {
                            if (configPage.timezoneOptions[k].value.toUpperCase() === clean)
                                return k;

                        }
                        return configPage.timezoneOptions.length - 1;
                    }

                    Layout.fillWidth: true
                    model: configPage.timezoneLabels
                    currentIndex: getIndexForValue(currentTzVal)
                    onActivated: function(comboIdx) {
                        if (configPage.isLoaded) {
                            let rIdx = index;
                            let selVal = configPage.timezoneOptions[comboIdx].value;
                            if (selVal !== "__CUSTOM__") {
                                rowsModel.setProperty(rIdx, "timeZone", selVal);
                                rowsModel.setProperty(rIdx, "showTimeZone", true);
                                rowsModel.saveToJson();
                            }
                        }
                    }
                }

                Button {
                    text: "✕"
                    onClicked: {
                        let rIdx = index;
                        rowsModel.setProperty(rIdx, "timeZone", "");
                        rowsModel.setProperty(rIdx, "showTimeZone", false);
                        rowsModel.saveToJson();
                    }
                }

            }

            TextField {
                Layout.fillWidth: true
                visible: tzCombo.currentIndex === configPage.timezoneOptions.length - 1
                text: (index >= 0 && index < rowsModel.count && rowsModel.get(index)) ? (rowsModel.get(index).timeZone || "") : ""
                placeholderText: "e.g. Europe/Madrid, America/Sao_Paulo, UTC+3:30..."
                onTextEdited: {
                    if (configPage.isLoaded) {
                        let rIdx = index;
                        rowsModel.setProperty(rIdx, "timeZone", text);
                        rowsModel.setProperty(rIdx, "showTimeZone", true);
                        rowsModel.saveToJson();
                    }
                }
            }

        }

        // 2. Locale
        ColumnLayout {
            Layout.fillWidth: true
            visible: !delegateFrame.isItemShape && (rowsModel.get(index) ? (rowsModel.get(index).showLocale === true || rowsModel.get(index).showLocale === "true") : false)
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Label {
                    text: i18n("Locale:")
                }

                ComboBox {
                    id: locCombo

                    property string currentLocVal: (index >= 0 && index < rowsModel.count && rowsModel.get(index)) ? (rowsModel.get(index).locale || "") : ""

                    function getIndexForValue(val) {
                        let clean = (val || "").trim().toLowerCase();
                        for (let k = 0; k < configPage.localeOptions.length - 1; k++) {
                            if (configPage.localeOptions[k].value.toLowerCase() === clean)
                                return k;

                        }
                        return configPage.localeOptions.length - 1;
                    }

                    Layout.fillWidth: true
                    model: configPage.localeLabels
                    currentIndex: getIndexForValue(currentLocVal)
                    onActivated: function(comboIdx) {
                        if (configPage.isLoaded) {
                            let rIdx = index;
                            let selVal = configPage.localeOptions[comboIdx].value;
                            if (selVal !== "__CUSTOM__") {
                                rowsModel.setProperty(rIdx, "locale", selVal);
                                rowsModel.setProperty(rIdx, "showLocale", true);
                                rowsModel.saveToJson();
                            }
                        }
                    }
                }

                Button {
                    text: "✕"
                    onClicked: {
                        let rIdx = index;
                        rowsModel.setProperty(rIdx, "locale", "");
                        rowsModel.setProperty(rIdx, "showLocale", false);
                        rowsModel.saveToJson();
                    }
                }

            }

            TextField {
                Layout.fillWidth: true
                visible: locCombo.currentIndex === configPage.localeOptions.length - 1
                text: (index >= 0 && index < rowsModel.count && rowsModel.get(index)) ? (rowsModel.get(index).locale || "") : ""
                placeholderText: "e.g. ja_JP, fr_FR, de_DE, es_ES, uk_UA, zh_CN..."
                onTextEdited: {
                    if (configPage.isLoaded) {
                        let rIdx = index;
                        rowsModel.setProperty(rIdx, "locale", text);
                        rowsModel.setProperty(rIdx, "showLocale", true);
                        rowsModel.saveToJson();
                    }
                }
            }

        }

        // 3. Click Command
        RowLayout {
            Layout.fillWidth: true
            visible: model.showClickCommand === true

            Label {
                text: i18n("Click Command:")
            }

            TextField {
                Layout.fillWidth: true
                placeholderText: i18n("Command or script (e.g. command1 ; sleep 2 ; command2)")
                onTextEdited: {
                    if (configPage.isLoaded) {
                        rowsModel.setProperty(index, "clickCommand", text);
                        rowsModel.saveToJson();
                    }
                }

                Binding on text {
                    value: model.clickCommand || ""
                }

            }

            Button {
                text: "✕"
                onClicked: {
                    rowsModel.setProperty(index, "clickCommand", "");
                    rowsModel.setProperty(index, "showClickCommand", false);
                    rowsModel.saveToJson();
                }
            }

        }

        // Inline Script Polling Controls
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            visible: model.showScriptCommand === true

            RowLayout {
                Layout.fillWidth: true

                Label {
                    text: i18n("Inline Script Polling:")
                }

                TextField {
                    Layout.fillWidth: true
                    placeholderText: i18n("Command (e.g. sensors | grep 'Package id 0' | awk '{print $4}')")
                    onTextEdited: {
                        if (configPage.isLoaded) {
                            rowsModel.setProperty(index, "scriptCommand", text);
                            rowsModel.saveToJson();
                        }
                    }

                    Binding on text {
                        value: model.scriptCommand || ""
                    }
                }

                Button {
                    text: "✕"
                    onClicked: {
                        rowsModel.setProperty(index, "scriptCommand", "");
                        rowsModel.setProperty(index, "showScriptCommand", false);
                        rowsModel.saveToJson();
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Label {
                    text: i18n("Interval:")
                }

                ComboBox {
                    id: intervalCombo
                    model: [
                        { "text": i18n("1 second"), "val": 1000 },
                        { "text": i18n("5 seconds"), "val": 5000 },
                        { "text": i18n("10 seconds"), "val": 10000 },
                        { "text": i18n("30 seconds"), "val": 30000 },
                        { "text": i18n("1 minute"), "val": 60000 },
                        { "text": i18n("5 minutes"), "val": 300000 },
                        { "text": i18n("15 minutes"), "val": 900000 },
                        { "text": i18n("30 minutes"), "val": 1800000 },
                        { "text": i18n("1 hour"), "val": 3600000 },
                        { "text": i18n("2 hours"), "val": 7200000 }
                    ]
                    textRole: "text"

                    currentIndex: {
                        let curVal = model.scriptInterval || 5000;
                        for (let i = 0; i < intervalCombo.model.length; i++) {
                            if (intervalCombo.model[i].val === curVal) return i;
                        }
                        return 1;
                    }

                    onActivated: function(idx) {
                        if (configPage.isLoaded) {
                            let selectedVal = intervalCombo.model[idx].val;
                            rowsModel.setProperty(index, "scriptInterval", selectedVal);
                            rowsModel.saveToJson();
                        }
                    }
                }

                Label {
                    text: i18n("RegEx:")
                }

                TextField {
                    Layout.fillWidth: true
                    placeholderText: i18n("Pattern e.g. (\\d+\\.\\d+)")
                    onTextEdited: {
                        if (configPage.isLoaded) {
                            rowsModel.setProperty(index, "scriptRegex", text);
                            rowsModel.saveToJson();
                        }
                    }
                    Binding on text {
                        value: model.scriptRegex || ""
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Label {
                    text: i18n("Prefix:")
                }

                TextField {
                    Layout.fillWidth: true
                    placeholderText: i18n("e.g. CPU: ")
                    onTextEdited: {
                        if (configPage.isLoaded) {
                            rowsModel.setProperty(index, "scriptPrefix", text);
                            rowsModel.saveToJson();
                        }
                    }
                    Binding on text {
                        value: model.scriptPrefix || ""
                    }
                }

                Label {
                    text: i18n("Suffix:")
                }

                TextField {
                    Layout.fillWidth: true
                    placeholderText: i18n("e.g. °C")
                    onTextEdited: {
                        if (configPage.isLoaded) {
                            rowsModel.setProperty(index, "scriptSuffix", text);
                            rowsModel.saveToJson();
                        }
                    }
                    Binding on text {
                        value: model.scriptSuffix || ""
                    }
                }
            }
        }

        // 4. Custom Font Family
        RowLayout {
            Layout.fillWidth: true
            visible: !delegateFrame.isItemShape && (rowsModel.get(index) ? (rowsModel.get(index).showFontFamily === true || rowsModel.get(index).showFontFamily === "true") : false)

            Label {
                text: i18n("Font Family:")
            }

            ComboBox {
                id: rowFontCombo

                property string currentFVal: (index >= 0 && index < rowsModel.count && rowsModel.get(index)) ? (rowsModel.get(index).fontFamily || "") : ""

                Layout.fillWidth: true
                model: sharedFontModel
                textRole: "text"
                valueRole: "fontName"
                onPressedChanged: {
                    if (pressed)
                        configPage.buildSharedFontModels();

                }
                onActivated: function(idx) {
                    let rIdx = index;
                    let selected = (idx <= 0) ? "" : sharedFontModel.get(idx).fontName;
                    rowsModel.setProperty(rIdx, "fontFamily", selected);
                    rowsModel.saveToJson();
                }

                delegate: ItemDelegate {
                    id: fontItemDel

                    width: parent ? parent.width : 200
                    highlighted: rowFontCombo.currentIndex === index

                    contentItem: Text {
                        text: model.text
                        font.family: (model.fontName && model.fontName !== "") ? model.fontName : rowFontCombo.font.family
                        font.pixelSize: 14
                        color: fontItemDel.highlighted ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }

                }

                Binding on currentIndex {
                    value: {
                        let f = rowFontCombo.currentFVal;
                        if (!f || f === "")
                            return 0;

                        for (let m = 1; m < sharedFontModel.count; m++) {
                            if (sharedFontModel.get(m).fontName.toLowerCase() === f.toLowerCase())
                                return m;

                        }
                        return 0;
                    }
                }

            }

            Button {
                text: "✕"
                onClicked: {
                    rowsModel.setProperty(index, "fontFamily", "");
                    rowsModel.setProperty(index, "showFontFamily", false);
                    rowsModel.saveToJson();
                }
            }

        }

        // 5. Font Weight
        RowLayout {
            Layout.fillWidth: true
            visible: !delegateFrame.isItemShape && model.showWeight === true

            Label {
                text: i18n("Font Weight:")
            }

            ComboBox {
                id: weightCombo

                model: [{
                    "text": i18n("Light (300)"),
                    "value": "300"
                }, {
                    "text": i18n("Normal (400)"),
                    "value": "400"
                }, {
                    "text": i18n("SemiBold (600)"),
                    "value": "600"
                }, {
                    "text": i18n("Bold (700)"),
                    "value": "700"
                }, {
                    "text": i18n("Black (900)"),
                    "value": "900"
                }]
                textRole: "text"
                valueRole: "value"
                onActivated: function(idx) {
                    let selectedWeight = weightCombo.model[idx].value;
                    rowsModel.setProperty(index, "weight", selectedWeight);
                    rowsModel.saveToJson();
                }

                Binding on currentIndex {
                    value: {
                        let w = String(model.weight || "400");
                        if (w === "300")
                            return 0;

                        if (w === "400")
                            return 1;

                        if (w === "600")
                            return 2;

                        if (w === "700")
                            return 3;

                        if (w === "900")
                            return 4;

                        return 1;
                    }
                }

            }

            Button {
                text: "✕"
                onClicked: {
                    rowsModel.setProperty(index, "weight", "400");
                    rowsModel.setProperty(index, "showWeight", false);
                    rowsModel.saveToJson();
                }
            }

        }

        // 6. Alignment
        RowLayout {
            Layout.fillWidth: true
            visible: model.showAlign === true

            Label {
                text: i18n("Alignment:")
            }

            ComboBox {
                id: alignCombo

                model: ["center", "left", "right"]
                onActivated: function(idx) {
                    let selectedAlign = alignCombo.model[idx];
                    rowsModel.setProperty(index, "align", selectedAlign);
                    rowsModel.saveToJson();
                }

                Binding on currentIndex {
                    value: {
                        let a = model.align || "center";
                        if (a === "left")
                            return 1;

                        if (a === "right")
                            return 2;

                        return 0;
                    }
                }

            }

            Button {
                text: "✕"
                onClicked: {
                    rowsModel.setProperty(index, "align", "center");
                    rowsModel.setProperty(index, "showAlign", false);
                    rowsModel.saveToJson();
                }
            }

        }

        // 7. Opacity
        RowLayout {
            Layout.fillWidth: true
            visible: model.showOpacity === true

            Label {
                text: i18n("Opacity (%):")
            }

            Slider {
                Layout.fillWidth: true
                from: 0
                to: 1
                stepSize: 0.05
                value: model.opacity !== undefined ? model.opacity : 1
                onMoved: {
                    rowsModel.setProperty(index, "opacity", value);
                    rowsModel.saveToJson();
                }
            }

            Label {
                text: Math.round((model.opacity !== undefined ? model.opacity : 1) * 100) + "%"
                Layout.preferredWidth: 35
            }

            Button {
                text: "✕"
                onClicked: {
                    rowsModel.setProperty(index, "opacity", 1);
                    rowsModel.setProperty(index, "showOpacity", false);
                    rowsModel.saveToJson();
                }
            }

        }

        // 8. Offsets (Width X / Height Y)
        RowLayout {
            Layout.fillWidth: true
            visible: model.showOffsets === true
            spacing: 8

            Label {
                text: i18n("Offset Width (X):")
            }

            SpinBox {
                from: -1000
                to: 1000
                stepSize: 2
                value: model.offsetWidth !== undefined ? model.offsetWidth : (model.offsetX !== undefined ? model.offsetX : 0)
                onValueModified: {
                    rowsModel.setProperty(index, "offsetWidth", value);
                    rowsModel.setProperty(index, "offsetX", value);
                    rowsModel.saveToJson();
                }
            }

            Label {
                text: i18n("Offset Height (Y):")
            }

            SpinBox {
                from: -1000
                to: 1000
                stepSize: 2
                value: model.offsetHeight !== undefined ? model.offsetHeight : (model.topMargin !== undefined ? model.topMargin : 0)
                onValueModified: {
                    rowsModel.setProperty(index, "offsetHeight", value);
                    rowsModel.setProperty(index, "topMargin", value);
                    rowsModel.saveToJson();
                }
            }

            CheckBox {
                text: i18n("From Direct Center")
                checked: model.fromCenter === true || model.fromCenter === "true"
                onCheckedChanged: {
                    if (configPage.isLoaded) {
                        rowsModel.setProperty(index, "fromCenter", checked);
                        rowsModel.saveToJson();
                    }
                }
            }

            Button {
                text: "✕"
                onClicked: {
                    rowsModel.setProperty(index, "offsetWidth", 0);
                    rowsModel.setProperty(index, "offsetX", 0);
                    rowsModel.setProperty(index, "offsetHeight", 0);
                    rowsModel.setProperty(index, "topMargin", 0);
                    rowsModel.setProperty(index, "fromCenter", false);
                    rowsModel.setProperty(index, "showOffsets", false);
                    rowsModel.saveToJson();
                }
            }

        }

        // 10. Letter Spacing
        RowLayout {
            Layout.fillWidth: true
            visible: !delegateFrame.isItemShape && model.showLetterSpacing === true

            Label {
                text: i18n("Letter Spacing (px):")
            }

            SpinBox {
                from: -1000
                to: 1000
                stepSize: 1
                value: model.letterSpacing !== undefined ? model.letterSpacing : 0
                onValueModified: {
                    rowsModel.setProperty(index, "letterSpacing", value);
                    rowsModel.saveToJson();
                }
            }

            Button {
                text: "✕"
                onClicked: {
                    rowsModel.setProperty(index, "letterSpacing", 0);
                    rowsModel.setProperty(index, "showLetterSpacing", false);
                    rowsModel.saveToJson();
                }
            }

        }

        // 11. Text / Shape Effects (Stacked)
        EffectStackEditor {
            visible: model.showEffect === true
            effectsList: delegateFrame.effectsList
            isLoaded: configPage.isLoaded
            openColorPicker: configPage.openColorPicker
            onEffectsUpdated: function(nextEffects) {
                delegateFrame.setEffectsArray(nextEffects);
            }
        }



        // 12. Overlay Layer
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            visible: model.showOverlay === true

            RowLayout {
                Layout.fillWidth: true

                Label {
                    text: i18n("Overlay Type:")
                }

                ComboBox {
                    id: rowOverlayTypeCombo

                    Layout.fillWidth: true
                    model: [i18n("None"), i18n("Solid Color"), i18n("Media File (Image/GIF/Video)")]
                    onActivated: function(oIdx) {
                        if (configPage.isLoaded) {
                            rowsModel.setProperty(index, "overlayType", oIdx);
                            rowsModel.saveToJson();
                        }
                    }

                    Binding on currentIndex {
                        value: model.overlayType !== undefined ? model.overlayType : 0
                    }
                }

                Button {
                    text: "✕"
                    onClicked: {
                        rowsModel.setProperty(index, "overlayType", 0);
                        rowsModel.setProperty(index, "overlayColor", "#000000");
                        rowsModel.setProperty(index, "overlayOpacity", 0.5);
                        rowsModel.setProperty(index, "overlayFile", "");
                        rowsModel.setProperty(index, "showOverlay", false);
                        rowsModel.saveToJson();
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: (model.overlayType !== undefined ? model.overlayType : 0) === 1

                Label {
                    text: i18n("Overlay Color:")
                }

                Rectangle {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    radius: 4
                    color: model.overlayColor || "#000000"
                    border.color: Kirigami.Theme.disabledTextColor
                    border.width: 1

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            configPage.openColorPicker(model.overlayColor || "#000000", function(hex) {
                                if (configPage.isLoaded) {
                                    rowsModel.setProperty(index, "overlayColor", hex);
                                    rowsModel.saveToJson();
                                }
                            });
                        }
                    }
                }

                TextField {
                    Layout.fillWidth: true
                    placeholderText: model.effect === "fire" ? "#ff5500" : (model.effect === "sheen" ? "#ffffff" : "#000000")
                    onTextEdited: {
                        if (configPage.isLoaded) {
                            rowsModel.setProperty(index, "overlayColor", text);
                            rowsModel.saveToJson();
                        }
                    }

                    Binding on text {
                        value: model.overlayColor || "#000000"
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: (model.overlayType !== undefined ? model.overlayType : 0) === 2

                Label {
                    text: i18n("Media File:")
                }

                TextField {
                    id: rowOverlayFileInput

                    Layout.fillWidth: true
                    placeholderText: i18n("Select local image, GIF, or video...")
                    onTextEdited: {
                        if (configPage.isLoaded) {
                            rowsModel.setProperty(index, "overlayFile", text);
                            rowsModel.saveToJson();
                        }
                    }

                    Binding on text {
                        value: model.overlayFile || ""
                    }
                }

                Button {
                    text: i18n("Browse...")
                    icon.name: "document-open"
                    onClicked: {
                        configPage.activeRowIndexForFileDialog = index;
                        overlayFileDialog.open();
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: (model.overlayType !== undefined ? model.overlayType : 0) !== 0

                Label {
                    text: i18n("Opacity:")
                }

                Slider {
                    Layout.fillWidth: true
                    from: 0
                    to: 1
                    stepSize: 0.05
                    value: model.overlayOpacity !== undefined ? model.overlayOpacity : 0.5
                    onMoved: {
                        if (configPage.isLoaded) {
                            rowsModel.setProperty(index, "overlayOpacity", value);
                            rowsModel.saveToJson();
                        }
                    }
                }

                Label {
                    text: Math.round((model.overlayOpacity !== undefined ? model.overlayOpacity : 0.5) * 100) + "%"
                    Layout.preferredWidth: 35
                }
            }
        }
    }
}
