.pragma library

const SHAPE_SIDES_LOOKUP = {
  "triangle": 3,
  "pentagon": 5,
  "hexagon": 6,
  "heptagon": 7,
  "octagon": 8,
  "nonagon": 9,
  "decagon": 10
};

function getDefaultRows() {
  return [{
    "format": "dddd",
    "align": "center",
    "fontSize": 18,
    "color": "#ffffff",
    "fillType": 1,
    "fillFile": "",
    "effectColor": "",
    "weight": "400",
    "effect": "none",
    "opacity": 1,
    "timeZone": ""
  }, {
    "format": "do [of] mmm yyy",
    "align": "center",
    "fontSize": 28,
    "color": "#ffffff",
    "fillType": 1,
    "fillFile": "",
    "effectColor": "",
    "weight": "400",
    "effect": "none",
    "opacity": 1,
    "timeZone": ""
  }, {
    "format": "H:i",
    "align": "center",
    "fontSize": 48,
    "color": "#ffffff",
    "fillType": 1,
    "fillFile": "",
    "weight": "600",
    "effect": "none",
    "opacity": 1,
    "timeZone": ""
  }];
}

function toPlainEffectsList(rawEffects) {
  var list = [];
  if (!rawEffects)
    return list;
  var len = (rawEffects.length !== undefined) ? rawEffects.length : (rawEffects.count !== undefined ? rawEffects.count : 0);
  for (var i = 0; i < len; i++) {
    var entry = (rawEffects.get !== undefined) ? rawEffects.get(i) : rawEffects[i];
    if (!entry || typeof entry !== "object")
      continue;
    var t = entry.type ? String(entry.type) : "none";
    if (t === "" || t === "none")
      continue;
    list.push({
      "type": t,
      "color": entry.color !== undefined ? String(entry.color) : "",
      "size": entry.size !== undefined ? Number(entry.size) : 2,
      "opacity": entry.opacity !== undefined ? Number(entry.opacity) : 1,
      "speed": (entry.speed !== undefined && !isNaN(entry.speed)) ? Number(entry.speed) : 1.0
    });
  }
  return list;
}

function resolveRowEffects(rowItem) {
  if (!rowItem || typeof rowItem !== "object")
    return [];
  if (rowItem.effectsJson !== undefined && rowItem.effectsJson !== null && String(rowItem.effectsJson) !== "") {
    try {
      var parsedEffects = toPlainEffectsList(JSON.parse(String(rowItem.effectsJson)));
      if (parsedEffects.length > 0 || ((!rowItem.effect || rowItem.effect === "none") && !rowItem.glow))
        return parsedEffects;
    } catch (e) {}
  }
  if (rowItem.effects !== undefined && rowItem.effects !== null) {
    var explicitList = toPlainEffectsList(rowItem.effects);
    if (explicitList.length > 0 || (Array.isArray(rowItem.effects) && rowItem.effects.length === 0 && (!rowItem.effect || rowItem.effect === "none") && !rowItem.glow))
      return explicitList;
  }
  var legacyEff = rowItem.effect || (rowItem.glow ? "glow" : "none");
  if (!legacyEff || legacyEff === "none")
    return [];
  return [{
    "type": String(legacyEff),
    "color": rowItem.effectColor !== undefined ? String(rowItem.effectColor) : "",
    "size": rowItem.effectSize !== undefined ? Number(rowItem.effectSize) : 2,
    "opacity": rowItem.effectOpacity !== undefined ? Number(rowItem.effectOpacity) : 1,
    "speed": (rowItem.effectSpeed !== undefined && !isNaN(rowItem.effectSpeed)) ? Number(rowItem.effectSpeed) : 1.0
  }];
}

function resolveEffectColor(effType, customColor, rowTextColor) {
  if (customColor && String(customColor).length > 0)
    return String(customColor);
  if (effType === "glow")
    return rowTextColor || "#ffffff";
  if (effType === "fire")
    return "#ff5500";
  if (effType === "sheen")
    return "#ffffff";
  return "#000000";
}

function formatFileUrl(filePath) {
  if (!filePath)
    return "";
  var file = String(filePath).trim();
  if (file === "")
    return "";
  if (file.indexOf(":/") === -1 && file.indexOf("/") === 0)
    return "file://" + file;
  return file;
}

function computeEffectiveFillType(rowItem) {
  if (!rowItem)
    return 0;
  return rowItem.fillType !== undefined ? parseInt(rowItem.fillType, 10) : 0;
}

function isTransparentFill(rowItem) {
  var ft = computeEffectiveFillType(rowItem);
  if (ft === 2)
    return true;
  if (ft === 0 && rowItem && rowItem.fillType !== undefined)
    return true;
  return false;
}

function ensureRowIds(rows) {
  if (!Array.isArray(rows))
    return [];
  var usedRowIds = {};
  var rIdx;
  var rowObj;
  // Pass 1: preserve existing valid non-colliding rowIds
  for (rIdx = 0; rIdx < rows.length; rIdx++) {
    rowObj = rows[rIdx];
    if (!rowObj || typeof rowObj !== "object")
      continue;
    if (rowObj.rowId !== undefined && rowObj.rowId !== null && String(rowObj.rowId) !== "" && !usedRowIds[String(rowObj.rowId)]) {
      usedRowIds[String(rowObj.rowId)] = true;
    } else {
      rowObj.__needsRowId = true;
    }
  }
  // Pass 2: assign collision-free IDs to missing or duplicate rows
  for (rIdx = 0; rIdx < rows.length; rIdx++) {
    rowObj = rows[rIdx];
    if (!rowObj || typeof rowObj !== "object" || !rowObj.__needsRowId)
      continue;
    delete rowObj.__needsRowId;
    var candidateRowId = rIdx;
    while (usedRowIds[String(candidateRowId)]) {
      candidateRowId++;
    }
    rowObj.rowId = candidateRowId;
    usedRowIds[String(rowObj.rowId)] = true;
  }
  return rows;
}

function mergeRowsUpdate(existingRows, incomingRowsData) {
  var rows = Array.isArray(existingRows) ? existingRows : [];
  var incomingList = incomingRowsData;
  if (typeof incomingRowsData === "string") {
    try {
      incomingList = JSON.parse(incomingRowsData);
    } catch (e) {
      incomingList = [];
    }
  }
  if (!Array.isArray(incomingList))
    return null;

  for (var i = 0; i < incomingList.length; i++) {
    var item = incomingList[i];
    if (!item || typeof item !== "object")
      continue;

    var matchedIndex = -1;
    var matchedByIndexFallback = false;
    if (item.rowId !== undefined && item.rowId !== null && String(item.rowId) !== "") {
      var targetRowId = String(item.rowId);
      for (var r = 0; r < rows.length; r++) {
        var exId = rows[r].rowId !== undefined ? String(rows[r].rowId) : "";
        if (exId !== "" && exId === targetRowId) {
          matchedIndex = r;
          break;
        }
      }
      if (matchedIndex === -1 && !isNaN(item.rowId)) {
        var idxNum = parseInt(item.rowId, 10);
        if (idxNum >= 0 && idxNum < rows.length) {
          matchedIndex = idxNum;
          matchedByIndexFallback = true;
        }
      }
    } else if (item.index !== undefined && !isNaN(item.index)) {
      var idx = parseInt(item.index, 10);
      if (idx >= 0 && idx < rows.length) {
        matchedIndex = idx;
        matchedByIndexFallback = true;
      }
    } else if (i < rows.length) {
      matchedIndex = i;
      matchedByIndexFallback = true;
    }

    if (matchedIndex >= 0 && matchedIndex < rows.length) {
      for (var k in item) {
        if (k === "rowId" && matchedByIndexFallback && rows[matchedIndex].rowId !== undefined && String(rows[matchedIndex].rowId) !== "")
          continue;
        rows[matchedIndex][k] = item[k];
        if (k === "icon" && (rows[matchedIndex]["format"] === undefined || rows[matchedIndex]["format"] === "" || rows[matchedIndex]["icon"] !== undefined))
          rows[matchedIndex]["format"] = item[k];
      }
      // Keep legacy effect fields and multi-effect array synchronized on partial DBus updates
      if (item.effects !== undefined) {
        var syncedList = toPlainEffectsList(item.effects);
        rows[matchedIndex].effects = syncedList;
        if (syncedList.length > 0) {
          rows[matchedIndex].effect = syncedList[0].type;
          rows[matchedIndex].effectColor = syncedList[0].color;
          rows[matchedIndex].effectSize = syncedList[0].size;
          rows[matchedIndex].effectOpacity = syncedList[0].opacity;
          rows[matchedIndex].glow = syncedList.some(function(x) { return x.type === "glow"; });
        } else {
          rows[matchedIndex].effect = "none";
          rows[matchedIndex].glow = false;
        }
      } else if (item.effect !== undefined || item.effectColor !== undefined || item.effectSize !== undefined || item.effectOpacity !== undefined || item.glow !== undefined) {
        var effT = (item.glow !== undefined && item.effect === undefined)
          ? (item.glow ? "glow" : "none")
          : (rows[matchedIndex].effect || (rows[matchedIndex].glow ? "glow" : "none"));
        if (effT === "none") {
          rows[matchedIndex].effects = [];
          rows[matchedIndex].glow = false;
        } else {
          rows[matchedIndex].effects = [{
            "type": effT,
            "color": rows[matchedIndex].effectColor || "",
            "size": rows[matchedIndex].effectSize !== undefined ? Number(rows[matchedIndex].effectSize) : 2,
            "opacity": rows[matchedIndex].effectOpacity !== undefined ? Number(rows[matchedIndex].effectOpacity) : 1,
            "speed": (rows[matchedIndex].effectSpeed !== undefined && !isNaN(rows[matchedIndex].effectSpeed)) ? Number(rows[matchedIndex].effectSpeed) : 1.0
          }];
          rows[matchedIndex].glow = (effT === "glow");
        }
      }
    }
  }
  return rows;
}

function getRowPropertyFromList(rows, rowId, propName) {
  var list = Array.isArray(rows) ? rows : [];
  var targetStr = String(rowId);
  for (var i = 0; i < list.length; i++) {
    var r = list[i];
    var rId = (r && r.rowId !== undefined && r.rowId !== null) ? String(r.rowId) : String(i);
    if (rId === targetStr) {
      if (!propName || propName === "")
        return JSON.stringify(r);
      return r[propName] !== undefined ? r[propName] : null;
    }
  }
  return null;
}

function addRowToList(existingRows, rowObjOrJson) {
  var rows = Array.isArray(existingRows) ? existingRows.slice() : [];
  var newRow = rowObjOrJson;
  if (typeof rowObjOrJson === "string") {
    try {
      newRow = JSON.parse(rowObjOrJson);
    } catch (e) {
      return null;
    }
  }
  if (!newRow || typeof newRow !== "object")
    return null;

  if (newRow.rowId === undefined || newRow.rowId === null || String(newRow.rowId) === "") {
    var maxId = -1;
    for (var i = 0; i < rows.length; i++) {
      var curId = parseInt(rows[i].rowId, 10);
      if (!isNaN(curId) && curId > maxId)
        maxId = curId;
    }
    var candidateId = maxId + 1;
    while (rows.some(function(r) { return r && String(r.rowId) === String(candidateId); })) {
      candidateId++;
    }
    newRow.rowId = candidateId;
  }

  rows.push(newRow);
  return { "rows": rows, "rowId": newRow.rowId };
}

function removeRowFromList(existingRows, rowId) {
  var rows = Array.isArray(existingRows) ? existingRows : [];
  var targetStr = String(rowId);
  var removed = false;
  var newRows = [];
  for (var i = 0; i < rows.length; i++) {
    var rId = (rows[i].rowId !== undefined && rows[i].rowId !== null) ? String(rows[i].rowId) : String(i);
    if (rId === targetStr) {
      removed = true;
    } else {
      newRows.push(rows[i]);
    }
  }
  return { "rows": newRows, "removed": removed };
}

function processRowScriptStdout(rawOut, prefix, suffix, regexPattern) {
  var text = (rawOut !== undefined && rawOut !== null) ? String(rawOut).trim() : "";
  var pfx = prefix || "";
  var sfx = suffix || "";

  if (regexPattern && regexPattern !== "") {
    try {
      var re = new RegExp(regexPattern);
      var m = text.match(re);
      if (m) {
        text = (m[1] !== undefined) ? m[1] : m[0];
      }
    } catch (e) {
      // Preserve untrimmed/raw matched fallback on invalid regex
    }
  }

  return pfx + text + sfx;
}

function computeShapeSvgPath(shapeType, shapeW, shapeH, strokeMargin) {
  var st = shapeType || "circle";
  var rawW = Math.round(shapeW !== undefined ? shapeW : 100);
  var rawH = Math.round(shapeH !== undefined ? shapeH : 100);
  if (rawW <= 0 || rawH <= 0)
    return "";

  // Force even integer dimensions via bitwise AND so w / 2 and h / 2 are exact whole integers
  var w = rawW & ~1;
  var h = rawH & ~1;
  if (w <= 0 || h <= 0)
    return "";
  var m = Math.round(strokeMargin || 0);

  var cx = m + (w / 2);
  var cy = m + (h / 2);
  if (st === "circle" || st === "ellipse" || st === "oblong") {
    var rx = w / 2;
    var ry = h / 2;
    return "M " + cx + " " + (cy - ry) + " A " + rx + " " + ry + " 0 1 0 " + cx + " " + (cy + ry) + " A " + rx + " " + ry + " 0 1 0 " + cx + " " + (cy - ry) + " Z";
  }
  if (st === "square" || st === "rectangle")
    return "M " + m + " " + m + " L " + (m + w) + " " + m + " L " + (m + w) + " " + (m + h) + " L " + m + " " + (m + h) + " Z";

  if (st === "pill" || st === "capsule") {
    var minDim = Math.min(w, h);
    var evenMin = minDim & ~1;
    var r = evenMin / 2;
    if (w >= h)
      return "M " + (m + r) + " " + m + " L " + (m + w - r) + " " + m + " A " + r + " " + r + " 0 0 1 " + (m + w - r) + " " + (m + h) + " L " + (m + r) + " " + (m + h) + " A " + r + " " + r + " 0 0 1 " + (m + r) + " " + m + " Z";
    else
      return "M " + m + " " + (m + r) + " A " + r + " " + r + " 0 0 1 " + (m + w) + " " + (m + r) + " L " + (m + w) + " " + (m + h - r) + " A " + r + " " + r + " 0 0 1 " + m + " " + (m + h - r) + " Z";
  }
  if (st === "triangle")
    return "M " + cx + " " + m + " L " + (m + w) + " " + (m + h) + " L " + m + " " + (m + h) + " Z";

  var sides = SHAPE_SIDES_LOOKUP[st] || 3;
  var radiusX = w / 2;
  var radiusY = h / 2;
  var str = "";
  for (var i = 0; i < sides; i++) {
    var angle = i * (2 * Math.PI / sides) - Math.PI / 2;
    var x = Math.round(cx + radiusX * Math.cos(angle));
    var y = Math.round(cy + radiusY * Math.sin(angle));
    if (i === 0)
      str += "M " + x + " " + y;
    else
      str += " L " + x + " " + y;
  }
  str += " Z";
  return str;
}

function computeRotatedBoundingSize(unrotatedW, unrotatedH, rotationDeg) {
  var rot = rotationDeg || 0;
  if (rot === 0) {
    return {
      "width": Math.ceil(unrotatedW),
      "height": Math.ceil(unrotatedH)
    };
  }
  var rotRad = rot * Math.PI / 180;
  var c = Math.abs(Math.cos(rotRad));
  var s = Math.abs(Math.sin(rotRad));
  if (c < 1e-10) c = 0;
  if (s < 1e-10) s = 0;
  return {
    "width": Math.ceil(c * unrotatedW + s * unrotatedH),
    "height": Math.ceil(s * unrotatedW + c * unrotatedH)
  };
}

function normalizeLoadedRow(item) {
  if (!item || typeof item !== "object")
    return null;

  var out = {};
  for (var k in item) {
    if (Object.prototype.hasOwnProperty.call(item, k))
      out[k] = item[k];
  }

  if (!out.effect)
    out.effect = out.glow ? "glow" : "none";
  if (out.opacity === undefined)
    out.opacity = 1;
  if (!out.effectColor)
    out.effectColor = "";
  if (out.effectSize === undefined)
    out.effectSize = 2;
  if (out.effectOpacity === undefined)
    out.effectOpacity = 1;

  var resolvedEffects = resolveRowEffects(out);
  out.effectsJson = JSON.stringify(resolvedEffects);
  delete out.effects;
  if (resolvedEffects.length > 0) {
    out.effect = resolvedEffects[0].type;
    out.effectColor = resolvedEffects[0].color;
    out.effectSize = resolvedEffects[0].size;
    out.effectOpacity = resolvedEffects[0].opacity;
    out.glow = resolvedEffects.some(function(x) { return x.type === "glow"; });
  } else {
    out.effect = "none";
    out.glow = false;
  }
  if (!out.timeZone)
    out.timeZone = "";
  if (!out.locale)
    out.locale = "";
  if (!out.weight)
    out.weight = "400";
  if (!out.fontFamily)
    out.fontFamily = "";

  var offX = out.offsetWidth !== undefined ? out.offsetWidth : (out.offsetX !== undefined ? out.offsetX : 0);
  var offY = out.offsetHeight !== undefined ? out.offsetHeight : (out.topMargin !== undefined ? out.topMargin : 0);
  out.offsetWidth = offX;
  out.offsetX = offX;
  out.offsetHeight = offY;
  out.topMargin = offY;

  if (out.rotation === undefined)
    out.rotation = 0;
  if (out.letterSpacing === undefined)
    out.letterSpacing = 0;
  if (out.effectSize === undefined)
    out.effectSize = 2;
  if (!out.clickCommand)
    out.clickCommand = "";
  if (!out.scriptCommand)
    out.scriptCommand = "";
  if (out.scriptInterval === undefined || out.scriptInterval === null)
    out.scriptInterval = 5000;
  if (!out.scriptPrefix)
    out.scriptPrefix = "";
  if (!out.scriptSuffix)
    out.scriptSuffix = "";
  if (!out.scriptRegex)
    out.scriptRegex = "";

  var isSh = (out.isShape === true || out.isShape === "true") && (!out.format || out.format === "");
  out.isShape = isSh;
  if (isSh) {
    if (!out.shapeType)
      out.shapeType = "circle";
    if (out.shapeWidth === undefined)
      out.shapeWidth = 100;
    if (out.shapeHeight === undefined)
      out.shapeHeight = 100;
    if (!out.color)
      out.color = "#3b82f6";

    out.format = "";
    out.showTimeZone = false;
    out.showLocale = false;
    out.showFontFamily = false;
    out.showWeight = false;
    out.showLetterSpacing = false;
  } else {
    out.isShape = false;
    out.shapeType = "";
    if (!out.format)
      out.format = "dddd";
  }

  out.fromCenter = (out.fromCenter === true || out.fromCenter === "true");
  out.showTimeZone = !out.isShape && out.timeZone !== "";
  out.showLocale = !out.isShape && out.locale !== "";
  out.showClickCommand = out.clickCommand !== "";
  out.showScriptCommand = out.scriptCommand !== "";
  out.showFontFamily = !out.isShape && out.fontFamily !== "";
  out.showWeight = !out.isShape && String(out.weight) !== "400";
  out.showAlign = out.align !== undefined && out.align !== "center";
  out.showOpacity = out.opacity !== 1;
  out.showOffsets = (offX !== 0 || offY !== 0 || out.fromCenter === true);
  out.showRotation = out.rotation !== 0;
  out.showEffect = resolvedEffects.length > 0;
  if (out.fillType === undefined)
    out.fillType = 1;
  if (!out.fillFile)
    out.fillFile = "";
  if (out.overlayType === undefined)
    out.overlayType = 0;
  if (!out.overlayColor)
    out.overlayColor = "#000000";
  if (out.overlayOpacity === undefined)
    out.overlayOpacity = 0.5;
  if (!out.overlayFile)
    out.overlayFile = "";

  out.showOverlay = (out.showOverlay === true || out.showOverlay === "true" || out.overlayType !== 0);
  return out;
}

function serializeRowItem(item) {
  var offX = item.showOffsets ? (item.offsetWidth !== undefined ? item.offsetWidth : (item.offsetX || 0)) : 0;
  var offY = item.showOffsets ? (item.offsetHeight !== undefined ? item.offsetHeight : (item.topMargin || 0)) : 0;

  var activeEffects = [];
  if (item.showEffect) {
    if (item.effectsJson !== undefined && item.effectsJson !== "") {
      try {
        activeEffects = toPlainEffectsList(JSON.parse(item.effectsJson));
      } catch (e) {
        activeEffects = [];
      }
    } else {
      activeEffects = resolveRowEffects(item);
    }
  }
  var primaryEff = activeEffects.length > 0 ? activeEffects[0] : null;
  var legacyEffType = primaryEff ? primaryEff.type : "none";
  var legacyEffColor = primaryEff ? primaryEff.color : "";
  var legacyEffSize = primaryEff ? primaryEff.size : 2;
  var legacyEffOpacity = primaryEff ? primaryEff.opacity : 1;

  if (item.isShape) {
    return {
      "rowId": item.rowId !== undefined ? item.rowId : "",
      "isShape": true,
      "shapeType": item.shapeType || "circle",
      "shapeWidth": item.shapeWidth || 100,
      "shapeHeight": item.shapeHeight || 100,
      "color": item.color || "#3b82f6",
      "align": item.showAlign ? (item.align || "center") : "center",
      "opacity": item.showOpacity && item.opacity !== undefined ? item.opacity : 1,
      "fillType": item.fillType !== undefined ? item.fillType : 1,
      "fillFile": item.fillFile || "",
      "offsetWidth": item.showOffsets ? offX : 0,
      "offsetHeight": item.showOffsets ? offY : 0,
      "offsetX": item.showOffsets ? offX : 0,
      "topMargin": item.showOffsets ? offY : 0,
      "fromCenter": item.showOffsets && (item.fromCenter === true || item.fromCenter === "true"),
      "rotation": item.rotation !== undefined ? item.rotation : 0,
      "effects": activeEffects,
      "effect": legacyEffType,
      "effectColor": legacyEffColor,
      "effectSize": legacyEffSize,
      "effectOpacity": legacyEffOpacity,
      "clickCommand": item.showClickCommand ? (item.clickCommand || "") : "",
      "scriptCommand": item.showScriptCommand ? (item.scriptCommand || "") : "",
      "scriptInterval": item.showScriptCommand ? (item.scriptInterval !== undefined ? item.scriptInterval : 5000) : 5000,
      "scriptPrefix": item.showScriptCommand ? (item.scriptPrefix || "") : "",
      "scriptSuffix": item.showScriptCommand ? (item.scriptSuffix || "") : "",
      "scriptRegex": item.showScriptCommand ? (item.scriptRegex || "") : "",
      "overlayType": item.showOverlay ? (item.overlayType !== undefined ? item.overlayType : 0) : 0,
      "overlayColor": item.showOverlay ? (item.overlayColor || "#000000") : "#000000",
      "overlayOpacity": item.showOverlay && item.overlayOpacity !== undefined ? item.overlayOpacity : 0.5,
      "overlayFile": item.showOverlay ? (item.overlayFile || "") : "",
      "showOverlay": item.showOverlay === true
    };
  }
  return {
    "rowId": item.rowId !== undefined ? item.rowId : "",
    "format": item.format || "",
    "fontFamily": item.showFontFamily ? (item.fontFamily || "") : "",
    "align": item.showAlign ? (item.align || "center") : "center",
    "fontSize": item.fontSize || 24,
    "color": item.color || "#ffffff",
    "fillType": item.fillType !== undefined ? item.fillType : 1,
    "fillFile": item.fillFile || "",
    "effectColor": legacyEffColor,
    "weight": item.showWeight ? String(item.weight || "400") : "400",
    "effects": activeEffects,
    "effect": legacyEffType,
    "opacity": item.showOpacity && item.opacity !== undefined ? item.opacity : 1,
    "offsetWidth": item.showOffsets ? offX : 0,
    "offsetHeight": item.showOffsets ? offY : 0,
    "offsetX": item.showOffsets ? offX : 0,
    "topMargin": item.showOffsets ? offY : 0,
    "fromCenter": item.showOffsets && (item.fromCenter === true || item.fromCenter === "true"),
    "rotation": item.rotation !== undefined ? item.rotation : 0,
    "letterSpacing": item.showLetterSpacing && item.letterSpacing !== undefined ? item.letterSpacing : 0,
    "effectSize": legacyEffSize,
    "effectOpacity": legacyEffOpacity,
    "timeZone": item.showTimeZone ? (item.timeZone || "") : "",
    "locale": item.showLocale ? (item.locale || "") : "",
    "clickCommand": item.showClickCommand ? (item.clickCommand || "") : "",
    "scriptCommand": item.showScriptCommand ? (item.scriptCommand || "") : "",
    "scriptInterval": item.showScriptCommand ? (item.scriptInterval !== undefined ? item.scriptInterval : 5000) : 5000,
    "scriptPrefix": item.showScriptCommand ? (item.scriptPrefix || "") : "",
    "scriptSuffix": item.showScriptCommand ? (item.scriptSuffix || "") : "",
    "scriptRegex": item.showScriptCommand ? (item.scriptRegex || "") : "",
    "glow": activeEffects.some(function(e) { return e.type === "glow"; }),
    "overlayType": item.showOverlay ? (item.overlayType !== undefined ? item.overlayType : 0) : 0,
    "overlayColor": item.showOverlay ? (item.overlayColor || "#000000") : "#000000",
    "overlayOpacity": item.showOverlay && item.overlayOpacity !== undefined ? item.overlayOpacity : 0.5,
    "overlayFile": item.showOverlay ? (item.overlayFile || "") : "",
    "showOverlay": item.showOverlay === true
  };
}

function auditImportedPreset(jsonText) {
  if (!jsonText || typeof jsonText !== "string" || jsonText.trim().length === 0) {
    return { "ok": false, "errorKey": "empty" };
  }
  var data;
  try {
    data = JSON.parse(jsonText);
  } catch (e) {
    return { "ok": false, "errorKey": "parse", "errorMessage": e.message };
  }

  var targetRows = [];
  if (Array.isArray(data)) {
    targetRows = data;
  } else if (typeof data === "object" && data !== null) {
    if (data.rows && Array.isArray(data.rows))
      targetRows = data.rows;
  } else {
    return { "ok": false, "errorKey": "format" };
  }

  if (!targetRows || targetRows.length === 0) {
    return { "ok": false, "errorKey": "noRows" };
  }

  var commandsFound = [];
  for (var c = 0; c < targetRows.length; c++) {
    var rCmd = targetRows[c] ? targetRows[c].clickCommand : "";
    if (rCmd && typeof rCmd === "string" && rCmd.trim().length > 0) {
      commandsFound.push({
        "rowIndex": c + 1,
        "fmt": targetRows[c].format || "Shape",
        "cmd": rCmd.trim()
      });
    }
  }

  return {
    "ok": true,
    "payload": {
      "data": data,
      "targetRows": targetRows,
      "commands": commandsFound
    }
  };
}

function stripClickCommands(targetRows) {
  if (!Array.isArray(targetRows))
    return [];
  for (var i = 0; i < targetRows.length; i++) {
    if (targetRows[i] && typeof targetRows[i] === "object")
      targetRows[i].clickCommand = "";
  }
  return targetRows;
}
