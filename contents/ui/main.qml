pragma ComponentBehavior: Bound
import "DateFormatter.js" as DateFormatter
import "WidgetHelpers.js" as WidgetHelpers
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    // Panel & Desktop Placement Detection
    readonly property bool isHorizontalPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
    readonly property bool isVerticalPanel: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool inPanel: isHorizontalPanel || isVerticalPanel
    readonly property real sidePadding: inPanel ? (isHorizontalPanel ? activeSettings.panelPadding : 4) : 32
    readonly property real topBottomPadding: inPanel ? (isVerticalPanel ? activeSettings.panelPadding : 2) : 16

    // Static compiled format detection regexes
    readonly property var regexSeconds: /[sX]/
    readonly property var regexMinutes: /i|MN/
    readonly property var regexHours: /[hHAa]/
    property date currentTime: new Date()
    property int tzDataVersion: 0
    readonly property var activeTimeZones: {
        const rows = (activeSettings && activeSettings.rows) ? activeSettings.rows : [];
        const seen = {};
        const list = [];
        for (let i = 0; i < rows.length; i++) {
            const r = rows[i];
            if (r && r.timeZone) {
                const tz = String(r.timeZone).trim();
                if (tz !== "" && tz.toLowerCase() !== "local" && tz.indexOf("/") !== -1 && !seen[tz]) {
                    seen[tz] = true;
                    list.push(tz);
                }
            }
        }
        return list;
    }
    function getLiveTzOffsetHours(tz) {
        if (!tz)
            return null;
        const clean = String(tz).trim();
        if (clean === "" || clean.toLowerCase() === "local" || clean.indexOf("/") === -1)
            return null;
        const d = tzDataSource.data[clean];
        if (!d || d.Offset === undefined)
            return null;
        const isValidGmt = DateFormatter.isKnownTimezone(clean) || d.Offset !== 0 || (d["Timezone Abbreviation"] && d["Timezone Abbreviation"] !== "GMT");
        return isValidGmt ? (d.Offset / 3600) : null;
    }
    property bool anyRowHasSeconds: {
        const rows = (activeSettings && activeSettings.rows) ? activeSettings.rows : [];
        for (let i = 0; i < rows.length; i++) {
            const r = rows[i];
            if (r && r.format && regexSeconds.test(r.format))
                return true;

        }
        return false;
    }
    // Consolidated active settings state object computed ONCE when configuration updates
    property var activeSettings: ({
        "isEditing": false,
        "rows": [],
        "fontFamily": "Sans Serif",
        "bgType": 2,
        "bgColor": "#1e293b",
        "bgOpacity": 0.8,
        "borderRadius": 16,
        "panelPadding": 8,
        "overlayType": 0,
        "overlayColor": "#000000",
        "overlayOpacity": 0.5,
        "overlayFile": ""
    })
    // In-memory cache for parsed JSON rows to eliminate JSON.parse churn
    property string cachedJsonStr: ""
    property var cachedParsedRows: []

    function updateActiveSettings() {
        var pCfg = (plasmoid && plasmoid.configuration) ? plasmoid.configuration : null;
        var isEd = pCfg ? (pCfg.isEditing === true || pCfg.isEditing === "true") : false;
        var jsonStr = "";
        var fontFam = "";
        var bgT = -1;
        var bgC = "";
        var ovT = -1;
        var ovC = "";
        var ovO = -1;
        var ovF = "";
        if (isEd) {
            jsonStr = (pCfg && pCfg.editingRowsJson) ? pCfg.editingRowsJson : "";
            fontFam = (pCfg && pCfg.editingFontFamily) ? pCfg.editingFontFamily : "";
            bgT = (pCfg && pCfg.editingBgType !== undefined && pCfg.editingBgType !== -1) ? pCfg.editingBgType : -1;
            bgC = (pCfg && pCfg.editingBgColor) ? pCfg.editingBgColor : "";
            ovT = (pCfg && pCfg.editingOverlayType !== undefined && pCfg.editingOverlayType !== -1) ? pCfg.editingOverlayType : -1;
            ovC = (pCfg && pCfg.editingOverlayColor) ? pCfg.editingOverlayColor : "";
            ovO = (pCfg && pCfg.editingOverlayOpacity !== undefined && pCfg.editingOverlayOpacity !== -1) ? pCfg.editingOverlayOpacity : -1;
            ovF = (pCfg && pCfg.editingOverlayFile) ? pCfg.editingOverlayFile : "";
        }
        if (!jsonStr)
            jsonStr = (pCfg && pCfg.rowsJson) ? pCfg.rowsJson : "";

        if (!fontFam)
            fontFam = (pCfg && pCfg.fontFamily) ? pCfg.fontFamily : "Sans Serif";

        if (bgT === -1)
            bgT = (pCfg && pCfg.bgType !== undefined) ? pCfg.bgType : 2;

        if (!bgC)
            bgC = (pCfg && pCfg.bgColor) ? pCfg.bgColor : "#1e293b";

        if (ovT === -1)
            ovT = (pCfg && pCfg.overlayType !== undefined) ? pCfg.overlayType : 0;

        if (!ovC)
            ovC = (pCfg && pCfg.overlayColor) ? pCfg.overlayColor : "#000000";

        if (ovO === -1)
            ovO = (pCfg && pCfg.overlayOpacity !== undefined) ? pCfg.overlayOpacity : 0.5;

        if (!ovF)
            ovF = (pCfg && pCfg.overlayFile) ? pCfg.overlayFile : "";

        var parsedRows = cachedParsedRows;
        if (jsonStr !== cachedJsonStr) {
            cachedJsonStr = jsonStr;
            if (jsonStr && jsonStr.trim().length > 0) {
                try {
                    parsedRows = JSON.parse(jsonStr);
                } catch (e) {
                    console.error("Error parsing rows JSON:", e);
                }
            }
            if (!parsedRows || parsedRows.length === 0)
                parsedRows = WidgetHelpers.getDefaultRows();

            // Guarantee every row has a unique incrementing rowId
            parsedRows = WidgetHelpers.ensureRowIds(parsedRows);

            cachedParsedRows = parsedRows;
        }
        var bgOp = (pCfg && pCfg.bgOpacity !== undefined) ? pCfg.bgOpacity : 0.8;
        var bRad = (pCfg && pCfg.borderRadius !== undefined) ? pCfg.borderRadius : 16;
        var panPad = (pCfg && pCfg.panelPadding !== undefined) ? pCfg.panelPadding : 8;
        // Skip object identity re-creation if all state values are identical
        if (activeSettings.isEditing === isEd && activeSettings.rows === parsedRows && activeSettings.fontFamily === fontFam && activeSettings.bgType === bgT && activeSettings.bgColor === bgC && activeSettings.bgOpacity === bgOp && activeSettings.borderRadius === bRad && activeSettings.panelPadding === panPad && activeSettings.overlayType === ovT && activeSettings.overlayColor === ovC && activeSettings.overlayOpacity === ovO && activeSettings.overlayFile === ovF)
            return ;

        activeSettings = {
            "isEditing": isEd,
            "rows": parsedRows,
            "fontFamily": fontFam,
            "bgType": bgT,
            "bgColor": bgC,
            "bgOpacity": bgOp,
            "borderRadius": bRad,
            "panelPadding": panPad,
            "overlayType": ovT,
            "overlayColor": ovC,
            "overlayOpacity": ovO,
            "overlayFile": ovF
        };
    }

    // Disable Plasma 6 default system background frame
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    fullRepresentation: widgetContent
    Component.onCompleted: {
        try {
            if (plasmoid.configuration) {
                plasmoid.configuration["isEditing"] = false;
                plasmoid.configuration["editingRowsJson"] = "";
                plasmoid.configuration["editingOverlayType"] = -1;
                plasmoid.configuration["editingOverlayColor"] = "";
                plasmoid.configuration["editingOverlayOpacity"] = -1;
                plasmoid.configuration["editingOverlayFile"] = "";
            }
        } catch (e) {
        }
        updateActiveSettings();
    }

    function setWidgetProperty(propName, propVal, targetId) {
        var pCfg = (plasmoid && plasmoid.configuration) ? plasmoid.configuration : null;
        if (!pCfg)
            return ;

        var myWidgetId = pCfg.widgetId || "";
        if (targetId && targetId !== "" && myWidgetId !== "" && targetId !== myWidgetId)
            return ;

        if (propName === "rowsJson") {
            setRowsJsonUpdate(propVal);
        } else {
            pCfg[propName] = propVal;
            updateActiveSettings();
        }
    }

    function setWidgetProperties(propsObj, targetId) {
        var pCfg = (plasmoid && plasmoid.configuration) ? plasmoid.configuration : null;
        if (!pCfg || !propsObj)
            return ;

        var myWidgetId = pCfg.widgetId || "";
        if (targetId && targetId !== "" && myWidgetId !== "" && targetId !== myWidgetId)
            return ;

        for (let key in propsObj) {
            if (key === "rowsJson")
                setRowsJsonUpdate(propsObj[key]);
            else
                pCfg[key] = propsObj[key];
        }
        updateActiveSettings();
    }

    function getWidgetProperty(propName, targetId) {
        var pCfg = (plasmoid && plasmoid.configuration) ? plasmoid.configuration : null;
        if (!pCfg)
            return null;

        var myWidgetId = pCfg.widgetId || "";
        if (targetId && targetId !== "" && myWidgetId !== "" && targetId !== myWidgetId)
            return null;

        switch (propName) {
            case "rowsJson":
                return pCfg.rowsJson;
            case "widgetId":
                return myWidgetId;
            default:
                return pCfg[propName] !== undefined ? pCfg[propName] : null;
        }
    }

    function setRowsJsonUpdate(incomingRowsData) {
        var pCfg = (plasmoid && plasmoid.configuration) ? plasmoid.configuration : null;
        if (!pCfg)
            return ;

        var currentJson = pCfg.rowsJson || "[]";
        var existingRows = [];
        try {
            existingRows = JSON.parse(currentJson);
        } catch (e) {
            existingRows = [];
        }
        var merged = WidgetHelpers.mergeRowsUpdate(existingRows, incomingRowsData);
        if (!merged)
            return ;

        pCfg.rowsJson = JSON.stringify(merged);
        updateActiveSettings();
    }

    function getRowProperty(rowId, propName, targetId) {
        var pCfg = (plasmoid && plasmoid.configuration) ? plasmoid.configuration : null;
        if (!pCfg)
            return null;

        var myWidgetId = pCfg.widgetId || "";
        if (targetId && targetId !== "" && myWidgetId !== "" && targetId !== myWidgetId)
            return null;

        var rows = (activeSettings && activeSettings.rows) ? activeSettings.rows : [];
        return WidgetHelpers.getRowPropertyFromList(rows, rowId, propName);
    }

    function addRow(rowObjOrJson, targetId) {
        var pCfg = (plasmoid && plasmoid.configuration) ? plasmoid.configuration : null;
        if (!pCfg)
            return null;

        var myWidgetId = pCfg.widgetId || "";
        if (targetId && targetId !== "" && myWidgetId !== "" && targetId !== myWidgetId)
            return null;

        var currentJson = pCfg.rowsJson || "[]";
        var existingRows = [];
        try {
            existingRows = JSON.parse(currentJson);
        } catch (e) {
            existingRows = [];
        }

        var res = WidgetHelpers.addRowToList(existingRows, rowObjOrJson);
        if (!res)
            return null;

        pCfg.rowsJson = JSON.stringify(res.rows);
        updateActiveSettings();
        return res.rowId;
    }

    function removeRow(rowId, targetId) {
        var pCfg = (plasmoid && plasmoid.configuration) ? plasmoid.configuration : null;
        if (!pCfg)
            return false;

        var myWidgetId = pCfg.widgetId || "";
        if (targetId && targetId !== "" && myWidgetId !== "" && targetId !== myWidgetId)
            return false;

        var currentJson = pCfg.rowsJson || "[]";
        var existingRows = [];
        try {
            existingRows = JSON.parse(currentJson);
        } catch (e) {
            return false;
        }

        var res = WidgetHelpers.removeRowFromList(existingRows, rowId);
        if (res.removed) {
            pCfg.rowsJson = JSON.stringify(res.rows);
            updateActiveSettings();
        }
        return res.removed;
    }

    function setRowProperty(rowId, propName, propVal, targetId) {
        var pCfg = (plasmoid && plasmoid.configuration) ? plasmoid.configuration : null;
        if (!pCfg || !propName)
            return false;

        var myWidgetId = pCfg.widgetId || "";
        if (targetId && targetId !== "" && myWidgetId !== "" && targetId !== myWidgetId)
            return false;

        var updateObj = { "rowId": rowId };
        updateObj[propName] = propVal;
        setRowsJsonUpdate([updateObj]);
        return true;
    }

    // ExecutableDataSource for launching per-row custom click commands
    Plasma5Support.DataSource {
        id: executableSource

        function sanitizeCommand(cmd) {
            if (!cmd || typeof cmd !== "string")
                return null;

            const trimmed = cmd.trim();
            if (trimmed.length === 0)
                return null;

            return trimmed;
        }

        function exec(cmd) {
            const safeCmd = sanitizeCommand(cmd);
            if (safeCmd) {
                const execStr = "sh -c " + JSON.stringify(safeCmd);
                disconnectSource(execStr);
                connectSource(execStr);
            }
        }

        engine: "executable"
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName);
        }
    }

    // ExecutableDataSource for launching background row inline script polling
    Plasma5Support.DataSource {
        id: scriptRunnerSource
        engine: "executable"

        property var pendingScriptRequests: ({})

        function runScript(rowId, cmd, prefix, suffix, regexPattern) {
            if (!cmd || typeof cmd !== "string")
                return;

            var trimmed = cmd.trim();
            if (trimmed.length === 0)
                return;

            var cmdToExec = trimmed;
            if (cmdToExec.indexOf("~") === 0) {
                cmdToExec = cmdToExec.replace(/^~(?=\/|$)/, "$HOME");
            }

            var execStr = "sh -c " + JSON.stringify(cmdToExec);
            pendingScriptRequests[execStr] = {
                "rowId": rowId,
                "prefix": prefix || "",
                "suffix": suffix || "",
                "regexPattern": regexPattern || ""
            };
            disconnectSource(execStr);
            connectSource(execStr);
        }

        onNewData: function(sourceName, data) {
            disconnectSource(sourceName);
            var reqMeta = pendingScriptRequests[sourceName];
            if (reqMeta !== undefined && reqMeta !== null) {
                delete pendingScriptRequests[sourceName];
                const rawOut = (data && data["stdout"] !== undefined) ? String(data["stdout"]) : "";
                root.processRowScriptResult(reqMeta.rowId, rawOut, reqMeta.prefix, reqMeta.suffix, reqMeta.regexPattern);
            }
        }
    }

    function processRowScriptResult(rowId, rawOut, prefix, suffix, regexPattern) {
        if (rowId === undefined || rowId === null)
            return;

        var finalText = WidgetHelpers.processRowScriptStdout(rawOut, prefix, suffix, regexPattern);
        setRowProperty(rowId, "format", finalText);
    }

    // ExecutableDataSource for background external scripts tab
    Plasma5Support.DataSource {
        id: externalScriptRunnerSource
        engine: "executable"

        function runExternalScriptPath(scriptPath) {
            if (!scriptPath || typeof scriptPath !== "string")
                return;

            var trimmed = scriptPath.trim();
            if (trimmed.length === 0)
                return;

            var cmdToExec = trimmed;
            if (cmdToExec.indexOf("~") === 0) {
                cmdToExec = cmdToExec.replace(/^~(?=\/|$)/, "$HOME");
            }

            var execStr = "sh -c " + JSON.stringify(cmdToExec);
            disconnectSource(execStr);
            connectSource(execStr);
        }

        onNewData: function(sourceName, data) {
            disconnectSource(sourceName);
        }
    }

    property var parsedExternalScripts: {
        const raw = (plasmoid && plasmoid.configuration && plasmoid.configuration["externalScriptsJson"]) ? plasmoid.configuration["externalScriptsJson"] : "[]";
        try {
            const arr = JSON.parse(raw);
            return Array.isArray(arr) ? arr : [];
        } catch (e) {
            return [];
        }
    }

    // Repeater for dynamic per-script interval timers
    Repeater {
        model: root.parsedExternalScripts

        delegate: Item {
            id: scriptTimerContainer

            required property var modelData
            property var scriptItem: modelData
            property string sPath: (scriptTimerContainer.scriptItem && scriptTimerContainer.scriptItem.scriptPath) ? String(scriptTimerContainer.scriptItem.scriptPath).trim() : ""
            property bool isEnabled: scriptTimerContainer.scriptItem && scriptTimerContainer.scriptItem.enabled !== false
            property bool runOnBootFlag: scriptTimerContainer.scriptItem && scriptTimerContainer.scriptItem.runOnBoot === true
            property int sInterval: {
                if (!scriptTimerContainer.scriptItem || scriptTimerContainer.scriptItem.interval === undefined)
                    return 0;
                var val = parseInt(scriptTimerContainer.scriptItem.interval, 10);
                return isNaN(val) || val <= 0 ? 0 : val;
            }

            // Boot / Login trigger (delays 3 seconds after QML startup)
            Timer {
                id: bootScriptTimer
                interval: 3000
                running: scriptTimerContainer.isEnabled && scriptTimerContainer.runOnBootFlag && scriptTimerContainer.sPath !== ""
                repeat: false
                onTriggered: {
                    externalScriptRunnerSource.runExternalScriptPath(scriptTimerContainer.sPath);
                }
            }

            // Recurring interval timer
            Timer {
                id: recurringScriptTimer
                interval: scriptTimerContainer.sInterval
                running: scriptTimerContainer.isEnabled && scriptTimerContainer.sInterval > 0 && scriptTimerContainer.sPath !== "" && root.visible
                repeat: true
                onTriggered: {
                    externalScriptRunnerSource.runExternalScriptPath(scriptTimerContainer.sPath);
                }
            }
        }
    }

    function tickClock() {
        const now = new Date();
        root.currentTime = now;
        const ms = now.getMilliseconds();
        if (root.anyRowHasSeconds) {
            // Phase-lock to top of every second (000ms boundary)
            masterClockTimer.interval = Math.max(10, 1000 - ms);
        } else {
            // Phase-lock to top of every minute (00s 000ms boundary)
            const sec = now.getSeconds();
            masterClockTimer.interval = Math.max(50, (60 - sec) * 1000 - ms);
        }
    }

    Plasma5Support.DataSource {
        id: tzDataSource

        engine: "time"
        connectedSources: root.activeTimeZones
        interval: 60000
        onNewData: function(sourceName, data) {
            if (sourceName && data && data.Offset !== undefined)
                root.tzDataVersion++;
        }
    }

    Timer {
        id: masterClockTimer

        interval: 1000
        repeat: true
        running: root.visible
        triggeredOnStart: true
        onTriggered: root.tickClock()
    }

    onVisibleChanged: {
        if (root.visible) {
            root.tickClock();
        }
    }

    Connections {
        function onRowsJsonChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onEditingRowsJsonChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onIsEditingChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onEditingFontFamilyChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onEditingBgTypeChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onEditingBgColorChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onFontFamilyChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onBgTypeChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onBgColorChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onPanelPaddingChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onOverlayTypeChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onOverlayColorChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onOverlayOpacityChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onOverlayFileChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onEditingOverlayTypeChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onEditingOverlayColorChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onEditingOverlayOpacityChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        function onEditingOverlayFileChanged() {
            Qt.callLater(root.updateActiveSettings);
        }

        target: root.plasmoid.configuration as QtObject
        ignoreUnknownSignals: true
    }

    Component {
        id: widgetContent

        Item {
            id: fullRepItem

            anchors.fill: parent
            Layout.minimumWidth: root.inPanel ? (root.isHorizontalPanel ? Math.max(10, contentColumn.implicitWidth + root.sidePadding) : 0) : Math.max(120, Math.max(contentColumn.implicitWidth, contentColumn.maxCenteredW) + 32)
            Layout.minimumHeight: root.inPanel ? (root.isVerticalPanel ? Math.max(10, contentColumn.implicitHeight + (root.topBottomPadding * 2)) : 0) : Math.max(120, Math.max(contentColumn.implicitHeight, contentColumn.maxCenteredH) + 32)
            Layout.preferredWidth: root.inPanel ? Math.max(10, contentColumn.implicitWidth + root.sidePadding) : Layout.minimumWidth
            Layout.preferredHeight: root.inPanel ? Math.max(10, contentColumn.implicitHeight + (root.topBottomPadding * 2)) : Layout.minimumHeight
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Custom Background Box (Hidden completely when bgType is 2: Transparent)
            Rectangle {
                id: bgRect

                anchors.fill: parent
                visible: root.activeSettings.bgType !== 2
                radius: root.inPanel ? Math.min(root.activeSettings.borderRadius, 4) : root.activeSettings.borderRadius
                color: root.activeSettings.bgColor
                opacity: root.activeSettings.bgOpacity
                border.color: root.activeSettings.bgType === 2 ? "transparent" : "#334155"
                border.width: root.activeSettings.bgType === 2 ? 0 : 1
            }

            // Rows Layout Column Centered in Widget
            ColumnLayout {
                id: contentColumn

                readonly property real maxCenteredW: {
                    let mw = 0;
                    for (let i = 0; i < rowRepeater.count; i++) {
                        const it = rowRepeater.itemAt(i) as RowItem;
                        if (it && it.isFromCenter && it.boundingW > mw)
                            mw = it.boundingW;
                    }
                    return mw;
                }
                readonly property real maxCenteredH: {
                    let mh = 0;
                    for (let i = 0; i < rowRepeater.count; i++) {
                        const it = rowRepeater.itemAt(i) as RowItem;
                        if (it && it.isFromCenter && it.boundingH > mh)
                            mh = it.boundingH;
                    }
                    return mh;
                }

                anchors.centerIn: parent
                width: Math.max(10, parent.width - root.sidePadding)
                spacing: root.inPanel ? 1 : 4

                Repeater {
                    id: rowRepeater
                    // Security & Execution Policy:
                    // Users retain 100% freedom to configure custom shell commands, binaries, or scripts for row clicks.
                    // User-authored commands entered in the KCM are trusted.
                    // Third-party JSON layout imports with clickCommands are intercepted by the KCM Security Audit
                    // Scanner (ConfigGeneral.qml), displaying an interactive command review dialog that lets users
                    // inspect, approve, or strip imported commands before saving.

                    model: root.activeSettings.rows.length

                    delegate: RowItem {
                        rowItem: (index < root.activeSettings.rows.length) ? root.activeSettings.rows[index] : ({})
                        rootVisible: root.visible
                        defaultFontFamily: root.activeSettings.fontFamily
                        containerWidth: contentColumn.width
                        containerHeight: contentColumn.height
                        currentTime: root.currentTime
                        tzDataVersion: root.tzDataVersion
                        regexSeconds: root.regexSeconds
                        regexMinutes: root.regexMinutes
                        regexHours: root.regexHours
                        getLiveTzOffsetHours: root.getLiveTzOffsetHours
                        onClickCommandRequested: function(cmd) {
                            executableSource.exec(cmd);
                        }
                        onRunScriptRequested: function(rId, cmd, pfx, sfx, rgx) {
                            scriptRunnerSource.runScript(rId, cmd, pfx, sfx, rgx);
                        }
                    }
                }

            }

        }

    }

}
