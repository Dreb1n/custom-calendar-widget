.pragma library

// Canonical DOOM 37-level RGB palette (0 = transparent/black, 36 = white-hot core)
const DOOM_RGB = [
  [0x07, 0x07, 0x07], [0x1f, 0x07, 0x07], [0x2f, 0x0f, 0x07], [0x47, 0x0f, 0x07],
  [0x57, 0x17, 0x07], [0x67, 0x1f, 0x07], [0x77, 0x1f, 0x07], [0x8f, 0x27, 0x07],
  [0x9f, 0x2f, 0x07], [0xaf, 0x3f, 0x07], [0xbf, 0x47, 0x07], [0xc7, 0x47, 0x07],
  [0xdf, 0x4f, 0x07], [0xdf, 0x57, 0x07], [0xdf, 0x57, 0x07], [0xd7, 0x5f, 0x07],
  [0xd7, 0x5f, 0x07], [0xd7, 0x67, 0x0f], [0xcf, 0x6f, 0x0f], [0xcf, 0x77, 0x0f],
  [0xcf, 0x7f, 0x0f], [0xcf, 0x87, 0x17], [0xc7, 0x87, 0x17], [0xc7, 0x8f, 0x17],
  [0xc7, 0x97, 0x1f], [0xbf, 0x9f, 0x1f], [0xbf, 0x9f, 0x1f], [0xbf, 0xa7, 0x27],
  [0xbf, 0xa7, 0x27], [0xbf, 0xaf, 0x2f], [0xb7, 0xaf, 0x2f], [0xb7, 0xb7, 0x2f],
  [0xb7, 0xb7, 0x37], [0xcf, 0xcf, 0x6f], [0xdf, 0xdf, 0x9f], [0xef, 0xef, 0xc7],
  [0xff, 0xff, 0xff]
];

function rgbToHsl(r, g, b) {
  r /= 255;
  g /= 255;
  b /= 255;
  var max = Math.max(r, g, b);
  var min = Math.min(r, g, b);
  var h = 0;
  var s = 0;
  var l = (max + min) / 2;

  if (max !== min) {
    var d = max - min;
    s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
    switch (max) {
      case r: h = (g - b) / d + (g < b ? 6 : 0); break;
      case g: h = (b - r) / d + 2; break;
      case b: h = (r - g) / d + 4; break;
    }
    h /= 6;
  }
  return [h, s, l];
}

function hueToRgb(p, q, t) {
  if (t < 0) t += 1;
  if (t > 1) t -= 1;
  if (t < 1 / 6) return p + (q - p) * 6 * t;
  if (t < 1 / 2) return q;
  if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
  return p;
}

function hslToRgb(h, s, l) {
  h = ((h % 1) + 1) % 1;
  var r, g, b;
  if (s <= 0) {
    r = g = b = l;
  } else {
    var q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    var p = 2 * l - q;
    r = hueToRgb(p, q, h + 1 / 3);
    g = hueToRgb(p, q, h);
    b = hueToRgb(p, q, h - 1 / 3);
  }
  return [Math.round(r * 255), Math.round(g * 255), Math.round(b * 255)];
}

function parseHexColor(colorStr, fallbackRgb) {
  var fb = fallbackRgb || [255, 85, 0];
  if (!colorStr || typeof colorStr !== "string")
    return fb;
  var hex = colorStr.trim();
  if (hex[0] === "#")
    hex = hex.substring(1);
  if (hex.length === 8)
    hex = hex.substring(2); // strip #AARRGGBB alpha prefix
  if (hex.length === 3)
    hex = hex[0] + hex[0] + hex[1] + hex[1] + hex[2] + hex[2];
  if (hex.length !== 6)
    return fb;
  var r = parseInt(hex.substring(0, 2), 16);
  var g = parseInt(hex.substring(2, 4), 16);
  var b = parseInt(hex.substring(4, 6), 16);
  if (isNaN(r) || isNaN(g) || isNaN(b))
    return fb;
  return [r, g, b];
}

// Precompute canonical DOOM HSL stops once
const DOOM_HSL = (function() {
  var arr = [];
  for (var i = 0; i < DOOM_RGB.length; i++) {
    arr.push(rgbToHsl(DOOM_RGB[i][0], DOOM_RGB[i][1], DOOM_RGB[i][2]));
  }
  return arr;
})();

// Canonical mid-flame DOOM orange hue (~18 deg -> 0.05)
const BASE_FIRE_HUE = DOOM_HSL[14][0];

// Build a 37 * 4 RGBA flat palette array shifted to the hue of baseColorHex,
// blending the base/core (index 36) into coreColorHex (text color).
function buildFirePalette(baseColorHex, coreColorHex) {
  var rgb = parseHexColor(baseColorHex, [255, 85, 0]);
  var coreRgb = parseHexColor(coreColorHex, [255, 255, 255]);
  var targetHsl = rgbToHsl(rgb[0], rgb[1], rgb[2]);
  var targetHue = targetHsl[0];
  var targetSat = targetHsl[1];
  var hueDelta = targetHue - BASE_FIRE_HUE;
  var isAchromatic = targetSat < 0.06;

  var palette = new Array(37 * 4);
  for (var i = 0; i < 37; i++) {
    var base = DOOM_HSL[i];
    var shiftedRgb;
    if (i === 0) {
      palette[0] = 0;
      palette[1] = 0;
      palette[2] = 0;
      palette[3] = 0;
      continue;
    }
    if (isAchromatic) {
      var v = Math.round(base[2] * 255);
      shiftedRgb = [v, v, v];
    } else {
      var h = base[0] + hueDelta;
      var s = base[1] * Math.max(0.45, targetSat);
      var l = base[2];
      shiftedRgb = hslToRgb(h, s, l);
    }

    // Smoothly blend the hot base/core (28..36) into the letter/core color
    if (i >= 28) {
      var t = (i - 28) / 8;
      shiftedRgb = [
        Math.round(shiftedRgb[0] + (coreRgb[0] - shiftedRgb[0]) * t),
        Math.round(shiftedRgb[1] + (coreRgb[1] - shiftedRgb[1]) * t),
        Math.round(shiftedRgb[2] + (coreRgb[2] - shiftedRgb[2]) * t)
      ];
    }

    var alpha = i < 12 ? Math.round((i / 12) * 245) : 255;
    var idx = i * 4;
    palette[idx] = shiftedRgb[0];
    palette[idx + 1] = shiftedRgb[1];
    palette[idx + 2] = shiftedRgb[2];
    palette[idx + 3] = alpha;
  }
  return palette;
}

function buildFireCssPalette(baseColorHex, coreColorHex) {
  var rgba = buildFirePalette(baseColorHex, coreColorHex);
  var css = new Array(37);
  css[0] = "transparent";
  for (var i = 1; i < 37; i++) {
    var idx = i * 4;
    var a = Math.round((rgba[idx + 3] / 255) * 1000) / 1000;
    css[i] = "rgba(" + rgba[idx] + "," + rgba[idx + 1] + "," + rgba[idx + 2] + "," + a + ")";
  }
  return css;
}

// Scan RGBA image data (width x height) and return an array of length cols
// containing the topmost solid grid row y per column (-1 if column has no glyph pixels).
function extractTopEdgeEmitters(rgbaData, imgWidth, imgHeight, cellSize, alphaThreshold) {
  var step = Math.max(1, cellSize || 2);
  var thresh = alphaThreshold !== undefined ? alphaThreshold : 64;
  var cols = Math.floor(imgWidth / step);
  var rows = Math.floor(imgHeight / step);
  var emitters = new Array(cols);

  for (var cx = 0; cx < cols; cx++) {
    emitters[cx] = -1;
    var pxStart = cx * step;
    var pxEnd = Math.min(imgWidth, pxStart + step);

    for (var cy = 0; cy < rows; cy++) {
      var pyStart = cy * step;
      var pyEnd = Math.min(imgHeight, pyStart + step);
      var hit = false;

      for (var py = pyStart; py < pyEnd && !hit; py++) {
        var rowBase = py * imgWidth * 4;
        for (var px = pxStart; px < pxEnd; px++) {
          if (rgbaData[rowBase + px * 4 + 3] > thresh) {
            hit = true;
            break;
          }
        }
      }

      if (hit) {
        emitters[cx] = cy;
        break;
      }
    }
  }
  return emitters;
}

function createFireGrid(cols, rows) {
  var len = Math.max(0, cols * rows);
  var grid = new Array(len);
  for (var i = 0; i < len; i++) {
    grid[i] = 0;
  }
  return grid;
}

// Advance one DOOM-style cellular automaton tick upward from top-of-letter emitters
function stepFire(grid, cols, rows, emitters, flameRows, randFn) {
  if (!grid || cols <= 0 || rows <= 1 || !emitters)
    return grid;

  var rng = randFn || Math.random;
  var targetRows = Math.max(4, flameRows || 16);
  var avgDecay = 36 / targetRows;

  // 1. Seed top-edge letter pixels with full fire heat (34..36)
  for (var x = 0; x < cols; x++) {
    var ey = emitters[x];
    if (ey >= 0 && ey < rows) {
      grid[ey * cols + x] = 36 - Math.floor(rng() * 3);
      // Clear cells strictly below the top surface of the letter so fire never leaks downward
      for (var below = ey + 1; below < rows; below++) {
        grid[below * cols + x] = 0;
      }
    }
  }

  // 2. Propagate heat upward (y from 1..rows-1 -> dstY = y - 1)
  for (var y = 1; y < rows; y++) {
    var rowOff = y * cols;
    var upOff = (y - 1) * cols;

    // Cool destination row smoothly (preserving anchored emitters) so sideways drift doesn't punch 0-holes or wipe rightward drift
    for (var cx = 0; cx < cols; cx++) {
      if (emitters[cx] !== y - 1) {
        var cooled = grid[upOff + cx] - (avgDecay * 1.8);
        grid[upOff + cx] = cooled > 0 ? cooled : 0;
      }
    }

    for (var col = 0; col < cols; col++) {
      var heat = grid[rowOff + col];
      if (heat <= 0)
        continue;

      var r = rng();
      var drift = Math.floor(r * 3) - 1; // -1, 0, +1 (symmetric left/right expansion)
      var dstX = col + drift;
      if (dstX < 0) dstX = 0;
      else if (dstX >= cols) dstX = cols - 1;

      // Do not overwrite inside/below a neighboring letter's top edge
      if (emitters[dstX] >= 0 && (y - 1) > emitters[dstX])
        continue;

      var decay = rng() * (avgDecay * 1.9);
      var nextHeat = heat - decay;
      if (nextHeat < 0) nextHeat = 0;
      else if (nextHeat > 36) nextHeat = 36;
      if (nextHeat > grid[upOff + dstX])
        grid[upOff + dstX] = nextHeat;
    }
  }

  // Re-anchor emitters so base rim remains hot
  for (var ex = 0; ex < cols; ex++) {
    var eRow = emitters[ex];
    if (eRow >= 0 && eRow < rows) {
      grid[eRow * cols + ex] = 36 - Math.floor(rng() * 2);
    }
  }

  return grid;
}

function renderFireToRgba(grid, cols, rows, cellSize, palette, rgbaOut, imgWidth, imgHeight) {
  var step = Math.max(1, cellSize || 2);
  for (var cy = 0; cy < rows; cy++) {
    var pyStart = cy * step;
    var pyEnd = Math.min(imgHeight, pyStart + step);
    var gridRow = cy * cols;
    for (var cx = 0; cx < cols; cx++) {
      var heat = Math.round(grid[gridRow + cx]);
      if (heat < 0) heat = 0;
      else if (heat > 36) heat = 36;
      var pIdx = heat * 4;
      var r = palette[pIdx];
      var g = palette[pIdx + 1];
      var b = palette[pIdx + 2];
      var a = palette[pIdx + 3];

      var pxStart = cx * step;
      var pxEnd = Math.min(imgWidth, pxStart + step);
      for (var py = pyStart; py < pyEnd; py++) {
        var rowBase = py * imgWidth * 4;
        for (var px = pxStart; px < pxEnd; px++) {
          var outIdx = rowBase + px * 4;
          rgbaOut[outIdx] = r;
          rgbaOut[outIdx + 1] = g;
          rgbaOut[outIdx + 2] = b;
          rgbaOut[outIdx + 3] = a;
        }
      }
    }
  }
}

function normalizeCanvasFontFamily(family) {
  if (!family || typeof family !== "string")
    return "sans-serif";
  var clean = family.trim();
  if (clean === "" || clean.toLowerCase() === "sans serif")
    return "sans-serif";
  if (clean.toLowerCase() === "serif")
    return "serif";
  if (clean.toLowerCase() === "monospace")
    return "monospace";
  return clean;
}
