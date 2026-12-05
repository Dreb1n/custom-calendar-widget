pragma ComponentBehavior: Bound
import "DateFormatter.js" as DateFormatter
import "WidgetHelpers.js" as WidgetHelpers
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes

Item {
    id: rowContainer

    required property int index
    required property var rowItem
    required property bool rootVisible
    required property string defaultFontFamily
    required property real containerWidth
    required property real containerHeight
    required property date currentTime
    required property int tzDataVersion
    required property var regexSeconds
    required property var regexMinutes
    required property var regexHours
    required property var getLiveTzOffsetHours

    signal clickCommandRequested(string cmd)
    signal runScriptRequested(var rowId, string cmd, string pfx, string sfx, string rgx)

    readonly property bool isShapeItem: rowContainer.rowItem && (rowContainer.rowItem.isShape === true || rowContainer.rowItem.isShape === "true") && (!rowContainer.rowItem.format || rowContainer.rowItem.format === "")
    readonly property real itemRotation: (rowContainer.rowItem && rowContainer.rowItem.rotation !== undefined) ? Number(rowContainer.rowItem.rotation) : 0
    readonly property real strokeMargin: 0
    readonly property real unrotatedW: isShapeItem ? (rowContainer.rowItem.shapeWidth || 100) : Math.max(1, mainText.implicitWidth)
    readonly property real unrotatedH: isShapeItem ? (rowContainer.rowItem.shapeHeight || 100) : Math.max(1, mainText.implicitHeight)
    readonly property var rotatedBounds: WidgetHelpers.computeRotatedBoundingSize(unrotatedW, unrotatedH, itemRotation)
    readonly property real boundingW: rotatedBounds.width
    readonly property real boundingH: rotatedBounds.height
    readonly property bool isFromCenter: rowContainer.rowItem && (rowContainer.rowItem.fromCenter === true || rowContainer.rowItem.fromCenter === "true")
    readonly property real rawOffX: rowContainer.rowItem.offsetWidth !== undefined ? rowContainer.rowItem.offsetWidth : (rowContainer.rowItem.offsetX !== undefined ? rowContainer.rowItem.offsetX : 0)
    readonly property real rawOffY: rowContainer.rowItem.offsetHeight !== undefined ? rowContainer.rowItem.offsetHeight : (rowContainer.rowItem.topMargin !== undefined ? rowContainer.rowItem.topMargin : 0)
    property string formattedText: ""
    readonly property real textPad: rowContainer.isShapeItem ? 0 : 50

    readonly property string formattedOverlayFile: WidgetHelpers.formatFileUrl(rowContainer.rowItem ? rowContainer.rowItem.overlayFile : "")
    readonly property string formattedFillFile: WidgetHelpers.formatFileUrl(rowContainer.rowItem ? rowContainer.rowItem.fillFile : "")
    readonly property string currentFmt: (rowContainer.rowItem && rowContainer.rowItem.format) ? rowContainer.rowItem.format : ""
    readonly property string currentTz: (rowContainer.rowItem && rowContainer.rowItem.timeZone) ? rowContainer.rowItem.timeZone : ""
    readonly property string currentLoc: (rowContainer.rowItem && rowContainer.rowItem.locale) ? rowContainer.rowItem.locale : ""
    readonly property string scriptCmd: (rowContainer.rowItem && rowContainer.rowItem.scriptCommand) ? String(rowContainer.rowItem.scriptCommand).trim() : ""
    readonly property int scriptInt: {
        if (!rowContainer.rowItem || rowContainer.rowItem.scriptInterval === undefined || rowContainer.rowItem.scriptInterval === null)
            return 5000;
        const val = parseInt(rowContainer.rowItem.scriptInterval, 10);
        return isNaN(val) || val <= 0 ? 5000 : val;
    }
    readonly property string scriptPfx: (rowContainer.rowItem && rowContainer.rowItem.scriptPrefix !== undefined) ? String(rowContainer.rowItem.scriptPrefix) : ""
    readonly property string scriptSfx: (rowContainer.rowItem && rowContainer.rowItem.scriptSuffix !== undefined) ? String(rowContainer.rowItem.scriptSuffix) : ""
    readonly property string scriptRgx: (rowContainer.rowItem && rowContainer.rowItem.scriptRegex !== undefined) ? String(rowContainer.rowItem.scriptRegex) : ""
    readonly property int effectiveFillType: WidgetHelpers.computeEffectiveFillType(rowContainer.rowItem)
    readonly property int effectiveOverlayType: {
        if (!rowContainer.rowItem)
            return 0;
        return rowContainer.rowItem.overlayType !== undefined ? parseInt(rowContainer.rowItem.overlayType, 10) : 0;
    }

    property int lastMin: -1
    property int lastHr: -1
    property int lastDay: -1
    readonly property bool hasSecondsToken: rowContainer.regexSeconds.test(currentFmt)
    readonly property bool hasMinutesToken: rowContainer.regexMinutes.test(currentFmt)
    readonly property bool hasHoursToken: rowContainer.regexHours.test(currentFmt)
    readonly property string fontFam: (rowContainer.rowItem.fontFamily && rowContainer.rowItem.fontFamily.length > 0) ? rowContainer.rowItem.fontFamily : rowContainer.defaultFontFamily
    readonly property int fontW: {
        const w = parseInt(rowContainer.rowItem.weight || 400);
        if (w >= 900)
            return Font.Black;
        if (w >= 700)
            return Font.Bold;
        if (w >= 600)
            return Font.DemiBold;
        if (w >= 300)
            return Font.Light;
        return Font.Normal;
    }
    readonly property int hAlign: {
        const a = rowContainer.rowItem.align || "center";
        if (a === "left")
            return Text.AlignLeft;
        if (a === "right")
            return Text.AlignRight;
        return Text.AlignHCenter;
    }
    readonly property var activeEffects: WidgetHelpers.resolveRowEffects(rowContainer.rowItem)
    readonly property var effectSummary: {
        let stroke = null;
        let hasPadded = false;
        let maxPadded = 2;
        let hasSheen = false;
        let hasInnerShadow = false;
        for (let i = 0; i < activeEffects.length; i++) {
            const eff = activeEffects[i];
            const t = eff.type;
            if (t === "stroke" && !stroke)
                stroke = eff;
            else if (t === "glow" || t === "shadow" || t === "normalShadow") {
                hasPadded = true;
                if (eff.size > maxPadded)
                    maxPadded = eff.size;
            } else if (t === "sheen") {
                hasSheen = true;
            } else if (t === "innerShadow") {
                hasInnerShadow = true;
            }
        }
        return { "stroke": stroke, "hasPadded": hasPadded, "maxPadded": maxPadded, "hasSheen": hasSheen, "hasInnerShadow": hasInnerShadow };
    }
    readonly property var strokeEffect: effectSummary.stroke
    readonly property bool hasPaddedMaskEffect: effectSummary.hasPadded
    readonly property int maxPaddedEffectSize: effectSummary.maxPadded
    readonly property bool hasSheenEffect: effectSummary.hasSheen
    readonly property bool hasInnerShadowEffect: effectSummary.hasInnerShadow
    readonly property bool hasStrokeEffect: Boolean(strokeEffect && strokeEffect.size > 0)
    readonly property Item overlayMaskSource: rowMaskTextureGrabber
    readonly property Item overlayPaddedMaskSource: rowPaddedMaskTextureGrabber
    readonly property bool hasValidCmd: Boolean(rowContainer.rowItem && rowContainer.rowItem.clickCommand && rowContainer.rowItem.clickCommand.trim().length > 0)

    function scheduleMaskUpdates() {
        if (mainTextMaskUnpaddedContainer.visible)
            Qt.callLater(rowMaskTextureGrabber.scheduleUpdate);
        if (mainTextMaskContainer.visible)
            Qt.callLater(rowPaddedMaskTextureGrabber.scheduleUpdate);
    }

    function updateRowText(force) {
        if (rowContainer.isShapeItem || !currentFmt)
            return;

        const now = rowContainer.currentTime;
        if (!force && !hasSecondsToken) {
            if (hasMinutesToken || currentTz !== "") {
                const m = now.getMinutes();
                if (m === lastMin && formattedText !== "")
                    return;
                lastMin = m;
            } else if (hasHoursToken) {
                const h = now.getHours();
                if (h === lastHr && formattedText !== "")
                    return;
                lastHr = h;
            } else {
                const d = now.getDate();
                if (d === lastDay && formattedText !== "")
                    return;
                lastDay = d;
            }
        }
        const liveTzOff = rowContainer.getLiveTzOffsetHours(currentTz);
        const newTxt = DateFormatter.format(now, currentFmt, currentTz, currentLoc, liveTzOff);
        if (newTxt !== formattedText)
            formattedText = newTxt;
    }

    function contains(point) {
        if (!hasValidCmd)
            return false;
        const pInRotator = itemRotator.mapFromItem(rowContainer, point);
        return pInRotator.x >= 0 && pInRotator.x <= itemRotator.width && pInRotator.y >= 0 && pInRotator.y <= itemRotator.height;
    }

    width: isFromCenter ? Math.max(10, boundingW) : undefined
    height: isFromCenter ? Math.max(10, boundingH) : undefined
    implicitWidth: isFromCenter ? 0 : Math.max(1, boundingW)
    implicitHeight: isFromCenter ? 0 : Math.max(1, boundingH)
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight
    Layout.fillWidth: !isFromCenter
    z: index
    Layout.topMargin: isFromCenter ? 0 : rawOffY

    onFormattedTextChanged: scheduleMaskUpdates()
    onFontFamChanged: scheduleMaskUpdates()
    onFontWChanged: scheduleMaskUpdates()
    onHAlignChanged: scheduleMaskUpdates()
    onIsShapeItemChanged: scheduleMaskUpdates()
    onUnrotatedWChanged: scheduleMaskUpdates()
    onUnrotatedHChanged: scheduleMaskUpdates()
    onCurrentFmtChanged: updateRowText(true)
    onCurrentTzChanged: updateRowText(true)
    onCurrentLocChanged: updateRowText(true)
    onCurrentTimeChanged: updateRowText(false)
    onTzDataVersionChanged: {
        if (currentTz !== "")
            updateRowText(true);
    }
    onRowItemChanged: updateRowText(true)
    Component.onCompleted: {
        updateRowText(true);
        scheduleMaskUpdates();
    }

    Timer {
        id: inlineScriptTimer

        interval: rowContainer.scriptInt
        running: rowContainer.scriptCmd !== "" && rowContainer.rootVisible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const rId = (rowContainer.rowItem && rowContainer.rowItem.rowId !== undefined) ? rowContainer.rowItem.rowId : rowContainer.index;
            rowContainer.runScriptRequested(rId, rowContainer.scriptCmd, rowContainer.scriptPfx, rowContainer.scriptSfx, rowContainer.scriptRgx);
        }
    }

    // Unified Hardware SceneGraph Rotator (Positioned in rowContainer by Alignment)
    Item {
        id: itemRotator

        width: rowContainer.unrotatedW
        height: rowContainer.unrotatedH
        anchors.verticalCenter: parent.verticalCenter
        x: {
            if (!rowContainer.rowItem || !rowContainer.rowItem.align || rowContainer.rowItem.align === "center")
                return (parent.width - width) / 2;
            if (rowContainer.rowItem.align === "right")
                return parent.width - width;
            return 0;
        }
        rotation: rowContainer.itemRotation
        transformOrigin: Item.Center

        MouseArea {
            id: clickArea

            property bool clickAllowed: true

            enabled: rowContainer.hasValidCmd
            hoverEnabled: true
            z: 10
            anchors.fill: parent
            cursorShape: rowContainer.hasValidCmd ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                if (rowContainer.hasValidCmd && clickArea.clickAllowed) {
                    clickArea.clickAllowed = false;
                    clickDebounceTimer.start();
                    rowContainer.clickCommandRequested(rowContainer.rowItem.clickCommand);
                }
            }

            Timer {
                id: clickDebounceTimer

                interval: 350
                repeat: false
                onTriggered: clickArea.clickAllowed = true
            }
        }

        MaskedMediaLayer {
            id: rowFillLayer

            property real pad: rowContainer.textPad

            x: -pad
            y: -pad
            width: parent.width + (pad * 2)
            height: parent.height + (pad * 2)
            mode: rowContainer.effectiveFillType === 2 ? 2 : 0
            sourceFile: rowContainer.formattedFillFile
            layerOpacity: rowContainer.rowItem && rowContainer.rowItem.opacity !== undefined ? rowContainer.rowItem.opacity : 1
            maskSource: rowContainer.overlayMaskSource
            z: 0.5
        }

        MaskedMediaLayer {
            id: rowOverlayLayer

            property real pad: rowContainer.textPad

            x: -pad
            y: -pad
            width: parent.width + (pad * 2)
            height: parent.height + (pad * 2)
            mode: rowContainer.effectiveOverlayType
            solidColor: (rowContainer.rowItem && rowContainer.rowItem.overlayColor) ? rowContainer.rowItem.overlayColor : "#000000"
            sourceFile: rowContainer.formattedOverlayFile
            layerOpacity: rowContainer.rowItem && rowContainer.rowItem.overlayOpacity !== undefined ? rowContainer.rowItem.overlayOpacity : 0.5
            maskSource: rowContainer.overlayMaskSource
            z: 2
        }

        // Vector Shape Rendering Item (QtQuick.Shapes Hardware SceneGraph with Texture Caching)
        Shape {
            id: vectorShape

            readonly property string sType: rowContainer.rowItem.shapeType || "circle"
            readonly property color sColor: WidgetHelpers.isTransparentFill(rowContainer.rowItem) ? "transparent" : ((rowContainer.rowItem && rowContainer.rowItem.color) ? rowContainer.rowItem.color : "#3b82f6")
            readonly property real m: rowContainer.strokeMargin
            readonly property real shapeW: rowContainer.rowItem.shapeWidth || 100
            readonly property real shapeH: rowContainer.rowItem.shapeHeight || 100
            readonly property string cachedSvgPath: WidgetHelpers.computeShapeSvgPath(sType, shapeW, shapeH, m)

            visible: rowContainer.isShapeItem
            anchors.fill: parent
            opacity: rowContainer.rowItem.opacity !== undefined ? rowContainer.rowItem.opacity : 1
            layer.enabled: rowContainer.isShapeItem
            layer.smooth: true
            onCachedSvgPathChanged: rowContainer.scheduleMaskUpdates()

            ShapePath {
                strokeColor: rowContainer.strokeEffect ? WidgetHelpers.resolveEffectColor("stroke", rowContainer.strokeEffect.color, "#ffffff") : "transparent"
                strokeWidth: rowContainer.strokeEffect ? Math.max(1, rowContainer.strokeEffect.size * 2) : 0
                joinStyle: ShapePath.RoundJoin
                capStyle: ShapePath.RoundCap
                fillColor: vectorShape.sColor

                PathSvg {
                    path: vectorShape.cachedSvgPath
                }
            }
        }

        // Lazy-loaded Single-Pass GPU Shader Outer Stroke (0 nodes when stroke is inactive)
        Loader {
            id: mainTextStrokeLoader

            readonly property real pad: rowContainer.textPad

            active: !rowContainer.isShapeItem && rowContainer.hasStrokeEffect
            x: -pad
            y: -pad
            width: rowMaskTextureGrabber.width
            height: rowMaskTextureGrabber.height
            opacity: rowContainer.strokeEffect ? rowContainer.strokeEffect.opacity : 1

            sourceComponent: ShaderEffect {
                readonly property Item source: rowMaskTextureGrabber
                readonly property color strokeColor: rowContainer.strokeEffect ? WidgetHelpers.resolveEffectColor("stroke", rowContainer.strokeEffect.color, "#ffffff") : "#000000"
                readonly property vector2d texelSize: Qt.vector2d(width > 0 ? (1.0 / width) : 0, height > 0 ? (1.0 / height) : 0)
                readonly property real strokeRadius: rowContainer.strokeEffect ? rowContainer.strokeEffect.size : 0

                anchors.fill: parent
                fragmentShader: Qt.resolvedUrl("shaders/outer_stroke.frag.qsb")
            }
        }

        // Hidden unpadded text/shape mask for overlay, fill media, sheen, and outer stroke
        Item {
            id: mainTextMaskUnpaddedContainer

            property real pad: rowContainer.textPad

            x: 0
            y: 0
            width: parent.width + (pad * 2)
            height: parent.height + (pad * 2)
            visible: (rowContainer.rowItem !== undefined && rowContainer.rowItem !== null && (rowContainer.effectiveOverlayType > 0 || rowContainer.effectiveFillType === 2 || rowContainer.hasSheenEffect || rowContainer.hasStrokeEffect || rowContainer.hasInnerShadowEffect))
            onVisibleChanged: rowContainer.scheduleMaskUpdates()
            onWidthChanged: rowContainer.scheduleMaskUpdates()
            onHeightChanged: rowContainer.scheduleMaskUpdates()

            Loader {
                anchors.fill: parent
                active: mainTextMaskUnpaddedContainer.visible
                onLoaded: rowContainer.scheduleMaskUpdates()
                sourceComponent: RowGlyphBase {
                    anchors.fill: parent
                    isShapeItem: rowContainer.isShapeItem
                    text: rowContainer.formattedText
                    fontSize: rowContainer.rowItem.fontSize || 24
                    fontFamily: rowContainer.fontFam
                    fontWeight: rowContainer.fontW
                    letterSpacing: rowContainer.rowItem.letterSpacing !== undefined ? rowContainer.rowItem.letterSpacing : 0
                    horizontalAlignment: rowContainer.hAlign
                    glyphColor: "#ffffff"
                    svgPath: vectorShape.cachedSvgPath
                    margin: mainTextMaskUnpaddedContainer.pad
                }
            }
        }

        ShaderEffectSource {
            id: rowMaskTextureGrabber

            property bool firstFrameCaptured: false

            sourceItem: mainTextMaskUnpaddedContainer
            width: mainTextMaskUnpaddedContainer.width
            height: mainTextMaskUnpaddedContainer.height
            hideSource: true
            live: mainTextMaskUnpaddedContainer.visible && !firstFrameCaptured
            visible: false

            Timer {
                interval: 50
                repeat: false
                running: mainTextMaskUnpaddedContainer.visible && !rowMaskTextureGrabber.firstFrameCaptured
                onTriggered: {
                    rowMaskTextureGrabber.firstFrameCaptured = true;
                    rowMaskTextureGrabber.scheduleUpdate();
                }
            }
        }

        // Hidden padded text/shape mask for glow and shadow effects
        Item {
            id: mainTextMaskContainer

            property real pad: rowContainer.hasPaddedMaskEffect ? rowContainer.maxPaddedEffectSize * 2 : 0

            x: 0
            y: 0
            width: parent.width + (pad * 2)
            height: parent.height + (pad * 2)
            visible: rowContainer.hasPaddedMaskEffect
            onVisibleChanged: rowContainer.scheduleMaskUpdates()
            onWidthChanged: rowContainer.scheduleMaskUpdates()
            onHeightChanged: rowContainer.scheduleMaskUpdates()
            onPadChanged: rowContainer.scheduleMaskUpdates()

            Loader {
                anchors.fill: parent
                active: mainTextMaskContainer.visible
                onLoaded: rowContainer.scheduleMaskUpdates()
                sourceComponent: RowGlyphBase {
                    anchors.fill: parent
                    isShapeItem: rowContainer.isShapeItem
                    text: rowContainer.formattedText
                    fontSize: rowContainer.rowItem.fontSize || 24
                    fontFamily: rowContainer.fontFam
                    fontWeight: rowContainer.fontW
                    letterSpacing: rowContainer.rowItem.letterSpacing !== undefined ? rowContainer.rowItem.letterSpacing : 0
                    horizontalAlignment: rowContainer.hAlign
                    glyphColor: "#ffffff"
                    svgPath: vectorShape.cachedSvgPath
                    margin: mainTextMaskContainer.pad
                }
            }
        }

        ShaderEffectSource {
            id: rowPaddedMaskTextureGrabber

            sourceItem: mainTextMaskContainer
            width: mainTextMaskContainer.width
            height: mainTextMaskContainer.height
            hideSource: true
            live: false
            visible: false
        }

        // Main Foreground Vector Text
        RowGlyphBase {
            id: mainText

            visible: !rowContainer.isShapeItem
            anchors.fill: parent
            opacity: rowContainer.rowItem.opacity !== undefined ? rowContainer.rowItem.opacity : 1
            isShapeItem: false
            text: rowContainer.formattedText
            fontSize: rowContainer.rowItem.fontSize || 24
            fontFamily: rowContainer.fontFam
            fontWeight: rowContainer.fontW
            letterSpacing: rowContainer.rowItem.letterSpacing !== undefined ? rowContainer.rowItem.letterSpacing : 0
            horizontalAlignment: rowContainer.hAlign
            glyphColor: WidgetHelpers.isTransparentFill(rowContainer.rowItem) ? "transparent" : (rowContainer.rowItem.color || "#ffffff")
            svgPath: ""
            z: 1
        }

        // Lazy-loaded Stacked Shader / Canvas Effects inside itemRotator
        Repeater {
            model: rowContainer.activeEffects.length

            delegate: Loader {
                id: effectLoader

                required property int index
                readonly property var fxData: (index < rowContainer.activeEffects.length) ? rowContainer.activeEffects[index] : null
                readonly property string fxType: (fxData && fxData.type) ? fxData.type : "none"
                readonly property int fxSize: (fxData && fxData.size !== undefined) ? fxData.size : 2
                readonly property real fxSpeed: (fxData && fxData.speed !== undefined && !isNaN(fxData.speed)) ? Number(fxData.speed) : 1.0
                readonly property color fxColor: WidgetHelpers.resolveEffectColor(fxType, fxData ? fxData.color : "", rowContainer.rowItem ? rowContainer.rowItem.color : "#ffffff")
                readonly property real pad: rowContainer.hasPaddedMaskEffect ? rowContainer.maxPaddedEffectSize * 2 : 0
                readonly property bool isFire: fxType === "fire"
                readonly property bool isSheen: fxType === "sheen"
                readonly property bool isInnerShadow: fxType === "innerShadow"
                readonly property bool usesUnpaddedMask: isSheen || isInnerShadow
                readonly property real minSidePad: isFire ? Math.max(10, fxSize * 2 + 4) : pad
                readonly property real targetW: isFire ? (Math.ceil((itemRotator.width + minSidePad * 2) / 32) * 32) : (itemRotator.width + (usesUnpaddedMask ? rowContainer.textPad : pad) * 2)
                readonly property real sidePad: isFire ? Math.max(minSidePad, (targetW - itemRotator.width) / 2) : (usesUnpaddedMask ? rowContainer.textPad : pad)
                readonly property real topPad: isFire ? Math.max(36, fxSize * 8 + 20) : (usesUnpaddedMask ? rowContainer.textPad : pad)
                readonly property real bottomPad: isFire ? minSidePad : (usesUnpaddedMask ? rowContainer.textPad : pad)

                x: -sidePad
                y: -topPad
                width: targetW
                height: itemRotator.height + topPad + bottomPad
                z: usesUnpaddedMask ? 3 : 0
                opacity: (fxData && fxData.opacity !== undefined) ? fxData.opacity : 1
                active: fxType === "glow" || fxType === "shadow" || fxType === "normalShadow" || fxType === "fire" || fxType === "sheen" || fxType === "innerShadow"
                sourceComponent: {
                    if (fxType === "glow")
                        return glowComp;
                    if (fxType === "shadow")
                        return softShadowComp;
                    if (fxType === "normalShadow")
                        return normalShadowComp;
                    if (fxType === "fire")
                        return fireComp;
                    if (fxType === "sheen")
                        return sheenComp;
                    if (fxType === "innerShadow")
                        return innerShadowComp;
                    return null;
                }
            }
        }

        transform: Translate {
            x: rowContainer.isFromCenter ? (((Math.round(rowContainer.containerWidth - itemRotator.width) & ~1) / 2) + Math.round(rowContainer.rawOffX) - Math.round(itemRotator.x) - Math.round(rowContainer.x)) : Math.round(rowContainer.rawOffX)
            y: rowContainer.isFromCenter ? (((Math.round(rowContainer.containerHeight - itemRotator.height) & ~1) / 2) + Math.round(rowContainer.rawOffY) - Math.round(itemRotator.y) - Math.round(rowContainer.y)) : 0
        }
    }

    Component {
        id: glowComp

        MultiEffect {
            readonly property var fxLoader: parent as Loader

            anchors.fill: parent
            source: rowContainer.overlayPaddedMaskSource
            shadowEnabled: true
            shadowColor: fxLoader ? fxLoader["fxColor"] : "#ffffff"
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
            shadowBlur: Math.min(1, Math.max(0.2, (fxLoader ? fxLoader["fxSize"] : 2) / 5))
            blurEnabled: true
            blur: Math.min(1, Math.max(0.1, (fxLoader ? fxLoader["fxSize"] : 2) / 10))
            maskEnabled: true
            maskSource: rowContainer.overlayPaddedMaskSource
            maskInverted: true
            autoPaddingEnabled: false
        }
    }

    Component {
        id: softShadowComp

        MultiEffect {
            readonly property var fxLoader: parent as Loader

            anchors.fill: parent
            source: rowContainer.overlayPaddedMaskSource
            shadowEnabled: true
            shadowColor: fxLoader ? fxLoader["fxColor"] : "#000000"
            shadowHorizontalOffset: fxLoader ? fxLoader["fxSize"] : 2
            shadowVerticalOffset: fxLoader ? fxLoader["fxSize"] : 2
            shadowBlur: Math.min(1, Math.max(0.2, (fxLoader ? fxLoader["fxSize"] : 2) / 8))
            maskEnabled: true
            maskSource: rowContainer.overlayPaddedMaskSource
            maskInverted: true
            autoPaddingEnabled: false
        }
    }

    Component {
        id: normalShadowComp

        MultiEffect {
            readonly property var fxLoader: parent as Loader

            anchors.fill: parent
            source: rowContainer.overlayPaddedMaskSource
            shadowEnabled: true
            shadowColor: fxLoader ? fxLoader["fxColor"] : "#000000"
            shadowHorizontalOffset: fxLoader ? fxLoader["fxSize"] : 2
            shadowVerticalOffset: fxLoader ? fxLoader["fxSize"] : 2
            shadowBlur: 0.1
            maskEnabled: true
            maskSource: rowContainer.overlayPaddedMaskSource
            maskInverted: true
            autoPaddingEnabled: false
        }
    }

    Component {
        id: fireComp

        DoomFireEffect {
            readonly property var fxLoader: parent as Loader

            anchors.fill: parent
            text: rowContainer.formattedText
            fontFamily: rowContainer.fontFam
            fontSize: rowContainer.rowItem.fontSize || 24
            fontWeight: rowContainer.fontW
            letterSpacing: rowContainer.rowItem.letterSpacing !== undefined ? rowContainer.rowItem.letterSpacing : 0
            horizontalAlignment: rowContainer.hAlign
            isShape: rowContainer.isShapeItem
            shapeType: (rowContainer.rowItem && rowContainer.rowItem.shapeType) ? rowContainer.rowItem.shapeType : "circle"
            fireColor: fxLoader ? fxLoader["fxColor"] : "#ff5500"
            coreColor: WidgetHelpers.isTransparentFill(rowContainer.rowItem) ? "#ffffff" : ((rowContainer.rowItem && rowContainer.rowItem.color) ? rowContainer.rowItem.color : "#ffffff")
            fireSize: fxLoader ? fxLoader["fxSize"] : 2
            fireSpeed: fxLoader ? fxLoader["fxSpeed"] : 1.0
            sidePad: fxLoader ? fxLoader["sidePad"] : 10
            topPad: fxLoader ? fxLoader["topPad"] : 36
            bottomPad: fxLoader ? fxLoader["bottomPad"] : 10
            animationRunning: rowContainer.rootVisible
        }
    }

    Component {
        id: sheenComp

        SheenEffect {
            readonly property var fxLoader: parent as Loader

            anchors.fill: parent
            sheenColor: fxLoader ? fxLoader["fxColor"] : "#ffffff"
            sheenSize: fxLoader ? fxLoader["fxSize"] : 2
            sheenSpeed: fxLoader ? fxLoader["fxSpeed"] : 1.0
            maskSource: rowContainer.overlayMaskSource
            animationRunning: rowContainer.rootVisible
        }
    }

    Component {
        id: innerShadowComp

        ShaderEffect {
            readonly property var fxLoader: parent as Loader
            readonly property Item source: rowContainer.overlayMaskSource
            readonly property color shadowColor: fxLoader ? fxLoader["fxColor"] : "#000000"
            readonly property vector2d texelSize: Qt.vector2d(width > 0 ? (1.0 / width) : 0, height > 0 ? (1.0 / height) : 0)
            readonly property real shadowSize: fxLoader ? fxLoader["fxSize"] : 2

            anchors.fill: parent
            fragmentShader: Qt.resolvedUrl("shaders/inner_shadow.frag.qsb")
        }
    }
}
