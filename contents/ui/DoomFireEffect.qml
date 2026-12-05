pragma ComponentBehavior: Bound
import "DoomFire.js" as DoomFire
import QtQuick
import QtQuick.Window

Canvas {
    id: fireCanvas

    property string text: ""
    property string fontFamily: "Sans Serif"
    property int fontSize: 24
    property int fontWeight: Font.Normal
    property real letterSpacing: 0
    property int horizontalAlignment: Text.AlignHCenter
    property bool isShape: false
    property string shapeType: "circle"
    property color fireColor: "#ff5500"
    property color coreColor: "#ffffff"
    property int fireSize: 2
    property real fireSpeed: 1.0
    property real sidePad: 10
    property real topPad: 36
    property real bottomPad: sidePad
    property bool animationRunning: true

    // Lock backing-store resolution to logical DIPs and render synchronously in Immediate mode
    canvasSize: Qt.size(Math.max(1, Math.floor(width)), Math.max(1, Math.floor(height)))
    renderStrategy: Canvas.Immediate

    property int cellSize: 2
    property int gridCols: 0
    property int gridRows: 0
    property var fireGrid: null
    property var emitters: null
    property var firePalette: DoomFire.buildFirePalette(String(fireColor), String(coreColor))
    property var fireCssPalette: DoomFire.buildFireCssPalette(String(fireColor), String(coreColor))
    property var heatBuckets: null
    property bool needsEmitterRebuild: true

    FontMetrics {
        id: fontMetrics

        font.family: fireCanvas.fontFamily
        font.pixelSize: Math.max(1, fireCanvas.fontSize)
        font.weight: fireCanvas.fontWeight
    }

    function rebuildPalette() {
        const hex = String(fireColor);
        const cHex = String(coreColor);
        firePalette = DoomFire.buildFirePalette(hex, cHex);
        fireCssPalette = DoomFire.buildFireCssPalette(hex, cHex);
    }

    function markEmittersDirty(immediate) {
        needsEmitterRebuild = true;
        if ((immediate || !animationRunning || !visible) && width >= 4 && height >= 4)
            requestPaint();
    }

    function drawEmitterMask(ctx, w, h) {
        ctx.clearRect(0, 0, w, h);
        ctx.fillStyle = "#ffffff";

        const boxX = sidePad;
        const boxY = topPad;
        const boxW = Math.max(1, w - (sidePad * 2));
        const boxH = Math.max(1, h - topPad - bottomPad);

        if (isShape) {
            const st = shapeType || "circle";
            const cx = boxX + boxW / 2;
            const cy = boxY + boxH / 2;
            ctx.beginPath();
            if (st === "circle" || st === "ellipse" || st === "oblong") {
                ctx.ellipse(boxX, boxY, boxW, boxH);
            } else if (st === "square" || st === "rectangle" || st === "pill" || st === "capsule") {
                ctx.rect(boxX, boxY, boxW, boxH);
            } else {
                const sidesMap = { "triangle": 3, "pentagon": 5, "hexagon": 6, "heptagon": 7, "octagon": 8, "nonagon": 9, "decagon": 10 };
                const sides = sidesMap[st] || 3;
                const rx = boxW / 2;
                const ry = boxH / 2;
                for (let i = 0; i < sides; i++) {
                    const ang = i * (2 * Math.PI / sides) - Math.PI / 2;
                    const px = cx + rx * Math.cos(ang);
                    const py = cy + ry * Math.sin(ang);
                    if (i === 0) ctx.moveTo(px, py);
                    else ctx.lineTo(px, py);
                }
                ctx.closePath();
            }
            ctx.fill();
            return;
        }

        if (!text || text.length === 0)
            return;

        let weightStr = "normal";
        if (fontWeight >= Font.Black) weightStr = "900";
        else if (fontWeight >= Font.Bold) weightStr = "bold";
        else if (fontWeight >= Font.DemiBold) weightStr = "600";
        else if (fontWeight <= Font.Light) weightStr = "300";

        const normFam = DoomFire.normalizeCanvasFontFamily(fontFamily);
        const quotedFam = normFam.indexOf(" ") !== -1 ? ('"' + normFam + '"') : normFam;
        ctx.font = weightStr + " " + Math.max(1, fontSize) + "px " + quotedFam;

        // Match QtQuick Text.AlignVCenter alphabetic baseline (+1px overlap tucked behind glyph top)
        ctx.textBaseline = "alphabetic";
        const baselineY = boxY + (boxH - fontMetrics.height) / 2 + fontMetrics.ascent + 1;

        if (Math.abs(letterSpacing) < 0.01) {
            if (horizontalAlignment === Text.AlignLeft) {
                ctx.textAlign = "left";
                ctx.fillText(text, boxX, baselineY);
            } else if (horizontalAlignment === Text.AlignRight) {
                ctx.textAlign = "right";
                ctx.fillText(text, boxX + boxW, baselineY);
            } else {
                ctx.textAlign = "center";
                ctx.fillText(text, boxX + boxW / 2, baselineY);
            }
        } else {
            let totalW = 0;
            const charWidths = [];
            for (let c = 0; c < text.length; c++) {
                const cw = ctx.measureText(text[c]).width;
                charWidths.push(cw);
                totalW += cw;
                if (c < text.length - 1)
                    totalW += letterSpacing;
            }
            let curX = boxX;
            if (horizontalAlignment === Text.AlignRight)
                curX = boxX + boxW - totalW;
            else if (horizontalAlignment !== Text.AlignLeft)
                curX = boxX + (boxW - totalW) / 2;

            ctx.textAlign = "left";
            for (let j = 0; j < text.length; j++) {
                ctx.fillText(text[j], curX, baselineY);
                curX += charWidths[j] + letterSpacing;
            }
        }
    }

    function stepSimulation() {
        const flameRows = Math.max(12, Math.round((16 + fireSize * 6) / cellSize));
        DoomFire.stepFire(fireGrid, gridCols, gridRows, emitters, flameRows);
    }

    function paintFireGrid(ctx, w, h, step) {
        ctx.clearRect(0, 0, w, h);

        if (!heatBuckets) {
            heatBuckets = new Array(37);
            for (let b = 0; b < 37; b++)
                heatBuckets[b] = [];
        } else {
            for (let c = 1; c < 37; c++)
                heatBuckets[c].length = 0;
        }

        for (let cy = 0; cy < gridRows; cy++) {
            const rowBase = cy * gridCols;
            for (let cx = 0; cx < gridCols; cx++) {
                let heat = Math.round(fireGrid[rowBase + cx]);
                if (heat > 0) {
                    if (heat > 36)
                        heat = 36;
                    heatBuckets[heat].push(cx, cy);
                }
            }
        }

        for (let level = 1; level < 37; level++) {
            const coords = heatBuckets[level];
            if (coords.length === 0)
                continue;

            ctx.fillStyle = fireCssPalette[level];
            ctx.beginPath();
            for (let k = 0; k < coords.length; k += 2) {
                ctx.rect(coords[k] * step, coords[k + 1] * step, step, step);
            }
            ctx.fill();
        }
    }

    onFireColorChanged: rebuildPalette()
    onCoreColorChanged: rebuildPalette()
    onTextChanged: markEmittersDirty(false)
    onFontFamilyChanged: markEmittersDirty(true)
    onFontSizeChanged: markEmittersDirty(true)
    onFontWeightChanged: markEmittersDirty(true)
    onLetterSpacingChanged: markEmittersDirty(true)
    onHorizontalAlignmentChanged: markEmittersDirty(true)
    onIsShapeChanged: markEmittersDirty(true)
    onShapeTypeChanged: markEmittersDirty(true)
    onWidthChanged: markEmittersDirty(true)
    onHeightChanged: markEmittersDirty(true)
    onSidePadChanged: markEmittersDirty(false)
    onTopPadChanged: markEmittersDirty(true)
    onBottomPadChanged: markEmittersDirty(true)

    onPaint: {
        const w = Math.floor(width);
        const h = Math.floor(height);
        if (w < 4 || h < 4)
            return;

        const ctx = getContext("2d");
        if (!ctx)
            return;

        const dpr = (typeof Screen !== "undefined" && Screen.devicePixelRatio > 0) ? Screen.devicePixelRatio : 1;
        ctx.save();
        ctx.scale(1 / dpr, 1 / dpr);

        const step = Math.max(1, cellSize);
        const newCols = Math.floor(w / step);
        const newRows = Math.floor(h / step);

        if (newCols <= 0 || newRows <= 1) {
            ctx.restore();
            return;
        }

        const hadGrid = (fireGrid !== null && gridCols > 0 && gridRows > 0);
        if (newCols !== gridCols || newRows !== gridRows || !fireGrid) {
            const newGrid = DoomFire.createFireGrid(newCols, newRows);
            if (hadGrid) {
                const copyCols = Math.min(gridCols, newCols);
                const copyRows = Math.min(gridRows, newRows);
                const oldXOff = Math.floor((gridCols - copyCols) / 2);
                const newXOff = Math.floor((newCols - copyCols) / 2);
                const oldYOff = gridRows - copyRows;
                const newYOff = newRows - copyRows;
                for (let ry = 0; ry < copyRows; ry++) {
                    for (let rx = 0; rx < copyCols; rx++) {
                        newGrid[(newYOff + ry) * newCols + (newXOff + rx)] = fireGrid[(oldYOff + ry) * gridCols + (oldXOff + rx)];
                    }
                }
            }
            gridCols = newCols;
            gridRows = newRows;
            fireGrid = newGrid;
            needsEmitterRebuild = true;
        }

        if (needsEmitterRebuild || !emitters) {
            drawEmitterMask(ctx, w, h);
            const maskData = ctx.getImageData(0, 0, w, h);
            emitters = DoomFire.extractTopEdgeEmitters(maskData.data, w, h, step, 64);
            needsEmitterRebuild = false;

            // Only pre-warm on initial creation so live text updates never surge or flash
            if (!hadGrid) {
                for (let s = 0; s < 16; s++) {
                    stepSimulation();
                }
            }
        }

        stepSimulation();
        paintFireGrid(ctx, w, h, step);
        ctx.restore();
    }

    Timer {
        id: fireTickTimer

        interval: Math.max(16, Math.round(45 / Math.max(0.1, Math.min(5.0, fireCanvas.fireSpeed))))
        repeat: true
        running: fireCanvas.animationRunning && fireCanvas.visible && (fireCanvas.isShape || fireCanvas.text.length > 0)
        onTriggered: {
            if (fireCanvas.width >= 4 && fireCanvas.height >= 4)
                fireCanvas.requestPaint();
        }
    }
}
