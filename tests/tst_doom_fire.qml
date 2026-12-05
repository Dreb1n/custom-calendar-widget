import QtQuick 2.15
import QtTest 1.15
import "../contents/ui/DoomFire.js" as DoomFire
import "../contents/ui" as UI

TestCase {
    name: "DoomFireTests"
    when: windowShown

    function test_palette_hue_shifting() {
        const orange = DoomFire.buildFirePalette("#ff5500");
        const blue = DoomFire.buildFirePalette("#0088ff");
        const green = DoomFire.buildFirePalette("#22c55e");
        const white = DoomFire.buildFirePalette("#ffffff");

        compare(orange.length, 37 * 4);
        // Index 0 must be transparent
        compare(orange[3], 0);
        // Index 36 must match coreColor (defaults to white, or custom text color when provided)
        compare(orange[36 * 4], 255);
        compare(orange[36 * 4 + 1], 255);
        compare(orange[36 * 4 + 2], 255);
        compare(orange[36 * 4 + 3], 255);

        const cyanCoreFire = DoomFire.buildFirePalette("#ff5500", "#38bdf8");
        compare(cyanCoreFire[36 * 4], 0x38);
        compare(cyanCoreFire[36 * 4 + 1], 0xbd);
        compare(cyanCoreFire[36 * 4 + 2], 0xf8);
        compare(cyanCoreFire[36 * 4 + 3], 255);
        verify(cyanCoreFire[14 * 4] > cyanCoreFire[14 * 4 + 2], "Orange fire mid-tone must keep orange hue even with cyan core");

        // Mid-flame index 14 hue dominance checks
        const mid = 14 * 4;
        verify(orange[mid] > orange[mid + 2], "Orange fire mid-tone must be red-dominant over blue");
        verify(blue[mid + 2] > blue[mid], "Blue fire mid-tone must be blue-dominant over red");
        verify(green[mid + 1] > green[mid] && green[mid + 1] > green[mid + 2], "Green fire mid-tone must be green-dominant");
        compare(white[mid], white[mid + 1], "Achromatic fire should have equal R/G channels");
        compare(white[mid + 1], white[mid + 2], "Achromatic fire should have equal G/B channels");
    }

    function test_top_edge_only_emitter_extraction() {
        // Synthetic 10x10 alpha buffer representing an 'O' ring at cols 2..7, rows 4..8
        // (top bar at row 4, sides at cols 2&7 rows 4..8, bottom bar at row 8)
        const w = 10, h = 10;
        const rgba = new Array(w * h * 4);
        for (let i = 0; i < rgba.length; i++) rgba[i] = 0;

        function setSolid(x, y) {
            rgba[(y * w + x) * 4 + 3] = 255;
        }
        for (let x = 2; x <= 7; x++) {
            setSolid(x, 4); // top arch
            setSolid(x, 8); // bottom arch (must NOT emit!)
        }
        for (let y = 4; y <= 8; y++) {
            setSolid(2, y);
            setSolid(7, y);
        }

        const emitters = DoomFire.extractTopEdgeEmitters(rgba, w, h, 1, 64);
        compare(emitters.length, 10);
        compare(emitters[0], -1);
        compare(emitters[1], -1);
        for (let c = 2; c <= 7; c++) {
            compare(emitters[c], 4, "Emitter for 'O' column " + c + " must be strictly at top row 4");
        }
        compare(emitters[8], -1);
    }

    function test_upward_propagation_and_no_downward_leak() {
        const cols = 12, rows = 24;
        const emitters = [-1, -1, 16, 16, 15, 15, 15, 15, 16, 16, -1, -1];
        const grid = DoomFire.createFireGrid(cols, rows);

        for (let tick = 0; tick < 30; tick++) {
            DoomFire.stepFire(grid, cols, rows, emitters, 12);
        }

        // Verify heat propagated upward above emitters
        let upperHeatCount = 0;
        for (let y = 0; y < 15; y++) {
            for (let x = 0; x < cols; x++) {
                if (grid[y * cols + x] > 0)
                    upperHeatCount++;
            }
        }
        verify(upperHeatCount > 0, "Fire must propagate upward above the top of the letters");

        // Verify symmetric horizontal spread both left and right of emitter columns (2..9)
        let leftSpread = 0;
        let rightSpread = 0;
        for (let y = 0; y < 16; y++) {
            for (let lx = 0; lx < 2; lx++) {
                if (grid[y * cols + lx] > 0) leftSpread++;
            }
            for (let rx = 10; rx < cols; rx++) {
                if (grid[y * cols + rx] > 0) rightSpread++;
            }
        }
        verify(leftSpread > 0, "Fire must spread slightly left of emitter edges");
        verify(rightSpread > 0, "Fire must spread slightly right of emitter edges");

        // Verify zero heat strictly below each column's top-of-letter emitter
        for (let x = 0; x < cols; x++) {
            if (emitters[x] >= 0) {
                for (let below = emitters[x] + 1; below < rows; below++) {
                    compare(grid[below * cols + x], 0, "Fire must NOT leak below top of letter at col " + x + " row " + below);
                }
            }
        }
    }

    Component {
        id: fireEffectComp
        UI.DoomFireEffect {
            width: 180
            height: 90
            text: "12:34"
            fontFamily: "Sans Serif"
            fontSize: 36
            fontWeight: Font.Bold
            fireColor: "#ff5500"
            fireSize: 3
            sidePad: 10
            topPad: 34
            animationRunning: false
        }
    }

    function test_doom_fire_effect_qml_component() {
        const fx = createTemporaryObject(fireEffectComp, this, {});
        verify(fx !== null, "DoomFireEffect component must instantiate");

        fx.requestPaint();
        tryVerify(function() {
            return fx.emitters !== null && fx.fireGrid !== null;
        }, 2000, "DoomFireEffect must build emitters and fireGrid on paint");

        let minEmitterRow = 999;
        let emitterCols = 0;
        for (let x = 0; x < fx.emitters.length; x++) {
            if (fx.emitters[x] >= 0) {
                emitterCols++;
                if (fx.emitters[x] < minEmitterRow)
                    minEmitterRow = fx.emitters[x];
            }
        }
        verify(emitterCols > 5, "Text '12:34' must produce multiple top-edge emitter columns");

        // Verify upward flame pixels exist above the letters in BOTH grid AND rendered Canvas pixels
        let risingHeat = 0;
        for (let y = 0; y < minEmitterRow; y++) {
            for (let x = 0; x < fx.gridCols; x++) {
                if (fx.fireGrid[y * fx.gridCols + x] > 0)
                    risingHeat++;
            }
        }
        verify(risingHeat > 0, "Live DoomFireEffect must have rising flames above letter tops");

        const ctx = fx.getContext("2d");
        const rendered = ctx.getImageData(0, 0, Math.floor(fx.width), Math.floor(fx.height));
        let renderedAbovePixels = 0;
        const emitterTopPx = minEmitterRow * fx.cellSize;
        for (let py = 0; py < emitterTopPx; py++) {
            for (let px = 0; px < rendered.width; px++) {
                if (rendered.data[(py * rendered.width + px) * 4 + 3] > 0)
                    renderedAbovePixels++;
            }
        }
        verify(renderedAbovePixels > 20, "Canvas pixels above letter tops must actually be painted, got " + renderedAbovePixels);

        // Verify hue shifting works when fireColor changes
        const orangeMid = fx.firePalette[14 * 4];
        const orangeBlue = fx.firePalette[14 * 4 + 2];
        verify(orangeMid > orangeBlue, "Default fire palette must be warm orange");

        fx.fireColor = "#0088ff";
        const blueMidR = fx.firePalette[14 * 4];
        const blueMidB = fx.firePalette[14 * 4 + 2];
        verify(blueMidB > blueMidR, "Changing fireColor to #0088ff must shift palette hue to blue");

        fx.coreColor = "#38bdf8";
        compare(fx.firePalette[36 * 4], 0x38, "Base flame core red channel must match text coreColor");
        compare(fx.firePalette[36 * 4 + 1], 0xbd, "Base flame core green channel must match text coreColor");
        compare(fx.firePalette[36 * 4 + 2], 0xf8, "Base flame core blue channel must match text coreColor");

        // Verify emitter row sits at top edge of text box (near topPad, no large upward gap)
        const minEmitterPx = minEmitterRow * fx.cellSize;
        verify(minEmitterPx >= fx.topPad && minEmitterPx <= fx.topPad + 16,
               "Top-edge emitter pixel Y (" + minEmitterPx + ") must sit directly on glyph top near topPad (" + fx.topPad + ")");

        // Verify live text update preserves existing flame grid (no full wipe/flash)
        const prevGridRef = fx.fireGrid;
        fx.text = "12:35";
        fx.requestPaint();
        compare(fx.fireGrid, prevGridRef, "Changing seconds text must preserve fireGrid buffer without wiping flames");
    }
}
