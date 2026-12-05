import QtQuick 2.15
import QtTest 1.15
import "../contents/ui/WidgetHelpers.js" as WidgetHelpers

TestCase {
    name: "WidgetHelpersTests"

    function test_row_id_assignment_and_uniqueness() {
        const rows = [
            { format: "dddd" },
            { rowId: 0, format: "H:i" },
            { rowId: "custom", format: "UTC" },
            { rowId: "custom", format: "dup" }
        ];
        WidgetHelpers.ensureRowIds(rows);
        compare(rows[0].rowId, 1, "Missing rowId should avoid existing 0");
        compare(rows[1].rowId, 0, "Existing unique rowId should stay 0");
        compare(rows[2].rowId, "custom", "First custom rowId should stay intact");
        verify(rows[3].rowId !== "custom" && rows[3].rowId !== 0 && rows[3].rowId !== 1, "Duplicate rowId must be reassigned uniquely");
    }

    function test_dbus_row_crud_operations() {
        const base = [
            { rowId: "icon", format: "☁️", color: "#ffffff" },
            { rowId: "temp", format: "15°C", color: "#38bdf8" }
        ];

        // Merge update by rowId & icon->format alias
        const merged = WidgetHelpers.mergeRowsUpdate(base, JSON.stringify([
            { rowId: "icon", icon: "☀️" },
            { rowId: "temp", format: "24°C", color: "#ef4444" }
        ]));
        compare(merged[0].format, "☀️");
        compare(merged[1].format, "24°C");
        compare(merged[1].color, "#ef4444");

        // Merge update by numeric index fallback & positional fallback
        const mergedIdx = WidgetHelpers.mergeRowsUpdate(merged, [
            { rowId: 1, color: "#10b981" }
        ]);
        compare(mergedIdx[1].color, "#10b981");

        // Add row auto-assigns unique ID
        const addRes = WidgetHelpers.addRowToList(mergedIdx, '{"format":"Wind 10mph"}');
        verify(addRes !== null);
        compare(addRes.rows.length, 3);
        verify(addRes.rowId !== undefined && addRes.rowId !== null);

        // Get row property (single prop + full JSON + missing)
        compare(WidgetHelpers.getRowPropertyFromList(addRes.rows, "temp", "format"), "24°C");
        const fullJson = JSON.parse(WidgetHelpers.getRowPropertyFromList(addRes.rows, "temp", ""));
        compare(fullJson.color, "#10b981");
        compare(WidgetHelpers.getRowPropertyFromList(addRes.rows, "nonexistent", "format"), null);

        // Remove row by ID
        const remRes = WidgetHelpers.removeRowFromList(addRes.rows, "icon");
        compare(remRes.removed, true);
        compare(remRes.rows.length, 2);
        compare(WidgetHelpers.removeRowFromList(remRes.rows, "missing").removed, false);
    }

    function test_row_normalization_and_serialization_roundtrip() {
        // Legacy text row with glow: true and offsetX/topMargin
        const legacyText = WidgetHelpers.normalizeLoadedRow({
            rowId: "clock",
            format: "HH:i",
            glow: true,
            offsetX: 12,
            topMargin: -6,
            timeZone: "Asia/Tokyo",
            locale: "ja_JP",
            clickCommand: "kcalc",
            scriptCommand: "date +%S"
        });
        compare(legacyText.effect, "glow");
        compare(legacyText.fillType, 1, "Missing fillType must default to Solid Color (1)");
        compare(legacyText.showTimeZone, true);
        compare(legacyText.showLocale, true);
        compare(legacyText.showClickCommand, true);
        compare(legacyText.showScriptCommand, true);
        compare(legacyText.showOffsets, true);
        compare(legacyText.offsetWidth, 12);
        compare(legacyText.offsetHeight, -6);

        const serializedText = WidgetHelpers.serializeRowItem(legacyText);
        compare(serializedText.timeZone, "Asia/Tokyo");
        compare(serializedText.fillType, 1);
        compare(serializedText.glow, true);

        // Clearing showTimeZone should serialize empty timeZone
        legacyText.showTimeZone = false;
        compare(WidgetHelpers.serializeRowItem(legacyText).timeZone, "");

        // Shape normalization & serialization (Fill Type None + Media Overlay)
        const shapeItem = WidgetHelpers.normalizeLoadedRow({
            rowId: "ring",
            isShape: true,
            shapeType: "hexagon",
            shapeWidth: 120,
            shapeHeight: 120,
            fillType: 0,
            overlayType: 2,
            overlayFile: "/tmp/tex.png",
            fromCenter: true
        });
        compare(shapeItem.isShape, true);
        compare(shapeItem.showOverlay, true);
        compare(shapeItem.showOffsets, true);
        compare(shapeItem.fillType, 0);

        const serializedShape = WidgetHelpers.serializeRowItem(shapeItem);
        compare(serializedShape.isShape, true);
        compare(serializedShape.shapeType, "hexagon");
        compare(serializedShape.fillType, 0);
        compare(serializedShape.overlayType, 2);
        compare(serializedShape.overlayFile, "/tmp/tex.png");
        compare(serializedShape.fromCenter, true);
    }

    function test_preset_import_and_security_audit() {
        compare(WidgetHelpers.auditImportedPreset("").errorKey, "empty");
        compare(WidgetHelpers.auditImportedPreset("{bad json").errorKey, "parse");
        compare(WidgetHelpers.auditImportedPreset("123").errorKey, "format");
        compare(WidgetHelpers.auditImportedPreset('{"rows":[]}').errorKey, "noRows");

        const preset = JSON.stringify({
            fontFamily: "Inter",
            bgType: 1,
            bgColor: "#0f172a",
            rows: [
                { format: "HH:i", clickCommand: "kcalc" },
                { isShape: true, shapeType: "circle", clickCommand: "  plasma-systemmonitor  " },
                { format: "dddd" }
            ]
        });

        const res = WidgetHelpers.auditImportedPreset(preset);
        compare(res.ok, true);
        compare(res.payload.targetRows.length, 3);
        compare(res.payload.commands.length, 2);
        compare(res.payload.commands[0].rowIndex, 1);
        compare(res.payload.commands[0].cmd, "kcalc");
        compare(res.payload.commands[1].fmt, "Shape");
        compare(res.payload.commands[1].cmd, "plasma-systemmonitor");

        WidgetHelpers.stripClickCommands(res.payload.targetRows);
        compare(res.payload.targetRows[0].clickCommand, "");
        compare(res.payload.targetRows[1].clickCommand, "");
    }

    function test_script_stdout_and_urls_and_fill_helpers() {
        compare(WidgetHelpers.processRowScriptStdout("  Package id 0:  +52.4°C  \n", "CPU: ", "!", "(\\+\\d+\\.\\d+°C)"), "CPU: +52.4°C!");
        compare(WidgetHelpers.processRowScriptStdout("uptime: 3h", "", "", "\\d+h"), "3h");
        compare(WidgetHelpers.processRowScriptStdout("raw", "P:", "", "[unclosed("), "P:raw");

        compare(WidgetHelpers.formatFileUrl("/home/user/bg.png"), "file:///home/user/bg.png");
        compare(WidgetHelpers.formatFileUrl("file:///home/user/bg.png"), "file:///home/user/bg.png");
        compare(WidgetHelpers.formatFileUrl("   "), "");

        // Fill type transparency rules (fillType 0/2 transparent, 1 and legacy undefined opaque)
        compare(WidgetHelpers.isTransparentFill({ fillType: 0 }), true);
        compare(WidgetHelpers.isTransparentFill({ fillType: 1 }), false);
        compare(WidgetHelpers.isTransparentFill({ fillType: 2 }), true);
        compare(WidgetHelpers.isTransparentFill({ color: "#ffffff" }), false);
    }

    function test_shape_svg_paths_and_rotated_bounds() {
        const shapes = ["circle", "ellipse", "oblong", "square", "rectangle", "pill", "capsule", "triangle", "pentagon", "hexagon", "heptagon", "octagon", "nonagon", "decagon"];
        for (let i = 0; i < shapes.length; i++) {
            const p = WidgetHelpers.computeShapeSvgPath(shapes[i], 101, 51, 0);
            verify(p.indexOf("M ") === 0 && p.indexOf(" Z") !== -1, "Shape " + shapes[i] + " must generate closed SVG path");
        }
        // Vertical pill branch
        const vPill = WidgetHelpers.computeShapeSvgPath("pill", 40, 120, 4);
        verify(vPill.indexOf("M ") === 0 && vPill.indexOf(" Z") !== -1);

        // Zero / negative dimensions guard
        compare(WidgetHelpers.computeShapeSvgPath("circle", 0, 100, 0), "");
        compare(WidgetHelpers.computeShapeSvgPath("square", 1, 100, 0), "");
        compare(WidgetHelpers.computeShapeSvgPath("triangle", -10, 50, 0), "");

        // Rotated bounding boxes
        const b0 = WidgetHelpers.computeRotatedBoundingSize(100, 50, 0);
        compare(b0.width, 100);
        compare(b0.height, 50);

        const b90 = WidgetHelpers.computeRotatedBoundingSize(100, 50, 90);
        compare(b90.width, 50);
        compare(b90.height, 100);

        const b45 = WidgetHelpers.computeRotatedBoundingSize(100, 100, 45);
        verify(b45.width > 140 && b45.height > 140, "45-degree rotated 100x100 box must expand to ~142px");
    }

    function test_multi_effects_backwards_compat() {
        // Legacy single effect fields
        const legacyGlow = WidgetHelpers.resolveRowEffects({
            glow: true,
            effectColor: "#00ff00",
            effectSize: 6,
            effectOpacity: 0.75
        });
        compare(legacyGlow.length, 1);
        compare(legacyGlow[0].type, "glow");
        compare(legacyGlow[0].color, "#00ff00");
        compare(legacyGlow[0].size, 6);
        compare(legacyGlow[0].opacity, 0.75);

        const legacyFire = WidgetHelpers.resolveRowEffects({
            effect: "fire",
            effectColor: "#ff2200",
            effectSize: 12,
            effectOpacity: 0.9
        });
        compare(legacyFire.length, 1);
        compare(legacyFire[0].type, "fire");
        compare(legacyFire[0].color, "#ff2200");
        compare(legacyFire[0].size, 12);
        compare(legacyFire[0].opacity, 0.9);

        // Effect color defaults
        compare(WidgetHelpers.resolveEffectColor("fire", "", "#ffffff"), "#ff5500");
        compare(WidgetHelpers.resolveEffectColor("sheen", "", "#ffffff"), "#ffffff");
        compare(WidgetHelpers.resolveEffectColor("glow", "", "#38bdf8"), "#38bdf8");
        compare(WidgetHelpers.resolveEffectColor("shadow", "", "#38bdf8"), "#000000");
        compare(WidgetHelpers.resolveEffectColor("innerShadow", "", "#38bdf8"), "#000000");
        compare(WidgetHelpers.resolveEffectColor("fire", "#00aaff", "#ffffff"), "#00aaff");
    }

    function test_multi_effects_roundtrip_and_merge() {
        const stackedInput = {
            rowId: 10,
            format: "HH:mm",
            effects: [
                { type: "stroke", color: "#111111", size: 3, opacity: 1.0 },
                { type: "fire", color: "#ff5500", size: 8, opacity: 0.85 },
                { type: "sheen", color: "#ffffff", size: 2, opacity: 0.6 },
                { type: "glow", color: "#00ffff", size: 5, opacity: 0.5 }
            ]
        };
        const norm = WidgetHelpers.normalizeLoadedRow(stackedInput);
        verify(norm.showEffect === true);
        compare(norm.effect, "stroke");
        compare(norm.effectColor, "#111111");
        compare(norm.effectSize, 3);
        compare(norm.effectOpacity, 1.0);
        verify(norm.glow === true);

        const resolved = WidgetHelpers.resolveRowEffects(norm);
        compare(resolved.length, 4);
        compare(resolved[0].type, "stroke");
        compare(resolved[1].type, "fire");
        compare(resolved[2].type, "sheen");
        compare(resolved[3].type, "glow");

        const serialized = WidgetHelpers.serializeRowItem(norm);
        compare(serialized.effects.length, 4);
        compare(serialized.effect, "stroke");
        compare(serialized.glow, true);

        // DBus mergeRowsUpdate: update via legacy effect property
        const rows = [serialized];
        const mergedLegacy = WidgetHelpers.mergeRowsUpdate(rows, [{ rowIndex: 0, effect: "shadow", effectSize: 10 }]);
        compare(mergedLegacy[0].effect, "shadow");
        compare(mergedLegacy[0].effects.length, 1);
        compare(mergedLegacy[0].effects[0].type, "shadow");
        compare(mergedLegacy[0].effects[0].size, 10);
        compare(mergedLegacy[0].glow, false);

        // DBus mergeRowsUpdate: update via effects array
        const mergedArray = WidgetHelpers.mergeRowsUpdate(mergedLegacy, [{
            rowIndex: 0,
            effects: [
                { type: "glow", color: "#ff00ff", size: 4, opacity: 0.8 },
                { type: "sheen", color: "#ffffff", size: 2, opacity: 1.0 }
            ]
        }]);
        compare(mergedArray[0].effects.length, 2);
        compare(mergedArray[0].effect, "glow");
        compare(mergedArray[0].effectColor, "#ff00ff");
        compare(mergedArray[0].glow, true);

        // Simulate ConfigRowDelegate updating effectsJson when adding a second effect
        const modelRow = {
            effect: "fire",
            effectColor: "#ff5500",
            effectSize: 6,
            effectOpacity: 1,
            effectsJson: JSON.stringify([
                { type: "fire", color: "#ff5500", size: 6, opacity: 1, speed: 2.0 },
                { type: "sheen", color: "#ffffff", size: 2, opacity: 0.8, speed: 0.5 }
            ])
        };
        const modelResolved = WidgetHelpers.resolveRowEffects(modelRow);
        compare(modelResolved.length, 2);
        compare(modelResolved[0].type, "fire");
        compare(modelResolved[0].speed, 2.0);
        compare(modelResolved[1].type, "sheen");
        compare(modelResolved[1].speed, 0.5);
    }
}
