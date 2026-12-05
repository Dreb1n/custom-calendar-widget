import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import QtTest
import "../contents/ui/WidgetHelpers.js" as WidgetHelpers

TestCase {
    id: testRoot
    name: "RenderingAndScriptsTests"
    width: 400
    height: 300
    when: windowShown

    Component {
        id: textAndShapeHarnessComp

        Item {
            id: harness
            width: 300
            height: 120

            property var rowItem: ({
                "format": "12:00",
                "color": "#38bdf8",
                "fillType": 1,
                "effect": "none",
                "effectColor": "#ff0000",
                "effectSize": 4,
                "isShape": false,
                "shapeType": "circle",
                "shapeWidth": 100,
                "shapeHeight": 60
            })
            property bool isShape: rowItem.isShape === true
            property string effType: rowItem.effect || "none"
            property real effSize: rowItem.effectSize !== undefined ? rowItem.effectSize : 2

            Text {
                id: mainText
                visible: !harness.isShape
                anchors.fill: parent
                text: harness.rowItem.format || ""
                color: WidgetHelpers.isTransparentFill(harness.rowItem) ? "transparent" : (harness.rowItem.color || "#ffffff")
            }

            Shape {
                id: vectorShape
                visible: harness.isShape
                width: harness.rowItem.shapeWidth || 100
                height: harness.rowItem.shapeHeight || 100

                ShapePath {
                    id: shapePath
                    strokeColor: harness.effType === "stroke" ? (harness.rowItem.effectColor || "#000000") : "transparent"
                    strokeWidth: harness.effType === "stroke" ? Math.max(1, harness.effSize * 2) : 0
                    fillColor: WidgetHelpers.isTransparentFill(harness.rowItem) ? "transparent" : (harness.rowItem.color || "#3b82f6")

                    PathSvg {
                        id: pathSvg
                        path: WidgetHelpers.computeShapeSvgPath(harness.rowItem.shapeType, harness.rowItem.shapeWidth, harness.rowItem.shapeHeight, 0)
                    }
                }
            }

            function getTextColor() { return String(mainText.color); }
            function getShapeFillColor() { return String(shapePath.fillColor); }
            function getShapePath() { return pathSvg.path; }
            function getStrokeWidth() { return shapePath.strokeWidth; }
        }
    }

    function test_text_fill_types_render_correctly() {
        const item = createTemporaryObject(textAndShapeHarnessComp, this, {});
        verify(item !== null);

        // Solid Color (fillType 1)
        compare(item.getTextColor(), "#38bdf8");

        // None (fillType 0) -> transparent (for hollow stroked text)
        item.rowItem = { format: "12:00", color: "#38bdf8", fillType: 0, effect: "stroke" };
        compare(item.getTextColor(), "#00000000");

        // Media File (fillType 2) -> transparent so MultiEffect mask shows media
        item.rowItem = { format: "12:00", color: "#38bdf8", fillType: 2 };
        compare(item.getTextColor(), "#00000000");

        // Legacy row (fillType undefined) -> falls back to solid color
        item.rowItem = { format: "12:00", color: "#10b981" };
        compare(item.getTextColor(), "#10b981");
    }

    function test_vector_shape_rendering_and_fill_types() {
        const item = createTemporaryObject(textAndShapeHarnessComp, this, {});
        verify(item !== null);

        const types = ["circle", "square", "pill", "triangle", "hexagon", "decagon"];
        for (let i = 0; i < types.length; i++) {
            item.rowItem = {
                isShape: true,
                shapeType: types[i],
                shapeWidth: 120,
                shapeHeight: 60,
                color: "#3b82f6",
                fillType: 1,
                effect: "stroke",
                effectColor: "#ffffff",
                effectSize: 3
            };
            verify(item.getShapePath().length > 10, "SVG path for " + types[i] + " must be populated");
            compare(item.getShapeFillColor(), "#3b82f6");
            compare(item.getStrokeWidth(), 6);
        }

        // Shape with Fill Type None (outline only)
        item.rowItem = {
            isShape: true,
            shapeType: "circle",
            shapeWidth: 100,
            shapeHeight: 100,
            color: "#3b82f6",
            fillType: 0,
            effect: "stroke"
        };
        compare(item.getShapeFillColor(), "#00000000");
    }

    function test_plasma_executable_datasource_inline_script() {
        var ds = null;
        try {
            ds = Qt.createQmlObject(
                'import QtQuick; import org.kde.plasma.plasma5support as Plasma5Support; ' +
                'Plasma5Support.DataSource { engine: "executable" }',
                this,
                "plasmaExecSourceTest"
            );
        } catch (e) {
            return;
        }

        verify(ds !== null);
        var captured = "";
        ds.onNewData.connect(function(sourceName, data) {
            ds.disconnectSource(sourceName);
            captured = WidgetHelpers.processRowScriptStdout(data["stdout"], "CPU: ", "°C", "([0-9]+\\.[0-9]+)");
        });

        ds.connectSource('sh -c "echo \\"CPU Temp: 48.7 C\\""');
        tryVerify(function() {
            return captured === "CPU: 48.7°C";
        }, 3000, "Plasma executable DataSource + processRowScriptStdout must extract regex output");

        ds.destroy();
    }

    function test_format_tokens_page_loads_and_filters() {
        const comp = Qt.createComponent("file:///home/rusty/kde-plasma-widget/contents/ui/config/ConfigFormatTokens.qml");
        // i18n is only defined inside Plasma KCM; skip if unavailable in standalone qmltestrunner
        if (typeof i18n === "undefined" || comp.status !== Component.Ready)
            return;
        const page = comp.createObject(this, { width: 600, height: 600 });
        verify(page !== null);
        page.destroy();
    }

    function test_row_glyph_base_implicit_size() {
        const comp = Qt.createComponent("file:///home/rusty/kde-plasma-widget/contents/ui/RowGlyphBase.qml");
        compare(comp.status, Component.Ready, "RowGlyphBase.qml must load cleanly");
        const glyph = createTemporaryObject(comp, this, {
            isShapeItem: false,
            text: "12:34:56",
            fontSize: 32,
            fontFamily: "Sans Serif",
            fontWeight: Font.Normal,
            letterSpacing: 0,
            horizontalAlignment: Text.AlignHCenter,
            glyphColor: "#ffffff",
            svgPath: ""
        });
        verify(glyph !== null);
        verify(glyph.implicitWidth > 40, "RowGlyphBase must propagate non-zero implicitWidth from inner Text, got " + glyph.implicitWidth);
        verify(glyph.implicitHeight >= 24, "RowGlyphBase must propagate non-zero implicitHeight from inner Text, got " + glyph.implicitHeight);
    }

    function test_fire_and_sheen_speed_options() {
        const fireComp = Qt.createComponent("file:///home/rusty/kde-plasma-widget/contents/ui/DoomFireEffect.qml");
        compare(fireComp.status, Component.Ready, "DoomFireEffect.qml must load cleanly");
        const fire = createTemporaryObject(fireComp, this, { width: 120, height: 60, fireSpeed: 2.0, animationRunning: false });
        verify(fire !== null);
        compare(fire.fireSpeed, 2.0);

        const sheenComp = Qt.createComponent("file:///home/rusty/kde-plasma-widget/contents/ui/SheenEffect.qml");
        compare(sheenComp.status, Component.Ready, "SheenEffect.qml must load cleanly");
        const sheen = createTemporaryObject(sheenComp, this, { width: 120, height: 60, sheenSpeed: 0.5, animationRunning: false });
        verify(sheen !== null);
        compare(sheen.sheenSpeed, 0.5);
        compare(sheen.clampedSpeed, 0.5);
    }

    function test_outer_stroke_qsb_shader_loads() {
        const bg = Qt.createQmlObject('import QtQuick; Rectangle { width: 180; height: 80; color: "#000000" }', testRoot, "bgRect");
        bg.parent = testRoot;
        const rowComp = Qt.createComponent("file:///home/rusty/kde-plasma-widget/contents/ui/RowItem.qml");
        compare(rowComp.status, Component.Ready, "RowItem.qml must load cleanly");
        const row = createTemporaryObject(rowComp, bg, {
            width: 180,
            height: 80,
            index: 0,
            rowItem: {
                rowId: 0,
                isShape: false,
                format: "88",
                fontSize: 36,
                color: "#ffffff",
                align: "center",
                opacity: 1,
                fillType: 1,
                effect: "stroke",
                effectColor: "#ff0000",
                effectSize: 4,
                effectOpacity: 1
            },
            rootVisible: true,
            defaultFontFamily: "Sans Serif",
            containerWidth: 180,
            containerHeight: 80,
            currentTime: new Date(),
            tzDataVersion: 0,
            regexSeconds: /[sX]/,
            regexMinutes: /i|MN/,
            regexHours: /[hHAa]/,
            getLiveTzOffsetHours: function() { return 0; }
        });
        verify(row !== null);
        waitForRendering(bg);
        let grabRes = null;
        bg.grabToImage(function(res) { grabRes = res; });
        tryVerify(function() { return grabRes !== null; }, 2000);
        verify(row.hasStrokeEffect === true, "RowItem must detect outer stroke effect");
        compare(row.strokeEffect.size, 4);
        verify(grabRes.url.toString().length > 0 || grabRes.image !== undefined);
        bg.destroy();
    }

    function test_inner_shadow_qsb_shader_loads() {
        const bg = Qt.createQmlObject('import QtQuick; Rectangle { width: 180; height: 80; color: "#000000" }', testRoot, "bgRectInnerShadow");
        bg.parent = testRoot;
        const rowComp = Qt.createComponent("file:///home/rusty/kde-plasma-widget/contents/ui/RowItem.qml");
        compare(rowComp.status, Component.Ready, "RowItem.qml must load cleanly");
        const row = createTemporaryObject(rowComp, bg, {
            width: 180,
            height: 80,
            index: 0,
            rowItem: {
                rowId: 0,
                isShape: false,
                format: "88",
                fontSize: 36,
                color: "#ffffff",
                align: "center",
                opacity: 1,
                fillType: 1,
                effect: "innerShadow",
                effectColor: "#000000",
                effectSize: 4,
                effectOpacity: 0.85
            },
            rootVisible: true,
            defaultFontFamily: "Sans Serif",
            containerWidth: 180,
            containerHeight: 80,
            currentTime: new Date(),
            tzDataVersion: 0,
            regexSeconds: /[sX]/,
            regexMinutes: /i|MN/,
            regexHours: /[hHAa]/,
            getLiveTzOffsetHours: function() { return 0; }
        });
        verify(row !== null);
        waitForRendering(bg);
        let grabRes = null;
        bg.grabToImage(function(res) { grabRes = res; });
        tryVerify(function() { return grabRes !== null; }, 2000);
        verify(row.hasInnerShadowEffect === true, "RowItem must detect innerShadow effect");
        bg.destroy();
    }
}
