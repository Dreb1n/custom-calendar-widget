import "ConfigData.js" as ConfigData
import "../WidgetHelpers.js" as WidgetHelpers
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

KCM.SimpleKCM {
    id: configPage

    property alias cfg_widgetId: widgetIdInput.text
    property alias cfg_fontFamily: fontCombo.selectedFont
    property alias cfg_bgType: bgTypeCombo.currentIndex
    property alias cfg_bgColor: bgColorInput.text
    property alias cfg_bgOpacity: bgOpacityHolder.value
    property alias cfg_borderRadius: borderRadiusHolder.value
    property alias cfg_widgetPadding: widgetPaddingHolder.value
    property alias cfg_panelPadding: panelPaddingHolder.value
    property alias cfg_rowsJson: rowsJsonHolder.text
    readonly property bool inPanel: {
        let p = (typeof plasmoid !== "undefined" && plasmoid) ? plasmoid : ((typeof kcm !== "undefined" && kcm && kcm.plasmoid) ? kcm.plasmoid : configPage.Plasmoid);
        return p && p.formFactor !== undefined ? (p.formFactor === PlasmaCore.Types.Horizontal || p.formFactor === PlasmaCore.Types.Vertical) : false;
    }
    property int activeRowIndexForFileDialog: -1
    property var activeColorCallback: null
    property var timezoneOptions: ConfigData.timezoneOptions
    property var localeOptions: ConfigData.localeOptions
    readonly property var timezoneLabels: timezoneOptions.map(function(opt) {
        return opt.label;
    })
    readonly property var localeLabels: localeOptions.map(function(opt) {
        return opt.label;
    })
    property var rowsList: []
    property bool isLoaded: false
    property bool isSaving: false
    // Security & Import Architecture:
    // Power users have full freedom to author custom shell commands for row click actions.
    // To prevent silent command injection from third-party JSON presets (e.g. shared online),
    // applyImportedJson() performs an automated pre-import security audit scan on incoming JSON payloads.
    // If clickCommands are detected, import is paused and commandSecurityAuditDialog displays an interactive
    // line-by-line review allowing the user to explicitly Trust & Enable, Strip Commands, or Cancel Import.
    property var pendingImportPayload: null

    function colorToHex(col) {
        let c = Qt.color(col);
        let r = Math.round(c.r * 255).toString(16);
        let g = Math.round(c.g * 255).toString(16);
        let b = Math.round(c.b * 255).toString(16);
        if (r.length === 1)
            r = "0" + r;

        if (g.length === 1)
            g = "0" + g;

        if (b.length === 1)
            b = "0" + b;

        return "#" + r + g + b;
    }

    function openColorPicker(currentColor, callback) {
        try {
            colorPickerDialog.selectedColor = Qt.color(currentColor || "#ffffff");
        } catch (e) {
            colorPickerDialog.selectedColor = Qt.color("#ffffff");
        }
        activeColorCallback = callback;
        colorPickerDialog.open();
    }

    function getPlasmoidConfig() {
        try {
            if (typeof plasmoid !== "undefined" && plasmoid && plasmoid.configuration)
                return plasmoid.configuration;

            if (typeof kcm !== "undefined" && kcm && kcm.plasmoid && kcm.plasmoid.configuration)
                return kcm.plasmoid.configuration;

            if (typeof kcm !== "undefined" && kcm && kcm.widget && kcm.widget.configuration)
                return kcm.widget.configuration;

            if (configPage.Plasmoid && configPage.Plasmoid.configuration)
                return configPage.Plasmoid.configuration;

            if (configPage.parent && configPage.parent.plasmoid && configPage.parent.plasmoid.configuration)
                return configPage.parent.plasmoid.configuration;

        } catch (e) {
            console.debug("KCM: getPlasmoidConfig context lookup failed: " + e.message);
        }
        return null;
    }

    function getPlasmoidRoot() {
        try {
            if (typeof plasmoid !== "undefined" && plasmoid && plasmoid.rootItem)
                return plasmoid.rootItem;

            if (configPage.parent && configPage.parent.plasmoid && configPage.parent.plasmoid.rootItem)
                return configPage.parent.plasmoid.rootItem;

        } catch (e) {
            console.debug("KCM: getPlasmoidRoot context lookup failed: " + e.message);
        }
        return null;
    }

    function pushLiveEditingState(overrideRowsJson) {
        if (!isLoaded)
            return ;

        liveEditDebounceTimer.pendingOverrideJson = overrideRowsJson;
        liveEditDebounceTimer.restart();
    }

    function pushLiveEditingStateNow(overrideRowsJson) {
        if (!isLoaded)
            return ;

        try {
            isEditingHolder.value = true;
            editingRowsJsonHolder.text = (overrideRowsJson !== undefined) ? overrideRowsJson : (rowsJsonHolder.text || cfg_rowsJson);
            editingFontFamilyHolder.text = (typeof fontCombo !== "undefined" && fontCombo && fontCombo.selectedFont) ? fontCombo.selectedFont : cfg_fontFamily;
            editingBgTypeHolder.value = (typeof bgTypeCombo !== "undefined" && bgTypeCombo && bgTypeCombo.currentIndex !== undefined) ? bgTypeCombo.currentIndex : cfg_bgType;
            editingBgColorHolder.text = (typeof bgColorInput !== "undefined" && bgColorInput && bgColorInput.text) ? bgColorInput.text : cfg_bgColor;
            let pConfig = getPlasmoidConfig();
            if (pConfig) {
                pConfig.isEditing = true;
                pConfig.editingRowsJson = editingRowsJsonHolder.text;
                pConfig.editingFontFamily = editingFontFamilyHolder.text;
                pConfig.editingBgType = editingBgTypeHolder.value;
                pConfig.editingBgColor = editingBgColorHolder.text;
            }
        } catch (e) {
            console.log("[CustomCalendar Config] Error in pushLiveEditingStateNow:", e);
        }
    }

    function clearEditingState() {
        try {
            isEditingHolder.value = false;
            editingRowsJsonHolder.text = "";
            editingFontFamilyHolder.text = "";
            editingBgTypeHolder.value = -1;
            editingBgColorHolder.text = "";
            let pConfig = getPlasmoidConfig();
            if (pConfig) {
                pConfig.isEditing = false;
                pConfig.editingRowsJson = "";
                pConfig.editingFontFamily = "";
                pConfig.editingBgType = -1;
                pConfig.editingBgColor = "";
            }
        } catch (e) {
            console.debug("KCM: clearEditingState failed: " + e.message);
        }
    }

    function syncToPlasmoidConfig() {
        if (!isLoaded)
            return ;

        try {
            let pConfig = getPlasmoidConfig();
            if (pConfig) {
                pConfig.rowsJson = rowsJsonHolder.text;
                pConfig.widgetId = (typeof widgetIdInput !== "undefined" && widgetIdInput) ? widgetIdInput.text : cfg_widgetId;
                pConfig.fontFamily = (typeof fontCombo !== "undefined" && fontCombo && fontCombo.selectedFont) ? fontCombo.selectedFont : cfg_fontFamily;
                pConfig.bgType = (typeof bgTypeCombo !== "undefined" && bgTypeCombo && bgTypeCombo.currentIndex !== undefined) ? bgTypeCombo.currentIndex : cfg_bgType;
                pConfig.bgColor = (typeof bgColorInput !== "undefined" && bgColorInput && bgColorInput.text) ? bgColorInput.text : cfg_bgColor;
                pConfig.panelPadding = cfg_panelPadding;
            }
        } catch (e) {
            console.warn("KCM: syncToPlasmoidConfig failed: " + e.message);
        }
    }

    function ensureFontInModels(fontName) {
        if (!fontName || typeof fontName !== "string" || fontName.trim() === "")
            return ;

        let name = fontName.trim();
        let foundInShared = false;
        for (let i = 0; i < sharedFontModel.count; i++) {
            if (sharedFontModel.get(i).fontName.toLowerCase() === name.toLowerCase()) {
                foundInShared = true;
                break;
            }
        }
        if (!foundInShared)
            sharedFontModel.append({
                "text": name,
                "fontName": name
            });

        let foundInOnly = false;
        for (let j = 0; j < sharedFontOnlyModel.count; j++) {
            if (sharedFontOnlyModel.get(j).fontName.toLowerCase() === name.toLowerCase()) {
                foundInOnly = true;
                break;
            }
        }
        if (!foundInOnly)
            sharedFontOnlyModel.append({
                "text": name,
                "fontName": name
            });

    }

    function buildSharedFontModels() {
        if (sharedFontModel.count > 10)
            return ;
 // Already populated
        let rawFonts = Qt.fontFamilies();
        let seen = {
        };
        let cleanList = [];
        let weightSuffixRegex = /\s+(Thin|ExtraLight|UltraLight|Light|Book|Regular|Medium|SemiBold|DemiBold|Bold|ExtraBold|UltraBold|Black|Heavy|Hair|Four|Eight)$/i;
        // Preserve any preselected fonts already added to sharedFontModel
        for (let s = 0; s < sharedFontModel.count; s++) {
            let sf = sharedFontModel.get(s).fontName.trim();
            if (sf) {
                seen[sf.toLowerCase()] = true;
                cleanList.push(sf);
            }
        }
        for (let j = 0; j < rawFonts.length; j++) {
            let fontName = rawFonts[j].trim();
            if (!fontName)
                continue;

            // Filter out redundant Noto regional sub-fonts to keep font list ultra-fast and readable
            if (fontName.indexOf("Noto ") === 0 && fontName !== "Noto Sans" && fontName !== "Noto Serif" && fontName !== "Noto Mono" && fontName !== "Noto Color Emoji")
                continue;

            let match = fontName.match(weightSuffixRegex);
            if (match) {
                let baseName = fontName.substring(0, match.index).trim();
                if (seen[baseName.toLowerCase()])
                    continue;

            }
            let key = fontName.toLowerCase();
            if (!seen[key]) {
                seen[key] = true;
                cleanList.push(fontName);
            }
        }
        // Ultra-fast case-insensitive string sort
        cleanList.sort(function(a, b) {
            let la = a.toLowerCase();
            let lb = b.toLowerCase();
            return la < lb ? -1 : (la > lb ? 1 : 0);
        });
        sharedFontModel.clear();
        sharedFontOnlyModel.clear();
        sharedFontModel.append({
            "text": "(Default)",
            "fontName": ""
        });
        for (let k = 0; k < cleanList.length; k++) {
            let fn = cleanList[k];
            sharedFontModel.append({
                "text": fn,
                "fontName": fn
            });
            sharedFontOnlyModel.append({
                "text": fn,
                "fontName": fn
            });
        }
    }

    function loadRowsFromJson() {
        try {
            if (cfg_rowsJson && cfg_rowsJson.length > 0)
                rowsList = JSON.parse(cfg_rowsJson);
            else
                rowsList = WidgetHelpers.getDefaultRows();
        } catch (e) {
            rowsList = [];
        }
        ensureFontInModels(cfg_fontFamily);
        rowsModel.clear();
        for (let i = 0; i < rowsList.length; i++) {
            let item = WidgetHelpers.normalizeLoadedRow(rowsList[i]);
            if (!item)
                continue;
            if (item.fontFamily)
                ensureFontInModels(item.fontFamily);
            rowsModel.append(item);
        }
        isLoaded = true;
        saveRowsToJson(true);
    }

    function cleanStockDefaults() {
        for (let i = 0; i < rowsModel.count; i++) {
            let item = rowsModel.get(i);
            let offX = item.offsetWidth !== undefined ? item.offsetWidth : (item.offsetX || 0);
            let offY = item.offsetHeight !== undefined ? item.offsetHeight : (item.topMargin || 0);
            if (offX === 0 && offY === 0 && !item.fromCenter)
                rowsModel.setProperty(i, "showOffsets", false);

            if (item.rotation === 0)
                rowsModel.setProperty(i, "showRotation", false);

            if (item.letterSpacing === 0)
                rowsModel.setProperty(i, "showLetterSpacing", false);

            if (item.opacity === 1)
                rowsModel.setProperty(i, "showOpacity", false);

            if (String(item.weight) === "400")
                rowsModel.setProperty(i, "showWeight", false);

            if (item.align === "center")
                rowsModel.setProperty(i, "showAlign", false);

            if (!item.fontFamily || item.fontFamily === "")
                rowsModel.setProperty(i, "showFontFamily", false);

            if (!item.timeZone || item.timeZone === "")
                rowsModel.setProperty(i, "showTimeZone", false);

            if (!item.locale || item.locale === "")
                rowsModel.setProperty(i, "showLocale", false);

            if (!item.clickCommand || item.clickCommand === "")
                rowsModel.setProperty(i, "showClickCommand", false);

            if (!item.scriptCommand || item.scriptCommand === "")
                rowsModel.setProperty(i, "showScriptCommand", false);

            let hasAnyEffect = WidgetHelpers.resolveRowEffects(item).length > 0;
            rowsModel.setProperty(i, "showEffect", hasAnyEffect);

            if (item.fontFamily)
                rowsModel.setProperty(i, "showFontFamily", true);

            if (item.weight && String(item.weight) !== "400")
                rowsModel.setProperty(i, "showWeight", true);

            if (item.align && item.align !== "center")
                rowsModel.setProperty(i, "showAlign", true);

            if (item.opacity !== undefined && item.opacity !== 1)
                rowsModel.setProperty(i, "showOpacity", true);


            if (item.overlayType && item.overlayType !== 0)
                rowsModel.setProperty(i, "showOverlay", true);
        }
    }

    function markChanged() {
        if (!isLoaded)
            return ;

        try {
            configPage.needsSave = true;
        } catch (e) {
            console.debug("KCM: configPage.needsSave set failed: " + e.message);
        }
        try {
            configPage.unrepresentedNeedsSave = true;
        } catch (e) {
            console.debug("KCM: configPage.unrepresentedNeedsSave set failed: " + e.message);
        }
        try {
            if (typeof kcm !== "undefined" && kcm) {
                kcm.needsSave = true;
                kcm.unrepresentedNeedsSave = true;
            }
        } catch (e) {
            console.debug("KCM: container save flag set failed: " + e.message);
        }
    }

    function serializeRowItem(item) {
        return WidgetHelpers.serializeRowItem(item);
    }

    function saveRowsToJson(skipMarkChanged) {
        if (!isLoaded)
            return ;

        if (skipMarkChanged)
            saveRowsToJsonDirect(true);
        else
            debounceSaveTimer.restart();
    }

    function saveRowsToJsonDirect(skipMarkChanged) {
        if (!isLoaded)
            return ;

        let arr = [];
        for (let i = 0; i < rowsModel.count; i++) {
            arr.push(serializeRowItem(rowsModel.get(i)));
        }
        let jsonStr = JSON.stringify(arr);
        isSaving = true;
        rowsJsonHolder.text = jsonStr;
        pushLiveEditingState(jsonStr);
        if (!skipMarkChanged)
            markChanged();

        isSaving = false;
    }

    function save() {
        cleanStockDefaults();
        if (!isLoaded)
            return ;

        let arr = [];
        for (let i = 0; i < rowsModel.count; i++) {
            arr.push(serializeRowItem(rowsModel.get(i)));
        }
        let jsonStr = JSON.stringify(arr);
        isSaving = true;
        rowsJsonHolder.text = jsonStr;
        syncToPlasmoidConfig();
        clearEditingState();
        isSaving = false;
    }

    function getExportPresetJson() {
        let rowsArr = [];
        for (let i = 0; i < rowsModel.count; i++) {
            rowsArr.push(serializeRowItem(rowsModel.get(i)));
        }
        let preset = {
            "generator": "Custom Calendar & Clock Plasmoid",
            "version": "1.3.0",
            "fontFamily": fontCombo.selectedFont,
            "bgType": bgTypeCombo.currentIndex,
            "bgColor": bgColorInput.text || "#1e293b",
            "rows": rowsArr
        };
        return JSON.stringify(preset, null, 2);
    }

    function applyImportedJson(jsonText) {
        let audit = WidgetHelpers.auditImportedPreset(jsonText);
        if (!audit.ok) {
            if (audit.errorKey === "empty")
                presetDialogs.setImportStatus(i18n("Please paste or select a valid JSON preset."), true);
            else if (audit.errorKey === "parse")
                presetDialogs.setImportStatus(i18n("JSON Parsing Error: ") + audit.errorMessage, true);
            else if (audit.errorKey === "format")
                presetDialogs.setImportStatus(i18n("Invalid JSON format."), true);
            else
                presetDialogs.setImportStatus(i18n("No valid rows found in JSON preset."), true);
            return ;
        }
        let payload = audit.payload;
        if (payload.commands.length > 0) {
            configPage.pendingImportPayload = payload;
            presetDialogs.openSecurityAudit();
        } else {
            executeImportData(payload, true);
        }
    }

    function executeImportData(payload, keepCommands) {
        if (!payload || !payload.targetRows)
            return ;

        try {
            let data = payload.data;
            let targetRows = payload.targetRows;
            if (!keepCommands) {
                WidgetHelpers.stripClickCommands(targetRows);
            }
            if (typeof data === "object" && !Array.isArray(data) && data !== null) {
                if (data.fontFamily !== undefined && data.fontFamily !== "")
                    fontCombo.selectedFont = data.fontFamily;

                if (data.bgType !== undefined && data.bgType >= 0 && data.bgType <= 2)
                    bgTypeCombo.currentIndex = data.bgType;

                if (data.bgColor !== undefined && data.bgColor !== "")
                    bgColorInput.text = data.bgColor;

            }
            cfg_rowsJson = JSON.stringify(targetRows);
            loadRowsFromJson();
            save();
            presetDialogs.setImportStatus(i18n("Preset applied successfully!"), false);
            presetDialogs.closeImport();
            configPage.pendingImportPayload = null;
        } catch (e) {
            presetDialogs.setImportStatus(i18n("Error applying preset: ") + e.message, true);
        }
    }

    function readJsonFile(fileUrl) {
        let xhr = new XMLHttpRequest();
        xhr.open("GET", fileUrl, true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                if (xhr.status === 200 || xhr.status === 0) {
                    presetDialogs.setImportText(xhr.responseText);
                    presetDialogs.setImportStatus(i18n("File loaded. Click 'Apply Preset' to import."), false);
                } else {
                    presetDialogs.setImportStatus(i18n("Failed to read file."), true);
                }
            }
        };
        xhr.send();
    }

    function writeJsonFile(fileUrl, content) {
        let xhr = new XMLHttpRequest();
        xhr.open("PUT", fileUrl, true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                if (xhr.status === 200 || xhr.status === 0)
                    presetDialogs.markExportSaved();

            }
        };
        try {
            xhr.send(content);
        } catch (e) {
            console.error("KCM: writeJsonFile failed: " + e.message);
        }
    }

    onCfg_rowsJsonChanged: {
        if (isLoaded && !isSaving)
            loadRowsFromJson();

    }
    Component.onCompleted: {
        loadRowsFromJson();
        pushLiveEditingState();
        try {
            configPage.needsSave = false;
            configPage.unrepresentedNeedsSave = false;
        } catch (e) {}
        try {
            if (typeof kcm !== "undefined" && kcm) {
                kcm.needsSave = false;
                kcm.unrepresentedNeedsSave = false;
            }
        } catch (e) {}
    }
    Component.onDestruction: {
        clearEditingState();
    }

    QtObject {
        id: rowsJsonHolder

        property string text: ""
    }

    QtObject {
        id: bgOpacityHolder

        property real value: 0.8
    }

    QtObject {
        id: borderRadiusHolder

        property int value: 16
    }

    QtObject {
        id: widgetPaddingHolder

        property int value: 16
    }

    QtObject {
        id: panelPaddingHolder

        property int value: 8
    }

    QtObject {
        id: isEditingHolder

        property bool value: false
    }

    QtObject {
        id: editingRowsJsonHolder

        property string text: ""
    }

    QtObject {
        id: editingFontFamilyHolder

        property string text: ""
    }

    QtObject {
        id: editingBgTypeHolder

        property int value: -1
    }

    QtObject {
        id: editingBgColorHolder

        property string text: ""
    }

    ColorDialog {
        id: colorPickerDialog

        title: i18n("Select Color")
        onAccepted: {
            if (configPage.activeColorCallback)
                configPage.activeColorCallback(configPage.colorToHex(selectedColor));

        }
    }

    ListModel {
        id: sharedFontModel

        ListElement {
            text: "(Default)"
            fontName: ""
        }

        ListElement {
            text: "Sans Serif"
            fontName: "Sans Serif"
        }

        ListElement {
            text: "Serif"
            fontName: "Serif"
        }

        ListElement {
            text: "Monospace"
            fontName: "Monospace"
        }

    }

    ListModel {
        id: sharedFontOnlyModel

        ListElement {
            text: "Sans Serif"
            fontName: "Sans Serif"
        }

        ListElement {
            text: "Serif"
            fontName: "Serif"
        }

        ListElement {
            text: "Monospace"
            fontName: "Monospace"
        }

    }

    ListModel {
        id: shapeTypesModel

        ListElement {
            text: "Circle / Ellipse / Oblong"
            value: "circle"
        }

        ListElement {
            text: "Square / Rectangle"
            value: "square"
        }

        ListElement {
            text: "Pill / Capsule"
            value: "pill"
        }

        ListElement {
            text: "Triangle (3 sides)"
            value: "triangle"
        }

        ListElement {
            text: "Pentagon (5 sides)"
            value: "pentagon"
        }

        ListElement {
            text: "Hexagon (6 sides)"
            value: "hexagon"
        }

        ListElement {
            text: "Heptagon (7 sides)"
            value: "heptagon"
        }

        ListElement {
            text: "Octagon (8 sides)"
            value: "octagon"
        }

        ListElement {
            text: "Nonagon (9 sides)"
            value: "nonagon"
        }

        ListElement {
            text: "Decagon (10 sides)"
            value: "decagon"
        }

    }

    Timer {
        id: liveEditDebounceTimer

        property var pendingOverrideJson: undefined

        interval: 150 // 150ms debounce eliminates D-Bus payload spam on slider drag
        repeat: false
        onTriggered: {
            configPage.pushLiveEditingStateNow(pendingOverrideJson);
        }
    }

    Timer {
        id: debounceSaveTimer

        interval: 150
        repeat: false
        onTriggered: {
            saveRowsToJsonDirect(false);
        }
    }

    PresetDialogs {
        id: presetDialogs

        hostWidth: configPage.width
        hostHeight: configPage.height
        pendingCommands: configPage.pendingImportPayload ? configPage.pendingImportPayload.commands : []
        onApplyImportRequested: function(jsonText) {
            configPage.applyImportedJson(jsonText);
        }
        onImportFileSelected: function(fileUrl) {
            configPage.readJsonFile(fileUrl);
        }
        onExportFileSelected: function(fileUrl, jsonText) {
            configPage.writeJsonFile(fileUrl, jsonText);
        }
        onAuditCancelled: {
            configPage.pendingImportPayload = null;
        }
        onAuditConfirmed: function(keepCommands) {
            configPage.executeImportData(configPage.pendingImportPayload, keepCommands);
        }
    }

    FileDialog {
        id: overlayFileDialog

        title: i18n("Select Overlay Media File")
        fileMode: FileDialog.OpenFile
        nameFilters: [i18n("Media Files (*.png *.jpg *.jpeg *.gif *.webp *.mp4 *.webm *.ogv *.mov *.avi *.3gp *.mkv)"), i18n("Image Files (*.png *.jpg *.jpeg *.gif *.webp)"), i18n("Video Files (*.mp4 *.webm *.ogv *.mov *.avi *.3gp *.mkv)"), i18n("All Files (*)")]
        onAccepted: {
            let path = String(selectedFile);
            if (configPage.activeRowIndexForFileDialog !== -1) {
                rowsModel.setProperty(configPage.activeRowIndexForFileDialog, "overlayFile", path);
                rowsModel.saveToJson();
                configPage.activeRowIndexForFileDialog = -1;
            } else {
                overlayFileInput.text = path;
                pushLiveEditingState();
                markChanged();
            }
        }
    }

    FileDialog {
        id: fillFileDialog

        title: i18n("Select Text Fill Media File")
        fileMode: FileDialog.OpenFile
        nameFilters: [i18n("Media Files (*.png *.jpg *.jpeg *.gif *.webp *.mp4 *.webm *.ogv *.mov *.avi *.3gp *.mkv)"), i18n("Image Files (*.png *.jpg *.jpeg *.gif *.webp)"), i18n("Video Files (*.mp4 *.webm *.ogv *.mov *.avi *.3gp *.mkv)"), i18n("All Files (*)")]
        onAccepted: {
            let path = String(selectedFile);
            if (configPage.activeRowIndexForFileDialog !== -1) {
                rowsModel.setProperty(configPage.activeRowIndexForFileDialog, "fillFile", path);
                rowsModel.saveToJson();
                configPage.activeRowIndexForFileDialog = -1;
            }
        }
    }

    Timer {
        id: saveDebounceTimer
        interval: 150
        repeat: false
        onTriggered: {
            configPage.saveRowsToJsonDirect(true);
        }
    }

    ListModel {
        id: rowsModel

        function getNextRowId() {
            let maxId = -1;
            for (let i = 0; i < count; i++) {
                let item = get(i);
                let curId = parseInt(item.rowId, 10);
                if (!isNaN(curId) && curId > maxId) maxId = curId;
            }
            let candidateId = maxId + 1;
            while (true) {
                let collision = false;
                for (let j = 0; j < count; j++) {
                    if (String(get(j).rowId) === String(candidateId)) {
                        collision = true;
                        break;
                    }
                }
                if (!collision) break;
                candidateId++;
            }
            return candidateId;
        }

        function removeRow(idx) {
            if (count > 1 && idx >= 0 && idx < count) {
                remove(idx);
                saveToJson(true);
            }
        }

        function duplicateRow(idx) {
            if (idx >= 0 && idx < count) {
                let original = rowsModel.get(idx);
                let copyObj = {};
                for (let key in original) {
                    if (key !== "_id" && typeof original[key] !== "function") {
                        copyObj[key] = original[key];
                    }
                }
                copyObj["rowId"] = getNextRowId();
                rowsModel.insert(idx + 1, copyObj);
                saveToJson(true);
            }
        }

        function moveRow(fromIdx, toIdx) {
            if (fromIdx >= 0 && fromIdx < count && toIdx >= 0 && toIdx < count) {
                move(fromIdx, toIdx, 1);
                saveToJson(true);
            }
        }

        function saveToJson(immediate) {
            if (immediate === true) {
                saveDebounceTimer.stop();
                configPage.saveRowsToJsonDirect(true);
            } else {
                saveDebounceTimer.restart();
            }
        }

        dynamicRoles: true
    }

    Kirigami.FormLayout {
        id: formLayout

        TextField {
            id: widgetIdInput

            Kirigami.FormData.label: i18n("Widget ID:")
            placeholderText: i18n("e.g. weather")
            onTextEdited: {
                pushLiveEditingState();
                markChanged();
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Design Presets:")
            spacing: 8

            Button {
                text: i18n("📤 Export Preset")
                icon.name: "document-export"
                onClicked: {
                    presetDialogs.openExport(getExportPresetJson());
                }
            }

            Button {
                text: i18n("📥 Import Preset")
                icon.name: "document-import"
                onClicked: {
                    presetDialogs.openImport();
                }
            }

        }

        ComboBox {
            id: fontCombo

            property string selectedFont: "Sans Serif"

            Kirigami.FormData.label: i18n("Font Family:")
            onPressedChanged: {
                if (pressed)
                    configPage.buildSharedFontModels();

            }
            model: sharedFontOnlyModel
            textRole: "text"
            valueRole: "fontName"
            onActivated: function(index) {
                if (index >= 0 && index < sharedFontOnlyModel.count) {
                    selectedFont = sharedFontOnlyModel.get(index).fontName;
                    pushLiveEditingState();
                    markChanged();
                }
            }

            delegate: ItemDelegate {
                width: parent ? parent.width : 200
                highlighted: fontCombo.currentIndex === index

                contentItem: Text {
                    text: model.text
                    font.family: (model.fontName && model.fontName !== "") ? model.fontName : fontCombo.font.family
                    font.pixelSize: 14
                    color: parent.highlighted ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }

            }

            Binding on currentIndex {
                value: {
                    let f = fontCombo.selectedFont;
                    if (!f)
                        return 0;

                    for (let m = 0; m < sharedFontOnlyModel.count; m++) {
                        if (sharedFontOnlyModel.get(m).fontName.toLowerCase() === f.toLowerCase())
                            return m;

                    }
                    return 0;
                }
            }

        }

        ComboBox {
            id: bgTypeCombo

            Kirigami.FormData.label: i18n("Background Style:")
            model: [i18n("Blurred Glass"), i18n("Solid Color"), i18n("Transparent (No Background)")]
            onActivated: function(index) {
                pushLiveEditingState();
                markChanged();
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Background Color:")
            visible: bgTypeCombo.currentIndex !== 2

            Rectangle {
                id: bgColorSwatch

                Layout.preferredWidth: 26
                Layout.preferredHeight: 26
                radius: 4
                color: bgColorInput.text || "#1e293b"
                border.color: Kirigami.Theme.disabledTextColor
                border.width: 1

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        configPage.openColorPicker(bgColorInput.text, function(hex) {
                            bgColorInput.text = hex;
                            bgColorInput.textEdited();
                            pushLiveEditingState();
                            markChanged();
                        });
                    }
                }

            }

            TextField {
                id: bgColorInput

                Layout.fillWidth: true
                placeholderText: "#1e293b"
                onTextEdited: {
                    pushLiveEditingState();
                    markChanged();
                }
            }

        }

        RowLayout {
            Kirigami.FormData.label: i18n("Panel Padding (px):")
            visible: configPage.inPanel

            SpinBox {
                id: panelPaddingSpinBox
                from: 0
                to: 50
                stepSize: 1
                value: cfg_panelPadding
                onValueModified: {
                    panelPaddingHolder.value = value;
                    pushLiveEditingState();
                    markChanged();
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 12

            Repeater {
                model: rowsModel

                delegate: ConfigRowDelegate {
                }

            }

            RowLayout {
                spacing: 8
                Layout.alignment: Qt.AlignLeft

                Button {
                    text: i18n("+ Add Row")
                    icon.name: "list-add"
                    onClicked: {
                        rowsModel.append({
                            "rowId": rowsModel.getNextRowId(),
                            "isShape": false,
                            "format": "H:i:ss",
                            "align": "center",
                            "fontSize": 24,
                            "color": "#ffffff",
                            "fillType": 1,
                            "fillFile": "",
                            "effectColor": "",
                            "weight": "400",
                            "effect": "none",
                            "effectsJson": "[]",
                            "opacity": 1,
                            "topMargin": 0,
                            "offsetX": 0,
                            "offsetWidth": 0,
                            "offsetHeight": 0,
                            "letterSpacing": 0,
                            "effectSize": 2,
                            "timeZone": "",
                            "locale": "",
                            "clickCommand": "",
                            "showTimeZone": false,
                            "showLocale": false,
                            "showClickCommand": false,
                            "showFontFamily": false,
                            "showWeight": false,
                            "showAlign": false,
                            "showOpacity": false,
                            "showOffsets": false,
                            "showLetterSpacing": false,
                            "showEffect": false
                        });
                        rowsModel.saveToJson();
                    }
                }

                Button {
                    text: i18n("+ Add Shape")
                    icon.name: "draw-polygon"
                    onClicked: {
                        rowsModel.append({
                            "rowId": rowsModel.getNextRowId(),
                            "isShape": true,
                            "shapeType": "circle",
                            "shapeWidth": 100,
                            "shapeHeight": 100,
                            "color": "#3b82f6",
                            "fillType": 1,
                            "fillFile": "",
                            "align": "center",
                            "opacity": 1,
                            "topMargin": 0,
                            "offsetX": 0,
                            "offsetWidth": 0,
                            "offsetHeight": 0,
                            "effect": "none",
                            "effectsJson": "[]",
                            "effectColor": "",
                            "effectSize": 2,
                            "clickCommand": "",
                            "showTimeZone": false,
                            "showLocale": false,
                            "showClickCommand": false,
                            "showFontFamily": false,
                            "showWeight": false,
                            "showAlign": false,
                            "showOpacity": false,
                            "showOffsets": false,
                            "showLetterSpacing": false,
                            "showEffect": false
                        });
                        rowsModel.saveToJson();
                    }
                }

            }

        }

    }

}
