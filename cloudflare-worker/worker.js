var __defProp = Object.defineProperty;
var __name = (target, value) => __defProp(target, "name", { value, configurable: true });

// node_modules/qrcode-generator/dist/qrcode.mjs
var qrcode = /* @__PURE__ */ __name(function(typeNumber, errorCorrectionLevel) {
  const PAD0 = 236;
  const PAD1 = 17;
  let _typeNumber = typeNumber;
  const _errorCorrectionLevel = QRErrorCorrectionLevel[errorCorrectionLevel];
  let _modules = null;
  let _moduleCount = 0;
  let _dataCache = null;
  const _dataList = [];
  const _this = {};
  const makeImpl = /* @__PURE__ */ __name(function(test, maskPattern) {
    _moduleCount = _typeNumber * 4 + 17;
    _modules = (function(moduleCount) {
      const modules = new Array(moduleCount);
      for (let row = 0; row < moduleCount; row += 1) {
        modules[row] = new Array(moduleCount);
        for (let col = 0; col < moduleCount; col += 1) {
          modules[row][col] = null;
        }
      }
      return modules;
    })(_moduleCount);
    setupPositionProbePattern(0, 0);
    setupPositionProbePattern(_moduleCount - 7, 0);
    setupPositionProbePattern(0, _moduleCount - 7);
    setupPositionAdjustPattern();
    setupTimingPattern();
    setupTypeInfo(test, maskPattern);
    if (_typeNumber >= 7) {
      setupTypeNumber(test);
    }
    if (_dataCache == null) {
      _dataCache = createData(_typeNumber, _errorCorrectionLevel, _dataList);
    }
    mapData(_dataCache, maskPattern);
  }, "makeImpl");
  const setupPositionProbePattern = /* @__PURE__ */ __name(function(row, col) {
    for (let r = -1; r <= 7; r += 1) {
      if (row + r <= -1 || _moduleCount <= row + r) continue;
      for (let c = -1; c <= 7; c += 1) {
        if (col + c <= -1 || _moduleCount <= col + c) continue;
        if (0 <= r && r <= 6 && (c == 0 || c == 6) || 0 <= c && c <= 6 && (r == 0 || r == 6) || 2 <= r && r <= 4 && 2 <= c && c <= 4) {
          _modules[row + r][col + c] = true;
        } else {
          _modules[row + r][col + c] = false;
        }
      }
    }
  }, "setupPositionProbePattern");
  const getBestMaskPattern = /* @__PURE__ */ __name(function() {
    let minLostPoint = 0;
    let pattern = 0;
    for (let i = 0; i < 8; i += 1) {
      makeImpl(true, i);
      const lostPoint = QRUtil.getLostPoint(_this);
      if (i == 0 || minLostPoint > lostPoint) {
        minLostPoint = lostPoint;
        pattern = i;
      }
    }
    return pattern;
  }, "getBestMaskPattern");
  const setupTimingPattern = /* @__PURE__ */ __name(function() {
    for (let r = 8; r < _moduleCount - 8; r += 1) {
      if (_modules[r][6] != null) {
        continue;
      }
      _modules[r][6] = r % 2 == 0;
    }
    for (let c = 8; c < _moduleCount - 8; c += 1) {
      if (_modules[6][c] != null) {
        continue;
      }
      _modules[6][c] = c % 2 == 0;
    }
  }, "setupTimingPattern");
  const setupPositionAdjustPattern = /* @__PURE__ */ __name(function() {
    const pos = QRUtil.getPatternPosition(_typeNumber);
    for (let i = 0; i < pos.length; i += 1) {
      for (let j = 0; j < pos.length; j += 1) {
        const row = pos[i];
        const col = pos[j];
        if (_modules[row][col] != null) {
          continue;
        }
        for (let r = -2; r <= 2; r += 1) {
          for (let c = -2; c <= 2; c += 1) {
            if (r == -2 || r == 2 || c == -2 || c == 2 || r == 0 && c == 0) {
              _modules[row + r][col + c] = true;
            } else {
              _modules[row + r][col + c] = false;
            }
          }
        }
      }
    }
  }, "setupPositionAdjustPattern");
  const setupTypeNumber = /* @__PURE__ */ __name(function(test) {
    const bits = QRUtil.getBCHTypeNumber(_typeNumber);
    for (let i = 0; i < 18; i += 1) {
      const mod = !test && (bits >> i & 1) == 1;
      _modules[Math.floor(i / 3)][i % 3 + _moduleCount - 8 - 3] = mod;
    }
    for (let i = 0; i < 18; i += 1) {
      const mod = !test && (bits >> i & 1) == 1;
      _modules[i % 3 + _moduleCount - 8 - 3][Math.floor(i / 3)] = mod;
    }
  }, "setupTypeNumber");
  const setupTypeInfo = /* @__PURE__ */ __name(function(test, maskPattern) {
    const data = _errorCorrectionLevel << 3 | maskPattern;
    const bits = QRUtil.getBCHTypeInfo(data);
    for (let i = 0; i < 15; i += 1) {
      const mod = !test && (bits >> i & 1) == 1;
      if (i < 6) {
        _modules[i][8] = mod;
      } else if (i < 8) {
        _modules[i + 1][8] = mod;
      } else {
        _modules[_moduleCount - 15 + i][8] = mod;
      }
    }
    for (let i = 0; i < 15; i += 1) {
      const mod = !test && (bits >> i & 1) == 1;
      if (i < 8) {
        _modules[8][_moduleCount - i - 1] = mod;
      } else if (i < 9) {
        _modules[8][15 - i - 1 + 1] = mod;
      } else {
        _modules[8][15 - i - 1] = mod;
      }
    }
    _modules[_moduleCount - 8][8] = !test;
  }, "setupTypeInfo");
  const mapData = /* @__PURE__ */ __name(function(data, maskPattern) {
    let inc = -1;
    let row = _moduleCount - 1;
    let bitIndex = 7;
    let byteIndex = 0;
    const maskFunc = QRUtil.getMaskFunction(maskPattern);
    for (let col = _moduleCount - 1; col > 0; col -= 2) {
      if (col == 6) col -= 1;
      while (true) {
        for (let c = 0; c < 2; c += 1) {
          if (_modules[row][col - c] == null) {
            let dark = false;
            if (byteIndex < data.length) {
              dark = (data[byteIndex] >>> bitIndex & 1) == 1;
            }
            const mask = maskFunc(row, col - c);
            if (mask) {
              dark = !dark;
            }
            _modules[row][col - c] = dark;
            bitIndex -= 1;
            if (bitIndex == -1) {
              byteIndex += 1;
              bitIndex = 7;
            }
          }
        }
        row += inc;
        if (row < 0 || _moduleCount <= row) {
          row -= inc;
          inc = -inc;
          break;
        }
      }
    }
  }, "mapData");
  const createBytes = /* @__PURE__ */ __name(function(buffer, rsBlocks) {
    let offset = 0;
    let maxDcCount = 0;
    let maxEcCount = 0;
    const dcdata = new Array(rsBlocks.length);
    const ecdata = new Array(rsBlocks.length);
    for (let r = 0; r < rsBlocks.length; r += 1) {
      const dcCount = rsBlocks[r].dataCount;
      const ecCount = rsBlocks[r].totalCount - dcCount;
      maxDcCount = Math.max(maxDcCount, dcCount);
      maxEcCount = Math.max(maxEcCount, ecCount);
      dcdata[r] = new Array(dcCount);
      for (let i = 0; i < dcdata[r].length; i += 1) {
        dcdata[r][i] = 255 & buffer.getBuffer()[i + offset];
      }
      offset += dcCount;
      const rsPoly = QRUtil.getErrorCorrectPolynomial(ecCount);
      const rawPoly = qrPolynomial(dcdata[r], rsPoly.getLength() - 1);
      const modPoly = rawPoly.mod(rsPoly);
      ecdata[r] = new Array(rsPoly.getLength() - 1);
      for (let i = 0; i < ecdata[r].length; i += 1) {
        const modIndex = i + modPoly.getLength() - ecdata[r].length;
        ecdata[r][i] = modIndex >= 0 ? modPoly.getAt(modIndex) : 0;
      }
    }
    let totalCodeCount = 0;
    for (let i = 0; i < rsBlocks.length; i += 1) {
      totalCodeCount += rsBlocks[i].totalCount;
    }
    const data = new Array(totalCodeCount);
    let index = 0;
    for (let i = 0; i < maxDcCount; i += 1) {
      for (let r = 0; r < rsBlocks.length; r += 1) {
        if (i < dcdata[r].length) {
          data[index] = dcdata[r][i];
          index += 1;
        }
      }
    }
    for (let i = 0; i < maxEcCount; i += 1) {
      for (let r = 0; r < rsBlocks.length; r += 1) {
        if (i < ecdata[r].length) {
          data[index] = ecdata[r][i];
          index += 1;
        }
      }
    }
    return data;
  }, "createBytes");
  const createData = /* @__PURE__ */ __name(function(typeNumber2, errorCorrectionLevel2, dataList) {
    const rsBlocks = QRRSBlock.getRSBlocks(typeNumber2, errorCorrectionLevel2);
    const buffer = qrBitBuffer();
    for (let i = 0; i < dataList.length; i += 1) {
      const data = dataList[i];
      buffer.put(data.getMode(), 4);
      buffer.put(data.getLength(), QRUtil.getLengthInBits(data.getMode(), typeNumber2));
      data.write(buffer);
    }
    let totalDataCount = 0;
    for (let i = 0; i < rsBlocks.length; i += 1) {
      totalDataCount += rsBlocks[i].dataCount;
    }
    if (buffer.getLengthInBits() > totalDataCount * 8) {
      throw "code length overflow. (" + buffer.getLengthInBits() + ">" + totalDataCount * 8 + ")";
    }
    if (buffer.getLengthInBits() + 4 <= totalDataCount * 8) {
      buffer.put(0, 4);
    }
    while (buffer.getLengthInBits() % 8 != 0) {
      buffer.putBit(false);
    }
    while (true) {
      if (buffer.getLengthInBits() >= totalDataCount * 8) {
        break;
      }
      buffer.put(PAD0, 8);
      if (buffer.getLengthInBits() >= totalDataCount * 8) {
        break;
      }
      buffer.put(PAD1, 8);
    }
    return createBytes(buffer, rsBlocks);
  }, "createData");
  _this.addData = function(data, mode) {
    mode = mode || "Byte";
    let newData = null;
    switch (mode) {
      case "Numeric":
        newData = qrNumber(data);
        break;
      case "Alphanumeric":
        newData = qrAlphaNum(data);
        break;
      case "Byte":
        newData = qr8BitByte(data);
        break;
      case "Kanji":
        newData = qrKanji(data);
        break;
      default:
        throw "mode:" + mode;
    }
    _dataList.push(newData);
    _dataCache = null;
  };
  _this.isDark = function(row, col) {
    if (row < 0 || _moduleCount <= row || col < 0 || _moduleCount <= col) {
      throw row + "," + col;
    }
    return _modules[row][col];
  };
  _this.getModuleCount = function() {
    return _moduleCount;
  };
  _this.make = function() {
    if (_typeNumber < 1) {
      let typeNumber2 = 1;
      for (; typeNumber2 < 40; typeNumber2++) {
        const rsBlocks = QRRSBlock.getRSBlocks(typeNumber2, _errorCorrectionLevel);
        const buffer = qrBitBuffer();
        for (let i = 0; i < _dataList.length; i++) {
          const data = _dataList[i];
          buffer.put(data.getMode(), 4);
          buffer.put(data.getLength(), QRUtil.getLengthInBits(data.getMode(), typeNumber2));
          data.write(buffer);
        }
        let totalDataCount = 0;
        for (let i = 0; i < rsBlocks.length; i++) {
          totalDataCount += rsBlocks[i].dataCount;
        }
        if (buffer.getLengthInBits() <= totalDataCount * 8) {
          break;
        }
      }
      _typeNumber = typeNumber2;
    }
    makeImpl(false, getBestMaskPattern());
  };
  _this.createTableTag = function(cellSize, margin) {
    cellSize = cellSize || 2;
    margin = typeof margin == "undefined" ? cellSize * 4 : margin;
    let qrHtml = "";
    qrHtml += '<table style="';
    qrHtml += " border-width: 0px; border-style: none;";
    qrHtml += " border-collapse: collapse;";
    qrHtml += " padding: 0px; margin: " + margin + "px;";
    qrHtml += '">';
    qrHtml += "<tbody>";
    for (let r = 0; r < _this.getModuleCount(); r += 1) {
      qrHtml += "<tr>";
      for (let c = 0; c < _this.getModuleCount(); c += 1) {
        qrHtml += '<td style="';
        qrHtml += " border-width: 0px; border-style: none;";
        qrHtml += " border-collapse: collapse;";
        qrHtml += " padding: 0px; margin: 0px;";
        qrHtml += " width: " + cellSize + "px;";
        qrHtml += " height: " + cellSize + "px;";
        qrHtml += " background-color: ";
        qrHtml += _this.isDark(r, c) ? "#000000" : "#ffffff";
        qrHtml += ";";
        qrHtml += '"/>';
      }
      qrHtml += "</tr>";
    }
    qrHtml += "</tbody>";
    qrHtml += "</table>";
    return qrHtml;
  };
  _this.createSvgTag = function(cellSize, margin, alt, title) {
    let opts = {};
    if (typeof arguments[0] == "object") {
      opts = arguments[0];
      cellSize = opts.cellSize;
      margin = opts.margin;
      alt = opts.alt;
      title = opts.title;
    }
    cellSize = cellSize || 2;
    margin = typeof margin == "undefined" ? cellSize * 4 : margin;
    alt = typeof alt === "string" ? { text: alt } : alt || {};
    alt.text = alt.text || null;
    alt.id = alt.text ? alt.id || "qrcode-description" : null;
    title = typeof title === "string" ? { text: title } : title || {};
    title.text = title.text || null;
    title.id = title.text ? title.id || "qrcode-title" : null;
    const size = _this.getModuleCount() * cellSize + margin * 2;
    let c, mc, r, mr, qrSvg = "", rect;
    rect = "l" + cellSize + ",0 0," + cellSize + " -" + cellSize + ",0 0,-" + cellSize + "z ";
    qrSvg += '<svg version="1.1" xmlns="http://www.w3.org/2000/svg"';
    qrSvg += !opts.scalable ? ' width="' + size + 'px" height="' + size + 'px"' : "";
    qrSvg += ' viewBox="0 0 ' + size + " " + size + '" ';
    qrSvg += ' preserveAspectRatio="xMinYMin meet"';
    qrSvg += title.text || alt.text ? ' role="img" aria-labelledby="' + escapeXml([title.id, alt.id].join(" ").trim()) + '"' : "";
    qrSvg += ">";
    qrSvg += title.text ? '<title id="' + escapeXml(title.id) + '">' + escapeXml(title.text) + "</title>" : "";
    qrSvg += alt.text ? '<description id="' + escapeXml(alt.id) + '">' + escapeXml(alt.text) + "</description>" : "";
    qrSvg += '<rect width="100%" height="100%" fill="white" cx="0" cy="0"/>';
    qrSvg += '<path d="';
    for (r = 0; r < _this.getModuleCount(); r += 1) {
      mr = r * cellSize + margin;
      for (c = 0; c < _this.getModuleCount(); c += 1) {
        if (_this.isDark(r, c)) {
          mc = c * cellSize + margin;
          qrSvg += "M" + mc + "," + mr + rect;
        }
      }
    }
    qrSvg += '" stroke="transparent" fill="black"/>';
    qrSvg += "</svg>";
    return qrSvg;
  };
  _this.createDataURL = function(cellSize, margin) {
    cellSize = cellSize || 2;
    margin = typeof margin == "undefined" ? cellSize * 4 : margin;
    const size = _this.getModuleCount() * cellSize + margin * 2;
    const min = margin;
    const max = size - margin;
    return createDataURL(size, size, function(x, y) {
      if (min <= x && x < max && min <= y && y < max) {
        const c = Math.floor((x - min) / cellSize);
        const r = Math.floor((y - min) / cellSize);
        return _this.isDark(r, c) ? 0 : 1;
      } else {
        return 1;
      }
    });
  };
  _this.createImgTag = function(cellSize, margin, alt) {
    cellSize = cellSize || 2;
    margin = typeof margin == "undefined" ? cellSize * 4 : margin;
    const size = _this.getModuleCount() * cellSize + margin * 2;
    let img = "";
    img += "<img";
    img += ' src="';
    img += _this.createDataURL(cellSize, margin);
    img += '"';
    img += ' width="';
    img += size;
    img += '"';
    img += ' height="';
    img += size;
    img += '"';
    if (alt) {
      img += ' alt="';
      img += escapeXml(alt);
      img += '"';
    }
    img += "/>";
    return img;
  };
  const escapeXml = /* @__PURE__ */ __name(function(s) {
    let escaped = "";
    for (let i = 0; i < s.length; i += 1) {
      const c = s.charAt(i);
      switch (c) {
        case "<":
          escaped += "&lt;";
          break;
        case ">":
          escaped += "&gt;";
          break;
        case "&":
          escaped += "&amp;";
          break;
        case '"':
          escaped += "&quot;";
          break;
        default:
          escaped += c;
          break;
      }
    }
    return escaped;
  }, "escapeXml");
  const _createHalfASCII = /* @__PURE__ */ __name(function(margin) {
    const cellSize = 1;
    margin = typeof margin == "undefined" ? cellSize * 2 : margin;
    const size = _this.getModuleCount() * cellSize + margin * 2;
    const min = margin;
    const max = size - margin;
    let y, x, r1, r2, p;
    const blocks = {
      "\u2588\u2588": "\u2588",
      "\u2588 ": "\u2580",
      " \u2588": "\u2584",
      "  ": " "
    };
    const blocksLastLineNoMargin = {
      "\u2588\u2588": "\u2580",
      "\u2588 ": "\u2580",
      " \u2588": " ",
      "  ": " "
    };
    let ascii = "";
    for (y = 0; y < size; y += 2) {
      r1 = Math.floor((y - min) / cellSize);
      r2 = Math.floor((y + 1 - min) / cellSize);
      for (x = 0; x < size; x += 1) {
        p = "\u2588";
        if (min <= x && x < max && min <= y && y < max && _this.isDark(r1, Math.floor((x - min) / cellSize))) {
          p = " ";
        }
        if (min <= x && x < max && min <= y + 1 && y + 1 < max && _this.isDark(r2, Math.floor((x - min) / cellSize))) {
          p += " ";
        } else {
          p += "\u2588";
        }
        ascii += margin < 1 && y + 1 >= max ? blocksLastLineNoMargin[p] : blocks[p];
      }
      ascii += "\n";
    }
    if (size % 2 && margin > 0) {
      return ascii.substring(0, ascii.length - size - 1) + Array(size + 1).join("\u2580");
    }
    return ascii.substring(0, ascii.length - 1);
  }, "_createHalfASCII");
  _this.createASCII = function(cellSize, margin) {
    cellSize = cellSize || 1;
    if (cellSize < 2) {
      return _createHalfASCII(margin);
    }
    cellSize -= 1;
    margin = typeof margin == "undefined" ? cellSize * 2 : margin;
    const size = _this.getModuleCount() * cellSize + margin * 2;
    const min = margin;
    const max = size - margin;
    let y, x, r, p;
    const white = Array(cellSize + 1).join("\u2588\u2588");
    const black = Array(cellSize + 1).join("  ");
    let ascii = "";
    let line = "";
    for (y = 0; y < size; y += 1) {
      r = Math.floor((y - min) / cellSize);
      line = "";
      for (x = 0; x < size; x += 1) {
        p = 1;
        if (min <= x && x < max && min <= y && y < max && _this.isDark(r, Math.floor((x - min) / cellSize))) {
          p = 0;
        }
        line += p ? white : black;
      }
      for (r = 0; r < cellSize; r += 1) {
        ascii += line + "\n";
      }
    }
    return ascii.substring(0, ascii.length - 1);
  };
  _this.renderTo2dContext = function(context, cellSize) {
    cellSize = cellSize || 2;
    const length = _this.getModuleCount();
    for (let row = 0; row < length; row++) {
      for (let col = 0; col < length; col++) {
        context.fillStyle = _this.isDark(row, col) ? "black" : "white";
        context.fillRect(col * cellSize, row * cellSize, cellSize, cellSize);
      }
    }
  };
  return _this;
}, "qrcode");
qrcode.stringToBytes = function(s) {
  const bytes = [];
  for (let i = 0; i < s.length; i += 1) {
    const c = s.charCodeAt(i);
    bytes.push(c & 255);
  }
  return bytes;
};
qrcode.createStringToBytes = function(unicodeData, numChars) {
  const unicodeMap = (function() {
    const bin = base64DecodeInputStream(unicodeData);
    const read = /* @__PURE__ */ __name(function() {
      const b = bin.read();
      if (b == -1) throw "eof";
      return b;
    }, "read");
    let count = 0;
    const unicodeMap2 = {};
    while (true) {
      const b0 = bin.read();
      if (b0 == -1) break;
      const b1 = read();
      const b2 = read();
      const b3 = read();
      const k = String.fromCharCode(b0 << 8 | b1);
      const v = b2 << 8 | b3;
      unicodeMap2[k] = v;
      count += 1;
    }
    if (count != numChars) {
      throw count + " != " + numChars;
    }
    return unicodeMap2;
  })();
  const unknownChar = "?".charCodeAt(0);
  return function(s) {
    const bytes = [];
    for (let i = 0; i < s.length; i += 1) {
      const c = s.charCodeAt(i);
      if (c < 128) {
        bytes.push(c);
      } else {
        const b = unicodeMap[s.charAt(i)];
        if (typeof b == "number") {
          if ((b & 255) == b) {
            bytes.push(b);
          } else {
            bytes.push(b >>> 8);
            bytes.push(b & 255);
          }
        } else {
          bytes.push(unknownChar);
        }
      }
    }
    return bytes;
  };
};
var QRMode = {
  MODE_NUMBER: 1 << 0,
  MODE_ALPHA_NUM: 1 << 1,
  MODE_8BIT_BYTE: 1 << 2,
  MODE_KANJI: 1 << 3
};
var QRErrorCorrectionLevel = {
  L: 1,
  M: 0,
  Q: 3,
  H: 2
};
var QRMaskPattern = {
  PATTERN000: 0,
  PATTERN001: 1,
  PATTERN010: 2,
  PATTERN011: 3,
  PATTERN100: 4,
  PATTERN101: 5,
  PATTERN110: 6,
  PATTERN111: 7
};
var QRUtil = (function() {
  const PATTERN_POSITION_TABLE = [
    [],
    [6, 18],
    [6, 22],
    [6, 26],
    [6, 30],
    [6, 34],
    [6, 22, 38],
    [6, 24, 42],
    [6, 26, 46],
    [6, 28, 50],
    [6, 30, 54],
    [6, 32, 58],
    [6, 34, 62],
    [6, 26, 46, 66],
    [6, 26, 48, 70],
    [6, 26, 50, 74],
    [6, 30, 54, 78],
    [6, 30, 56, 82],
    [6, 30, 58, 86],
    [6, 34, 62, 90],
    [6, 28, 50, 72, 94],
    [6, 26, 50, 74, 98],
    [6, 30, 54, 78, 102],
    [6, 28, 54, 80, 106],
    [6, 32, 58, 84, 110],
    [6, 30, 58, 86, 114],
    [6, 34, 62, 90, 118],
    [6, 26, 50, 74, 98, 122],
    [6, 30, 54, 78, 102, 126],
    [6, 26, 52, 78, 104, 130],
    [6, 30, 56, 82, 108, 134],
    [6, 34, 60, 86, 112, 138],
    [6, 30, 58, 86, 114, 142],
    [6, 34, 62, 90, 118, 146],
    [6, 30, 54, 78, 102, 126, 150],
    [6, 24, 50, 76, 102, 128, 154],
    [6, 28, 54, 80, 106, 132, 158],
    [6, 32, 58, 84, 110, 136, 162],
    [6, 26, 54, 82, 110, 138, 166],
    [6, 30, 58, 86, 114, 142, 170]
  ];
  const G15 = 1 << 10 | 1 << 8 | 1 << 5 | 1 << 4 | 1 << 2 | 1 << 1 | 1 << 0;
  const G18 = 1 << 12 | 1 << 11 | 1 << 10 | 1 << 9 | 1 << 8 | 1 << 5 | 1 << 2 | 1 << 0;
  const G15_MASK = 1 << 14 | 1 << 12 | 1 << 10 | 1 << 4 | 1 << 1;
  const _this = {};
  const getBCHDigit = /* @__PURE__ */ __name(function(data) {
    let digit = 0;
    while (data != 0) {
      digit += 1;
      data >>>= 1;
    }
    return digit;
  }, "getBCHDigit");
  _this.getBCHTypeInfo = function(data) {
    let d = data << 10;
    while (getBCHDigit(d) - getBCHDigit(G15) >= 0) {
      d ^= G15 << getBCHDigit(d) - getBCHDigit(G15);
    }
    return (data << 10 | d) ^ G15_MASK;
  };
  _this.getBCHTypeNumber = function(data) {
    let d = data << 12;
    while (getBCHDigit(d) - getBCHDigit(G18) >= 0) {
      d ^= G18 << getBCHDigit(d) - getBCHDigit(G18);
    }
    return data << 12 | d;
  };
  _this.getPatternPosition = function(typeNumber) {
    return PATTERN_POSITION_TABLE[typeNumber - 1];
  };
  _this.getMaskFunction = function(maskPattern) {
    switch (maskPattern) {
      case QRMaskPattern.PATTERN000:
        return function(i, j) {
          return (i + j) % 2 == 0;
        };
      case QRMaskPattern.PATTERN001:
        return function(i, j) {
          return i % 2 == 0;
        };
      case QRMaskPattern.PATTERN010:
        return function(i, j) {
          return j % 3 == 0;
        };
      case QRMaskPattern.PATTERN011:
        return function(i, j) {
          return (i + j) % 3 == 0;
        };
      case QRMaskPattern.PATTERN100:
        return function(i, j) {
          return (Math.floor(i / 2) + Math.floor(j / 3)) % 2 == 0;
        };
      case QRMaskPattern.PATTERN101:
        return function(i, j) {
          return i * j % 2 + i * j % 3 == 0;
        };
      case QRMaskPattern.PATTERN110:
        return function(i, j) {
          return (i * j % 2 + i * j % 3) % 2 == 0;
        };
      case QRMaskPattern.PATTERN111:
        return function(i, j) {
          return (i * j % 3 + (i + j) % 2) % 2 == 0;
        };
      default:
        throw "bad maskPattern:" + maskPattern;
    }
  };
  _this.getErrorCorrectPolynomial = function(errorCorrectLength) {
    let a = qrPolynomial([1], 0);
    for (let i = 0; i < errorCorrectLength; i += 1) {
      a = a.multiply(qrPolynomial([1, QRMath.gexp(i)], 0));
    }
    return a;
  };
  _this.getLengthInBits = function(mode, type) {
    if (1 <= type && type < 10) {
      switch (mode) {
        case QRMode.MODE_NUMBER:
          return 10;
        case QRMode.MODE_ALPHA_NUM:
          return 9;
        case QRMode.MODE_8BIT_BYTE:
          return 8;
        case QRMode.MODE_KANJI:
          return 8;
        default:
          throw "mode:" + mode;
      }
    } else if (type < 27) {
      switch (mode) {
        case QRMode.MODE_NUMBER:
          return 12;
        case QRMode.MODE_ALPHA_NUM:
          return 11;
        case QRMode.MODE_8BIT_BYTE:
          return 16;
        case QRMode.MODE_KANJI:
          return 10;
        default:
          throw "mode:" + mode;
      }
    } else if (type < 41) {
      switch (mode) {
        case QRMode.MODE_NUMBER:
          return 14;
        case QRMode.MODE_ALPHA_NUM:
          return 13;
        case QRMode.MODE_8BIT_BYTE:
          return 16;
        case QRMode.MODE_KANJI:
          return 12;
        default:
          throw "mode:" + mode;
      }
    } else {
      throw "type:" + type;
    }
  };
  _this.getLostPoint = function(qrcode2) {
    const moduleCount = qrcode2.getModuleCount();
    let lostPoint = 0;
    for (let row = 0; row < moduleCount; row += 1) {
      for (let col = 0; col < moduleCount; col += 1) {
        let sameCount = 0;
        const dark = qrcode2.isDark(row, col);
        for (let r = -1; r <= 1; r += 1) {
          if (row + r < 0 || moduleCount <= row + r) {
            continue;
          }
          for (let c = -1; c <= 1; c += 1) {
            if (col + c < 0 || moduleCount <= col + c) {
              continue;
            }
            if (r == 0 && c == 0) {
              continue;
            }
            if (dark == qrcode2.isDark(row + r, col + c)) {
              sameCount += 1;
            }
          }
        }
        if (sameCount > 5) {
          lostPoint += 3 + sameCount - 5;
        }
      }
    }
    ;
    for (let row = 0; row < moduleCount - 1; row += 1) {
      for (let col = 0; col < moduleCount - 1; col += 1) {
        let count = 0;
        if (qrcode2.isDark(row, col)) count += 1;
        if (qrcode2.isDark(row + 1, col)) count += 1;
        if (qrcode2.isDark(row, col + 1)) count += 1;
        if (qrcode2.isDark(row + 1, col + 1)) count += 1;
        if (count == 0 || count == 4) {
          lostPoint += 3;
        }
      }
    }
    for (let row = 0; row < moduleCount; row += 1) {
      for (let col = 0; col < moduleCount - 6; col += 1) {
        if (qrcode2.isDark(row, col) && !qrcode2.isDark(row, col + 1) && qrcode2.isDark(row, col + 2) && qrcode2.isDark(row, col + 3) && qrcode2.isDark(row, col + 4) && !qrcode2.isDark(row, col + 5) && qrcode2.isDark(row, col + 6)) {
          lostPoint += 40;
        }
      }
    }
    for (let col = 0; col < moduleCount; col += 1) {
      for (let row = 0; row < moduleCount - 6; row += 1) {
        if (qrcode2.isDark(row, col) && !qrcode2.isDark(row + 1, col) && qrcode2.isDark(row + 2, col) && qrcode2.isDark(row + 3, col) && qrcode2.isDark(row + 4, col) && !qrcode2.isDark(row + 5, col) && qrcode2.isDark(row + 6, col)) {
          lostPoint += 40;
        }
      }
    }
    let darkCount = 0;
    for (let col = 0; col < moduleCount; col += 1) {
      for (let row = 0; row < moduleCount; row += 1) {
        if (qrcode2.isDark(row, col)) {
          darkCount += 1;
        }
      }
    }
    const ratio = Math.abs(100 * darkCount / moduleCount / moduleCount - 50) / 5;
    lostPoint += ratio * 10;
    return lostPoint;
  };
  return _this;
})();
var QRMath = (function() {
  const EXP_TABLE = new Array(256);
  const LOG_TABLE = new Array(256);
  for (let i = 0; i < 8; i += 1) {
    EXP_TABLE[i] = 1 << i;
  }
  for (let i = 8; i < 256; i += 1) {
    EXP_TABLE[i] = EXP_TABLE[i - 4] ^ EXP_TABLE[i - 5] ^ EXP_TABLE[i - 6] ^ EXP_TABLE[i - 8];
  }
  for (let i = 0; i < 255; i += 1) {
    LOG_TABLE[EXP_TABLE[i]] = i;
  }
  const _this = {};
  _this.glog = function(n) {
    if (n < 1) {
      throw "glog(" + n + ")";
    }
    return LOG_TABLE[n];
  };
  _this.gexp = function(n) {
    while (n < 0) {
      n += 255;
    }
    while (n >= 256) {
      n -= 255;
    }
    return EXP_TABLE[n];
  };
  return _this;
})();
var qrPolynomial = /* @__PURE__ */ __name(function(num, shift) {
  if (typeof num.length == "undefined") {
    throw num.length + "/" + shift;
  }
  const _num = (function() {
    let offset = 0;
    while (offset < num.length && num[offset] == 0) {
      offset += 1;
    }
    const _num2 = new Array(num.length - offset + shift);
    for (let i = 0; i < num.length - offset; i += 1) {
      _num2[i] = num[i + offset];
    }
    return _num2;
  })();
  const _this = {};
  _this.getAt = function(index) {
    return _num[index];
  };
  _this.getLength = function() {
    return _num.length;
  };
  _this.multiply = function(e) {
    const num2 = new Array(_this.getLength() + e.getLength() - 1);
    for (let i = 0; i < _this.getLength(); i += 1) {
      for (let j = 0; j < e.getLength(); j += 1) {
        num2[i + j] ^= QRMath.gexp(QRMath.glog(_this.getAt(i)) + QRMath.glog(e.getAt(j)));
      }
    }
    return qrPolynomial(num2, 0);
  };
  _this.mod = function(e) {
    if (_this.getLength() - e.getLength() < 0) {
      return _this;
    }
    const ratio = QRMath.glog(_this.getAt(0)) - QRMath.glog(e.getAt(0));
    const num2 = new Array(_this.getLength());
    for (let i = 0; i < _this.getLength(); i += 1) {
      num2[i] = _this.getAt(i);
    }
    for (let i = 0; i < e.getLength(); i += 1) {
      num2[i] ^= QRMath.gexp(QRMath.glog(e.getAt(i)) + ratio);
    }
    return qrPolynomial(num2, 0).mod(e);
  };
  return _this;
}, "qrPolynomial");
var QRRSBlock = (function() {
  const RS_BLOCK_TABLE = [
    // L
    // M
    // Q
    // H
    // 1
    [1, 26, 19],
    [1, 26, 16],
    [1, 26, 13],
    [1, 26, 9],
    // 2
    [1, 44, 34],
    [1, 44, 28],
    [1, 44, 22],
    [1, 44, 16],
    // 3
    [1, 70, 55],
    [1, 70, 44],
    [2, 35, 17],
    [2, 35, 13],
    // 4
    [1, 100, 80],
    [2, 50, 32],
    [2, 50, 24],
    [4, 25, 9],
    // 5
    [1, 134, 108],
    [2, 67, 43],
    [2, 33, 15, 2, 34, 16],
    [2, 33, 11, 2, 34, 12],
    // 6
    [2, 86, 68],
    [4, 43, 27],
    [4, 43, 19],
    [4, 43, 15],
    // 7
    [2, 98, 78],
    [4, 49, 31],
    [2, 32, 14, 4, 33, 15],
    [4, 39, 13, 1, 40, 14],
    // 8
    [2, 121, 97],
    [2, 60, 38, 2, 61, 39],
    [4, 40, 18, 2, 41, 19],
    [4, 40, 14, 2, 41, 15],
    // 9
    [2, 146, 116],
    [3, 58, 36, 2, 59, 37],
    [4, 36, 16, 4, 37, 17],
    [4, 36, 12, 4, 37, 13],
    // 10
    [2, 86, 68, 2, 87, 69],
    [4, 69, 43, 1, 70, 44],
    [6, 43, 19, 2, 44, 20],
    [6, 43, 15, 2, 44, 16],
    // 11
    [4, 101, 81],
    [1, 80, 50, 4, 81, 51],
    [4, 50, 22, 4, 51, 23],
    [3, 36, 12, 8, 37, 13],
    // 12
    [2, 116, 92, 2, 117, 93],
    [6, 58, 36, 2, 59, 37],
    [4, 46, 20, 6, 47, 21],
    [7, 42, 14, 4, 43, 15],
    // 13
    [4, 133, 107],
    [8, 59, 37, 1, 60, 38],
    [8, 44, 20, 4, 45, 21],
    [12, 33, 11, 4, 34, 12],
    // 14
    [3, 145, 115, 1, 146, 116],
    [4, 64, 40, 5, 65, 41],
    [11, 36, 16, 5, 37, 17],
    [11, 36, 12, 5, 37, 13],
    // 15
    [5, 109, 87, 1, 110, 88],
    [5, 65, 41, 5, 66, 42],
    [5, 54, 24, 7, 55, 25],
    [11, 36, 12, 7, 37, 13],
    // 16
    [5, 122, 98, 1, 123, 99],
    [7, 73, 45, 3, 74, 46],
    [15, 43, 19, 2, 44, 20],
    [3, 45, 15, 13, 46, 16],
    // 17
    [1, 135, 107, 5, 136, 108],
    [10, 74, 46, 1, 75, 47],
    [1, 50, 22, 15, 51, 23],
    [2, 42, 14, 17, 43, 15],
    // 18
    [5, 150, 120, 1, 151, 121],
    [9, 69, 43, 4, 70, 44],
    [17, 50, 22, 1, 51, 23],
    [2, 42, 14, 19, 43, 15],
    // 19
    [3, 141, 113, 4, 142, 114],
    [3, 70, 44, 11, 71, 45],
    [17, 47, 21, 4, 48, 22],
    [9, 39, 13, 16, 40, 14],
    // 20
    [3, 135, 107, 5, 136, 108],
    [3, 67, 41, 13, 68, 42],
    [15, 54, 24, 5, 55, 25],
    [15, 43, 15, 10, 44, 16],
    // 21
    [4, 144, 116, 4, 145, 117],
    [17, 68, 42],
    [17, 50, 22, 6, 51, 23],
    [19, 46, 16, 6, 47, 17],
    // 22
    [2, 139, 111, 7, 140, 112],
    [17, 74, 46],
    [7, 54, 24, 16, 55, 25],
    [34, 37, 13],
    // 23
    [4, 151, 121, 5, 152, 122],
    [4, 75, 47, 14, 76, 48],
    [11, 54, 24, 14, 55, 25],
    [16, 45, 15, 14, 46, 16],
    // 24
    [6, 147, 117, 4, 148, 118],
    [6, 73, 45, 14, 74, 46],
    [11, 54, 24, 16, 55, 25],
    [30, 46, 16, 2, 47, 17],
    // 25
    [8, 132, 106, 4, 133, 107],
    [8, 75, 47, 13, 76, 48],
    [7, 54, 24, 22, 55, 25],
    [22, 45, 15, 13, 46, 16],
    // 26
    [10, 142, 114, 2, 143, 115],
    [19, 74, 46, 4, 75, 47],
    [28, 50, 22, 6, 51, 23],
    [33, 46, 16, 4, 47, 17],
    // 27
    [8, 152, 122, 4, 153, 123],
    [22, 73, 45, 3, 74, 46],
    [8, 53, 23, 26, 54, 24],
    [12, 45, 15, 28, 46, 16],
    // 28
    [3, 147, 117, 10, 148, 118],
    [3, 73, 45, 23, 74, 46],
    [4, 54, 24, 31, 55, 25],
    [11, 45, 15, 31, 46, 16],
    // 29
    [7, 146, 116, 7, 147, 117],
    [21, 73, 45, 7, 74, 46],
    [1, 53, 23, 37, 54, 24],
    [19, 45, 15, 26, 46, 16],
    // 30
    [5, 145, 115, 10, 146, 116],
    [19, 75, 47, 10, 76, 48],
    [15, 54, 24, 25, 55, 25],
    [23, 45, 15, 25, 46, 16],
    // 31
    [13, 145, 115, 3, 146, 116],
    [2, 74, 46, 29, 75, 47],
    [42, 54, 24, 1, 55, 25],
    [23, 45, 15, 28, 46, 16],
    // 32
    [17, 145, 115],
    [10, 74, 46, 23, 75, 47],
    [10, 54, 24, 35, 55, 25],
    [19, 45, 15, 35, 46, 16],
    // 33
    [17, 145, 115, 1, 146, 116],
    [14, 74, 46, 21, 75, 47],
    [29, 54, 24, 19, 55, 25],
    [11, 45, 15, 46, 46, 16],
    // 34
    [13, 145, 115, 6, 146, 116],
    [14, 74, 46, 23, 75, 47],
    [44, 54, 24, 7, 55, 25],
    [59, 46, 16, 1, 47, 17],
    // 35
    [12, 151, 121, 7, 152, 122],
    [12, 75, 47, 26, 76, 48],
    [39, 54, 24, 14, 55, 25],
    [22, 45, 15, 41, 46, 16],
    // 36
    [6, 151, 121, 14, 152, 122],
    [6, 75, 47, 34, 76, 48],
    [46, 54, 24, 10, 55, 25],
    [2, 45, 15, 64, 46, 16],
    // 37
    [17, 152, 122, 4, 153, 123],
    [29, 74, 46, 14, 75, 47],
    [49, 54, 24, 10, 55, 25],
    [24, 45, 15, 46, 46, 16],
    // 38
    [4, 152, 122, 18, 153, 123],
    [13, 74, 46, 32, 75, 47],
    [48, 54, 24, 14, 55, 25],
    [42, 45, 15, 32, 46, 16],
    // 39
    [20, 147, 117, 4, 148, 118],
    [40, 75, 47, 7, 76, 48],
    [43, 54, 24, 22, 55, 25],
    [10, 45, 15, 67, 46, 16],
    // 40
    [19, 148, 118, 6, 149, 119],
    [18, 75, 47, 31, 76, 48],
    [34, 54, 24, 34, 55, 25],
    [20, 45, 15, 61, 46, 16]
  ];
  const qrRSBlock = /* @__PURE__ */ __name(function(totalCount, dataCount) {
    const _this2 = {};
    _this2.totalCount = totalCount;
    _this2.dataCount = dataCount;
    return _this2;
  }, "qrRSBlock");
  const _this = {};
  const getRsBlockTable = /* @__PURE__ */ __name(function(typeNumber, errorCorrectionLevel) {
    switch (errorCorrectionLevel) {
      case QRErrorCorrectionLevel.L:
        return RS_BLOCK_TABLE[(typeNumber - 1) * 4 + 0];
      case QRErrorCorrectionLevel.M:
        return RS_BLOCK_TABLE[(typeNumber - 1) * 4 + 1];
      case QRErrorCorrectionLevel.Q:
        return RS_BLOCK_TABLE[(typeNumber - 1) * 4 + 2];
      case QRErrorCorrectionLevel.H:
        return RS_BLOCK_TABLE[(typeNumber - 1) * 4 + 3];
      default:
        return void 0;
    }
  }, "getRsBlockTable");
  _this.getRSBlocks = function(typeNumber, errorCorrectionLevel) {
    const rsBlock = getRsBlockTable(typeNumber, errorCorrectionLevel);
    if (typeof rsBlock == "undefined") {
      throw "bad rs block @ typeNumber:" + typeNumber + "/errorCorrectionLevel:" + errorCorrectionLevel;
    }
    const length = rsBlock.length / 3;
    const list = [];
    for (let i = 0; i < length; i += 1) {
      const count = rsBlock[i * 3 + 0];
      const totalCount = rsBlock[i * 3 + 1];
      const dataCount = rsBlock[i * 3 + 2];
      for (let j = 0; j < count; j += 1) {
        list.push(qrRSBlock(totalCount, dataCount));
      }
    }
    return list;
  };
  return _this;
})();
var qrBitBuffer = /* @__PURE__ */ __name(function() {
  const _buffer = [];
  let _length = 0;
  const _this = {};
  _this.getBuffer = function() {
    return _buffer;
  };
  _this.getAt = function(index) {
    const bufIndex = Math.floor(index / 8);
    return (_buffer[bufIndex] >>> 7 - index % 8 & 1) == 1;
  };
  _this.put = function(num, length) {
    for (let i = 0; i < length; i += 1) {
      _this.putBit((num >>> length - i - 1 & 1) == 1);
    }
  };
  _this.getLengthInBits = function() {
    return _length;
  };
  _this.putBit = function(bit) {
    const bufIndex = Math.floor(_length / 8);
    if (_buffer.length <= bufIndex) {
      _buffer.push(0);
    }
    if (bit) {
      _buffer[bufIndex] |= 128 >>> _length % 8;
    }
    _length += 1;
  };
  return _this;
}, "qrBitBuffer");
var qrNumber = /* @__PURE__ */ __name(function(data) {
  const _mode = QRMode.MODE_NUMBER;
  const _data = data;
  const _this = {};
  _this.getMode = function() {
    return _mode;
  };
  _this.getLength = function(buffer) {
    return _data.length;
  };
  _this.write = function(buffer) {
    const data2 = _data;
    let i = 0;
    while (i + 2 < data2.length) {
      buffer.put(strToNum(data2.substring(i, i + 3)), 10);
      i += 3;
    }
    if (i < data2.length) {
      if (data2.length - i == 1) {
        buffer.put(strToNum(data2.substring(i, i + 1)), 4);
      } else if (data2.length - i == 2) {
        buffer.put(strToNum(data2.substring(i, i + 2)), 7);
      }
    }
  };
  const strToNum = /* @__PURE__ */ __name(function(s) {
    let num = 0;
    for (let i = 0; i < s.length; i += 1) {
      num = num * 10 + chatToNum(s.charAt(i));
    }
    return num;
  }, "strToNum");
  const chatToNum = /* @__PURE__ */ __name(function(c) {
    if ("0" <= c && c <= "9") {
      return c.charCodeAt(0) - "0".charCodeAt(0);
    }
    throw "illegal char :" + c;
  }, "chatToNum");
  return _this;
}, "qrNumber");
var qrAlphaNum = /* @__PURE__ */ __name(function(data) {
  const _mode = QRMode.MODE_ALPHA_NUM;
  const _data = data;
  const _this = {};
  _this.getMode = function() {
    return _mode;
  };
  _this.getLength = function(buffer) {
    return _data.length;
  };
  _this.write = function(buffer) {
    const s = _data;
    let i = 0;
    while (i + 1 < s.length) {
      buffer.put(
        getCode(s.charAt(i)) * 45 + getCode(s.charAt(i + 1)),
        11
      );
      i += 2;
    }
    if (i < s.length) {
      buffer.put(getCode(s.charAt(i)), 6);
    }
  };
  const getCode = /* @__PURE__ */ __name(function(c) {
    if ("0" <= c && c <= "9") {
      return c.charCodeAt(0) - "0".charCodeAt(0);
    } else if ("A" <= c && c <= "Z") {
      return c.charCodeAt(0) - "A".charCodeAt(0) + 10;
    } else {
      switch (c) {
        case " ":
          return 36;
        case "$":
          return 37;
        case "%":
          return 38;
        case "*":
          return 39;
        case "+":
          return 40;
        case "-":
          return 41;
        case ".":
          return 42;
        case "/":
          return 43;
        case ":":
          return 44;
        default:
          throw "illegal char :" + c;
      }
    }
  }, "getCode");
  return _this;
}, "qrAlphaNum");
var qr8BitByte = /* @__PURE__ */ __name(function(data) {
  const _mode = QRMode.MODE_8BIT_BYTE;
  const _data = data;
  const _bytes = qrcode.stringToBytes(data);
  const _this = {};
  _this.getMode = function() {
    return _mode;
  };
  _this.getLength = function(buffer) {
    return _bytes.length;
  };
  _this.write = function(buffer) {
    for (let i = 0; i < _bytes.length; i += 1) {
      buffer.put(_bytes[i], 8);
    }
  };
  return _this;
}, "qr8BitByte");
var qrKanji = /* @__PURE__ */ __name(function(data) {
  const _mode = QRMode.MODE_KANJI;
  const _data = data;
  const stringToBytes2 = qrcode.stringToBytes;
  !(function(c, code) {
    const test = stringToBytes2(c);
    if (test.length != 2 || (test[0] << 8 | test[1]) != code) {
      throw "sjis not supported.";
    }
  })("\u53CB", 38726);
  const _bytes = stringToBytes2(data);
  const _this = {};
  _this.getMode = function() {
    return _mode;
  };
  _this.getLength = function(buffer) {
    return ~~(_bytes.length / 2);
  };
  _this.write = function(buffer) {
    const data2 = _bytes;
    let i = 0;
    while (i + 1 < data2.length) {
      let c = (255 & data2[i]) << 8 | 255 & data2[i + 1];
      if (33088 <= c && c <= 40956) {
        c -= 33088;
      } else if (57408 <= c && c <= 60351) {
        c -= 49472;
      } else {
        throw "illegal char at " + (i + 1) + "/" + c;
      }
      c = (c >>> 8 & 255) * 192 + (c & 255);
      buffer.put(c, 13);
      i += 2;
    }
    if (i < data2.length) {
      throw "illegal char at " + (i + 1);
    }
  };
  return _this;
}, "qrKanji");
var byteArrayOutputStream = /* @__PURE__ */ __name(function() {
  const _bytes = [];
  const _this = {};
  _this.writeByte = function(b) {
    _bytes.push(b & 255);
  };
  _this.writeShort = function(i) {
    _this.writeByte(i);
    _this.writeByte(i >>> 8);
  };
  _this.writeBytes = function(b, off, len) {
    off = off || 0;
    len = len || b.length;
    for (let i = 0; i < len; i += 1) {
      _this.writeByte(b[i + off]);
    }
  };
  _this.writeString = function(s) {
    for (let i = 0; i < s.length; i += 1) {
      _this.writeByte(s.charCodeAt(i));
    }
  };
  _this.toByteArray = function() {
    return _bytes;
  };
  _this.toString = function() {
    let s = "";
    s += "[";
    for (let i = 0; i < _bytes.length; i += 1) {
      if (i > 0) {
        s += ",";
      }
      s += _bytes[i];
    }
    s += "]";
    return s;
  };
  return _this;
}, "byteArrayOutputStream");
var base64EncodeOutputStream = /* @__PURE__ */ __name(function() {
  let _buffer = 0;
  let _buflen = 0;
  let _length = 0;
  let _base64 = "";
  const _this = {};
  const writeEncoded = /* @__PURE__ */ __name(function(b) {
    _base64 += String.fromCharCode(encode(b & 63));
  }, "writeEncoded");
  const encode = /* @__PURE__ */ __name(function(n) {
    if (n < 0) {
      throw "n:" + n;
    } else if (n < 26) {
      return 65 + n;
    } else if (n < 52) {
      return 97 + (n - 26);
    } else if (n < 62) {
      return 48 + (n - 52);
    } else if (n == 62) {
      return 43;
    } else if (n == 63) {
      return 47;
    } else {
      throw "n:" + n;
    }
  }, "encode");
  _this.writeByte = function(n) {
    _buffer = _buffer << 8 | n & 255;
    _buflen += 8;
    _length += 1;
    while (_buflen >= 6) {
      writeEncoded(_buffer >>> _buflen - 6);
      _buflen -= 6;
    }
  };
  _this.flush = function() {
    if (_buflen > 0) {
      writeEncoded(_buffer << 6 - _buflen);
      _buffer = 0;
      _buflen = 0;
    }
    if (_length % 3 != 0) {
      const padlen = 3 - _length % 3;
      for (let i = 0; i < padlen; i += 1) {
        _base64 += "=";
      }
    }
  };
  _this.toString = function() {
    return _base64;
  };
  return _this;
}, "base64EncodeOutputStream");
var base64DecodeInputStream = /* @__PURE__ */ __name(function(str) {
  const _str = str;
  let _pos = 0;
  let _buffer = 0;
  let _buflen = 0;
  const _this = {};
  _this.read = function() {
    while (_buflen < 8) {
      if (_pos >= _str.length) {
        if (_buflen == 0) {
          return -1;
        }
        throw "unexpected end of file./" + _buflen;
      }
      const c = _str.charAt(_pos);
      _pos += 1;
      if (c == "=") {
        _buflen = 0;
        return -1;
      } else if (c.match(/^\s$/)) {
        continue;
      }
      _buffer = _buffer << 6 | decode(c.charCodeAt(0));
      _buflen += 6;
    }
    const n = _buffer >>> _buflen - 8 & 255;
    _buflen -= 8;
    return n;
  };
  const decode = /* @__PURE__ */ __name(function(c) {
    if (65 <= c && c <= 90) {
      return c - 65;
    } else if (97 <= c && c <= 122) {
      return c - 97 + 26;
    } else if (48 <= c && c <= 57) {
      return c - 48 + 52;
    } else if (c == 43) {
      return 62;
    } else if (c == 47) {
      return 63;
    } else {
      throw "c:" + c;
    }
  }, "decode");
  return _this;
}, "base64DecodeInputStream");
var gifImage = /* @__PURE__ */ __name(function(width, height) {
  const _width = width;
  const _height = height;
  const _data = new Array(width * height);
  const _this = {};
  _this.setPixel = function(x, y, pixel) {
    _data[y * _width + x] = pixel;
  };
  _this.write = function(out) {
    out.writeString("GIF87a");
    out.writeShort(_width);
    out.writeShort(_height);
    out.writeByte(128);
    out.writeByte(0);
    out.writeByte(0);
    out.writeByte(0);
    out.writeByte(0);
    out.writeByte(0);
    out.writeByte(255);
    out.writeByte(255);
    out.writeByte(255);
    out.writeString(",");
    out.writeShort(0);
    out.writeShort(0);
    out.writeShort(_width);
    out.writeShort(_height);
    out.writeByte(0);
    const lzwMinCodeSize = 2;
    const raster = getLZWRaster(lzwMinCodeSize);
    out.writeByte(lzwMinCodeSize);
    let offset = 0;
    while (raster.length - offset > 255) {
      out.writeByte(255);
      out.writeBytes(raster, offset, 255);
      offset += 255;
    }
    out.writeByte(raster.length - offset);
    out.writeBytes(raster, offset, raster.length - offset);
    out.writeByte(0);
    out.writeString(";");
  };
  const bitOutputStream = /* @__PURE__ */ __name(function(out) {
    const _out = out;
    let _bitLength = 0;
    let _bitBuffer = 0;
    const _this2 = {};
    _this2.write = function(data, length) {
      if (data >>> length != 0) {
        throw "length over";
      }
      while (_bitLength + length >= 8) {
        _out.writeByte(255 & (data << _bitLength | _bitBuffer));
        length -= 8 - _bitLength;
        data >>>= 8 - _bitLength;
        _bitBuffer = 0;
        _bitLength = 0;
      }
      _bitBuffer = data << _bitLength | _bitBuffer;
      _bitLength = _bitLength + length;
    };
    _this2.flush = function() {
      if (_bitLength > 0) {
        _out.writeByte(_bitBuffer);
      }
    };
    return _this2;
  }, "bitOutputStream");
  const getLZWRaster = /* @__PURE__ */ __name(function(lzwMinCodeSize) {
    const clearCode = 1 << lzwMinCodeSize;
    const endCode = (1 << lzwMinCodeSize) + 1;
    let bitLength = lzwMinCodeSize + 1;
    const table = lzwTable();
    for (let i = 0; i < clearCode; i += 1) {
      table.add(String.fromCharCode(i));
    }
    table.add(String.fromCharCode(clearCode));
    table.add(String.fromCharCode(endCode));
    const byteOut = byteArrayOutputStream();
    const bitOut = bitOutputStream(byteOut);
    bitOut.write(clearCode, bitLength);
    let dataIndex = 0;
    let s = String.fromCharCode(_data[dataIndex]);
    dataIndex += 1;
    while (dataIndex < _data.length) {
      const c = String.fromCharCode(_data[dataIndex]);
      dataIndex += 1;
      if (table.contains(s + c)) {
        s = s + c;
      } else {
        bitOut.write(table.indexOf(s), bitLength);
        if (table.size() < 4095) {
          if (table.size() == 1 << bitLength) {
            bitLength += 1;
          }
          table.add(s + c);
        }
        s = c;
      }
    }
    bitOut.write(table.indexOf(s), bitLength);
    bitOut.write(endCode, bitLength);
    bitOut.flush();
    return byteOut.toByteArray();
  }, "getLZWRaster");
  const lzwTable = /* @__PURE__ */ __name(function() {
    const _map = {};
    let _size = 0;
    const _this2 = {};
    _this2.add = function(key) {
      if (_this2.contains(key)) {
        throw "dup key:" + key;
      }
      _map[key] = _size;
      _size += 1;
    };
    _this2.size = function() {
      return _size;
    };
    _this2.indexOf = function(key) {
      return _map[key];
    };
    _this2.contains = function(key) {
      return typeof _map[key] != "undefined";
    };
    return _this2;
  }, "lzwTable");
  return _this;
}, "gifImage");
var createDataURL = /* @__PURE__ */ __name(function(width, height, getPixel) {
  const gif = gifImage(width, height);
  for (let y = 0; y < height; y += 1) {
    for (let x = 0; x < width; x += 1) {
      gif.setPixel(x, y, getPixel(x, y));
    }
  }
  const b = byteArrayOutputStream();
  gif.write(b);
  const base64 = base64EncodeOutputStream();
  const bytes = b.toByteArray();
  for (let i = 0; i < bytes.length; i += 1) {
    base64.writeByte(bytes[i]);
  }
  base64.flush();
  return "data:image/gif;base64," + base64;
}, "createDataURL");
var qrcode_default = qrcode;
var stringToBytes = qrcode.stringToBytes;

// worker.js
var EBAY_CACHE_TTL_DAYS = 7;
// BrickEconomy's real cap is 100 requests/day + 4/min -- shared across every
// install of the app, with no per-user quota concept at all (eBay's own
// 1350/month cap, by contrast, is ~30-45x more generous). Cap set to 90, not
// 100, same safety-margin philosophy as EBAY_MONTHLY_CAP below stopping
// short of eBay's real ceiling. 30-day cache TTL (not eBay's 7) since
// minifig market values move far slower than set prices, and every day of
// extra cache life is a day this tiny budget isn't touched at all. Per-
// minute pacing is enforced via brickeconomy_usage.last_call_at rather than
// a constant here -- see handleMinifigValue.
var MINIFIG_VALUE_TTL_DAYS = 30;
var BRICKECONOMY_DAILY_CAP = 90;
var BRICKECONOMY_MIN_GAP_MS = 15e3;
var DAILY_SEED_LIMIT = 40;
// Brickset's own docs (brickset.com/article/52666) describe a 100
// getSets-calls/day default tier -- but 2026-08-16 live testing against
// this app's REAL key (env.BRICKSET_KEY, confirmed via `wrangler secret
// list` to actually be set, not just the code's hardcoded fallback) put
// 110 calls through in one day with zero errors, so that generic-docs
// number doesn't describe this key's actual ceiling (higher tier, or no
// hard synchronous enforcement -- can't tell which from here). Rather
// than guess another number, this is now a generous ceiling that
// shouldn't practically bind under normal operation -- the real safety
// net is watching seed_errors (already auto-logged on any non-200
// Brickset response) for the first actual sign of throttling, not this
// constant. If seed_errors ever shows a real rate-limit-shaped failure,
// come back and lower this based on that real evidence.
// Tracked via brickset_usage below, real API CALLS -- not the same number
// as barcode_cache row growth, since one successful call can insert up to
// 2 rows (a set's UPC and EAN barcodes are separate INSERTs).
var BRICKSET_SEED_DAILY_BUDGET = 500;
var EBAY_HOST = "ebay-average-selling-price.p.rapidapi.com";
var BRICKSET_KEY_FALLBACK = "3-Dwg8-SY9s-4VdM8";
var RB_DISCOVERY_PAGE_SIZE = 50;
// Cap on consecutive discovery pages walked in one runSeedBatch invocation
// when every page keeps coming back with nothing new (e.g. paging through
// a stretch of already-fully-seeded or pre-MIN_YEAR sets) -- added
// 2026-08-26 so a dry spell doesn't stall discovery for good, only bounded
// so one cron tick can't run away. Each page costs exactly one fetch() to
// Rebrickable (rbFetch has no internal retry), so 40 stays comfortably
// under Workers' per-invocation subrequest ceiling even before whatever
// runSeedBatch's own BrickSet loop needs afterward.
var MAX_DISCOVERY_ATTEMPTS_PER_RUN = 40;
var MIN_YEAR = 0;
var BRICKSET_DELAY_MS = 2e3;
var MONTHLY_CATCHUP_PAGES = 4;
var MONTHLY_CATCHUP_DAY_CUTOFF = 3;
var DEAL_CRON = "0 */6 * * *";
var ALLOWED = ["rebrickable.com/api", "api.brickowl.com"];
var COMMUNITY_SUBMIT_COOLDOWN_MS = 6 * 60 * 60 * 1e3;
var TRUSTED_SUBMIT_COOLDOWN_MS = 2 * 60 * 60 * 1e3;
var BRIKS_PER_LIKE = 1;
var COMMUNITY_POST_LIFETIME_MS = 6 * 24 * 60 * 60 * 1e3;
// Empty: Amazon declined the partner application in September 2026.
var AMAZON_TAG = "";
var EBAY_CAMPAIGN_ID = "5339171029";
var CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, x-rapidapi-key, x-rapidapi-host, x-brikstax-secret"
};
var json = /* @__PURE__ */ __name((data, status = 200) => new Response(JSON.stringify(data), {
  status,
  headers: { "Content-Type": "application/json", ...CORS }
}), "json");
var err = /* @__PURE__ */ __name((msg, status = 400) => json({ error: msg }, status), "err");
// Shared admin-secret check -- was copy-pasted inline (header-only) at 11
// separate call sites before this (a code review flagged the duplication).
// Also fixes a real usability gap that duplication caused: the two newest
// gated endpoints (/seed/status, /seed/run, /seed/errors, /admin/activity)
// broke "just visit the URL in a browser" for anyone who'd bookmarked them,
// since a plain browser request can't set a custom header. A `?secret=`
// query param is checked as a fallback specifically so that stays possible
// -- this is still not public (nobody gets in without knowing the value),
// just reachable without an HTTP client that can set headers.
function checkAdminSecret(request, env) {
  const expected = env.NEWS_SECRET || "brikstax2026";
  const headerSecret = request.headers.get("x-brikstax-secret");
  if (headerSecret === expected) return true;
  try {
    return new URL(request.url).searchParams.get("secret") === expected;
  } catch {
    return false;
  }
}
__name(checkAdminSecret, "checkAdminSecret");
var _rbKeyIdx = 0;
function nextRbKey(env) {
  const keys = [env.RB_KEY, env.RB_KEY2, env.RB_KEY3].filter(Boolean);
  if (keys.length === 0) return null;
  const key = keys[_rbKeyIdx % keys.length];
  _rbKeyIdx++;
  return key;
}
__name(nextRbKey, "nextRbKey");
async function rbFetch(pathOrUrl, env) {
  const key = nextRbKey(env);
  if (!key) throw new Error("No Rebrickable key configured");
  const url = pathOrUrl.startsWith("http") ? pathOrUrl : `https://rebrickable.com/api/v3/lego/${pathOrUrl}`;
  return fetch(url, { headers: { Authorization: `key ${key}`, Accept: "application/json" } });
}
__name(rbFetch, "rbFetch");
async function handleFeatureFlags(env) {
  return json({
    community_feed: env.FEATURE_COMMUNITY_FEED === "true",
    scanner: env.FEATURE_SCANNER === "true",
    community_banner: env.COMMUNITY_BANNER || null,
    // Gates PushService's silent, automatic permission request (no Settings
    // toggle -- see push_service.dart's own doc comment). Off by default so
    // real users stay untouched by Firebase entirely; flip to "true" via
    // `wrangler secret put` / dashboard env var, same mechanism as the two
    // flags above, no app update needed. DevMode users get this regardless
    // of this flag (see PushService.maybeAutoActivate).
    push_notifications: env.FEATURE_PUSH_NOTIFICATIONS === "true",
    // Gates only the BrickEconomy value-fetch button (see
    // minifig_service.dart/FeatureFlagService.minifigValuesEnabled) --
    // catalog browsing (Rebrickable, free/embedded-key) works regardless of
    // this flag. Stays "false" until BRICKECONOMY_KEY is provisioned via
    // `wrangler secret put` and confirmed working -- see handleMinifigValue's
    // own "API key not configured" guard for the failure mode this prevents.
    minifig_values: env.FEATURE_MINIFIG_VALUES === "true",
    // Shows Invite a friend (Den and Settings). Off until its update is out.
    invites: env.FEATURE_INVITES === "true"
  });
}
__name(handleFeatureFlags, "handleFeatureFlags");
// Schema changed 2026-08-23: version used to be the PRIMARY KEY, meaning
// exactly one announcement could ever exist per app version. Real user
// feedback: "why would only one popup show per version?" -- there's no
// good reason a release can't have multiple distinct announcements, each
// shown once on its own. id is now the real primary key; version is a
// plain filter column multiple rows can share. The old single-entry table
// was dropped outright rather than migrated in place (nothing but test
// data existed in it at the time -- this system predates any real release
// using it).
async function ensureWhatsNewTable(env) {
  try {
    await env.PRICE_CACHE.prepare(
      "CREATE TABLE IF NOT EXISTS whats_new_quests (id TEXT PRIMARY KEY, version TEXT NOT NULL, quest_title TEXT NOT NULL, tasks_json TEXT NOT NULL, reward_cosmetic_id TEXT NOT NULL, updated_at INTEGER NOT NULL)"
    ).run();
  } catch (e) {
    console.error("ensureWhatsNewTable failed:", e.message);
  }
  // Added 2026-08-26: optional "go live" date (YYYY-MM-DD, UTC), so several
  // quests can be authored/published ahead of time and only actually turn
  // on once their date arrives -- see handleWhatsNewGet's filter below.
  // NULL (every row published before this column existed, or any row
  // where it's left blank) means "active immediately," preserving the old
  // behavior exactly. Same ALTER-wrapped-in-try/catch shape as
  // ensureMonthlyCatchupColumn -- SQLite errors on re-adding an existing
  // column, so this is safe to call every time rather than needing a
  // one-shot migration flag.
  try {
    await env.PRICE_CACHE.prepare(
      "ALTER TABLE whats_new_quests ADD COLUMN active_at TEXT"
    ).run();
  } catch (_) {
  }
  // Added 2026-08-26 (same day, follow-up request): optional expiry date,
  // same YYYY-MM-DD/UTC/NULL-means-unset shape as active_at. Multiple
  // quests overlapping in time was already supported before this (the
  // version filter below has never had a LIMIT 1 or any uniqueness
  // constraint) -- ends_at just adds a second independent boundary on top,
  // it doesn't change that several quests can satisfy both filters at once.
  try {
    await env.PRICE_CACHE.prepare(
      "ALTER TABLE whats_new_quests ADD COLUMN ends_at TEXT"
    ).run();
  } catch (_) {
  }
}
__name(ensureWhatsNewTable, "ensureWhatsNewTable");
function whatsNewRowToEntry(row) {
  return {
    id: row.id,
    version: row.version,
    questTitle: row.quest_title,
    tasks: JSON.parse(row.tasks_json),
    rewardCosmeticId: row.reward_cosmetic_id,
    activeAt: row.active_at || null,
    endsAt: row.ends_at || null,
    updatedAt: row.updated_at
  };
}
__name(whatsNewRowToEntry, "whatsNewRowToEntry");
async function handleWhatsNewGet(url, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  await ensureWhatsNewTable(env);
  const version = url.searchParams.get("version");
  if (!version) return err("Missing version param");
  try {
    // today's UTC date as YYYY-MM-DD -- ISO date strings sort/compare
    // lexicographically the same as chronologically, so a plain <=/>=
    // works. NULL active_at/ends_at (unset, or published before these
    // columns existed) means "no boundary on that side," matching
    // pre-scheduling behavior exactly. No LIMIT/uniqueness here -- any
    // number of quests can satisfy both bounds at once, so overlapping
    // active quests keep working exactly as before this feature.
    const today = (/* @__PURE__ */ new Date()).toISOString().slice(0, 10);
    const rows = await env.PRICE_CACHE.prepare(
      "SELECT * FROM whats_new_quests WHERE version = ? AND (active_at IS NULL OR active_at <= ?) AND (ends_at IS NULL OR ends_at >= ?) ORDER BY updated_at ASC"
    ).bind(version, today, today).all();
    const entries = (rows.results || []).map(whatsNewRowToEntry);
    return json({ entries });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleWhatsNewGet, "handleWhatsNewGet");
// Admin-only: every quest across every version/date, filtered by nothing --
// powers Quest Admin's scheduled-quests list so several can be authored
// ahead of time without losing track of what's already queued. Gated by
// the same secret as POST since it reveals not-yet-live reward/copy
// content, unlike the public per-version GET above.
async function handleWhatsNewAll(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  await ensureWhatsNewTable(env);
  try {
    const rows = await env.PRICE_CACHE.prepare(
      "SELECT * FROM whats_new_quests ORDER BY (active_at IS NULL) ASC, active_at ASC, updated_at ASC"
    ).all();
    const entries = (rows.results || []).map(whatsNewRowToEntry);
    return json({ entries });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleWhatsNewAll, "handleWhatsNewAll");
async function handleWhatsNewPost(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  await ensureWhatsNewTable(env);
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const { id, version, questTitle, tasks, rewardCosmeticId, activeAt, endsAt } = body;
  if (!id || !version || !questTitle || !Array.isArray(tasks) || tasks.length === 0 || !rewardCosmeticId) {
    return err("Missing required field(s): id, version, questTitle, tasks (non-empty array), rewardCosmeticId");
  }
  // Both dates are optional -- blank/omitted means "no boundary on that
  // side," same as every quest published before these fields existed.
  const activeAtValue = typeof activeAt === "string" && activeAt.trim() ? activeAt.trim() : null;
  const endsAtValue = typeof endsAt === "string" && endsAt.trim() ? endsAt.trim() : null;
  if (activeAtValue && endsAtValue && endsAtValue < activeAtValue) {
    return err("End date can't be before the go-live date -- this quest would never show.");
  }
  try {
    await env.PRICE_CACHE.prepare(`
      INSERT INTO whats_new_quests (id, version, quest_title, tasks_json, reward_cosmetic_id, active_at, ends_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        version = excluded.version,
        quest_title = excluded.quest_title,
        tasks_json = excluded.tasks_json,
        reward_cosmetic_id = excluded.reward_cosmetic_id,
        active_at = excluded.active_at,
        ends_at = excluded.ends_at,
        updated_at = excluded.updated_at
    `).bind(id, version, questTitle, JSON.stringify(tasks), rewardCosmeticId, activeAtValue, endsAtValue, Date.now()).run();
    return json({ ok: true });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleWhatsNewPost, "handleWhatsNewPost");
// ── Log-in events (2026-12-19) ─────────────────────────────────────────────
// A dated event: one small gift a day, and an exclusive item for collecting
// enough days. Unlike What's New quests these are NOT tied to an app version,
// so a release never cuts anyone off. Progress lives on the device. The app
// skips an event whose prize it doesn't know (an older build).
async function ensureLoginEventsTable(env) {
  try {
    await env.PRICE_CACHE.prepare(
      "CREATE TABLE IF NOT EXISTS login_events (id TEXT PRIMARY KEY, title TEXT NOT NULL, prize_id TEXT NOT NULL, starts_at TEXT NOT NULL, ends_at TEXT NOT NULL, days_needed INTEGER NOT NULL, daily_briks INTEGER NOT NULL, updated_at INTEGER NOT NULL)"
    ).run();
    await env.PRICE_CACHE.prepare(
      "CREATE INDEX IF NOT EXISTS idx_login_events_ends_at ON login_events(ends_at)"
    ).run();
  } catch (e) {
    console.error("ensureLoginEventsTable failed:", e.message);
  }
}
__name(ensureLoginEventsTable, "ensureLoginEventsTable");
var loginEventRow = /* @__PURE__ */ __name((r) => ({ id: r.id, title: r.title, prizeId: r.prize_id, startsAt: r.starts_at, endsAt: r.ends_at, daysNeeded: r.days_needed, dailyBriks: r.daily_briks }), "loginEventRow");
// GET /events -- public. The app decides by the player's own local date, so
// this allows a day either side of UTC for time zones.
async function handleEventsGet(env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  await ensureLoginEventsTable(env);
  const day = /* @__PURE__ */ __name((offset) => new Date(Date.now() + offset * 864e5).toISOString().slice(0, 10), "day");
  try {
    const rows = await env.PRICE_CACHE.prepare(
      "SELECT * FROM login_events WHERE ends_at >= ? AND starts_at <= ? ORDER BY ends_at ASC"
    ).bind(day(-1), day(1)).all();
    return json({ events: (rows.results || []).map(loginEventRow) });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleEventsGet, "handleEventsGet");
// GET /events/all -- admin: past, running and scheduled.
async function handleEventsAll(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  await ensureLoginEventsTable(env);
  try {
    const rows = await env.PRICE_CACHE.prepare("SELECT * FROM login_events ORDER BY starts_at DESC").all();
    return json({ events: (rows.results || []).map(loginEventRow) });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleEventsAll, "handleEventsAll");
var isDay = /* @__PURE__ */ __name((v) => typeof v === "string" && /^\d{4}-\d{2}-\d{2}$/.test(v) && !Number.isNaN(Date.parse(v)) && new Date(v).toISOString().slice(0, 10) === v, "isDay");
// POST /events -- admin: create, or update by id. POST {id, delete: true}
// removes one. Keep the id when editing: progress on phones is keyed by it.
async function handleEventsPost(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  await ensureLoginEventsTable(env);
  let b;
  try {
    b = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const id = String(b.id || "").trim();
  if (!/^[a-z0-9][a-z0-9-]{1,60}$/.test(id)) return err("id must be lowercase letters, numbers and dashes");
  try {
    if (b.delete === true) {
      const res = await env.PRICE_CACHE.prepare("DELETE FROM login_events WHERE id = ?").bind(id).run();
      return res.meta?.changes ? json({ ok: true, deleted: id }) : err("No event with that id", 404);
    }
    const title = String(b.title || "").trim(), prizeId = String(b.prizeId || "").trim();
    if (!title || title.length > 40) return err("title is required, 40 characters at most");
    if (!prizeId) return err("prizeId is required");
    if (!isDay(b.startsAt) || !isDay(b.endsAt)) return err("startsAt and endsAt must be YYYY-MM-DD");
    const length = Math.round((Date.parse(b.endsAt) - Date.parse(b.startsAt)) / 864e5) + 1;
    if (length < 1) return err("The event can't end before it starts");
    if (length > 31) return err("An event can run 31 days at most");
    if (!Number.isInteger(b.daysNeeded) || b.daysNeeded < 1 || b.daysNeeded > length) return err(`daysNeeded must be 1 to ${length} for these dates`);
    if (!Number.isInteger(b.dailyBriks) || b.dailyBriks < 0 || b.dailyBriks > 20) return err("dailyBriks must be 0 to 20");
    await env.PRICE_CACHE.prepare(`
      INSERT INTO login_events (id, title, prize_id, starts_at, ends_at, days_needed, daily_briks, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET title = excluded.title, prize_id = excluded.prize_id, starts_at = excluded.starts_at,
        ends_at = excluded.ends_at, days_needed = excluded.days_needed, daily_briks = excluded.daily_briks, updated_at = excluded.updated_at
    `).bind(id, title, prizeId, b.startsAt, b.endsAt, b.daysNeeded, b.dailyBriks, Date.now()).run();
    return json({ ok: true });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleEventsPost, "handleEventsPost");
// ── Invite a friend (2026-12-30) ───────────────────────────────────────────
// One code per device. A friend enters it once, and it counts when their app
// reports 3 sets. Only the inviter is rewarded (Apple has rejected apps that
// reward the new person for joining), and the app pays from the count this
// returns. Shown only when FEATURE_INVITES is on.
var INVITE_LETTERS = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"; // no 0 O 1 I L
async function ensureInviteTables(env) {
  await env.PRICE_CACHE.batch([
    env.PRICE_CACHE.prepare("CREATE TABLE IF NOT EXISTS invite_codes (code TEXT PRIMARY KEY, user_id TEXT NOT NULL UNIQUE, created_at INTEGER NOT NULL)"),
    env.PRICE_CACHE.prepare("CREATE TABLE IF NOT EXISTS invite_uses (friend_id TEXT PRIMARY KEY, code TEXT NOT NULL, used_at INTEGER NOT NULL, confirmed_at INTEGER)"),
    env.PRICE_CACHE.prepare("CREATE INDEX IF NOT EXISTS idx_invite_uses_code ON invite_uses(code)")
  ]);
}
__name(ensureInviteTables, "ensureInviteTables");
// POST /invite/code {user_id}          -> {code, friends, waiting}
// POST /invite/use {user_id, code}     -> {ok} | 404 unknown | 409 own, friends, used
// POST /invite/confirm {user_id}       -> {ok} (this device now has 3 sets)
async function handleInvite(action, request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  let body;
  try { body = await request.json(); } catch { return err("Invalid JSON"); }
  const user = body?.user_id;
  if (typeof user !== "string" || !/^[0-9a-f-]{36}$/i.test(user)) return err("Missing user_id");
  const db = env.PRICE_CACHE;
  try {
    await ensureInviteTables(env);
    if (action === "code") {
      const find = () => db.prepare("SELECT code FROM invite_codes WHERE user_id = ?").bind(user).first();
      let row = await find();
      // OR IGNORE covers both a code already taken and two requests at once.
      for (let i = 0; !row && i < 5; i++) {
        const code = [...crypto.getRandomValues(new Uint8Array(6))].map((b) => INVITE_LETTERS[b % INVITE_LETTERS.length]).join("");
        await db.prepare("INSERT OR IGNORE INTO invite_codes (code, user_id, created_at) VALUES (?, ?, ?)").bind(code, user, Date.now()).run();
        row = await find();
      }
      if (!row) return err("Could not make a code", 500);
      const n = await db.prepare("SELECT COUNT(confirmed_at) AS friends, COUNT(*) AS total FROM invite_uses WHERE code = ?").bind(row.code).first();
      return json({ code: row.code, friends: n.friends, waiting: n.total - n.friends });
    }
    if (action === "use") {
      const code = String(body.code || "").toUpperCase().replace(/[^A-Z0-9]/g, "");
      const owner = await db.prepare("SELECT user_id FROM invite_codes WHERE code = ?").bind(code).first();
      if (!owner) return err("unknown_code", 404);
      if (owner.user_id === user) return err("own_code", 409);
      // Two people can't both count as the other's friend.
      const swap = await db.prepare("SELECT 1 FROM invite_uses u JOIN invite_codes c ON c.code = u.code WHERE u.friend_id = ? AND c.user_id = ?").bind(owner.user_id, user).first();
      if (swap) return err("already_friends", 409);
      const put = await db.prepare("INSERT OR IGNORE INTO invite_uses (friend_id, code, used_at) VALUES (?, ?, ?)").bind(user, code, Date.now()).run();
      if (!put.meta.changes) {
        const old = await db.prepare("SELECT code FROM invite_uses WHERE friend_id = ?").bind(user).first();
        if (old?.code !== code) return err("already_used", 409);
      }
      return json({ ok: true });
    }
    await db.prepare("UPDATE invite_uses SET confirmed_at = ? WHERE friend_id = ? AND confirmed_at IS NULL").bind(Date.now(), user).run();
    return json({ ok: true });
  } catch (e) {
    return err("DB error: " + e.message, 500);
  }
}
__name(handleInvite, "handleInvite");
var worker_default = {
  async fetch(request, env, ctx) {
    if (request.method === "OPTIONS") return new Response(null, { headers: CORS });
    const url = new URL(request.url);
    const path = url.pathname;
    if (path === "/health")
      return json({ ok: true, db: !!env.PRICE_CACHE, ts: Date.now() });
    if (path === "/features" && request.method === "GET")
      return handleFeatureFlags(env);
    if (path === "/whats-new" && request.method === "GET") return handleWhatsNewGet(url, env);
    if (path === "/whats-new" && request.method === "POST") return handleWhatsNewPost(request, env);
    if (path === "/whats-new/all" && request.method === "GET") return handleWhatsNewAll(request, env);
    if (path === "/events" && request.method === "GET") return handleEventsGet(env);
    if (path === "/events" && request.method === "POST") return handleEventsPost(request, env);
    if (path === "/events/all" && request.method === "GET") return handleEventsAll(request, env);
    if (path === "/parts" && request.method === "GET") return handleParts(url, env);
    if (path === "/parts-merge" && request.method === "POST") return handlePartsMerge(request, env);
    if (path === "/community/submit" && request.method === "POST") return handleCommunitySubmit(request, env, ctx);
    if (path === "/community/feed" && request.method === "GET") return handleCommunityFeed(url, env);
    if (path === "/community/like" && request.method === "POST") return handleCommunityLike(request, env);
    if (path === "/community/claim-rewards" && request.method === "POST") return handleCommunityClaimRewards(request, env);
    if (path === "/community/moderate" && request.method === "POST") return handleCommunityModerate(request, env);
    if (["/invite/code", "/invite/use", "/invite/confirm"].includes(path) && request.method === "POST") return handleInvite(path.slice(8), request, env);
    if (path === "/push/register" && request.method === "POST") return handlePushRegister(request, env);
    if (path === "/push/send" && request.method === "POST") return handlePushSend(request, env);
    if (path.startsWith("/community/photo/") && request.method === "GET") return handleCommunityPhoto(url, env);
    if (path === "/ebay" && request.method === "POST") return handleEbay(request, env);
    if (path === "/wanted" && request.method === "POST") return handleWanted(request, env);
    if (path === "/ebay/search" && request.method === "POST") return handleEbaySearch(request, env);
    if (path === "/ebay" && request.method === "GET") return checkEbayCache(url, env);
    if (path === "/ebay/product" && request.method === "GET") return handleEbayProduct(url, env);
    if (path === "/ebay/usage" && request.method === "GET") return handleEbayUsage(env);
    if (path === "/brickset/usage" && request.method === "GET") return handleBricksetUsage(env);
    if (path === "/set-image" && request.method === "GET") return handleSetImage(request, url, env);
    if (path === "/brickeconomy/value" && request.method === "GET") return handleMinifigValue(url, env);
    if (path === "/brickeconomy/usage" && request.method === "GET") return handleBrickeconomyUsage(env);
    if (path === "/price-history" && request.method === "GET") return handlePriceHistory(url, env);
    if (path === "/price-history/snapshot" && request.method === "GET") return handlePriceHistorySnapshot(request, env);
    if (path === "/admin/activity" && request.method === "GET") return handleAdminActivity(request, env);
    if (path === "/community/resend" && request.method === "POST") return handleCommunityResend(request, env);
    if (path === "/barcode/cache" && request.method === "POST") return handleBarcodeCache(request, env);
    if (path === "/barcode" && request.method === "GET") return handleBarcode(url, env);
    if (path === "/barcode/submit" && request.method === "POST") return handleBarcodeSubmit(request, env);
    if (path === "/news" && request.method === "GET") return handleNewsGet(url, env);
    if (path === "/news" && request.method === "POST") return handleNewsPost(request, env);
    if (path === "/news/clear" && request.method === "POST") return handleNewsClear(request, env);
    if (path === "/deals" && request.method === "GET") return handleDealsGet(url, env);
    if (path === "/deals/add" && request.method === "POST") return handleDealsAdd(request, env);
    if (path === "/deals/command" && request.method === "POST") return updateDealCommand(request, env);
    if (path === "/deals/clear" && request.method === "POST") return handleDealsClear(request, env);
    if (path === "/qr" && request.method === "GET") return handleQrCode(url);
    if (path === "/seed/status" && request.method === "GET") return handleSeedStatus(request, env);
    if (path === "/seed/run" && request.method === "GET") return handleSeedRun(request, env);
    if (path === "/seed/errors" && request.method === "GET") return handleSeedErrors(request, env);
    if (path === "/debug" && request.method === "GET") return handleDebug(url, env);
    if (path === "/discord" && request.method === "POST") return handleDiscord(request, env, ctx);
    if (path === "/" || path === "") return handleProxy(url);
    return err("Not found", 404);
  },
  async scheduled(event, env, ctx) {
    console.log("Cron trigger fired:", (/* @__PURE__ */ new Date()).toISOString(), "cron:", event.cron);
    if (event.cron === DEAL_CRON) {
      // Midnight Central: look up the wishlist sets first, so the day's price
      // history has them.
      const night = new Date(event.scheduledTime).getUTCHours() === 6;
      ctx.waitUntil((async () => {
        if (night) await checkWantedPrices(env);
        await snapshotPriceHistory(env);
      })());
      return;
    }
    ctx.waitUntil(runSeedBatch(env));
    ctx.waitUntil(fillDealRetail(env));
    ctx.waitUntil(cleanupExpiredCommunityPosts(env));
    ctx.waitUntil(checkRssForNewsCandidates(env));
  }
};
async function handleQrCode(url) {
  const text = url.searchParams.get("text");
  if (!text) return err("Missing text param");
  if (text.length > 2e3) return err("text too long (max 2000 chars)", 413);
  const ecParam = (url.searchParams.get("ec") || "Q").toUpperCase();
  const errorCorrectionLevel = ["L", "M", "Q", "H"].includes(ecParam) ? ecParam : "Q";
  const cellParam = parseInt(url.searchParams.get("cell") || "8", 10);
  const cellSize = Number.isFinite(cellParam) ? Math.min(Math.max(cellParam, 1), 40) : 8;
  try {
    const qr = qrcode_default(0, errorCorrectionLevel);
    qr.addData(text);
    qr.make();
    const svg = qr.createSvgTag({ cellSize, margin: cellSize });
    return new Response(svg, {
      headers: {
        "content-type": "image/svg+xml",
        "cache-control": "public, max-age=604800",
        // a week -- same text always encodes to the same QR
        ...CORS
      }
    });
  } catch (e) {
    return err(`QR generation failed: ${e.message}`, 500);
  }
}
__name(handleQrCode, "handleQrCode");
async function handleParts(url, env) {
  if (!env.RB_KEY) return err("Server configuration error", 500);
  let setNum = (url.searchParams.get("set") || "").trim();
  if (!setNum) return err("Missing set param");
  if (!setNum.includes("-")) setNum = setNum + "-1";
  async function rb(path) {
    const res = await rbFetch(path, env);
    if (!res.ok) throw new Error(`Rebrickable ${res.status} for ${path}`);
    return res.json();
  }
  __name(rb, "rb");
  try {
    const setData = await rb(`sets/${setNum}/`);
    let allParts = [];
    let nextPath = `sets/${setNum}/parts/?page_size=100`;
    while (nextPath) {
      const d = await rb(nextPath);
      allParts = allParts.concat(d.results || []);
      if (d.next) {
        const u = new URL(d.next);
        nextPath = `sets/${setNum}/parts/${u.search}`;
      } else {
        nextPath = null;
      }
    }
    const partsMap = /* @__PURE__ */ new Map();
    for (const p of allParts) {
      const key = `${p.part.part_num}__${p.color.id}`;
      if (partsMap.has(key)) {
        partsMap.get(key).qty += p.quantity;
      } else {
        partsMap.set(key, {
          id: key,
          partNum: p.part.part_num,
          name: p.part.name,
          color: p.color.name,
          colorHex: p.color.rgb ? "#" + p.color.rgb : null,
          qty: p.quantity,
          imgUrl: p.part.part_img_url || null
        });
      }
    }
    const parts = [...partsMap.values()];
    return json({
      set: {
        num: setData.set_num,
        name: setData.name,
        year: setData.year,
        numParts: setData.num_parts,
        imgUrl: setData.set_img_url || null
      },
      parts
    });
  } catch (e) {
    return err(e.message, 502);
  }
}
__name(handleParts, "handleParts");
async function handlePartsMerge(req, env) {
  let body;
  try {
    body = await req.json();
  } catch {
    return err("Invalid JSON body");
  }
  const ids = Array.isArray(body.ids) ? [...new Set(body.ids.map((s) => String(s).trim()).filter(Boolean))] : [];
  if (ids.length === 0) return err("No valid Set/MOC IDs provided");
  if (ids.length > 20) return err("Too many sets at once (max 20)");
  if (!env.RB_KEY) return err("Server configuration error", 500);
  async function rb(path) {
    const res = await rbFetch(path, env);
    if (!res.ok) throw new Error(`Rebrickable ${res.status}`);
    return res.json();
  }
  __name(rb, "rb");
  const partsMap = /* @__PURE__ */ new Map();
  const failed = [];
  let setsResolved = 0;
  for (const rawId of ids) {
    if (rawId.toLowerCase().startsWith("moc")) {
      failed.push(`"${rawId}" -- MOCs aren't supported (Rebrickable removed MOC data from their API in 2020); only official LEGO set numbers work`);
      continue;
    }
    const idPath = `sets/${rawId.includes("-") ? rawId : rawId + "-1"}`;
    try {
      let allParts = [];
      let nextPath = `${idPath}/parts/?page_size=100`;
      while (nextPath) {
        const d = await rb(nextPath);
        allParts = allParts.concat(d.results || []);
        if (d.next) {
          const u = new URL(d.next);
          nextPath = `${idPath}/parts/${u.search}`;
        } else {
          nextPath = null;
        }
      }
      if (allParts.length === 0) {
        failed.push(`Could not find parts for "${rawId}" -- check the set number`);
        continue;
      }
      setsResolved++;
      for (const p of allParts) {
        const key = `${p.part.part_num}__${p.color.id}`;
        if (!partsMap.has(key)) {
          // Rebrickable's part/color objects already carry each catalog's
          // own numbering under external_ids -- BrickLink's part number and
          // color ID are NOT the same as Rebrickable's, so this is the only
          // correct source for a BrickLink-importable output. Not every
          // part/color has a known BrickLink mapping; blPartNum/blColorId
          // stay "" when absent and the client skips those rows out of the
          // XML rather than emitting a wrong or blank id.
          const blPartNum = p.part.external_ids?.BrickLink?.[0] || "";
          const blColorIdRaw = p.color.external_ids?.BrickLink?.ext_ids?.[0];
          const blColorId = blColorIdRaw === void 0 || blColorIdRaw === null ? "" : String(blColorIdRaw);
          partsMap.set(key, {
            partNum: p.part.part_num,
            name: p.part.name,
            colorId: p.color.id,
            color: p.color.name,
            qty: 0,
            spareQty: 0,
            blPartNum,
            blColorId
          });
        }
        const entry = partsMap.get(key);
        if (p.is_spare) entry.spareQty += p.quantity;
        else entry.qty += p.quantity;
      }
    } catch (e) {
      failed.push(`Error fetching "${rawId}": ${e.message}`);
    }
  }
  if (partsMap.size === 0) {
    return json({ success: false, error: "No parts found for any of the given IDs", warnings: failed }, 404);
  }
  const parts = [...partsMap.values()].sort((a, b) => a.partNum.localeCompare(b.partNum));
  let csv = "Part Number,BrickLink Part Number,Color ID,BrickLink Color ID,Color,Quantity,Spare Qty\n";
  for (const p of parts) {
    const colorField = p.color.includes(",") ? `"${p.color}"` : p.color;
    csv += `${p.partNum},${p.blPartNum},${p.colorId},${p.blColorId},${colorField},${p.qty},${p.spareQty}
`;
  }
  return json({
    success: true,
    csv,
    partCount: parts.length,
    setCount: setsResolved,
    // Real warnings now -- which input IDs actually failed to resolve and
    // why, instead of a fabricated per-part "replaced" claim. A typo'd set
    // number used to just silently vanish from the merged list with zero
    // feedback. Each entry in `failed` is already a complete, specific
    // message (MOC/not-found/fetch-error each read differently) -- no
    // further wrapping needed here.
    warnings: failed
  });
}
__name(handlePartsMerge, "handlePartsMerge");
async function handleNewsGet(url, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  const limit = Math.min(parseInt(url.searchParams.get("limit") || "20"), 50);
  const type = url.searchParams.get("type");
  try {
    let rows;
    if (type) {
      rows = await env.PRICE_CACHE.prepare(
        "SELECT * FROM news WHERE type = ? ORDER BY posted_at DESC LIMIT ?"
      ).bind(type, limit).all();
    } else {
      rows = await env.PRICE_CACHE.prepare(
        "SELECT * FROM news ORDER BY posted_at DESC LIMIT ?"
      ).bind(limit).all();
    }
    return json({ items: rows.results || [] });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleNewsGet, "handleNewsGet");
async function handleNewsPost(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const { title, summary, url, image_url } = body;
  if (!title) return err("Missing title");
  try {
    const result = await env.PRICE_CACHE.prepare(`
      INSERT INTO news (title, summary, url, image_url, posted_at, source, type)
      VALUES (?, ?, ?, ?, ?, 'discord', 'news')
    `).bind(title, summary || null, url || null, image_url || null, Date.now()).run();
    return json({ ok: true, id: result.meta?.last_row_id });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleNewsPost, "handleNewsPost");
async function handleNewsClear(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  let body;
  try {
    body = await request.json();
  } catch {
    body = {};
  }
  const days = body.days || 30;
  const cutoff = Date.now() - days * 24 * 60 * 60 * 1e3;
  try {
    const result = await env.PRICE_CACHE.prepare(
      "DELETE FROM news WHERE posted_at < ?"
    ).bind(cutoff).run();
    return json({ ok: true, deleted: result.meta?.changes ?? 0 });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleNewsClear, "handleNewsClear");
function hexToBytes(hex) {
  const bytes = new Uint8Array(hex.length / 2);
  for (let i = 0; i < bytes.length; i++) bytes[i] = parseInt(hex.substr(i * 2, 2), 16);
  return bytes;
}
__name(hexToBytes, "hexToBytes");
async function verifyDiscordSignature(request, rawBody, publicKey) {
  const signature = request.headers.get("x-signature-ed25519");
  const timestamp = request.headers.get("x-signature-timestamp");
  if (!signature || !timestamp) return false;
  try {
    const key = await crypto.subtle.importKey(
      "raw",
      hexToBytes(publicKey),
      { name: "Ed25519", namedCurve: "Ed25519" },
      false,
      ["verify"]
    );
    const enc = new TextEncoder();
    const message = enc.encode(timestamp + rawBody);
    return await crypto.subtle.verify("Ed25519", key, hexToBytes(signature), message);
  } catch (e) {
    console.error("Discord sig verify error:", e.message);
    return false;
  }
}
__name(verifyDiscordSignature, "verifyDiscordSignature");
var DISCORD_PONG = 1;
var DISCORD_CHANNEL_MSG = 4;
var DISCORD_DEFERRED = 5;
var DISCORD_MODAL = 9;
function discordReply(content, ephemeral = true) {
  return new Response(JSON.stringify({
    type: DISCORD_CHANNEL_MSG,
    data: { content, flags: ephemeral ? 64 : 0 }
  }), { headers: { "Content-Type": "application/json" } });
}
__name(discordReply, "discordReply");
function opt(options, name) {
  if (!options) return null;
  const o = options.find((x) => x.name === name);
  return o ? o.value : null;
}
__name(opt, "opt");
async function handleDiscord(request, env, ctx) {
  const pubKey = env.DISCORD_PUBLIC_KEY;
  if (!pubKey) return new Response("DISCORD_PUBLIC_KEY not set", { status: 500 });
  const rawBody = await request.text();
  const valid = await verifyDiscordSignature(request, rawBody, pubKey);
  if (!valid) return new Response("Bad signature", { status: 401 });
  const body = JSON.parse(rawBody);
  if (body.type === 1) {
    return new Response(JSON.stringify({ type: DISCORD_PONG }), {
      headers: { "Content-Type": "application/json" }
    });
  }
  if (body.type === 3) {
    const customId = body.data.custom_id;
    if (customId && customId.startsWith("rss_post:")) {
      return handleRssPostButton(customId, env);
    }
    if (customId && customId.startsWith("mod_approve:")) {
      const id = customId.replace("mod_approve:", "");
      return handleDiscordModerate([{ name: "id", value: id }], env, "approve");
    }
    if (customId && customId.startsWith("mod_reject:")) {
      const id = customId.replace("mod_reject:", "");
      return handleDiscordModerate([{ name: "id", value: id }], env, "reject");
    }
    if (customId && customId.startsWith("deal_post:")) {
      return discordReply("\u2139\uFE0F This button is retired. Paste the link into `/deallink` instead.");
    }
    if (customId && customId.startsWith("deal_store:")) return discordReply("\u2139\uFE0F That message is from the old version. Send the link again.");
    if (customId && customId.startsWith("deal_form:")) return openDealForm(customId, body, env);
    if (customId && customId.startsWith("deal_search:")) return askDealStore(customId, body, env);
    if (customId && customId.startsWith("deal_pick:")) return postDealSearch(customId, body, env);
    if (customId && customId.startsWith("deal_remove:")) return handleDealRemoveButton(customId, body, env);
    return discordReply("\u2753 Unknown button.");
  }
  if (body.type === 5) {
    const customId = body.data.custom_id;
    if (customId && customId.startsWith("deal_form:")) return submitDealForm(customId, body, env, ctx);
    return discordReply("\u2753 Unknown modal.");
  }
  if (body.type === 2) {
    const cmd = body.data.name;
    const options = body.data.options;
    if (cmd === "approve") return handleDiscordModerate(options, env, "approve");
    if (cmd === "reject") return handleDiscordModerate(options, env, "reject");
    if (cmd === "trust") return handleDiscordTrust(options, env, true);
    if (cmd === "untrust") return handleDiscordTrust(options, env, false);
    if (cmd === "news") {
      const title = opt(options, "title");
      const summary = opt(options, "summary");
      const url = opt(options, "url");
      const image = opt(options, "image");
      if (!title) return discordReply("\u274C Title is required.");
      try {
        const result = await env.PRICE_CACHE.prepare(`
          INSERT INTO news (title, summary, url, image_url, posted_at, source, type)
          VALUES (?, ?, ?, ?, ?, 'discord', 'news')
        `).bind(title, summary || null, url || null, image || null, Date.now()).run();
        const id = result.meta?.last_row_id;
        return discordReply(`\u2705 News posted (#${id}): **${title}**`);
      } catch (e) {
        return discordReply(`\u274C DB error: ${e.message}`);
      }
    }
    if (cmd === "newslink") {
      const linkUrl = opt(options, "url");
      if (!linkUrl) return discordReply("\u274C Missing url.");
      ctx.waitUntil(handleNewsLinkDeferred(linkUrl, body, env));
      return new Response(JSON.stringify({ type: DISCORD_DEFERRED }), {
        headers: { "Content-Type": "application/json" }
      });
    }
    if (cmd === "deallink") {
      const linkUrl = opt(options, "url");
      if (!linkUrl) return discordReply("\u274C Missing url.");
      ctx.waitUntil(handleDealLinkDeferred(linkUrl, options, body, env));
      return new Response(JSON.stringify({ type: DISCORD_DEFERRED }), {
        headers: { "Content-Type": "application/json" }
      });
    }
    if (cmd === "update") {
      const title = opt(options, "title");
      const summary = opt(options, "summary");
      const version = opt(options, "version");
      if (!title) return discordReply("\u274C Title is required.");
      const fullTitle = version ? `${version} \u2014 ${title}` : title;
      try {
        const result = await env.PRICE_CACHE.prepare(`
          INSERT INTO news (title, summary, url, image_url, posted_at, source, type)
          VALUES (?, ?, ?, ?, ?, 'discord', 'update')
        `).bind(fullTitle, summary || null, null, null, Date.now()).run();
        const id = result.meta?.last_row_id;
        return discordReply(`\u2705 Update posted (#${id}, app + website): **${fullTitle}**`);
      } catch (e) {
        return discordReply(`\u274C DB error: ${e.message}`);
      }
    }
    if (cmd === "deal") {
      const title = opt(options, "title");
      const url = opt(options, "url");
      const setNum = opt(options, "set");
      const retail = opt(options, "retail");
      const price = opt(options, "price");
      const retailer = opt(options, "retailer");
      const image = opt(options, "image");
      const note = opt(options, "note");
      const featured = opt(options, "featured");
      const days = opt(options, "days");
      if (!title || !url) return discordReply("\u274C Title and url are required.");
      const expiresDays = days != null ? days : 30;
      const expires_at = Date.now() + expiresDays * 24 * 60 * 60 * 1e3;
      try {
        const result = await env.PRICE_CACHE.prepare(`
          INSERT INTO deals
            (deal_id, title, set_num, retail_price, deal_price,
             retailer, url, image_url, note, featured, expires_at, created_at)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `).bind(
          null,
          title,
          setNum || null,
          retail != null ? retail : null,
          price != null ? price : null,
          retailer || null,
          url,
          image || null,
          note || null,
          featured ? 1 : 0,
          expires_at,
          Date.now()
        ).run();
        const id = result.meta?.last_row_id;
        const pct = retail && price ? ` (${Math.round((1 - price / retail) * 100)}% off)` : "";
        return discordReply(`\u2705 Deal posted (#${id}): **${title}**${pct}${featured ? " \u2B50 featured" : ""}`);
      } catch (e) {
        return discordReply(`\u274C DB error: ${e.message}`);
      }
    }
    if (cmd === "amazondeal") {
      const title = opt(options, "title");
      const url = opt(options, "url");
      const setNum = opt(options, "set");
      const retail = opt(options, "retail");
      const price = opt(options, "price");
      const image = opt(options, "image");
      const note = opt(options, "note");
      const featured = opt(options, "featured");
      const days = opt(options, "days");
      if (!title || !url) return discordReply("\u274C Title and url are required.");
      let affiliateUrl;
      try {
        affiliateUrl = buildAmazonAffiliateLink(url);
      } catch (e) {
        return discordReply("\u274C That doesn't look like a valid url.");
      }
      const expiresDays = days != null ? days : 30;
      const expires_at = Date.now() + expiresDays * 24 * 60 * 60 * 1e3;
      try {
        const result = await env.PRICE_CACHE.prepare(`
          INSERT INTO deals
            (deal_id, title, set_num, retail_price, deal_price,
             retailer, url, image_url, note, featured, expires_at, created_at)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `).bind(
          null,
          title,
          setNum || null,
          retail != null ? retail : null,
          price != null ? price : null,
          "Amazon",
          affiliateUrl,
          image || null,
          note || null,
          featured ? 1 : 0,
          expires_at,
          Date.now()
        ).run();
        const id = result.meta?.last_row_id;
        const pct = retail && price ? ` (${Math.round((1 - price / retail) * 100)}% off)` : "";
        return discordReply(`\u2705 Amazon deal posted (#${id}): **${title}**${pct}${featured ? " \u2B50 featured" : ""}`);
      } catch (e) {
        return discordReply(`\u274C DB error: ${e.message}`);
      }
    }
    if (cmd === "ebaydeal") {
      const title = opt(options, "title");
      const url = opt(options, "url");
      const setNum = opt(options, "set");
      const retail = opt(options, "retail");
      const price = opt(options, "price");
      const image = opt(options, "image");
      const note = opt(options, "note");
      const featured = opt(options, "featured");
      const days = opt(options, "days");
      if (!title || !url) return discordReply("\u274C Title and url are required.");
      let affiliateUrl;
      try {
        affiliateUrl = buildEbayAffiliateLink(url);
      } catch (e) {
        return discordReply("\u274C That doesn't look like a valid url.");
      }
      const expiresDays = days != null ? days : 30;
      const expires_at = Date.now() + expiresDays * 24 * 60 * 60 * 1e3;
      try {
        const result = await env.PRICE_CACHE.prepare(`
          INSERT INTO deals
            (deal_id, title, set_num, retail_price, deal_price,
             retailer, url, image_url, note, featured, expires_at, created_at)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `).bind(
          null,
          title,
          setNum || null,
          retail != null ? retail : null,
          price != null ? price : null,
          "eBay",
          affiliateUrl,
          image || null,
          note || null,
          featured ? 1 : 0,
          expires_at,
          Date.now()
        ).run();
        const id = result.meta?.last_row_id;
        const pct = retail && price ? ` (${Math.round((1 - price / retail) * 100)}% off)` : "";
        return discordReply(`\u2705 eBay deal posted (#${id}): **${title}**${pct}${featured ? " \u2B50 featured" : ""}`);
      } catch (e) {
        return discordReply(`\u274C DB error: ${e.message}`);
      }
    }
    if (cmd === "recent") return handleDiscordRecent(options, env);
    if (cmd === "delete") return handleDiscordDelete(options, env);
    return discordReply(`\u2753 Unknown command: ${cmd}`);
  }
  return new Response("Unhandled interaction type", { status: 400 });
}
__name(handleDiscord, "handleDiscord");
function buildAmazonAffiliateLink(rawUrl) {
  const u = new URL(rawUrl);
  u.searchParams.delete("tag");
  if (AMAZON_TAG) u.searchParams.set("tag", AMAZON_TAG);
  return u.toString();
}
__name(buildAmazonAffiliateLink, "buildAmazonAffiliateLink");
// eBay's id for its US site, required on affiliate links:
// developer.ebay.com/api-docs/buy/static/ref-epn-link.html
var EBAY_US_ROTATION_ID = "711-53200-19255-0";
function buildEbayAffiliateLink(rawUrl) {
  const u = new URL(rawUrl);
  u.searchParams.set("mkevt", "1");
  u.searchParams.set("mkcid", "1");
  if (/(^|\.)ebay\.com$/.test(u.hostname)) u.searchParams.set("mkrid", EBAY_US_ROTATION_ID);
  u.searchParams.set("toolid", "10001");
  u.searchParams.set("customid", "ebaydeal");
  if (EBAY_CAMPAIGN_ID) u.searchParams.set("campid", EBAY_CAMPAIGN_ID);
  return u.toString();
}
__name(buildEbayAffiliateLink, "buildEbayAffiliateLink");
// ── eBay Browse API (official, OAuth2 client-credentials) ──────────────────
// Finds a real, currently-active listing for a set to link straight to --
// unlike EBAY_KEY above (a third-party RapidAPI key, "ebay-average-
// selling-price"), which only ever returns SOLD-listing price averages,
// never a link to buy something right now. Needs its own credentials
// (EBAY_CLIENT_ID/EBAY_CLIENT_SECRET, an eBay Developer "Application Keys"
// keyset -- a DIFFERENT eBay program from the Partner Network campaign id
// above, even though both live under the same eBay account). Added
// 2026-08-16, deliberately fails soft: handleEbayProduct returns
// {found:false} rather than an error status when the secrets aren't
// configured yet, so the app can fall back to a plain search link without
// this ever breaking anything.
var _ebayAppTokenCache = { accessToken: null, expiresAt: 0 };
async function getEbayAppToken(env) {
  const now = Date.now();
  if (_ebayAppTokenCache.accessToken && _ebayAppTokenCache.expiresAt > now + 6e4) {
    return _ebayAppTokenCache.accessToken;
  }
  if (!env.EBAY_CLIENT_ID || !env.EBAY_CLIENT_SECRET) {
    throw new Error("EBAY_CLIENT_ID/EBAY_CLIENT_SECRET not configured");
  }
  const basic = btoa(`${env.EBAY_CLIENT_ID}:${env.EBAY_CLIENT_SECRET}`);
  const res = await fetch("https://api.ebay.com/identity/v1/oauth2/token", {
    method: "POST",
    headers: {
      "Content-Type": "application/x-www-form-urlencoded",
      "Authorization": `Basic ${basic}`
    },
    body: new URLSearchParams({
      grant_type: "client_credentials",
      scope: "https://api.ebay.com/oauth/api_scope"
    })
  });
  const data = await res.json();
  if (!res.ok || !data.access_token) {
    throw new Error(`eBay token exchange failed: ${res.status} ${JSON.stringify(data)}`);
  }
  _ebayAppTokenCache = {
    accessToken: data.access_token,
    expiresAt: now + (data.expires_in || 7200) * 1e3
  };
  return data.access_token;
}
__name(getEbayAppToken, "getEbayAppToken");
// category_ids 19006 = the same LEGO/Building Toys category id already
// used for the RapidAPI eBay pricing calls elsewhere in this file --
// reused here for consistency, not re-derived. conditions:{NEW} +
// buyingOptions:{FIXED_PRICE} matches "I want to buy this sealed, right
// now" intent (a wishlist item), not an auction or used listing.
async function handleEbayProduct(url, env) {
  const num = url.searchParams.get("set");
  const name = url.searchParams.get("name") || "";
  if (!num) return err("Missing set param");
  let token;
  try {
    token = await getEbayAppToken(env);
  } catch (e) {
    return json({ found: false, reason: "not_configured" });
  }
  const q = `LEGO ${num} ${name}`.trim();
  try {
    const searchUrl = `https://api.ebay.com/buy/browse/v1/item_summary/search?` + `q=${encodeURIComponent(q)}&category_ids=19006` + `&filter=${encodeURIComponent("buyingOptions:{FIXED_PRICE},conditions:{NEW}")}` + `&limit=5`;
    const res = await fetch(searchUrl, {
      headers: {
        "Authorization": `Bearer ${token}`,
        "X-EBAY-C-MARKETPLACE-ID": "EBAY_US"
      }
    });
    if (!res.ok) {
      const bodyText = await res.text().catch(() => "");
      return json({ found: false, reason: `ebay_http_${res.status}`, detail: bodyText.slice(0, 300) });
    }
    const data = await res.json();
    const items = data.itemSummaries || [];
    if (items.length === 0) return json({ found: false, reason: "no_results" });
    const best = items[0];
    const affiliateUrl = buildEbayAffiliateLink(best.itemWebUrl);
    return json({
      found: true,
      url: affiliateUrl,
      title: best.title,
      price: best.price ? parseFloat(best.price.value) : null,
      currency: best.price ? best.price.currency : null,
      imageUrl: best.image ? best.image.imageUrl : null
    });
  } catch (e) {
    return json({ found: false, reason: "error", detail: e.message });
  }
}
__name(handleEbayProduct, "handleEbayProduct");
// Feed text can arrive wrapped in CDATA, with & written as &amp;.
function plainFeedText(t) {
  return String(t ?? "").replace(/<!\[CDATA\[|\]\]>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#0?39;/g, "'").replace(/&amp;/g, "&").trim();
}
__name(plainFeedText, "plainFeedText");
async function handleDealsGet(url, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  const limit = Math.min(parseInt(url.searchParams.get("limit") || "20"), 50);
  const now = Date.now();
  try {
    const rows = await env.PRICE_CACHE.prepare(`
      SELECT * FROM deals
      WHERE expires_at IS NULL OR expires_at > ?
      ORDER BY created_at DESC
      LIMIT ?
    `).bind(now, limit).all();
    const deals = (rows.results || []).map((r) => ({
      id: r.deal_id || String(r.id),
      title: plainFeedText(r.title),
      setNum: r.set_num,
      retailPrice: r.retail_price,
      dealPrice: r.deal_price,
      retailer: r.retailer,
      url: plainFeedText(r.url),
      imageUrl: r.image_url,
      note: r.note,
      featured: r.featured === 1,
      expires: r.expires_at ? new Date(r.expires_at).toISOString().slice(0, 10) : null
    }));
    return json({ deals });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleDealsGet, "handleDealsGet");
async function handleDealsAdd(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const { id, title, setNum, retailPrice, dealPrice, retailer, url, imageUrl, note, featured, expiresDays } = body;
  if (!title || !url) return err("Missing title or url");
  const days = expiresDays != null ? expiresDays : 30;
  const expires_at = Date.now() + days * 24 * 60 * 60 * 1e3;
  try {
    const result = await env.PRICE_CACHE.prepare(`
      INSERT INTO deals
        (deal_id, title, set_num, retail_price, deal_price,
         retailer, url, image_url, note, featured, expires_at, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `).bind(
      id || null,
      title,
      setNum || null,
      retailPrice != null ? retailPrice : null,
      dealPrice != null ? dealPrice : null,
      retailer || null,
      url,
      imageUrl || null,
      note || null,
      featured ? 1 : 0,
      expires_at,
      Date.now()
    ).run();
    return json({ ok: true, id: result.meta?.last_row_id });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleDealsAdd, "handleDealsAdd");
async function handleDealsClear(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  let body;
  try {
    body = await request.json();
  } catch {
    body = {};
  }
  try {
    if (body.mode === "all") {
      const r2 = await env.PRICE_CACHE.prepare("DELETE FROM deals").run();
      return json({ ok: true, deleted: r2.meta?.changes ?? 0 });
    }
    const r = await env.PRICE_CACHE.prepare(
      "DELETE FROM deals WHERE expires_at IS NOT NULL AND expires_at < ?"
    ).bind(Date.now()).run();
    return json({ ok: true, deleted: r.meta?.changes ?? 0 });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleDealsClear, "handleDealsClear");
async function discoverNewSets(env) {
  const progress = await env.PRICE_CACHE.prepare(
    "SELECT rb_page, rb_done, rb_backfill_complete FROM seed_progress WHERE id = 1"
  ).first();
  // Real design fix 2026-08-27: this used to unconditionally reset to
  // page 1 and re-walk the ENTIRE catalog again every time it reached the
  // end, forever -- see ensureBackfillCompleteColumn's own comment for
  // why that's redundant once the one-time backfill genuinely finishes.
  // rb_backfill_complete is permanent (never cleared, unlike rb_done) --
  // once it's set, this returns immediately with no fetch at all, and
  // ongoing new-release discovery is left entirely to runMonthlyCatchup.
  if (progress?.rb_backfill_complete === 1) {
    return { discovered: 0, done: true, backfillComplete: true };
  }
  const page = progress?.rb_page || 1;
  try {
    const rbUrl = `https://rebrickable.com/api/v3/lego/sets/?ordering=-year&page_size=${RB_DISCOVERY_PAGE_SIZE}&page=${page}&min_parts=10`;
    const resp = await rbFetch(rbUrl, env);
    if (!resp.ok) {
      // Rebrickable's paginated endpoints (Django REST Framework) 404 once
      // `page` exceeds the last valid page, rather than returning a 200
      // with an empty `results` array -- treat that specific case as real
      // exhaustion (same as the empty-results branch below), not a
      // retryable error, or discovery would silently 404 against the same
      // page forever without ever marking rb_done. Any other status
      // (429/500/etc.) still surfaces as a real error so the caller stops
      // this invocation's page-walk rather than hammering a live failure.
      if (resp.status === 404) {
        await env.PRICE_CACHE.prepare("UPDATE seed_progress SET rb_done = 1, rb_backfill_complete = 1 WHERE id = 1").run();
        return { discovered: 0, done: true, backfillComplete: true };
      }
      return { discovered: 0, error: `HTTP ${resp.status}` };
    }
    const data = await resp.json();
    const results = data.results || [];
    if (results.length === 0) {
      await env.PRICE_CACHE.prepare("UPDATE seed_progress SET rb_done = 1, rb_backfill_complete = 1 WHERE id = 1").run();
      return { discovered: 0, done: true, backfillComplete: true };
    }
    let added = 0;
    for (const set of results) {
      const setNum = (set.set_num || "").replace(/-\d+$/, "");
      if (!setNum) continue;
      if (set.year && set.year < MIN_YEAR) continue;
      if (!/^\d{3,7}$/.test(setNum)) continue;
      const existing = await env.PRICE_CACHE.prepare(
        "SELECT barcode FROM barcode_cache WHERE set_num = ? LIMIT 1"
      ).bind(setNum).first();
      if (existing) continue;
      try {
        await env.PRICE_CACHE.prepare(`
          INSERT INTO seed_queue (set_num, set_name, queued_at)
          VALUES (?, ?, ?)
          ON CONFLICT(set_num) DO NOTHING
        `).bind(setNum, set.name || null, Date.now()).run();
        added++;
      } catch (_) {
      }
    }
    await env.PRICE_CACHE.prepare("UPDATE seed_progress SET rb_page = ? WHERE id = 1").bind(page + 1).run();
    return { discovered: added, page, total_found: results.length };
  } catch (e) {
    return { discovered: 0, error: e.message };
  }
}
__name(discoverNewSets, "discoverNewSets");
async function getNextSeedBatch(env, limit) {
  const rows = await env.PRICE_CACHE.prepare(
    "SELECT set_num, set_name FROM seed_queue ORDER BY queued_at ASC LIMIT ?"
  ).bind(limit).all();
  return (rows.results || []).map((r) => ({ n: r.set_num, name: r.set_name }));
}
__name(getNextSeedBatch, "getNextSeedBatch");
async function removeFromQueue(env, setNum) {
  try {
    await env.PRICE_CACHE.prepare("DELETE FROM seed_queue WHERE set_num = ?").bind(setNum).run();
  } catch (_) {
  }
}
__name(removeFromQueue, "removeFromQueue");
async function logSeedError(env, setNum, msg) {
  try {
    await env.PRICE_CACHE.prepare(
      "INSERT INTO seed_errors (set_num, error_msg, occurred_at) VALUES (?, ?, ?)"
    ).bind(setNum, msg, Date.now()).run();
  } catch (_) {
  }
}
__name(logSeedError, "logSeedError");
var sleep = /* @__PURE__ */ __name((ms) => new Promise((r) => setTimeout(r, ms)), "sleep");
async function ensureMonthlyCatchupColumn(env) {
  try {
    await env.PRICE_CACHE.prepare(
      "ALTER TABLE seed_progress ADD COLUMN monthly_catchup_month TEXT"
    ).run();
  } catch (_) {
  }
}
__name(ensureMonthlyCatchupColumn, "ensureMonthlyCatchupColumn");
// Added 2026-08-27, real design fix: discoverNewSets used to reset itself
// back to page 1 and walk the *entire* Rebrickable catalog again every
// single time it reached the end -- forever, on a loop. That made sense
// as a one-time full-catalog backfill, but once that backfill genuinely
// finishes, re-walking everything again is almost entirely redundant
// re-checking of sets already resolved one way or another (already
// cached, or confirmed to have no barcode) -- ongoing new-release
// discovery is already handled separately and far more cheaply by
// runMonthlyCatchup (checks just the first few pages, early each month).
// rb_done was always meant to be transient (cleared the moment the reset
// happens); this is the permanent version that, once set, never clears --
// see discoverNewSets' own use of it below.
async function ensureBackfillCompleteColumn(env) {
  try {
    await env.PRICE_CACHE.prepare(
      "ALTER TABLE seed_progress ADD COLUMN rb_backfill_complete INTEGER"
    ).run();
  } catch (_) {
  }
}
__name(ensureBackfillCompleteColumn, "ensureBackfillCompleteColumn");
async function runMonthlyCatchup(env, limit) {
  const candidates = [];
  for (let page = 1; page <= MONTHLY_CATCHUP_PAGES && candidates.length < limit; page++) {
    try {
      const rbUrl = `https://rebrickable.com/api/v3/lego/sets/?ordering=-year&page_size=${RB_DISCOVERY_PAGE_SIZE}&page=${page}&min_parts=10`;
      const resp = await rbFetch(rbUrl, env);
      if (!resp.ok) break;
      const data = await resp.json();
      const results = data.results || [];
      if (results.length === 0) break;
      for (const set of results) {
        if (candidates.length >= limit) break;
        const setNum = (set.set_num || "").replace(/-\d+$/, "");
        if (!setNum || !/^\d{3,7}$/.test(setNum)) continue;
        if (set.year && set.year < MIN_YEAR) continue;
        try {
          const existing = await env.PRICE_CACHE.prepare(
            "SELECT barcode FROM barcode_cache WHERE set_num = ? LIMIT 1"
          ).bind(setNum).first();
          if (existing) continue;
        } catch (_) {
        }
        candidates.push({ n: setNum, name: set.name || null });
      }
    } catch (e) {
      break;
    }
  }
  return candidates;
}
__name(runMonthlyCatchup, "runMonthlyCatchup");
// Real daily getSets call counter for seeding specifically -- day-keyed
// (Brickset's quota resets daily, not monthly like eBay's), same
// self-healing CREATE TABLE IF NOT EXISTS shape as ensureEbayUsageTable.
// This can only ever see calls THIS Worker makes (runSeedBatch's own loop
// below) -- it has no visibility into the app's client-direct Brickset
// calls, which is exactly why BRICKSET_SEED_DAILY_BUDGET stops well short
// of the real 100/day ceiling instead of trying to use all of it.
function todayKey() {
  return (/* @__PURE__ */ new Date()).toISOString().slice(0, 10);
}
__name(todayKey, "todayKey");
// Unified per-caller Brickset usage tracking. Replaces two things at once:
// the old single-caller brickset_usage table (seeding only), and the
// separate set_image_brickset_usage table that duplicated its whole shape
// just to add a second caller's own sub-budget. A NEW table name, not an
// ALTER TABLE on the old brickset_usage -- CREATE TABLE IF NOT EXISTS is a
// silent no-op against a table that already exists with a different
// schema, and changing a live SQLite table's PRIMARY KEY in place isn't
// something D1 supports directly; recreating under a new name sidesteps
// that entirely rather than risking it against a table runSeedBatch's live
// cron reads/writes continuously. The old brickset_usage table is left in
// place, unused, rather than dropped -- harmless, and not worth the risk.
var _bricksetUsageByCallerEnsured = false;
async function ensureBricksetUsageByCallerTable(env) {
  if (_bricksetUsageByCallerEnsured) return;
  try {
    await env.PRICE_CACHE.prepare(
      "CREATE TABLE IF NOT EXISTS brickset_usage_by_caller (day_key TEXT NOT NULL, caller TEXT NOT NULL, call_count INTEGER NOT NULL DEFAULT 0, updated_at INTEGER NOT NULL, PRIMARY KEY (day_key, caller))"
    ).run();
    // Table creation succeeding is all that's actually required for
    // reserveBricksetCall/getBricksetUsageToday to work correctly from
    // here on -- mark ensured now, in its own try, so a hiccup in the
    // one-time migration just below (best-effort, only matters once)
    // can't leave this permanently un-flagged and force every request on
    // this isolate to keep retrying the whole function forever.
    _bricksetUsageByCallerEnsured = true;
  } catch (e) {
    console.error("ensureBricksetUsageByCallerTable failed:", e.message);
    return;
  }
  try {
    // One-time carry-over of today's already-made seeding calls from the
    // old table, so switching over mid-day doesn't reset the shared
    // budget's count back to 0 and let a burst of calls through that the
    // old table's count would have blocked. Only ever matters once --
    // ON CONFLICT DO NOTHING makes every later call (this isolate or any
    // other) a no-op after the first successful carry-over.
    const day = todayKey();
    const old = await env.PRICE_CACHE.prepare(
      "SELECT call_count FROM brickset_usage WHERE day_key = ?"
    ).bind(day).first();
    if (old && old.call_count > 0) {
      await env.PRICE_CACHE.prepare(`
        INSERT INTO brickset_usage_by_caller (day_key, caller, call_count, updated_at)
        VALUES (?, 'seed', ?, ?)
        ON CONFLICT(day_key, caller) DO NOTHING
      `).bind(day, old.call_count, Date.now()).run();
    }
  } catch (e) {
    console.error("brickset_usage carry-over failed:", e.message);
  }
}
__name(ensureBricksetUsageByCallerTable, "ensureBricksetUsageByCallerTable");
// Atomically reserves one Brickset call for `caller`, enforcing both that
// caller's own cap (ownCap) and the shared cross-caller total
// (BRICKSET_SEED_DAILY_BUDGET) in a single UPDATE -- this is what actually
// closes the race the old getBricksetUsageToday/incrementBricksetUsage
// read-then-act pair had: concurrent callers could all read the same
// pre-increment count and collectively overshoot before any of their
// increments landed. The row is inserted first if it doesn't exist yet
// (idempotent under concurrency via ON CONFLICT DO NOTHING) so the UPDATE
// below always has a row to match; the UPDATE's WHERE clause re-checks both
// caps against the CURRENT persisted state as one atomic statement (SQLite
// runs a single statement in its own implicit transaction), so nothing can
// interleave between reading the counts and committing the increment.
// Returns the new count on success, or null if either cap would be
// exceeded -- callers should treat null exactly like today's "budget
// exhausted" case and not make the external call. Trade-off: this reserves
// BEFORE the external call is attempted, so a call that then fails or
// errors still spends budget -- unavoidable without a second round trip
// that would just reopen the same race window.
async function reserveBricksetCall(env, caller, ownCap) {
  await ensureBricksetUsageByCallerTable(env);
  const day = todayKey();
  const now = Date.now();
  try {
    await env.PRICE_CACHE.prepare(`
      INSERT INTO brickset_usage_by_caller (day_key, caller, call_count, updated_at)
      VALUES (?, ?, 0, ?)
      ON CONFLICT(day_key, caller) DO NOTHING
    `).bind(day, caller, now).run();
    const row = await env.PRICE_CACHE.prepare(`
      UPDATE brickset_usage_by_caller
      SET call_count = call_count + 1, updated_at = ?
      WHERE day_key = ? AND caller = ?
        AND call_count < ?
        AND (SELECT COALESCE(SUM(call_count), 0) FROM brickset_usage_by_caller WHERE day_key = ?) < ?
      RETURNING call_count
    `).bind(now, day, caller, ownCap, day, BRICKSET_SEED_DAILY_BUDGET).first();
    return row ? row.call_count : null;
  } catch (e) {
    console.error("reserveBricksetCall failed:", e.message);
    return -1;
  }
}
__name(reserveBricksetCall, "reserveBricksetCall");
// Read-only usage for reporting (admin/activity, /brickset/usage) -- not
// used to gate any real decision, those go through reserveBricksetCall's
// atomic check instead. Pass a caller to get just that caller's count, or
// omit it for the total across every caller.
async function getBricksetUsageToday(env, caller) {
  await ensureBricksetUsageByCallerTable(env);
  try {
    if (caller) {
      const row = await env.PRICE_CACHE.prepare(
        "SELECT call_count FROM brickset_usage_by_caller WHERE day_key = ? AND caller = ?"
      ).bind(todayKey(), caller).first();
      return row?.call_count ?? 0;
    }
    const row = await env.PRICE_CACHE.prepare(
      "SELECT COALESCE(SUM(call_count), 0) as total FROM brickset_usage_by_caller WHERE day_key = ?"
    ).bind(todayKey()).first();
    return row?.total ?? 0;
  } catch (e) {
    console.error("brickset usage read failed:", e.message);
    return 0;
  }
}
__name(getBricksetUsageToday, "getBricksetUsageToday");
async function handleBricksetUsage(env) {
  const seedUsed = await getBricksetUsageToday(env, "seed");
  const setImageUsed = await getBricksetUsageToday(env, "set_image");
  const totalUsed = await getBricksetUsageToday(env);
  return json({
    day: todayKey(),
    seed_calls_today: seedUsed,
    seed_budget: BRICKSET_SEED_DAILY_BUDGET,
    seed_budget_remaining: Math.max(0, BRICKSET_SEED_DAILY_BUDGET - totalUsed),
    set_image_calls_today: setImageUsed,
    total_calls_today: totalUsed,
    note: "seed_calls_today/set_image_calls_today are this Worker's own two callers; the app's direct retail/extras/barcode lookups still aren't visible here. Budget is intentionally generous (real 2026-08-16 testing put 110 calls/day through with zero errors) -- watch seed_errors for the real signal if this key ever actually throttles."
  });
}
__name(handleBricksetUsage, "handleBricksetUsage");
// Aggregated read-only activity snapshot for the ops dashboard artifact --
// same x-brikstax-secret gate as /whats-new/all and /community/moderate,
// added 2026-09-02. NOT because anything it returns is sensitive (still
// just non-sensitive counts/public content, same as the comment below used
// to justify no auth at all) -- because every field here costs a real,
// uncached COUNT(*)/GROUP BY scan of barcode_cache on every single call,
// and this endpoint had no rate limit or auth of any kind, reachable by
// anyone who found the bare URL. Contributed real D1 read-quota pressure on
// top of the (separately fixed) barcode_cache.set_num index gap -- closing
// this off is cheap insurance regardless of whether it was ever the actual
// culprit, since nothing in the app or website ever called it anyway.
async function handleAdminActivity(request, env) {
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  if (!env.PRICE_CACHE) return err("No D1 binding");
  const out = { generated_at: Date.now() };
  try {
    const seedStatus = await env.PRICE_CACHE.prepare(
      "SELECT rb_page, rb_done, last_run FROM seed_progress WHERE id = 1"
    ).first();
    const barcodeCount = await env.PRICE_CACHE.prepare("SELECT COUNT(*) as cnt FROM barcode_cache").first();
    const queueCount = await env.PRICE_CACHE.prepare("SELECT COUNT(*) as cnt FROM seed_queue").first();
    const dailyGrowth = await env.PRICE_CACHE.prepare(`
      SELECT date(cached_at/1000, 'unixepoch') as day, COUNT(*) as cnt
      FROM barcode_cache GROUP BY day ORDER BY day DESC LIMIT 14
    `).all();
    out.barcodes = {
      total_cached: barcodeCount?.cnt ?? 0,
      queue_size: queueCount?.cnt ?? 0,
      rebrickable_page: seedStatus?.rb_page ?? null,
      rebrickable_exhausted: seedStatus?.rb_done === 1,
      last_run: seedStatus?.last_run ?? null,
      daily_growth: (dailyGrowth.results || []).reverse()
    };
  } catch (e) {
    out.barcodes = { error: e.message };
  }
  out.brickset_usage = {
    day: todayKey(),
    seed_calls_today: await getBricksetUsageToday(env, "seed"),
    set_image_calls_today: await getBricksetUsageToday(env, "set_image"),
    total_calls_today: await getBricksetUsageToday(env),
    seed_budget: BRICKSET_SEED_DAILY_BUDGET
  };
  try {
    const monthKey = (/* @__PURE__ */ new Date()).toISOString().slice(0, 7);
    const row = await env.PRICE_CACHE.prepare(
      "SELECT call_count FROM ebay_usage WHERE month_key = ?"
    ).bind(monthKey).first();
    out.ebay_usage = { month: monthKey, calls: row?.call_count ?? 0, cap: 1350 };
  } catch (e) {
    out.ebay_usage = { error: e.message };
  }
  try {
    const totalDeals = await env.PRICE_CACHE.prepare(
      "SELECT COUNT(*) as cnt FROM deals WHERE expires_at IS NULL OR expires_at > ?"
    ).bind(Date.now()).first();
    const recentDeals = await env.PRICE_CACHE.prepare(`
      SELECT title, retailer, deal_price, retail_price, created_at FROM deals
      ORDER BY created_at DESC LIMIT 6
    `).all();
    out.deals = { total_live: totalDeals?.cnt ?? 0, recent: recentDeals.results || [] };
  } catch (e) {
    out.deals = { error: e.message };
  }
  try {
    const totalNews = await env.PRICE_CACHE.prepare("SELECT COUNT(*) as cnt FROM news").first();
    const recentNews = await env.PRICE_CACHE.prepare(`
      SELECT title, type, posted_at FROM news ORDER BY posted_at DESC LIMIT 6
    `).all();
    out.news = { total: totalNews?.cnt ?? 0, recent: recentNews.results || [] };
  } catch (e) {
    out.news = { error: e.message };
  }
  try {
    await ensurePriceHistoryTable(env);
    await ensurePriceHistorySnapshotDateIndex(env);
    const historyCount = await env.PRICE_CACHE.prepare("SELECT COUNT(*) as cnt FROM price_history").first();
    const setsTracked = await env.PRICE_CACHE.prepare("SELECT COUNT(DISTINCT set_num) as cnt FROM price_history").first();
    const range = await env.PRICE_CACHE.prepare("SELECT MIN(snapshot_date) as first, MAX(snapshot_date) as last FROM price_history").first();
    out.price_history = {
      total_rows: historyCount?.cnt ?? 0,
      sets_tracked: setsTracked?.cnt ?? 0,
      first_snapshot: range?.first ?? null,
      last_snapshot: range?.last ?? null
    };
  } catch (e) {
    out.price_history = { error: e.message };
  }
  try {
    const statusRows = await env.PRICE_CACHE.prepare(
      "SELECT status, COUNT(*) as cnt FROM community_posts GROUP BY status"
    ).all();
    const byStatus = {};
    for (const r of statusRows.results || []) byStatus[r.status] = r.cnt;
    const likes = await env.PRICE_CACHE.prepare("SELECT COUNT(*) as cnt FROM community_likes").first();
    out.community = {
      pending: byStatus.pending || 0,
      approved: byStatus.approved || 0,
      rejected: byStatus.rejected || 0,
      total_likes: likes?.cnt ?? 0
    };
  } catch (e) {
    out.community = { error: e.message };
  }
  return json(out);
}
__name(handleAdminActivity, "handleAdminActivity");
async function runSeedBatch(env) {
  if (!env.PRICE_CACHE) return { ok: false, reason: "no_db" };
  await ensureMonthlyCatchupColumn(env);
  await ensureBackfillCompleteColumn(env);
  const bsKey = env.BRICKSET_KEY || BRICKSET_KEY_FALLBACK;
  const now = /* @__PURE__ */ new Date();
  const monthKey = now.toISOString().slice(0, 7);
  const dayOfMonth = now.getUTCDate();
  let monthlyCatchup = false;
  let batch;
  let discoveryResult = null;
  const progress = await env.PRICE_CACHE.prepare(
    "SELECT monthly_catchup_month FROM seed_progress WHERE id = 1"
  ).first();
  const alreadyCaughtUpThisMonth = progress?.monthly_catchup_month === monthKey;
  if (dayOfMonth <= MONTHLY_CATCHUP_DAY_CUTOFF && !alreadyCaughtUpThisMonth) {
    monthlyCatchup = true;
    batch = await runMonthlyCatchup(env, DAILY_SEED_LIMIT);
    await env.PRICE_CACHE.prepare(
      "UPDATE seed_progress SET monthly_catchup_month = ? WHERE id = 1"
    ).bind(monthKey).run();
  } else {
    const queueCount = await env.PRICE_CACHE.prepare("SELECT COUNT(*) as cnt FROM seed_queue").first();
    let currentQueueSize = queueCount?.cnt ?? 0;
    let attempts = 0;
    // Keeps paging through discoverNewSets even when a page finds nothing
    // new (discovered === 0) -- only real exhaustion (`done`) or a real
    // fetch/parse failure (`error`) stops the walk early now. Previously
    // bailed after the very first empty page, which meant one stretch of
    // already-seeded/pre-MIN_YEAR sets could stall discovery indefinitely
    // even though plenty more pages (and eventually fresh sets) were still
    // ahead -- see MAX_DISCOVERY_ATTEMPTS_PER_RUN's own comment.
    while (currentQueueSize < DAILY_SEED_LIMIT * 2 && attempts < MAX_DISCOVERY_ATTEMPTS_PER_RUN) {
      discoveryResult = await discoverNewSets(env);
      attempts++;
      if (!discoveryResult || discoveryResult.done || discoveryResult.error) break;
      const recount = await env.PRICE_CACHE.prepare("SELECT COUNT(*) as cnt FROM seed_queue").first();
      currentQueueSize = recount?.cnt ?? 0;
    }
    batch = await getNextSeedBatch(env, DAILY_SEED_LIMIT);
  }
  if (batch.length === 0) {
    await env.PRICE_CACHE.prepare("UPDATE seed_progress SET last_run = ? WHERE id = 1").bind((/* @__PURE__ */ new Date()).toISOString()).run();
    return { ok: true, seeded: 0, skipped: 0, errors: 0, processed: 0, queue_empty: true, discovery: discoveryResult, monthly_catchup: monthlyCatchup };
  }
  let budgetExhausted = false;
  let seeded = 0, skipped = 0, errors = 0, processed = 0;
  for (const set of batch) {
    processed++;
    try {
      const existing = await env.PRICE_CACHE.prepare("SELECT barcode FROM barcode_cache WHERE set_num = ? LIMIT 1").bind(set.n).first();
      if (existing) {
        skipped++;
        await removeFromQueue(env, set.n);
        continue;
      }
    } catch (_) {
    }
    // Atomically reserves one call against both the seed caller's own
    // count and the shared cross-caller total in one D1 round trip (see
    // reserveBricksetCall) -- replaces a budget read taken once before this
    // loop started plus a local counter, which couldn't see calls another
    // concurrent invocation of this same cron, or a different caller
    // (/set-image), made in the meantime. Whatever's left in `batch` when
    // this returns null just stays queued for a later run (removeFromQueue
    // only ever happens once a set is actually resolved one way or
    // another, so nothing here is lost).
    const reserved = await reserveBricksetCall(env, "seed", BRICKSET_SEED_DAILY_BUDGET);
    if (reserved === null) {
      budgetExhausted = true;
      break;
    }
    try {
      const params = JSON.stringify({ setNumber: `${set.n}-1`, pageSize: 1 });
      const bsUrl = `https://brickset.com/api/v3.asmx/getSets?apiKey=${encodeURIComponent(bsKey)}&userHash=&params=${encodeURIComponent(params)}`;
      const resp = await fetch(bsUrl, { headers: { "User-Agent": "BrikStax/2.4", "Accept": "application/json" } });
      if (!resp.ok) {
        await logSeedError(env, set.n, `HTTP ${resp.status}`);
        errors++;
        await removeFromQueue(env, set.n);
        await sleep(BRICKSET_DELAY_MS);
        continue;
      }
      const text = await resp.text();
      const ji = text.indexOf("{");
      if (ji < 0) {
        await logSeedError(env, set.n, "No JSON");
        errors++;
        await removeFromQueue(env, set.n);
        await sleep(BRICKSET_DELAY_MS);
        continue;
      }
      const d = JSON.parse(text.substring(ji));
      const sets = d.sets || [];
      if (sets.length === 0) {
        skipped++;
        await removeFromQueue(env, set.n);
        await sleep(BRICKSET_DELAY_MS);
        continue;
      }
      const s = sets[0];
      const upc = s.barcode?.UPC || null;
      const ean = s.barcode?.EAN || null;
      if (!upc && !ean) {
        skipped++;
        await removeFromQueue(env, set.n);
        await sleep(BRICKSET_DELAY_MS);
        continue;
      }
      const stmt = env.PRICE_CACHE.prepare(`
        INSERT INTO barcode_cache (barcode, set_num, set_name, cached_at)
        VALUES (?, ?, ?, ?)
        ON CONFLICT(barcode) DO UPDATE SET
          set_num = excluded.set_num, set_name = excluded.set_name, cached_at = excluded.cached_at
      `);
      const name = s.name || set.name;
      if (upc) await stmt.bind(upc, set.n, name, Date.now()).run();
      if (ean) await stmt.bind(ean, set.n, name, Date.now()).run();
      seeded++;
      await removeFromQueue(env, set.n);
    } catch (e) {
      await logSeedError(env, set.n, e.message || "unknown");
      errors++;
      await removeFromQueue(env, set.n);
    }
    await sleep(BRICKSET_DELAY_MS);
  }
  await env.PRICE_CACHE.prepare("UPDATE seed_progress SET last_run = ? WHERE id = 1").bind((/* @__PURE__ */ new Date()).toISOString()).run();
  const remaining = await env.PRICE_CACHE.prepare("SELECT COUNT(*) as cnt FROM seed_queue").first();
  const usedToday = await getBricksetUsageToday(env, "seed");
  return { ok: true, seeded, skipped, errors, processed, queue_remaining: remaining?.cnt ?? 0, discovery: discoveryResult, monthly_catchup: monthlyCatchup, brickset_calls_today: usedToday, brickset_seed_budget: BRICKSET_SEED_DAILY_BUDGET, budget_exhausted: budgetExhausted };
}
__name(runSeedBatch, "runSeedBatch");
// Same x-brikstax-secret gate as handleAdminActivity, added 2026-09-02 --
// see that function's comment for why (uncached COUNT(*) scans of
// barcode_cache on every call, previously reachable with no auth at all).
async function handleSeedStatus(request, env) {
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  if (!env.PRICE_CACHE) return err("No D1 binding");
  try {
    const progress = await env.PRICE_CACHE.prepare("SELECT * FROM seed_progress WHERE id = 1").first();
    const barcodeCount = await env.PRICE_CACHE.prepare("SELECT COUNT(*) as cnt FROM barcode_cache").first();
    const queueCount = await env.PRICE_CACHE.prepare("SELECT COUNT(*) as cnt FROM seed_queue").first();
    const nextSet = await env.PRICE_CACHE.prepare("SELECT set_num FROM seed_queue ORDER BY queued_at ASC LIMIT 1").first();
    return json({ mode: "dynamic", barcodes_cached: barcodeCount?.cnt ?? 0, queue_size: queueCount?.cnt ?? 0, rebrickable_page: progress?.rb_page ?? 1, rebrickable_exhausted: progress?.rb_done === 1, backfill_complete: progress?.rb_backfill_complete === 1, last_run: progress?.last_run ?? "never", next_set: nextSet?.set_num ?? null, monthly_catchup_month: progress?.monthly_catchup_month ?? null });
  } catch (e) {
    return err(`DB error: ${e.message}`);
  }
}
__name(handleSeedStatus, "handleSeedStatus");
// Same x-brikstax-secret gate as handleAdminActivity/handleSeedStatus, added
// after a code review caught this one and handleSeedErrors below being
// missed in that same pass -- this one especially, since unlike the other
// two (read-only), a bare GET here actually TRIGGERS a real seed batch:
// live BrickSet calls and D1 writes, on demand, for anyone with the URL.
async function handleSeedRun(request, env) {
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  return json(await runSeedBatch(env));
}
__name(handleSeedRun, "handleSeedRun");
async function handleSeedErrors(request, env) {
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  if (!env.PRICE_CACHE) return err("No D1 binding");
  try {
    const rows = await env.PRICE_CACHE.prepare("SELECT * FROM seed_errors ORDER BY occurred_at DESC LIMIT 30").all();
    return json({ errors: rows.results || [] });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleSeedErrors, "handleSeedErrors");
async function handleBarcodeCache(request, env) {
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const { ean, set_num, set_name } = body;
  if (!ean || !set_num) return err("Missing ean or set_num");
  if (!env.PRICE_CACHE) return json({ ok: false, reason: "no_db" });
  try {
    await env.PRICE_CACHE.prepare(`
      INSERT INTO barcode_cache (barcode, set_num, set_name, cached_at)
      VALUES (?, ?, ?, ?)
      ON CONFLICT(barcode) DO UPDATE SET
        set_num = excluded.set_num, set_name = excluded.set_name, cached_at = excluded.cached_at
    `).bind(ean, set_num, set_name || null, Date.now()).run();
    return json({ ok: true, ean, set_num });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handleBarcodeCache, "handleBarcodeCache");
// iPhones read a 12-digit UPC as 13 digits with a 0 in front, so both forms
// of a US barcode have to find the same row.
function barcodeForms(code) {
  if (/^0\d{12}$/.test(code)) return [code.slice(1), code];
  if (/^\d{12}$/.test(code)) return [code, "0" + code];
  return [code];
}
__name(barcodeForms, "barcodeForms");
async function handleBarcode(url, env) {
  const ean = url.searchParams.get("ean");
  if (!ean) return err("Missing ean param");
  if (env.PRICE_CACHE) {
    try {
      // A box's barcode never changes, so a saved one never expires.
      const forms = barcodeForms(ean);
      const row = await env.PRICE_CACHE.prepare(
        `SELECT * FROM barcode_cache WHERE barcode IN (${forms.map(() => "?").join(",")}) LIMIT 1`
      ).bind(...forms).first();
      if (row) return json({ source: "cache", barcode: ean, set_num: row.set_num, set_name: row.set_name });
    } catch (e) {
      console.error("D1 barcode read:", e.message);
    }
  }
  let setNum = null, setName = null;
  const urls = [`https://rebrickable.com/api/v3/lego/sets/?search=${ean}&page_size=1`];
  if (ean.length === 12) urls.push(`https://rebrickable.com/api/v3/lego/sets/?search=0${ean}&page_size=1`);
  for (const rbUrl of urls) {
    try {
      const resp = await rbFetch(rbUrl, env);
      if (resp.ok) {
        const d = await resp.json();
        if (d.results?.length > 0) {
          setNum = (d.results[0].set_num || "").replace(/-\d+$/, "");
          setName = d.results[0].name || null;
          break;
        }
      }
    } catch (e) {
      console.error("Rebrickable search:", e.message);
    }
  }
  if (!setNum) return json({ found: false, barcode: ean }, 404);
  if (env.PRICE_CACHE) {
    try {
      await env.PRICE_CACHE.prepare(`
        INSERT INTO barcode_cache (barcode, set_num, set_name, cached_at)
        VALUES (?, ?, ?, ?)
        ON CONFLICT(barcode) DO UPDATE SET
          set_num = excluded.set_num, set_name = excluded.set_name, cached_at = excluded.cached_at
      `).bind(ean, setNum, setName, Date.now()).run();
    } catch (e) {
      console.error("D1 barcode write:", e.message);
    }
  }
  return json({ source: "rebrickable", barcode: ean, set_num: setNum, set_name: setName });
}
__name(handleBarcode, "handleBarcode");
async function handleBarcodeSubmit(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const { barcode, set_num, user_id } = body;
  if (!barcode || !set_num || !user_id) {
    return err("Missing barcode, set_num, or user_id");
  }
  const cleanSetNum = String(set_num).replace(/-\d+$/, "").trim();
  const cleanBarcode = barcodeForms(String(barcode).trim())[0];
  try {
    await env.PRICE_CACHE.prepare(`
      INSERT INTO barcode_submissions (barcode, set_num, user_id, submitted_at)
      VALUES (?, ?, ?, ?)
      ON CONFLICT(barcode, user_id) DO UPDATE SET
        set_num = excluded.set_num, submitted_at = excluded.submitted_at
    `).bind(cleanBarcode, cleanSetNum, user_id, Date.now()).run();
  } catch (e) {
    return err("DB error: " + e.message, 500);
  }
  let agreeCount = 0;
  try {
    const result = await env.PRICE_CACHE.prepare(`
      SELECT COUNT(DISTINCT user_id) as cnt FROM barcode_submissions
      WHERE barcode = ? AND set_num = ?
    `).bind(cleanBarcode, cleanSetNum).first();
    agreeCount = result?.cnt ?? 0;
  } catch (e) {
    console.error("Consensus count failed:", e.message);
  }
  const CONSENSUS_THRESHOLD = 2;
  let promoted = false;
  if (agreeCount >= CONSENSUS_THRESHOLD) {
    let setName = null;
    try {
      const resp = await rbFetch(`sets/${cleanSetNum}-1/`, env);
      if (resp.ok) {
        const d = await resp.json();
        setName = d.name || null;
      }
    } catch (e) {
      console.error("Rebrickable lookup for promotion failed:", e.message);
    }
    try {
      await env.PRICE_CACHE.prepare(`
        INSERT INTO barcode_cache (barcode, set_num, set_name, cached_at)
        VALUES (?, ?, ?, ?)
        ON CONFLICT(barcode) DO UPDATE SET
          set_num = excluded.set_num, set_name = excluded.set_name, cached_at = excluded.cached_at
      `).bind(cleanBarcode, cleanSetNum, setName, Date.now()).run();
      promoted = true;
    } catch (e) {
      console.error("Promotion to barcode_cache failed:", e.message);
    }
  }
  return json({
    ok: true,
    agree_count: agreeCount,
    threshold: CONSENSUS_THRESHOLD,
    promoted
  });
}
__name(handleBarcodeSubmit, "handleBarcodeSubmit");
async function handleProxy(url) {
  const target = url.searchParams.get("url");
  if (!target) return err("Missing url param");
  const allowed = ALLOWED.some((a) => target.includes(a));
  if (!allowed) return err(`Domain not allowed`, 403);
  try {
    const resp = await fetch(target, { headers: { "User-Agent": "BrikStax/2.4", "Accept": "application/json" } });
    const body = await resp.text();
    return new Response(body, { status: resp.status, headers: { "Content-Type": "application/json", ...CORS } });
  } catch (e) {
    return err(`Proxy error: ${e.message}`, 502);
  }
}
__name(handleProxy, "handleProxy");
// The `ebay_usage` table was referenced by handleEbay/handleEbayUsage from
// the start but never actually created by any migration -- every read and
// write against it was silently failing inside its own try/catch this
// whole time (SQLITE_ERROR: no such table), which is why the "eBay API
// usage" tile in Settings sat frozen at 0 forever regardless of how many
// real calls were made, and why the monthly cap could never actually kick
// in. Self-healing CREATE TABLE IF NOT EXISTS, same lazy-migration shape
// as ensureGuidHashColumns below -- called from both handlers since either
// could be the first request to touch it.
async function ensureEbayUsageTable(env) {
  try {
    await env.PRICE_CACHE.prepare(
      "CREATE TABLE IF NOT EXISTS ebay_usage (month_key TEXT PRIMARY KEY, call_count INTEGER NOT NULL DEFAULT 0, updated_at INTEGER NOT NULL)"
    ).run();
  } catch (e) {
    console.error("ensureEbayUsageTable failed:", e.message);
  }
}
__name(ensureEbayUsageTable, "ensureEbayUsageTable");
async function handleEbay(request, env) {
  if (env.PRICE_CACHE) await ensureEbayUsageTable(env);
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON body");
  }
  const { num, condition, name, force } = body;
  if (!num || !condition) return err("Missing num or condition");
  const cacheKey = `${num}:${condition}`;
  // `force` (currently only ever sent by dev-mode "Force refresh all")
  // skips the shared D1 cache read entirely so the caller always gets a
  // live RapidAPI call -- and therefore a real ebay_usage increment below.
  // Without this, "force" only ever meant "ignore the *client's own*
  // staleness check" -- the Worker still silently served its 7-day shared
  // cache underneath regardless, which is why the eBay API usage counter
  // in Settings could sit frozen indefinitely even while repeatedly
  // tapping refresh: almost every call was a cache hit, never reaching the
  // increment. The monthly cap check right below still applies either way
  // -- this only bypasses the cache, not the budget guard.
  if (env.PRICE_CACHE && !force) {
    try {
      const row = await env.PRICE_CACHE.prepare("SELECT * FROM price_cache WHERE cache_key = ?").bind(cacheKey).first();
      if (row) {
        const ageMs = Date.now() - row.fetched_at;
        if (ageMs < EBAY_CACHE_TTL_DAYS * 864e5)
          return json({ source: "cache", age_hours: Math.round(ageMs / 36e5), avg: row.avg_price, median: row.median_price, min: row.min_price, max: row.max_price, count: row.listing_count, fetched_at: row.fetched_at });
      }
    } catch (e) {
      console.error("D1 eBay read:", e.message);
    }
  }
  const monthKey = (/* @__PURE__ */ new Date()).toISOString().slice(0, 7);
  const EBAY_MONTHLY_CAP = 1350;
  if (env.PRICE_CACHE) {
    try {
      const usage = await env.PRICE_CACHE.prepare(
        "SELECT call_count FROM ebay_usage WHERE month_key = ?"
      ).bind(monthKey).first();
      if (usage && usage.call_count >= EBAY_MONTHLY_CAP) {
        return err("ebay_monthly_cap_reached", 429);
      }
    } catch (e) {
      console.error("ebay_usage check failed:", e.message);
    }
  }
  const ebayKey = env.EBAY_KEY;
  if (!ebayKey) return err("eBay API key not configured", 500);
  const sealed = condition === "sealed";
  const keywords = `LEGO ${num}${name ? " " + name : ""}`;
  const excluded = sealed ? "instructions manual only parts lot bulk custom opened used displayed built" : "sealed NIB MISB unopened factory-sealed";
  let ebayData;
  try {
    const resp = await fetch(`https://${EBAY_HOST}/findCompletedItems`, {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-rapidapi-key": ebayKey, "x-rapidapi-host": EBAY_HOST },
      body: JSON.stringify({ keywords, excluded_keywords: excluded, max_search_results: "120", remove_outliers: "true", site_id: "0", category_id: "19006" })
    });
    if (resp.status === 403) return err("not_subscribed", 403);
    if (resp.status === 429) return err("rate_limited", 429);
    if (!resp.ok) return err(`eBay HTTP ${resp.status}`, 502);
    const d = await resp.json();
    ebayData = { avg: parseFloat(d.average_price) || null, median: parseFloat(d.median_price) || null, min: parseFloat(d.min_price) || null, max: parseFloat(d.max_price) || null, count: parseInt(d.results_count) || 0 };
  } catch (e) {
    return err(`eBay fetch failed: ${e.message}`, 502);
  }
  if (env.PRICE_CACHE) {
    try {
      await env.PRICE_CACHE.prepare(`
        INSERT INTO ebay_usage (month_key, call_count, updated_at)
        VALUES (?, 1, ?)
        ON CONFLICT(month_key) DO UPDATE SET
          call_count = call_count + 1, updated_at = excluded.updated_at
      `).bind(monthKey, Date.now()).run();
    } catch (e) {
      console.error("ebay_usage increment failed:", e.message);
    }
  }
  if (env.PRICE_CACHE && ebayData.avg !== null) {
    try {
      await env.PRICE_CACHE.prepare(`
        INSERT INTO price_cache (cache_key, set_num, condition, avg_price, median_price, min_price, max_price, listing_count, fetched_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(cache_key) DO UPDATE SET avg_price = excluded.avg_price, median_price = excluded.median_price, min_price = excluded.min_price, max_price = excluded.max_price, listing_count = excluded.listing_count, fetched_at = excluded.fetched_at
      `).bind(cacheKey, num, condition, ebayData.avg, ebayData.median, ebayData.min, ebayData.max, ebayData.count, Date.now()).run();
    } catch (e) {
      console.error("D1 eBay write:", e.message);
    }
  }
  return json({ source: "live", age_hours: 0, ...ebayData, fetched_at: Date.now() });
}
__name(handleEbay, "handleEbay");
// ── Nightly wishlist prices ─────────────────────────────────────────────────
// Each app sends the set numbers on its wishlist about once a day, with no
// device id, and gets the shared prices back. A set is listed once however many
// people want it, and drops off when no app has asked for it in 30 days.
const WANTED_DAYS = 30;
const WANTED_PER_NIGHT = 25;
// The night stops here, so lookups people ask for still have room under the
// monthly cap of 1350.
const WANTED_MONTHLY_STOP = 1200;
async function ensureWantedTable(env) {
  await env.PRICE_CACHE.prepare(
    "CREATE TABLE IF NOT EXISTS wanted_sets (set_num TEXT PRIMARY KEY, wanted_at INTEGER NOT NULL, tried_at INTEGER NOT NULL DEFAULT 0)"
  ).run();
}
async function handleWanted(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding", 503);
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON body");
  }
  if (!Array.isArray(body?.sets)) return err("Missing sets");
  const nums = [...new Set(body.sets.slice(0, 500).map((n) => String(n).trim()))].filter((n) => /^\d{3,7}$/.test(n));
  if (!nums.length) return json({ prices: {} });
  const list = JSON.stringify(nums);
  const now = Date.now();
  await ensureWantedTable(env);
  // Rewritten at most once a day per set.
  await env.PRICE_CACHE.prepare(
    "INSERT INTO wanted_sets (set_num, wanted_at) SELECT value, ?1 FROM json_each(?2) WHERE true ON CONFLICT(set_num) DO UPDATE SET wanted_at = excluded.wanted_at WHERE wanted_sets.wanted_at < ?1 - 86400000"
  ).bind(now, list).run();
  const { results } = await env.PRICE_CACHE.prepare(
    "SELECT set_num, avg_price, fetched_at FROM price_cache WHERE cache_key IN (SELECT value || ':sealed' FROM json_each(?1)) AND avg_price IS NOT NULL"
  ).bind(list).all();
  const prices = {};
  for (const r of results) prices[r.set_num] = { avg: r.avg_price, fetched_at: r.fetched_at };
  return json({ prices });
}
async function checkWantedPrices(env, wait = 1200) {
  if (!env.PRICE_CACHE) return { looked: 0 };
  let looked = 0;
  try {
    await ensureWantedTable(env);
    await ensureEbayUsageTable(env);
    const now = Date.now();
    const week = now - EBAY_CACHE_TTL_DAYS * 864e5;
    await env.PRICE_CACHE.prepare("DELETE FROM wanted_sets WHERE wanted_at < ?").bind(now - WANTED_DAYS * 864e5).run();
    const usage = await env.PRICE_CACHE.prepare("SELECT call_count FROM ebay_usage WHERE month_key = ?").bind(new Date().toISOString().slice(0, 7)).first();
    const room = Math.min(WANTED_PER_NIGHT, WANTED_MONTHLY_STOP - (usage?.call_count ?? 0));
    if (room <= 0) return { looked };
    const { results } = await env.PRICE_CACHE.prepare(`
      SELECT w.set_num, (SELECT set_name FROM barcode_cache WHERE set_num IN (w.set_num, w.set_num || '-1') AND set_name IS NOT NULL LIMIT 1) AS name
      FROM wanted_sets w LEFT JOIN price_cache p ON p.cache_key = w.set_num || ':sealed'
      WHERE COALESCE(p.fetched_at, 0) < ?1 AND w.tried_at < ?1
      ORDER BY MAX(COALESCE(p.fetched_at, 0), w.tried_at), w.wanted_at DESC LIMIT ?2
    `).bind(week, room).all();
    for (const { set_num, name } of results) {
      if (looked) await new Promise((r) => setTimeout(r, wait));
      looked++;
      const res = await handleEbay(new Request("https://worker/ebay", {
        method: "POST",
        body: JSON.stringify({ num: set_num, condition: "sealed", name: name || "" })
      }), env);
      // Out of lookups: the rest wait for another night.
      if (res.status === 429 || res.status === 403 || res.status === 500) break;
      // Also marked when nothing sold, so it doesn't hold up the others.
      await env.PRICE_CACHE.prepare("UPDATE wanted_sets SET tried_at = ? WHERE set_num = ?").bind(now, set_num).run();
    }
  } catch (e) {
    console.error("checkWantedPrices failed:", e.message);
  }
  console.log("Wishlist prices looked up:", looked);
  return { looked };
}
// ── General eBay sold-price search (home lab's Marketplace checker) ─────────
// Any keywords, not just LEGO sets. Requires x-lab-secret = env.LAB_SECRET
// (set with `wrangler secret put LAB_SECRET`; no default, so it's off until
// then). Shares the monthly RapidAPI cap and usage counter with /ebay, and
// caches in price_cache under "q:<keywords>:<category>" for 7 days.
async function handleEbaySearch(request, env) {
  // trim: a secret piped in through Windows PowerShell 5 arrives with a BOM and CRLF
  const labSecret = String(env.LAB_SECRET || '').replace(/^\uFEFF/, '').trim();
  if (!labSecret || request.headers.get('x-lab-secret') !== labSecret) return err('Unauthorized', 401);
  let body;
  try { body = await request.json(); } catch { return err('Invalid JSON body'); }
  const q = String(body.q || '').trim().slice(0, 100);
  const category = String(body.category_id || '').replace(/\D/g, '');
  const excluded = String(body.excluded || 'broken parts repair untested').slice(0, 200);
  if (q.length < 3) return err('Missing q');
  const cacheKey = `q:${q.toLowerCase()}:${category}`;
  if (env.PRICE_CACHE) {
    try {
      const row = await env.PRICE_CACHE.prepare('SELECT * FROM price_cache WHERE cache_key = ?').bind(cacheKey).first();
      if (row && Date.now() - row.fetched_at < EBAY_CACHE_TTL_DAYS * 864e5)
        return json({ source: 'cache', age_hours: Math.round((Date.now() - row.fetched_at) / 3600000), avg: row.avg_price, median: row.median_price, min: row.min_price, max: row.max_price, count: row.listing_count, fetched_at: row.fetched_at });
    } catch (e) { console.error('D1 eBay search read:', e.message); }
  }
  if (env.PRICE_CACHE) await ensureEbayUsageTable(env);
  const monthKey = new Date().toISOString().slice(0, 7);
  if (env.PRICE_CACHE) {
    const usage = await env.PRICE_CACHE.prepare('SELECT call_count FROM ebay_usage WHERE month_key = ?').bind(monthKey).first().catch(() => null);
    if (usage && usage.call_count >= 1350) return err('ebay_monthly_cap_reached', 429);
  }
  const ebayKey = env.EBAY_KEY;
  if (!ebayKey) return err('eBay API key not configured', 500);
  let ebayData;
  try {
    const payload = { keywords: q, excluded_keywords: excluded, max_search_results: '120', remove_outliers: 'true', site_id: '0' };
    if (category) payload.category_id = category;
    const resp = await fetch(`https://${EBAY_HOST}/findCompletedItems`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'x-rapidapi-key': ebayKey, 'x-rapidapi-host': EBAY_HOST },
      body: JSON.stringify(payload),
    });
    if (resp.status === 429) return err('rate_limited', 429);
    if (!resp.ok) return err(`eBay HTTP ${resp.status}`, 502);
    const d = await resp.json();
    ebayData = { avg: parseFloat(d.average_price) || null, median: parseFloat(d.median_price) || null, min: parseFloat(d.min_price) || null, max: parseFloat(d.max_price) || null, count: parseInt(d.results_count) || 0 };
  } catch (e) { return err(`eBay fetch failed: ${e.message}`, 502); }
  if (env.PRICE_CACHE) {
    try {
      await env.PRICE_CACHE.prepare(`
        INSERT INTO ebay_usage (month_key, call_count, updated_at) VALUES (?, 1, ?)
        ON CONFLICT(month_key) DO UPDATE SET call_count = call_count + 1, updated_at = excluded.updated_at
      `).bind(monthKey, Date.now()).run();
      if (ebayData.avg !== null) await env.PRICE_CACHE.prepare(`
        INSERT INTO price_cache (cache_key, set_num, condition, avg_price, median_price, min_price, max_price, listing_count, fetched_at)
        VALUES (?, ?, 'search', ?, ?, ?, ?, ?, ?)
        ON CONFLICT(cache_key) DO UPDATE SET avg_price = excluded.avg_price, median_price = excluded.median_price, min_price = excluded.min_price, max_price = excluded.max_price, listing_count = excluded.listing_count, fetched_at = excluded.fetched_at
      `).bind(cacheKey, q, ebayData.avg, ebayData.median, ebayData.min, ebayData.max, ebayData.count, Date.now()).run();
    } catch (e) { console.error('D1 eBay search write:', e.message); }
  }
  return json({ source: 'live', age_hours: 0, ...ebayData, fetched_at: Date.now() });
}
__name(handleEbaySearch, "handleEbaySearch");
async function handleEbayUsage(env) {
  const monthKey = (/* @__PURE__ */ new Date()).toISOString().slice(0, 7);
  const EBAY_MONTHLY_CAP = 1350;
  let calls = 0;
  if (env.PRICE_CACHE) {
    await ensureEbayUsageTable(env);
    try {
      const row = await env.PRICE_CACHE.prepare(
        "SELECT call_count FROM ebay_usage WHERE month_key = ?"
      ).bind(monthKey).first();
      calls = row?.call_count ?? 0;
    } catch (e) {
      console.error("ebay usage read failed:", e.message);
    }
  }
  return json({ month: monthKey, calls, cap: EBAY_MONTHLY_CAP, blocked: calls >= EBAY_MONTHLY_CAP });
}
__name(handleEbayUsage, "handleEbayUsage");
async function checkEbayCache(url, env) {
  const num = url.searchParams.get("num");
  const condition = url.searchParams.get("condition");
  if (!num || !condition) return err("Missing num or condition");
  if (!env.PRICE_CACHE) return json({ cached: false });
  try {
    const row = await env.PRICE_CACHE.prepare("SELECT * FROM price_cache WHERE cache_key = ?").bind(`${num}:${condition}`).first();
    if (!row) return json({ cached: false });
    const ageMs = Date.now() - row.fetched_at;
    return json({ cached: true, stale: ageMs >= EBAY_CACHE_TTL_DAYS * 864e5, age_hours: Math.round(ageMs / 36e5), avg: row.avg_price, median: row.median_price, min: row.min_price, max: row.max_price, count: row.listing_count, fetched_at: row.fetched_at });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(checkEbayCache, "checkEbayCache");
// ── Price history (passive daily archive of price_cache, zero API cost) ───
// Deliberately does NOT call eBay itself -- it only ever copies whatever is
// already sitting in price_cache (populated for free by handleEbay's normal
// traffic) into a dated row. That means a set only accrues real history once
// users actually look it up, and a quiet set's "today" row just carries
// forward its last known price -- an acceptable trade given how thin the
// eBay monthly budget already is (see handleEbay's own comments); a version
// of this that force-refreshed every tracked set daily would blow the
// monthly cap in days. set_num leads the composite PRIMARY KEY, so the one
// query pattern this table serves (WHERE set_num = ? AND condition = ?,
// ordered by date) is already covered by the PK's own index -- same lesson
// as the barcode_cache.set_num incident, applied up front this time.
async function ensurePriceHistoryTable(env) {
  try {
    await env.PRICE_CACHE.prepare(
      "CREATE TABLE IF NOT EXISTS price_history (set_num TEXT NOT NULL, condition TEXT NOT NULL, snapshot_date TEXT NOT NULL, avg_price REAL, median_price REAL, min_price REAL, max_price REAL, listing_count INTEGER, snapshotted_at INTEGER NOT NULL, PRIMARY KEY (set_num, condition, snapshot_date))"
    ).run();
  } catch (e) {
    console.error("ensurePriceHistoryTable failed:", e.message);
  }
}
__name(ensurePriceHistoryTable, "ensurePriceHistoryTable");
// price_history's PRIMARY KEY leads with set_num, so it doesn't help a
// MIN/MAX(snapshot_date) scan (snapshot_date is the *last* key column, not
// the leading one) -- /admin/activity's range query was a full table scan
// on that column specifically. This index lets SQLite answer MIN/MAX via
// the index directly instead of reading every row; retention pruning
// (prunePriceHistory) handles the COUNT(*)/COUNT(DISTINCT set_num) queries
// on the same endpoint by keeping the table itself bounded instead.
async function ensurePriceHistorySnapshotDateIndex(env) {
  try {
    await env.PRICE_CACHE.prepare(
      "CREATE INDEX IF NOT EXISTS idx_price_history_snapshot_date ON price_history(snapshot_date)"
    ).run();
  } catch (e) {
    console.error("ensurePriceHistorySnapshotDateIndex failed:", e.message);
  }
}
__name(ensurePriceHistorySnapshotDateIndex, "ensurePriceHistorySnapshotDateIndex");
// Partial index specifically on the predicate this query actually uses
// (WHERE avg_price IS NOT NULL) -- without it this is a full scan of
// price_cache on every 6-hourly tick, the exact same shape of mistake that
// caused the real 2026-09-01 barcode_cache incident (see CLAUDE.md): a
// WHERE clause on an unindexed column in a hot, recurring path. price_cache
// grows continuously from normal eBay-lookup traffic, so this only gets
// worse over time if left unindexed.
async function ensurePriceCacheAvgPriceIndex(env) {
  try {
    await env.PRICE_CACHE.prepare(
      "CREATE INDEX IF NOT EXISTS idx_price_cache_avg_price ON price_cache(avg_price) WHERE avg_price IS NOT NULL"
    ).run();
  } catch (e) {
    console.error("ensurePriceCacheAvgPriceIndex failed:", e.message);
  }
}
__name(ensurePriceCacheAvgPriceIndex, "ensurePriceCacheAvgPriceIndex");
// Called from scheduled() on the existing 6-hourly DEAL_CRON tick (not the
// hourly one) -- ON CONFLICT keeps overwriting today's row as price_cache
// changes through the day, and 4x/day is plenty for that without adding a
// new cron trigger (the account's 5-per-account cron ceiling is already
// tight, see wrangler.toml).
// price_history has no pruning of its own -- it accrues 4 rows/day per
// tracked (set_num, condition) forever. Kept well under a year of daily
// history (still far more than the chart UI ever plots) so the table stays
// a bounded size instead of growing without limit; also caps how much a
// full-table scan (e.g. /admin/activity's COUNT/MIN/MAX below) can ever
// cost, since there's now a ceiling on how large the table can get.
var PRICE_HISTORY_RETENTION_DAYS = 400;
async function prunePriceHistory(env) {
  try {
    const cutoff = new Date(Date.now() - PRICE_HISTORY_RETENTION_DAYS * 864e5).toISOString().slice(0, 10);
    await env.PRICE_CACHE.prepare(
      "DELETE FROM price_history WHERE snapshot_date < ?"
    ).bind(cutoff).run();
  } catch (e) {
    console.error("prunePriceHistory failed:", e.message);
  }
}
__name(prunePriceHistory, "prunePriceHistory");
async function snapshotPriceHistory(env) {
  if (!env.PRICE_CACHE) return { ok: false, reason: "no_db" };
  await ensurePriceHistoryTable(env);
  await ensurePriceCacheAvgPriceIndex(env);
  await ensurePriceHistorySnapshotDateIndex(env);
  const day = todayKey();
  const now = Date.now();
  try {
    const rows = await env.PRICE_CACHE.prepare(
      "SELECT set_num, condition, avg_price, median_price, min_price, max_price, listing_count FROM price_cache WHERE avg_price IS NOT NULL AND condition IN ('sealed', 'open')"
    ).all();
    const all = rows.results || [];
    // Batched instead of one sequentially-awaited INSERT per row -- that
    // was one D1 round trip per tracked (set_num, condition), and this
    // table only grows with normal eBay traffic. At a few thousand rows
    // that risked the invocation's subrequest/wall-time ceiling and could
    // silently truncate a run (rows after the cutoff just never get
    // archived that tick, with only a per-row console.error to notice by).
    // D1's batch() runs a chunk of prepared statements in one round trip;
    // chunked at 50 to stay comfortably under D1's per-batch statement
    // limit rather than sending the whole table in one call.
    const CHUNK = 50;
    let written = 0;
    for (let i = 0; i < all.length; i += CHUNK) {
      const chunk = all.slice(i, i + CHUNK);
      const stmts = chunk.map((r) => env.PRICE_CACHE.prepare(`
        INSERT INTO price_history (set_num, condition, snapshot_date, avg_price, median_price, min_price, max_price, listing_count, snapshotted_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(set_num, condition, snapshot_date) DO UPDATE SET
          avg_price = excluded.avg_price, median_price = excluded.median_price, min_price = excluded.min_price,
          max_price = excluded.max_price, listing_count = excluded.listing_count, snapshotted_at = excluded.snapshotted_at
      `).bind(r.set_num, r.condition, day, r.avg_price, r.median_price, r.min_price, r.max_price, r.listing_count, now));
      try {
        await env.PRICE_CACHE.batch(stmts);
        written += chunk.length;
      } catch (e) {
        console.error("price_history batch write failed at offset", i, ":", e.message);
      }
    }
    await prunePriceHistory(env);
    return { ok: true, day, written, scanned: all.length };
  } catch (e) {
    console.error("snapshotPriceHistory failed:", e.message);
    return { ok: false, error: e.message };
  }
}
__name(snapshotPriceHistory, "snapshotPriceHistory");
// GET /price-history?set=<num>&condition=sealed|open&days=<n, default 90>
// Not called from the app yet -- built and deployed ahead of any client
// wiring so history has time to accumulate before a screen needs it.
async function handlePriceHistory(url, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  const setNum = (url.searchParams.get("set") || "").trim();
  if (!setNum) return err("Missing set param");
  const condition = (url.searchParams.get("condition") || "sealed").trim();
  if (!["sealed", "open"].includes(condition)) return err("condition must be sealed or open");
  const daysParam = parseInt(url.searchParams.get("days") || "90", 10);
  const days = Number.isFinite(daysParam) ? Math.min(Math.max(daysParam, 1), 365) : 90;
  await ensurePriceHistoryTable(env);
  try {
    const rows = await env.PRICE_CACHE.prepare(`
      SELECT snapshot_date, avg_price, median_price, min_price, max_price, listing_count
      FROM price_history WHERE set_num = ? AND condition = ?
      ORDER BY snapshot_date DESC LIMIT ?
    `).bind(setNum, condition, days).all();
    return json({ set: setNum, condition, points: (rows.results || []).reverse() });
  } catch (e) {
    return err(`DB error: ${e.message}`, 500);
  }
}
__name(handlePriceHistory, "handlePriceHistory");
// GET /price-history/snapshot -- admin-gated manual trigger, same shape as
// /seed/run and /deals/check, so the job can be verified before the cron
// ever fires it and re-run on demand afterward.
async function handlePriceHistorySnapshot(request, env) {
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  return json(await snapshotPriceHistory(env));
}
__name(handlePriceHistorySnapshot, "handlePriceHistorySnapshot");
// ── Minifig market values (BrickEconomy, via the same D1 binding) ─────────
// Same self-healing CREATE TABLE IF NOT EXISTS shape as ensureEbayUsageTable/
// ensureBricksetUsageTable -- see that pair's own comments for why this
// pattern exists at all (an earlier table, ebay_usage, silently never
// existed for a long time because nothing ever created it). fig_num as the
// PRIMARY KEY covers the only lookup this table ever does -- no separate
// index needed, unlike barcode_cache.set_num's missing-index incident.
async function ensureMinifigValueTable(env) {
  try {
    await env.PRICE_CACHE.prepare(
      "CREATE TABLE IF NOT EXISTS minifig_value_cache (fig_num TEXT PRIMARY KEY, value_usd REAL, fetched_at INTEGER NOT NULL, zero_result INTEGER NOT NULL DEFAULT 0)"
    ).run();
  } catch (e) {
    console.error("ensureMinifigValueTable failed:", e.message);
  }
}
__name(ensureMinifigValueTable, "ensureMinifigValueTable");
// Day-keyed like brickset_usage (BrickEconomy's cap is daily), plus
// last_call_at for the 4/min sub-limit brickset_usage has no equivalent of --
// see handleMinifigValue's pacing step for how that column is actually used.
async function ensureBrickeconomyUsageTable(env) {
  try {
    await env.PRICE_CACHE.prepare(
      "CREATE TABLE IF NOT EXISTS brickeconomy_usage (day_key TEXT PRIMARY KEY, call_count INTEGER NOT NULL DEFAULT 0, last_call_at INTEGER NOT NULL DEFAULT 0, updated_at INTEGER NOT NULL)"
    ).run();
  } catch (e) {
    console.error("ensureBrickeconomyUsageTable failed:", e.message);
  }
}
__name(ensureBrickeconomyUsageTable, "ensureBrickeconomyUsageTable");
// GET /brickeconomy/value?fig=<fig_num> -- deliberately GET with a query
// param, not POST like handleEbay, since there's no request body beyond the
// identifier (see api.dart's fetchMinifigValue). Order of operations
// mirrors handleEbay exactly: cache check (no budget spent on a hit) ->
// daily budget check -> per-minute pacing -> live call -> increment usage ->
// write cache. Callers on the client side are expected to only ever reach
// this from one explicit "Check current value" button tap per minifig --
// see MinifigService.refreshValue's own doc comment -- there is deliberately
// no bulk/"refresh all" path and no client-settable force flag (unlike
// eBay's dev-only force:true) given how much smaller this budget is.
async function handleMinifigValue(url, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  await ensureMinifigValueTable(env);
  await ensureBrickeconomyUsageTable(env);
  const figNum = url.searchParams.get("fig");
  if (!figNum) return err("Missing fig param");
  try {
    const cached = await env.PRICE_CACHE.prepare(
      "SELECT * FROM minifig_value_cache WHERE fig_num = ?"
    ).bind(figNum).first();
    if (cached) {
      const ageMs = Date.now() - cached.fetched_at;
      if (ageMs < MINIFIG_VALUE_TTL_DAYS * 864e5) {
        return json({ source: "cache", age_hours: Math.round(ageMs / 36e5), value_usd: cached.value_usd, zero_result: !!cached.zero_result });
      }
    }
  } catch (e) {
    console.error("D1 minifig value read:", e.message);
  }
  const dayKey = todayKey();
  let usage;
  try {
    usage = await env.PRICE_CACHE.prepare(
      "SELECT call_count, last_call_at FROM brickeconomy_usage WHERE day_key = ?"
    ).bind(dayKey).first();
  } catch (e) {
    console.error("brickeconomy_usage read failed:", e.message);
  }
  if (usage && usage.call_count >= BRICKECONOMY_DAILY_CAP) {
    return err("brickeconomy_daily_cap_reached", 429);
  }
  // Best-effort pacing, not a perfectly atomic distributed lock (D1 has no
  // simple read-then-write-with-lock primitive here) -- acceptable given the
  // real traffic shape (individual button taps, not a hot loop). A wait
  // under 8s is absorbed inline; anything longer fails fast rather than
  // holding the request open indefinitely.
  const sinceLastMs = usage ? Date.now() - usage.last_call_at : Infinity;
  if (sinceLastMs < BRICKECONOMY_MIN_GAP_MS) {
    const waitMs = BRICKECONOMY_MIN_GAP_MS - sinceLastMs;
    if (waitMs > 8e3) return err("brickeconomy_busy_try_again", 429);
    await sleep(waitMs);
  }
  const beKey = env.BRICKECONOMY_KEY;
  if (!beKey) return err("BrickEconomy API key not configured", 500);
  let valueUsd = null;
  let zeroResult = false;
  try {
    const resp = await fetch(`https://www.brickeconomy.com/api/v1/minifig/${encodeURIComponent(figNum)}`, {
      headers: { Authorization: `Bearer ${beKey}`, Accept: "application/json" }
    });
    if (resp.status === 429) return err("rate_limited", 429);
    if (resp.status === 404) {
      zeroResult = true;
    } else if (!resp.ok) {
      return err(`BrickEconomy HTTP ${resp.status}`, 502);
    } else {
      // Field name is a best guess (value_new/current_value/value) -- the
      // real BrickEconomy response shape hasn't been seen yet, since no key
      // is provisioned. First live call after `wrangler secret put
      // BRICKECONOMY_KEY` should log `d` (temporarily) and confirm/correct
      // this against the actual JSON before relying on it for real.
      const d = await resp.json();
      valueUsd = parseFloat(d.value_new ?? d.current_value ?? d.value) || null;
      zeroResult = valueUsd === null;
    }
  } catch (e) {
    return err(`BrickEconomy fetch failed: ${e.message}`, 502);
  }
  try {
    await env.PRICE_CACHE.prepare(`
      INSERT INTO brickeconomy_usage (day_key, call_count, last_call_at, updated_at)
      VALUES (?, 1, ?, ?)
      ON CONFLICT(day_key) DO UPDATE SET
        call_count = call_count + 1, last_call_at = excluded.last_call_at, updated_at = excluded.updated_at
    `).bind(dayKey, Date.now(), Date.now()).run();
  } catch (e) {
    console.error("brickeconomy_usage increment failed:", e.message);
  }
  try {
    await env.PRICE_CACHE.prepare(`
      INSERT INTO minifig_value_cache (fig_num, value_usd, fetched_at, zero_result)
      VALUES (?, ?, ?, ?)
      ON CONFLICT(fig_num) DO UPDATE SET value_usd = excluded.value_usd, fetched_at = excluded.fetched_at, zero_result = excluded.zero_result
    `).bind(figNum, valueUsd, Date.now(), zeroResult ? 1 : 0).run();
  } catch (e) {
    console.error("D1 minifig value write:", e.message);
  }
  return json({ source: "live", age_hours: 0, value_usd: valueUsd, zero_result: zeroResult });
}
__name(handleMinifigValue, "handleMinifigValue");
// Read-only, unauthenticated -- same tier as /ebay/usage and /brickset/usage
// (no sensitive data, just counts) -- lets Settings show the shared daily
// budget instead of the app silently hitting brickeconomy_daily_cap_reached
// with no visibility into why, the same kind of surprise a missing index on
// barcode_cache already caused once for the D1 read quota.
async function handleBrickeconomyUsage(env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  await ensureBrickeconomyUsageTable(env);
  const dayKey = todayKey();
  let calls = 0;
  try {
    const row = await env.PRICE_CACHE.prepare(
      "SELECT call_count FROM brickeconomy_usage WHERE day_key = ?"
    ).bind(dayKey).first();
    calls = row?.call_count ?? 0;
  } catch (e) {
    console.error("brickeconomy usage read failed:", e.message);
  }
  return json({ day: dayKey, calls, cap: BRICKECONOMY_DAILY_CAP, remaining: Math.max(0, BRICKECONOMY_DAILY_CAP - calls), blocked: calls >= BRICKECONOMY_DAILY_CAP });
}
__name(handleBrickeconomyUsage, "handleBrickeconomyUsage");
// ── Set image transparency cache ────────────────────────────────────────
// Rebrickable's set_img_url is inconsistent despite always looking like a
// .jpg URL: some sets' images (primary or one of Brickset's extra gallery
// photos) are real RGBA PNGs with a genuine transparent background,
// others are plain baseline JPEGs that can never have one -- confirmed by
// actually downloading and inspecting real examples (`file` on the bytes,
// not the URL extension). A PNG's IHDR chunk declares its color type at a
// fixed byte offset (25) -- 6 (truecolor+alpha) or 4 (greyscale+alpha)
// means a real alpha channel -- so a short HTTP Range request for just the
// first ~34 bytes is enough to know, without downloading the whole photo.
// Same lazy per-set-lookup cache shape as minifig_value_cache: checked
// once the first time any client asks about a set, cached afterward.
// Isolate-scoped memoization for the three set-image tables' CREATE TABLE
// IF NOT EXISTS calls -- these were previously re-run on every single
// /set-image request (cache hit or miss), each paying a real D1 round trip
// for a statement that only ever needs to succeed once per isolate's
// lifetime. Same category of unconditional per-request D1 traffic as the
// 2026-09-01 barcode_cache incident (see CLAUDE.md), just smaller in
// magnitude. Only marked ensured AFTER a successful run, so a transient D1
// error during cold start doesn't permanently skip creation for the rest
// of this isolate's life -- the next request just retries.
var _setImageTablesEnsured = /* @__PURE__ */ new Set();
async function ensureSetImageCacheTable(env) {
  if (_setImageTablesEnsured.has("cache")) return;
  try {
    await env.PRICE_CACHE.prepare(
      "CREATE TABLE IF NOT EXISTS set_image_cache (set_num TEXT PRIMARY KEY, transparent_url TEXT, checked_at INTEGER NOT NULL)"
    ).run();
    _setImageTablesEnsured.add("cache");
  } catch (e) {
    console.error("ensureSetImageCacheTable failed:", e.message);
  }
}
__name(ensureSetImageCacheTable, "ensureSetImageCacheTable");
// Per-IP, per-day counter -- /set-image has no user auth to key off of (no
// account system in this app at all), so IP is the only identity available.
// Caps abuse (a script iterating many never-cached set numbers, each a real
// Rebrickable call and up to 2 Brickset calls) without needing anything the
// rest of this Worker doesn't already have.
async function ensureSetImageRateLimitTable(env) {
  if (_setImageTablesEnsured.has("rate_limit")) return;
  try {
    await env.PRICE_CACHE.prepare(
      "CREATE TABLE IF NOT EXISTS set_image_rate_limit (ip TEXT NOT NULL, day_key TEXT NOT NULL, call_count INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (ip, day_key))"
    ).run();
    _setImageTablesEnsured.add("rate_limit");
  } catch (e) {
    console.error("ensureSetImageRateLimitTable failed:", e.message);
  }
}
__name(ensureSetImageRateLimitTable, "ensureSetImageRateLimitTable");
var SET_IMAGE_CACHE_TTL_DAYS = 90;
var SET_IMAGE_IP_DAILY_CAP = 200;
// Separate, smaller sub-cap on top of the shared cross-caller
// BRICKSET_SEED_DAILY_BUDGET check every Brickset call goes through -- this
// endpoint alone can never eat more than this many of that shared budget in
// a day, so even sustained abuse (or an app bug hammering it) leaves the
// real seeding pipeline (runSeedBatch) most of its budget. Enforced
// atomically alongside the shared total by reserveBricksetCall(env,
// "set_image", SET_IMAGE_BRICKSET_DAILY_CAP) below -- this used to be its
// own fully duplicated table+3-function tracking system (a real, separately
// noted code-smell); both callers now share one brickset_usage_by_caller
// table, keyed by day_key + caller, instead.
var SET_IMAGE_BRICKSET_DAILY_CAP = 100;
// Reads only as many bytes as needed (a PNG's IHDR ends at byte 28) to
// learn the color type, then cancels the rest of the stream -- covers both
// the common case (origin honors the Range header, response body is
// already just those ~34 bytes) and the case a CDN ignores Range and
// returns the whole file anyway (some S3/CDN configs do): either way this
// never buffers a full multi-hundred-KB/MB photo just to read 5 bytes.
async function probeImageHasAlpha(url) {
  try {
    const res = await fetch(url, { headers: { Range: "bytes=0-33" } });
    if (!res.ok && res.status !== 206) return false;
    if (!res.body) return false;
    const reader = res.body.getReader();
    let buf = new Uint8Array(0);
    while (buf.length < 29) {
      const { done, value } = await reader.read();
      if (done) break;
      const merged = new Uint8Array(buf.length + value.length);
      merged.set(buf);
      merged.set(value, buf.length);
      buf = merged;
    }
    reader.cancel().catch(() => {});
    if (buf.length < 29) return false;
    const isPng = buf[0] === 137 && buf[1] === 80 && buf[2] === 78 && buf[3] === 71;
    if (!isPng) return false;
    const colorType = buf[25];
    return colorType === 6 || colorType === 4;
  } catch (e) {
    return false;
  }
}
__name(probeImageHasAlpha, "probeImageHasAlpha");
// In-isolate de-dupe for concurrent requests racing on the exact same
// uncached set number (e.g. the same set showing in both a dashboard rail
// and the Inventory list at once, each mounting its own SetPhotoThumb at
// roughly the same moment). Cloudflare keeps an isolate warm across
// requests, so this Map correctly catches the common within-isolate case;
// it doesn't (and can't, without Durable Objects) catch a race across two
// different isolates -- an accepted, documented gap, same tolerance
// handleMinifigValue's own "not a perfectly atomic distributed lock"
// comment already applies to this codebase.
var _setImageInFlight = /* @__PURE__ */ new Map();
// GET /set-image?num=<setNum> -- checks the set's own Rebrickable image
// first (cheapest: one RB call this Worker already has a key for, no
// Brickset budget spent if it's already a real PNG), only reaching into
// Brickset's gallery (getSets -> getAdditionalImages, same shared
// brickset_usage/day counter and BRICKSET_SEED_DAILY_BUDGET the seeding
// pipeline uses, plus this endpoint's own smaller sub-cap) when the primary
// image isn't transparent. Most sets should resolve on the free Rebrickable
// check alone. A definitive negative (every check we attempted actually
// completed, none were skipped for budget/rate-limit reasons, none errored)
// is what gets cached for 90 days -- a transient failure or a budget-skip
// returns the same shape but is deliberately NOT cached, so the next
// request gets a real chance to complete the check instead of being stuck
// behind a false "no transparent image" for the full TTL.
async function handleSetImage(request, url, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  // Remote kill switch -- every other paid/external-API surface in this
  // file can be throttled via an env var without a redeploy (see
  // FEATURE_MINIFIG_VALUES); this one shipped without one. Off means a
  // clean, fast error -- the client (Api.fetchTransparentSetImage) already
  // treats any non-200 response as "no transparent image found" and falls
  // back to whatever image it already had, so no client-side change is
  // needed to make this safe to flip.
  if (env.SET_IMAGE_DISABLED === "true") return err("set_image_disabled", 503);
  await ensureSetImageCacheTable(env);
  const setNumRaw = (url.searchParams.get("num") || "").trim();
  if (!setNumRaw) return err("Missing num param");
  // Real LEGO set numbers: 2-7 digits, optional "-N" variant suffix. Cheap
  // to check before spending any API calls or budget on garbage input.
  if (!/^\d{2,7}(-\d{1,2})?$/.test(setNumRaw)) return err("Invalid set number");
  const setNum = setNumRaw;

  // Cache check moved ahead of the rate limit -- a cache hit costs nothing
  // (no external API call, no Brickset budget), so it shouldn't count
  // against the same per-IP cap that exists to bound expensive live
  // lookups. A screen rendering many already-resolved thumbnails used to
  // burn the whole day's cap on free reads alone, then get rate-limited on
  // a genuinely new set later. Only a request that actually falls through
  // to a live lookup below reaches the rate limiter now.
  try {
    const cached = await env.PRICE_CACHE.prepare(
      "SELECT * FROM set_image_cache WHERE set_num = ?"
    ).bind(setNum).first();
    if (cached) {
      const ageMs = Date.now() - cached.checked_at;
      if (ageMs < SET_IMAGE_CACHE_TTL_DAYS * 864e5) {
        return json({ source: "cache", transparent_url: cached.transparent_url || null });
      }
    }
  } catch (e) {
    console.error("D1 set_image read:", e.message);
  }

  // Only requests that actually miss the cache reach here. Combined into a
  // single INSERT...RETURNING instead of the previous SELECT-then-INSERT --
  // that was two round trips with a real gap between them: concurrent
  // requests from the same IP could all read the same pre-increment count
  // and all pass the check before any of their increments landed, letting
  // the cap be exceeded under bursty traffic. Checking the count AFTER an
  // atomic increment closes that gap (each request's own increment is
  // included in what it checks), and it also removes the previous failure
  // mode where a transient write error left a stale, never-incremented
  // count in place for the rest of the day, silently disabling the cap --
  // there's no separate cached read left for that to happen to; a failed
  // call here just fails to rate-limit that one request, same as today.
  await ensureSetImageRateLimitTable(env);
  const ip = request.headers.get("CF-Connecting-IP") || "unknown";
  const rlDay = todayKey();
  try {
    const rl = await env.PRICE_CACHE.prepare(`
      INSERT INTO set_image_rate_limit (ip, day_key, call_count)
      VALUES (?, ?, 1)
      ON CONFLICT(ip, day_key) DO UPDATE SET call_count = call_count + 1
      RETURNING call_count
    `).bind(ip, rlDay).first();
    if (rl && rl.call_count > SET_IMAGE_IP_DAILY_CAP) {
      return err("rate_limited", 429);
    }
  } catch (e) {
    console.error("set_image rate limit check failed:", e.message);
  }

  if (_setImageInFlight.has(setNum)) {
    return _setImageInFlight.get(setNum);
  }
  const work = (async () => {
    let transparentUrl = null;
    // Only a check that actually completed (found a real answer, or hit a
    // clean 404 meaning "nothing to check") counts as definitive. A
    // transient error OR a budget/rate-limit skip leaves this false, which
    // keeps a negative result from being cached below -- see this
    // function's own doc comment for why that matters.
    let definitive = true;
    const rbSetNum = setNum.includes("-") ? setNum : `${setNum}-1`;
    try {
      const rbRes = await rbFetch(`sets/${rbSetNum}/`, env);
      if (rbRes.ok) {
        const setData = await rbRes.json();
        const primary = setData.set_img_url;
        if (primary && await probeImageHasAlpha(primary)) {
          transparentUrl = primary;
        }
      } else if (rbRes.status !== 404) {
        // 404 = confirmed no such set variant, a real (definitive) answer
        // of "no primary image to check". Anything else (5xx, 429, ...) is
        // a transient failure, not a real negative.
        definitive = false;
      }
    } catch (e) {
      console.error("set-image rebrickable lookup failed:", e.message);
      definitive = false;
    }

    if (!transparentUrl && definitive) {
      // Atomically reserves against both this endpoint's own sub-cap and
      // the shared cross-caller budget in one D1 round trip (see
      // reserveBricksetCall) -- previously a separate read of each cap
      // followed by two independent increments after the fact, which let
      // a burst of concurrent requests for different uncached set numbers
      // all read the same pre-increment counts and collectively overshoot
      // before any of their increments landed.
      const reservation = await reserveBricksetCall(env, "set_image", SET_IMAGE_BRICKSET_DAILY_CAP);
      if (reservation === null) {
        // Skipped entirely for budget reasons -- we never actually looked
        // at Brickset's gallery, so this is NOT a confirmed negative.
        definitive = false;
      } else {
        const bsKey = env.BRICKSET_KEY || BRICKSET_KEY_FALLBACK;
        try {
          // Was hardcoded to "-1" regardless of the actually-requested
          // variant -- reuse rbSetNum (the same normalized variant already
          // used for the Rebrickable lookup above) so a request for a
          // non-default variant (e.g. 75192-2) checks that variant's own
          // Brickset gallery instead of always checking -1's.
          const variant = rbSetNum;
          const params = JSON.stringify({ setNumber: variant, pageSize: 1 });
          const setsUrl = `https://brickset.com/api/v3.asmx/getSets?apiKey=${encodeURIComponent(bsKey)}&userHash=&params=${encodeURIComponent(params)}`;
          const r = await fetch(setsUrl);
          if (r.ok) {
            const body = await r.text();
            const ji = body.indexOf("{");
            if (ji >= 0) {
              const d = JSON.parse(body.substring(ji));
              if (d.status === "success") {
                const set0 = d.sets && d.sets[0];
                if (set0 && set0.setID && (set0.additionalImageCount || 0) > 0) {
                  // Separate call, separate reservation -- this is a real
                  // second Brickset request (getAdditionalImages), not a
                  // re-check of the same one above.
                  const reservation2 = await reserveBricksetCall(env, "set_image", SET_IMAGE_BRICKSET_DAILY_CAP);
                  if (reservation2 === null) {
                    // Budget ran out between the outer check and here --
                    // never got to look at the gallery, not a real negative.
                    definitive = false;
                  } else {
                    const imagesUrl = `https://brickset.com/api/v3.asmx/getAdditionalImages?apiKey=${encodeURIComponent(bsKey)}&setID=${set0.setID}`;
                    const r2 = await fetch(imagesUrl);
                    if (r2.ok) {
                      const body2 = await r2.text();
                      const ji2 = body2.indexOf("{");
                      if (ji2 >= 0) {
                        const d2 = JSON.parse(body2.substring(ji2));
                        if (d2.status === "success") {
                          const images = Array.isArray(d2.additionalImages) ? d2.additionalImages : [];
                          for (const im of images) {
                            const candidate = im.imageURL || im.thumbnailURL;
                            if (!candidate) continue;
                            if (await probeImageHasAlpha(candidate)) {
                              transparentUrl = candidate;
                              break;
                            }
                          }
                        } else {
                          definitive = false;
                        }
                      } else {
                        definitive = false;
                      }
                    } else {
                      definitive = false;
                    }
                  }
                }
              } else {
                definitive = false;
              }
            } else {
              definitive = false;
            }
          } else {
            definitive = false;
          }
        } catch (e) {
          console.error("set-image brickset lookup failed:", e.message);
          definitive = false;
        }
      }
    }

    const canCache = transparentUrl !== null || definitive;
    if (canCache) {
      try {
        await env.PRICE_CACHE.prepare(`
          INSERT INTO set_image_cache (set_num, transparent_url, checked_at)
          VALUES (?, ?, ?)
          ON CONFLICT(set_num) DO UPDATE SET transparent_url = excluded.transparent_url, checked_at = excluded.checked_at
        `).bind(setNum, transparentUrl, Date.now()).run();
      } catch (e) {
        console.error("D1 set_image write:", e.message);
      }
    }
    return json({ source: "live", transparent_url: transparentUrl, cached: canCache });
  })();
  _setImageInFlight.set(setNum, work);
  try {
    return await work;
  } finally {
    _setImageInFlight.delete(setNum);
  }
}
__name(handleSetImage, "handleSetImage");
async function handleDebug(url, env) {
  const bsKey = env.BRICKSET_KEY || BRICKSET_KEY_FALLBACK;
  const setNum = url.searchParams.get("set") || "75192";
  const results = {};
  try {
    const p = JSON.stringify({ setNumber: `${setNum}-1`, pageSize: 1 });
    const u = `https://brickset.com/api/v3.asmx/getSets?apiKey=${encodeURIComponent(bsKey)}&userHash=&params=${encodeURIComponent(p)}`;
    const r = await fetch(u);
    results.brickset = { status: r.status, body: await r.text() };
  } catch (e) {
    results.brickset = { error: e.message };
  }
  try {
    const ebayKey = env.EBAY_KEY;
    if (!ebayKey) {
      results.ebay = { error: "EBAY_KEY not set" };
    } else {
      const resp = await fetch(`https://${EBAY_HOST}/findCompletedItems`, {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-rapidapi-key": ebayKey, "x-rapidapi-host": EBAY_HOST },
        body: JSON.stringify({ keywords: `LEGO ${setNum} sealed NIB new`, excluded_keywords: "instructions manual parts lot bulk custom open used", max_search_results: "60", remove_outliers: "true", site_id: "0", category_id: "19006" })
      });
      results.ebay = { status: resp.status, body: await resp.text() };
    }
  } catch (e) {
    results.ebay = { error: e.message };
  }
  return json({ debug: true, set: setNum, results });
}
__name(handleDebug, "handleDebug");
async function handleCommunitySubmit(request, env, ctx) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  if (!env.COMMUNITY_PHOTOS) return err("No R2 binding");
  let formData;
  try {
    formData = await request.formData();
  } catch (e) {
    return err("Invalid form data: " + e.message);
  }
  const userId = formData.get("user_id");
  const caption = formData.get("caption") || null;
  const setNum = formData.get("set_num") || null;
  const file = formData.get("image");
  const devMode = formData.get("dev_mode") === "1";
  if (!userId) return err("Missing user_id");
  if (!file || typeof file === "string") return err("Missing image file");
  if (!file.type || !file.type.startsWith("image/")) {
    return err("File must be an image");
  }
  if (file.size > 10 * 1024 * 1024) {
    return err("Image too large (max 10MB)", 413);
  }
  if (!devMode) {
    try {
      const isTrusted = await env.PRICE_CACHE.prepare(
        "SELECT user_id FROM trusted_users WHERE user_id = ?"
      ).bind(userId).first();
      const cooldownMs = isTrusted ? TRUSTED_SUBMIT_COOLDOWN_MS : COMMUNITY_SUBMIT_COOLDOWN_MS;
      const lastPost = await env.PRICE_CACHE.prepare(`
        SELECT submitted_at FROM community_posts
        WHERE user_id = ?
        ORDER BY submitted_at DESC
        LIMIT 1
      `).bind(userId).first();
      if (lastPost) {
        const elapsed = Date.now() - lastPost.submitted_at;
        if (elapsed < cooldownMs) {
          const retryAfterMs = cooldownMs - elapsed;
          return json({
            error: "rate_limited",
            retry_after_seconds: Math.ceil(retryAfterMs / 1e3),
            trusted: !!isTrusted
          }, 429);
        }
      }
    } catch (e) {
      console.error("Rate limit check failed:", e.message);
    }
  }
  const ext = (file.type.split("/")[1] || "jpg").replace("jpeg", "jpg");
  const key = `pending/${Date.now()}-${crypto.randomUUID()}.${ext}`;
  try {
    await env.COMMUNITY_PHOTOS.put(key, file.stream(), {
      httpMetadata: { contentType: file.type }
    });
  } catch (e) {
    return err("Upload to storage failed: " + e.message, 502);
  }
  let postId;
  try {
    const result = await env.PRICE_CACHE.prepare(`
      INSERT INTO community_posts (user_id, image_key, caption, set_num, status, submitted_at)
      VALUES (?, ?, ?, ?, 'pending', ?)
    `).bind(userId, key, caption, setNum, Date.now()).run();
    postId = result.meta?.last_row_id;
  } catch (e) {
    await env.COMMUNITY_PHOTOS.delete(key).catch(() => {
    });
    return err("DB error: " + e.message, 500);
  }
  if (env.MOD_WEBHOOK_URL) {
    const notifyPromise = notifyModChannel(env, postId, key, userId, caption, setNum).catch((e) => console.error("Mod notify failed:", e.message));
    if (ctx && ctx.waitUntil) {
      ctx.waitUntil(notifyPromise);
    } else {
      await notifyPromise;
    }
  }
  return json({ ok: true, id: postId, status: "pending" });
}
__name(handleCommunitySubmit, "handleCommunitySubmit");
async function notifyModChannel(env, postId, imageKey, userId, caption, setNum) {
  const MOD_CHANNEL_ID = "1518832709378510878";
  const imageUrl = `${env.PUBLIC_WORKER_URL || "https://brikstax-worker.paul-olsen1684.workers.dev"}/community/photo/${encodeURIComponent(imageKey)}`;
  const embed = {
    title: `New submission #${postId}`,
    description: caption || "(no caption)",
    fields: [
      { name: "User", value: userId, inline: true },
      { name: "Set", value: setNum || "\u2014", inline: true }
    ],
    image: { url: imageUrl },
    color: 16763648
  };
  const components = [{
    type: 1,
    components: [
      {
        type: 2,
        style: 3,
        // green
        label: "Approve",
        custom_id: `mod_approve:${postId}`
      },
      {
        type: 2,
        style: 4,
        // red
        label: "Reject",
        custom_id: `mod_reject:${postId}`
      }
    ]
  }];
  if (!env.DISCORD_BOT_TOKEN) {
    console.error("No DISCORD_BOT_TOKEN \u2014 cannot post mod notification with buttons");
    return { status: 0, body: "no bot token configured" };
  }
  const res = await fetch(
    `https://discord.com/api/v10/channels/${MOD_CHANNEL_ID}/messages`,
    {
      method: "POST",
      headers: {
        "Authorization": `Bot ${env.DISCORD_BOT_TOKEN}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        // Bot-sent messages with an @mention DO trigger a real push
        // notification, same as the webhook version did once we added
        // the mention there too.
        content: "<@285276700562948106> New submission to review:",
        embeds: [embed],
        components,
        allowed_mentions: { users: ["285276700562948106"] }
      })
    }
  );
  const bodyText = await res.text().catch(() => "(no body)");
  console.log(`Mod notification post response: ${res.status} \u2014 ${bodyText}`);
  if (!res.ok) {
    throw new Error(`Discord bot message failed: ${res.status} ${bodyText}`);
  }
  return { status: res.status, body: bodyText };
}
__name(notifyModChannel, "notifyModChannel");
// Re-sends the mod notification (fresh embed + working Approve/Reject
// buttons) for a post that's still pending. Found necessary 2026-08-16:
// notifyModChannel only ever fired once, at submit time -- a post that
// scrolls out of easy reach in the mod channel (or whose original message
// just gets missed) had no way back to a clickable state, so it just sat
// pending forever with no error anywhere. Deliberately unauthenticated,
// same tier as /seed/status etc. -- the pending-only guard below is the
// real safety rail (can't be used to re-notify something already
// resolved, and worst-case abuse is just an extra Discord message, not
// data loss).
async function handleCommunityResend(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const id = body.id;
  if (!id) return err("Missing id");
  const post = await env.PRICE_CACHE.prepare("SELECT * FROM community_posts WHERE id = ?").bind(id).first();
  if (!post) return err("Post not found", 404);
  if (post.status !== "pending") return err(`Post #${id} is already ${post.status} -- nothing to resend`, 409);
  try {
    const result = await notifyModChannel(env, post.id, post.image_key, post.user_id, post.caption, post.set_num);
    return json({ ok: true, id: post.id, discord_status: result.status });
  } catch (e) {
    return err(`Resend failed: ${e.message}`, 502);
  }
}
__name(handleCommunityResend, "handleCommunityResend");
async function handleCommunityPhoto(url, env) {
  if (!env.COMMUNITY_PHOTOS) return err("No R2 binding");
  const key = decodeURIComponent(url.pathname.replace("/community/photo/", ""));
  if (!key) return err("Missing photo key");
  const obj = await env.COMMUNITY_PHOTOS.get(key);
  if (!obj) return err("Photo not found", 404);
  return new Response(obj.body, {
    headers: {
      "Content-Type": obj.httpMetadata?.contentType || "image/jpeg",
      "Cache-Control": "public, max-age=31536000",
      ...CORS
    }
  });
}
__name(handleCommunityPhoto, "handleCommunityPhoto");
async function handleCommunityFeed(url, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  const limit = Math.min(parseInt(url.searchParams.get("limit") || "20"), 50);
  const userId = url.searchParams.get("user_id");
  try {
    const rows = await env.PRICE_CACHE.prepare(`
      SELECT id, user_id, image_key, caption, set_num, submitted_at
      FROM community_posts
      WHERE status = 'approved'
      ORDER BY submitted_at DESC
      LIMIT ?
    `).bind(limit).all();
    const postRows = rows.results || [];
    const ids = postRows.map((r) => r.id);
    let counts = {};
    let likedSet = /* @__PURE__ */ new Set();
    if (ids.length > 0) {
      const placeholders = ids.map(() => "?").join(",");
      const countRows = await env.PRICE_CACHE.prepare(`
        SELECT post_id, COUNT(*) as cnt FROM community_likes
        WHERE post_id IN (${placeholders})
        GROUP BY post_id
      `).bind(...ids).all();
      for (const r of countRows.results || []) counts[r.post_id] = r.cnt;
      if (userId) {
        const likedRows = await env.PRICE_CACHE.prepare(`
          SELECT post_id FROM community_likes
          WHERE user_id = ? AND post_id IN (${placeholders})
        `).bind(userId, ...ids).all();
        likedSet = new Set((likedRows.results || []).map((r) => r.post_id));
      }
    }
    const posts = postRows.map((r) => ({
      id: r.id,
      // Never the poster's real id: it is all the server asks for when someone
      // likes or claims rewards. Released apps need the field to be a string.
      userId: `post-${r.id}`,
      imageUrl: `${env.PUBLIC_WORKER_URL || "https://brikstax-worker.paul-olsen1684.workers.dev"}/community/photo/${encodeURIComponent(r.image_key)}`,
      caption: r.caption,
      setNum: r.set_num,
      submittedAt: r.submitted_at,
      likeCount: counts[r.id] || 0,
      likedByMe: likedSet.has(r.id)
    }));
    return json({ posts });
  } catch (e) {
    return err("DB error: " + e.message, 500);
  }
}
__name(handleCommunityFeed, "handleCommunityFeed");
async function handleCommunityLike(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const postId = body.post_id;
  const userId = body.user_id;
  if (!postId || !userId) return err("Missing post_id or user_id");
  try {
    const post = await env.PRICE_CACHE.prepare(
      `SELECT id FROM community_posts WHERE id = ? AND status = 'approved'`
    ).bind(postId).first();
    if (!post) return err("Post not found", 404);
    const existing = await env.PRICE_CACHE.prepare(
      "SELECT id FROM community_likes WHERE post_id = ? AND user_id = ?"
    ).bind(postId, userId).first();
    let liked;
    if (existing) {
      await env.PRICE_CACHE.prepare(
        "DELETE FROM community_likes WHERE id = ?"
      ).bind(existing.id).run();
      liked = false;
    } else {
      await env.PRICE_CACHE.prepare(
        "INSERT INTO community_likes (post_id, user_id, created_at) VALUES (?, ?, ?)"
      ).bind(postId, userId, Date.now()).run();
      liked = true;
    }
    const countRow = await env.PRICE_CACHE.prepare(
      "SELECT COUNT(*) as cnt FROM community_likes WHERE post_id = ?"
    ).bind(postId).first();
    return json({ liked, likeCount: countRow?.cnt || 0 });
  } catch (e) {
    return err("DB error: " + e.message, 500);
  }
}
__name(handleCommunityLike, "handleCommunityLike");
async function handlePushRegister(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const { user_id, token, platform } = body;
  if (!user_id || !token) return err("Missing user_id or token");
  try {
    await env.PRICE_CACHE.prepare(`
      INSERT INTO push_tokens (user_id, token, platform, updated_at)
      VALUES (?, ?, ?, ?)
      ON CONFLICT(user_id) DO UPDATE SET
        token = excluded.token,
        platform = excluded.platform,
        updated_at = excluded.updated_at
    `).bind(user_id, token, platform || "android", Date.now()).run();
    return json({ ok: true });
  } catch (e) {
    return err("DB error: " + e.message, 500);
  }
}
__name(handlePushRegister, "handlePushRegister");
var _fcmTokenCache = { accessToken: null, expiresAt: 0 };
function base64UrlFromBytes(bytes) {
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}
__name(base64UrlFromBytes, "base64UrlFromBytes");
function base64UrlFromString(str) {
  return base64UrlFromBytes(new TextEncoder().encode(str));
}
__name(base64UrlFromString, "base64UrlFromString");
function pemToDer(pem) {
  const b64 = pem.replace(/-----BEGIN PRIVATE KEY-----/, "").replace(/-----END PRIVATE KEY-----/, "").replace(/\s+/g, "");
  const binary = atob(b64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes.buffer;
}
__name(pemToDer, "pemToDer");
async function getFirebaseAccessToken(env) {
  const now = Date.now();
  if (_fcmTokenCache.accessToken && _fcmTokenCache.expiresAt > now + 6e4) {
    return _fcmTokenCache.accessToken;
  }
  if (!env.FIREBASE_SERVICE_ACCOUNT_JSON) {
    throw new Error("FIREBASE_SERVICE_ACCOUNT_JSON not configured");
  }
  const sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON);
  const header = { alg: "RS256", typ: "JWT" };
  const iat = Math.floor(now / 1e3);
  const claims = {
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    exp: iat + 3600,
    iat
  };
  const unsigned = `${base64UrlFromString(JSON.stringify(header))}.${base64UrlFromString(JSON.stringify(claims))}`;
  const privateKey = await crypto.subtle.importKey(
    "pkcs8",
    pemToDer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"]
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    privateKey,
    new TextEncoder().encode(unsigned)
  );
  const jwt = `${unsigned}.${base64UrlFromBytes(new Uint8Array(signature))}`;
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt
    })
  });
  const data = await res.json();
  if (!res.ok || !data.access_token) {
    throw new Error(`Google token exchange failed: ${res.status} ${JSON.stringify(data)}`);
  }
  _fcmTokenCache = {
    accessToken: data.access_token,
    expiresAt: now + (data.expires_in || 3600) * 1e3
  };
  return data.access_token;
}
__name(getFirebaseAccessToken, "getFirebaseAccessToken");
async function sendFcmMessage(env, { token, topic, title, body, clickUrl }) {
  if (!env.FIREBASE_SERVICE_ACCOUNT_JSON) {
    return { ok: false, reason: "FIREBASE_SERVICE_ACCOUNT_JSON not configured" };
  }
  const sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON);
  const accessToken = await getFirebaseAccessToken(env);
  const message = {
    notification: { title, body },
    ...clickUrl ? { data: { click_action: clickUrl, url: clickUrl } } : {},
    ...token ? { token } : { topic }
  };
  const res = await fetch(
    `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
    {
      method: "POST",
      headers: {
        authorization: `Bearer ${accessToken}`,
        "content-type": "application/json"
      },
      body: JSON.stringify({ message })
    }
  );
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    return { ok: false, status: res.status, body: data };
  }
  return { ok: true, name: data.name };
}
__name(sendFcmMessage, "sendFcmMessage");
async function handlePushSend(request, env) {
  const secret = request.headers.get("x-brikstax-push-secret");
  if (!env.PUSH_SEND_SECRET || secret !== env.PUSH_SEND_SECRET) {
    return err("Unauthorized", 401);
  }
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const { title, body: messageBody, token, topic, url } = body;
  if (!title || !messageBody) return err("Missing title or body");
  if (!token && !topic) return err("Missing token or topic");
  try {
    const result = await sendFcmMessage(env, {
      token,
      topic,
      title,
      body: messageBody,
      clickUrl: url
    });
    return json(result, result.ok ? 200 : 502);
  } catch (e) {
    return err("Send failed: " + e.message, 500);
  }
}
__name(handlePushSend, "handlePushSend");
async function handleCommunityClaimRewards(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const userId = body.user_id;
  if (!userId) return err("Missing user_id");
  try {
    const totalRow = await env.PRICE_CACHE.prepare(`
      SELECT COUNT(*) as cnt FROM community_likes cl
      JOIN community_posts cp ON cl.post_id = cp.id
      WHERE cp.user_id = ?
    `).bind(userId).first();
    const totalLikes = totalRow?.cnt || 0;
    const stateRow = await env.PRICE_CACHE.prepare(
      "SELECT claimed_likes FROM community_reward_state WHERE user_id = ?"
    ).bind(userId).first();
    const claimedLikes = stateRow?.claimed_likes || 0;
    const unclaimed = Math.max(0, totalLikes - claimedLikes);
    const briksEarned = unclaimed * BRIKS_PER_LIKE;
    if (unclaimed > 0) {
      await env.PRICE_CACHE.prepare(`
        INSERT INTO community_reward_state (user_id, claimed_likes)
        VALUES (?, ?)
        ON CONFLICT(user_id) DO UPDATE SET claimed_likes = excluded.claimed_likes
      `).bind(userId, totalLikes).run();
    }
    return json({ briksEarned, totalLikes });
  } catch (e) {
    return err("DB error: " + e.message, 500);
  }
}
__name(handleCommunityClaimRewards, "handleCommunityClaimRewards");
async function handleCommunityModerate(request, env) {
  if (!env.PRICE_CACHE) return err("No D1 binding");
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  let body;
  try {
    body = await request.json();
  } catch {
    return err("Invalid JSON");
  }
  const { id, action, reviewer } = body;
  if (!id || !["approve", "reject"].includes(action)) {
    return err("Missing id or invalid action (must be approve|reject)");
  }
  const post = await env.PRICE_CACHE.prepare(
    "SELECT * FROM community_posts WHERE id = ?"
  ).bind(id).first();
  if (!post) return err("Post not found", 404);
  if (post.status !== "pending") {
    return err(`Post already ${post.status}`, 409);
  }
  const newStatus = action === "approve" ? "approved" : "rejected";
  let newKey = post.image_key;
  if (action === "approve" && env.COMMUNITY_PHOTOS) {
    newKey = post.image_key.replace(/^pending\//, "approved/");
    try {
      const obj = await env.COMMUNITY_PHOTOS.get(post.image_key);
      if (obj) {
        await env.COMMUNITY_PHOTOS.put(newKey, obj.body, {
          httpMetadata: obj.httpMetadata
        });
        await env.COMMUNITY_PHOTOS.delete(post.image_key);
      }
    } catch (e) {
      console.error("R2 move failed:", e.message);
      newKey = post.image_key;
    }
  }
  try {
    await env.PRICE_CACHE.prepare(`
      UPDATE community_posts
      SET status = ?, reviewed_at = ?, reviewed_by = ?, image_key = ?
      WHERE id = ?
    `).bind(newStatus, Date.now(), reviewer || "discord", newKey, id).run();
  } catch (e) {
    return err("DB error: " + e.message, 500);
  }
  if (action === "reject" && env.COMMUNITY_PHOTOS) {
    await env.COMMUNITY_PHOTOS.delete(post.image_key).catch(() => {
    });
  }
  return json({ ok: true, id, status: newStatus });
}
__name(handleCommunityModerate, "handleCommunityModerate");
async function handleDiscordModerate(options, env, action) {
  const id = opt(options, "id");
  if (!id) return discordReply("\u274C Missing post id.");
  const post = await env.PRICE_CACHE.prepare(
    "SELECT * FROM community_posts WHERE id = ?"
  ).bind(id).first();
  if (!post) return discordReply(`\u274C No post found with id ${id}.`);
  if (post.status !== "pending") return discordReply(`\u26A0\uFE0F Post #${id} is already **${post.status}**.`);
  const newStatus = action === "approve" ? "approved" : "rejected";
  let newKey = post.image_key;
  if (action === "approve" && env.COMMUNITY_PHOTOS) {
    newKey = post.image_key.replace(/^pending\//, "approved/");
    try {
      const obj = await env.COMMUNITY_PHOTOS.get(post.image_key);
      if (obj) {
        await env.COMMUNITY_PHOTOS.put(newKey, obj.body, { httpMetadata: obj.httpMetadata });
        await env.COMMUNITY_PHOTOS.delete(post.image_key);
      }
    } catch (e) {
      newKey = post.image_key;
    }
  }
  try {
    await env.PRICE_CACHE.prepare(`
      UPDATE community_posts SET status = ?, reviewed_at = ?, reviewed_by = ?, image_key = ?
      WHERE id = ?
    `).bind(newStatus, Date.now(), "discord", newKey, id).run();
  } catch (e) {
    return discordReply(`\u274C DB error: ${e.message}`);
  }
  if (action === "reject" && env.COMMUNITY_PHOTOS) {
    await env.COMMUNITY_PHOTOS.delete(post.image_key).catch(() => {
    });
  }
  return discordReply(
    action === "approve" ? `\u2705 Post #${id} approved and is now live in the feed.` : `\u{1F5D1}\uFE0F Post #${id} rejected and deleted.`
  );
}
__name(handleDiscordModerate, "handleDiscordModerate");
async function handleDiscordTrust(options, env, trust) {
  const userId = opt(options, "user_id");
  if (!userId) return discordReply("\u274C Missing user_id.");
  try {
    if (trust) {
      await env.PRICE_CACHE.prepare(`
        INSERT INTO trusted_users (user_id, trusted_by, trusted_at)
        VALUES (?, ?, ?)
        ON CONFLICT(user_id) DO UPDATE SET
          trusted_by = excluded.trusted_by, trusted_at = excluded.trusted_at
      `).bind(userId, "discord", Date.now()).run();
      return discordReply(`\u2705 **${userId}** is now trusted \u2014 2 hour cooldown instead of 6.`);
    } else {
      const result = await env.PRICE_CACHE.prepare(
        "DELETE FROM trusted_users WHERE user_id = ?"
      ).bind(userId).run();
      if ((result.meta?.changes ?? 0) === 0) {
        return discordReply(`\u26A0\uFE0F **${userId}** wasn't trusted to begin with.`);
      }
      return discordReply(`\u2705 **${userId}** is no longer trusted \u2014 back to the standard 6 hour cooldown.`);
    }
  } catch (e) {
    return discordReply(`\u274C DB error: ${e.message}`);
  }
}
__name(handleDiscordTrust, "handleDiscordTrust");
async function handleDiscordDelete(options, env) {
  const type = opt(options, "type");
  const id = opt(options, "id");
  if (!type || id == null) return discordReply("\u274C Missing type or id.");
  if (type === "news") {
    try {
      const row = await env.PRICE_CACHE.prepare(
        "SELECT title, type FROM news WHERE id = ?"
      ).bind(id).first();
      if (!row) return discordReply(`\u274C No news/update post found with id #${id}.`);
      await env.PRICE_CACHE.prepare("DELETE FROM news WHERE id = ?").bind(id).run();
      return discordReply(`\u{1F5D1}\uFE0F Deleted ${row.type} #${id}: **${row.title}**`);
    } catch (e) {
      return discordReply(`\u274C DB error: ${e.message}`);
    }
  }
  if (type === "deal") {
    try {
      const row = await env.PRICE_CACHE.prepare(
        "SELECT title, retailer FROM deals WHERE id = ?"
      ).bind(id).first();
      if (!row) return discordReply(`\u274C No deal found with id #${id}.`);
      await env.PRICE_CACHE.prepare("DELETE FROM deals WHERE id = ?").bind(id).run();
      return discordReply(`\u{1F5D1}\uFE0F Deleted deal #${id}: **${row.title}**${row.retailer ? ` (${row.retailer})` : ""}`);
    } catch (e) {
      return discordReply(`\u274C DB error: ${e.message}`);
    }
  }
  if (type === "community") {
    try {
      const row = await env.PRICE_CACHE.prepare(
        "SELECT image_key, status, caption FROM community_posts WHERE id = ?"
      ).bind(id).first();
      if (!row) return discordReply(`\u274C No community post found with id #${id}.`);
      if (env.COMMUNITY_PHOTOS && row.image_key) {
        await env.COMMUNITY_PHOTOS.delete(row.image_key).catch(() => {
        });
      }
      await env.PRICE_CACHE.prepare("DELETE FROM community_posts WHERE id = ?").bind(id).run();
      return discordReply(`\u{1F5D1}\uFE0F Deleted community post #${id} (was **${row.status}**)${row.caption ? ` \u2014 "${row.caption}"` : ""}`);
    } catch (e) {
      return discordReply(`\u274C DB error: ${e.message}`);
    }
  }
  return discordReply(`\u274C Unknown type "${type}" \u2014 must be news, deal, or community.`);
}
__name(handleDiscordDelete, "handleDiscordDelete");
async function handleDiscordRecent(options, env) {
  const type = opt(options, "type");
  const limit = Math.min(opt(options, "limit") || 10, 25);
  if (!type) return discordReply("\u274C Missing type.");
  try {
    if (type === "news") {
      const rows = await env.PRICE_CACHE.prepare(
        "SELECT id, title, type FROM news ORDER BY posted_at DESC LIMIT ?"
      ).bind(limit).all();
      const items = rows.results || [];
      if (!items.length) return discordReply("No news/update posts yet.");
      const lines = items.map((r) => `#${r.id} [${r.type}] ${r.title}`);
      return discordReply(`**Recent news/updates:**
${lines.join("\n")}`);
    }
    if (type === "deal") {
      const rows = await env.PRICE_CACHE.prepare(
        "SELECT id, title, retailer, expires_at FROM deals ORDER BY created_at DESC LIMIT ?"
      ).bind(limit).all();
      const items = rows.results || [];
      if (!items.length) return discordReply("No deals yet.");
      const now = Date.now();
      const lines = items.map((r) => {
        const expired = r.expires_at && r.expires_at < now ? " (expired)" : "";
        return `#${r.id} [${r.retailer || "\u2014"}] ${r.title}${expired}`;
      });
      return discordReply(`**Recent deals:**
${lines.join("\n")}`);
    }
    if (type === "community") {
      const rows = await env.PRICE_CACHE.prepare(
        "SELECT id, status, caption, set_num FROM community_posts ORDER BY submitted_at DESC LIMIT ?"
      ).bind(limit).all();
      const items = rows.results || [];
      if (!items.length) return discordReply("No community posts yet.");
      const lines = items.map((r) => `#${r.id} [${r.status}]${r.set_num ? ` (${r.set_num})` : ""} ${r.caption || "(no caption)"}`);
      return discordReply(`**Recent community posts:**
${lines.join("\n")}`);
    }
    return discordReply(`\u274C Unknown type "${type}" \u2014 must be news, deal, or community.`);
  } catch (e) {
    return discordReply(`\u274C DB error: ${e.message}`);
  }
}
__name(handleDiscordRecent, "handleDiscordRecent");
async function cleanupExpiredCommunityPosts(env) {
  if (!env.PRICE_CACHE) {
    console.error("No D1 binding for cleanup");
    return;
  }
  const cutoff = Date.now() - COMMUNITY_POST_LIFETIME_MS;
  try {
    const expired = await env.PRICE_CACHE.prepare(`
      SELECT id, image_key FROM community_posts
      WHERE status = 'approved' AND reviewed_at IS NOT NULL AND reviewed_at < ?
    `).bind(cutoff).all();
    const rows = expired.results || [];
    if (rows.length === 0) {
      console.log("Community cleanup: nothing expired");
      return;
    }
    let deleted = 0;
    for (const row of rows) {
      try {
        if (env.COMMUNITY_PHOTOS) {
          await env.COMMUNITY_PHOTOS.delete(row.image_key);
        }
        await env.PRICE_CACHE.prepare(
          "DELETE FROM community_posts WHERE id = ?"
        ).bind(row.id).run();
        deleted++;
      } catch (e) {
        console.error(`Community cleanup failed for post ${row.id}:`, e.message);
      }
    }
    console.log(`Community cleanup: deleted ${deleted}/${rows.length} expired posts`);
  } catch (e) {
    console.error("Community cleanup query failed:", e.message);
  }
}
__name(cleanupExpiredCommunityPosts, "cleanupExpiredCommunityPosts");
async function handleNewsLinkDeferred(linkUrl, interactionBody, env) {
  const applicationId = interactionBody.application_id;
  const interactionToken = interactionBody.token;
  const followupUrl = `https://discord.com/api/v10/webhooks/${applicationId}/${interactionToken}/messages/@original`;
  async function editReply(content) {
    try {
      await fetch(followupUrl, {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ content })
      });
    } catch (e) {
      console.error("Failed to edit deferred reply:", e.message);
    }
  }
  __name(editReply, "editReply");
  let html;
  try {
    const res = await fetch(linkUrl, {
      headers: { "User-Agent": "BrikStax/2.4 (link preview bot)" }
    });
    if (!res.ok) {
      await editReply(`\u274C Couldn't fetch that link (HTTP ${res.status}).`);
      return;
    }
    html = await res.text();
  } catch (e) {
    await editReply(`\u274C Fetch failed: ${e.message}`);
    return;
  }
  function metaTag(prop) {
    const re1 = new RegExp(
      `<meta[^>]+property=["']${prop}["'][^>]+content=["']([^"']*)["']`,
      "i"
    );
    const re2 = new RegExp(
      `<meta[^>]+content=["']([^"']*)["'][^>]+property=["']${prop}["']`,
      "i"
    );
    const m = html.match(re1) || html.match(re2);
    return m ? decodeHtmlEntities(m[1]) : null;
  }
  __name(metaTag, "metaTag");
  function decodeHtmlEntities(str) {
    return str.replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#0?39;/g, "'");
  }
  __name(decodeHtmlEntities, "decodeHtmlEntities");
  let title = metaTag("og:title");
  let summary = metaTag("og:description");
  let image = metaTag("og:image");
  if (!title) {
    const titleMatch = html.match(/<title[^>]*>([^<]*)<\/title>/i);
    title = titleMatch ? decodeHtmlEntities(titleMatch[1]).trim() : null;
  }
  if (!title) {
    await editReply(
      `\u26A0\uFE0F Couldn't find a title for that page. Try \`/news\` instead and enter it manually.`
    );
    return;
  }
  if (summary && summary.length > 280) {
    summary = summary.slice(0, 277) + "...";
  }
  try {
    await env.PRICE_CACHE.prepare(`
      INSERT INTO news (title, summary, url, image_url, posted_at, source, type)
      VALUES (?, ?, ?, ?, ?, 'discord', 'news')
    `).bind(title, summary || null, linkUrl, image || null, Date.now()).run();
    await editReply(`\u2705 News posted: **${title}**`);
  } catch (e) {
    await editReply(`\u274C DB error: ${e.message}`);
  }
}
__name(handleNewsLinkDeferred, "handleNewsLinkDeferred");
// /deallink: turns a pasted link into a clean deal. Only the link's own text is
// read, never the page behind it: Slickdeals does not allow bots.
// The name, picture and retail price come from Brickset.
var DEAL_DAYS = 4;
var DEAL_LOOKUP_MS = 8000;
var DEAL_STORES = {
  target: ["Target", "target.com", (n) => `https://www.target.com/s?searchTerm=LEGO+${n}`],
  walmart: ["Walmart", "walmart.com", (n) => `https://www.walmart.com/search?q=LEGO+${n}`],
  lego: ["LEGO", "lego.com", (n) => `https://www.lego.com/en-us/search?q=${n}`],
  bestbuy: ["Best Buy", "bestbuy.com", (n) => `https://www.bestbuy.com/site/searchpage.jsp?st=LEGO+${n}`],
  ebay: ["eBay", "ebay.com", (n) => buildEbayAffiliateLink(`https://www.ebay.com/sch/i.html?_nkw=LEGO+${n}`)],
  amazon: ["Amazon", "amazon.com", (n) => buildAmazonAffiliateLink(`https://www.amazon.com/s?k=LEGO+${n}`)]
};
function readDealLink(raw) {
  let u;
  try {
    u = new URL(String(raw).trim().replace(/&amp;/g, "&"));
    // Forwarding links carry the store's address inside them.
    for (const k of ["u", "u2", "url", "murl"]) {
      const inner = u.searchParams.get(k);
      if (!inner || !/^https?:\/\//.test(inner)) continue;
      const to = new URL(inner);
      if (Object.values(DEAL_STORES).some(([, d]) => to.hostname === d || to.hostname === "www." + d)) {
        u = to;
        break;
      }
    }
  } catch (_) {
    return null;
  }
  if (!/^https?:$/.test(u.protocol)) return null;
  const host = u.hostname.toLowerCase();
  const on = (domain) => host === domain || host.endsWith("." + domain);
  const store = Object.keys(DEAL_STORES).find((k) => on(DEAL_STORES[k][1])) || null;
  let path;
  try {
    path = decodeURIComponent(u.pathname);
  } catch (_) {
    path = u.pathname;
  }
  // Segments that are only a number are the site's own ids. Slickdeals puts
  // its id in front of the words.
  const words = path.split("/").filter((p) => /[a-z]/i.test(p) && !/^A-\d+$/i.test(p)).map((p) => on("slickdeals.net") ? p.replace(/^\d{6,}-/, "") : p).join("/");
  const nums = [...words.matchAll(/(?<![a-z\d])(\d{4,7})(?![a-z\d])(?!-(?:pcs?|pieces?)\b)/gi)].map((m) => m[1]).filter((n) => !/^20[12]\d$/.test(n));
  nums.sort((a, b) => (b.length === 5) - (a.length === 5));
  // A deal site often ends the title with the price: 10300-...-108-56.
  let price = null;
  if (on("slickdeals.net")) {
    const m = words.match(/\d{5}-(\d{1,4})(?:-(\d{2}))?(?=-(?!pcs?\b|pieces?\b)|$)/i) || words.match(/-(\d{1,4})(?:-(\d{2}))?$/) || words.match(/(?:^|\/)(\d{1,4})-(\d{2})-/);
    if (m) price = parseFloat(`${m[1]}.${m[2] || "00"}`);
  }
  // Drop everything after the address: other sites' referral codes live there.
  let url = null;
  const search = /\/(search|s)\/?$|^\/sch\//.test(u.pathname);
  if (store) {
    const clean = new URL(u.origin + u.pathname);
    clean.protocol = "https:";
    if (search) {
      for (const k of ["q", "searchTerm", "_nkw", "k"]) if (u.searchParams.has(k)) clean.searchParams.set(k, u.searchParams.get(k));
    }
    url = clean.toString();
    if (store === "amazon") url = buildAmazonAffiliateLink(url.replace(/\/ref=.*$/, ""));
    if (store === "ebay") url = buildEbayAffiliateLink(url);
  }
  return { store, url, search, price, host, words: words.replace(/\/dp(\/.*)?$/, ""), nums: [...new Set(nums)].slice(0, 3) };
}
__name(readDealLink, "readDealLink");
async function askBrickset(num, signal, env) {
  if (await reserveBricksetCall(env, "deals", 60) === null) return null;
  const params = JSON.stringify({ setNumber: `${num}-1`, pageSize: 1 });
  const res = await fetch(`https://brickset.com/api/v3.asmx/getSets?apiKey=${encodeURIComponent(env.BRICKSET_KEY || BRICKSET_KEY_FALLBACK)}&userHash=&params=${encodeURIComponent(params)}`, { signal, headers: { "User-Agent": "BrikStax/2.4", "Accept": "application/json" } });
  const text = await res.text();
  return res.ok ? JSON.parse(text.substring(text.indexOf("{"))).sets?.[0] : null;
}
__name(askBrickset, "askBrickset");
// Hourly: live deals posted while Brickset was down get their retail price.
async function fillDealRetail(env) {
  const rows = await env.PRICE_CACHE.prepare(
    "SELECT DISTINCT set_num FROM deals WHERE retail_price IS NULL AND set_num IS NOT NULL AND expires_at > ? LIMIT 2"
  ).bind(Date.now()).all();
  for (const { set_num } of rows.results || []) {
    try {
      const set = await askBrickset(set_num, AbortSignal.timeout(DEAL_LOOKUP_MS), env);
      const retail = set?.LEGOCom?.US?.retailPrice;
      if (retail) await env.PRICE_CACHE.prepare(
        "UPDATE deals SET retail_price = ? WHERE set_num = ? AND retail_price IS NULL"
      ).bind(retail, set_num).run();
    } catch (e) {
      console.error("Deal retail price:", e.message);
    }
  }
}
__name(fillDealRetail, "fillDealRetail");
// Admin: makes /deallink's price box optional, now that links are read for it.
async function updateDealCommand(request, env) {
  if (!checkAdminSecret(request, env)) return err("Unauthorized", 401);
  const call = async (path, init = {}) => {
    const res = await fetch(`https://discord.com/api/v10${path}`, {
      ...init,
      headers: { Authorization: `Bot ${env.DISCORD_BOT_TOKEN}`, "Content-Type": "application/json" }
    });
    if (!res.ok) throw new Error(`Discord ${res.status}: ${(await res.text()).slice(0, 200)}`);
    return res.json();
  };
  try {
    const app = (await call("/applications/@me")).id;
    const guild = (await call("/channels/1518832709378510878")).guild_id;
    for (const base of [`/applications/${app}/commands`, `/applications/${app}/guilds/${guild}/commands`]) {
      const cmd = (await call(base)).find((c) => c.name === "deallink");
      if (!cmd) continue;
      const options = cmd.options.map((o) => {
        if (o.name === "price") return { ...o, required: false, description: "Deal price (read from the link if it's there)" };
        if (o.name === "days") return { ...o, description: "Expires in N days (def 4)" };
        return o;
      });
      const done = await call(`${base}/${cmd.id}`, {
        method: "PATCH",
        body: JSON.stringify({ description: "Turn a deal link into a post", options })
      });
      return json({ options: done.options.map((o) => [o.name, !!o.required]) });
    }
    return err("No deallink command", 404);
  } catch (e) {
    return err(e.message, 502);
  }
}
__name(updateDealCommand, "updateDealCommand");
// Brickset has the retail price but can be slow or down, so Rebrickable is
// asked at the same time for the name and picture.
async function lookUpDealSet(num, env) {
  const signal = AbortSignal.timeout(DEAL_LOOKUP_MS);
  const brickset = () => askBrickset(num, signal, env);
  const rebrickable = async () => {
    const res = await Promise.race([rbFetch(`sets/${num}-1/`, env), new Promise((_, no) => signal.addEventListener("abort", () => no(new Error("timeout"))))]);
    return res.ok ? res.json() : null;
  };
  const known = () => env.PRICE_CACHE.prepare(
    "SELECT set_name FROM barcode_cache WHERE set_num = ? LIMIT 1"
  ).bind(num).first();
  const [bs, rb, saved] = await Promise.all([brickset, rebrickable, known].map((ask) => ask().catch((e) => {
    console.error("Deal set lookup:", e.message);
    return null;
  })));
  const name = bs?.name || rb?.name || saved?.set_name;
  if (!name) return null;
  return {
    num,
    name,
    retail: bs?.LEGOCom?.US?.retailPrice || null,
    image: rb?.set_img_url || bs?.image?.imageURL || `https://cdn.rebrickable.com/media/sets/${num}-1.jpg`
  };
}
__name(lookUpDealSet, "lookUpDealSet");
var discordUser = (body) => body.member?.user?.id || body.user?.id || "0";
function dealSummary(d) {
  const off = d.retail_price ? Math.round((1 - d.deal_price / d.retail_price) * 100) : null;
  return `**${d.title}** (${d.set_num}) \u2014 $${d.deal_price.toFixed(2)}` + (off == null ? ", no retail price yet (added later if Brickset has it)" : off > 0 ? `, ${off}% off $${d.retail_price.toFixed(2)}` : `, \u26A0\uFE0F not below retail ($${d.retail_price.toFixed(2)})`);
}
__name(dealSummary, "dealSummary");
// Puts a deal live. The same set at the same store replaces the deal
// already up.
async function publishDeal(d, user, env) {
  const db = env.PRICE_CACHE;
  const now = Date.now();
  const retailer = DEAL_STORES[d.store][0];
  const row = {
    title: `LEGO ${d.set.name}`.replace(/^LEGO LEGO/i, "LEGO"),
    set_num: d.set.num,
    retail_price: d.retail || d.set.retail,
    deal_price: d.price
  };
  const old = await db.prepare(
    "DELETE FROM deals WHERE set_num = ? AND retailer = ? AND expires_at > ? RETURNING id"
  ).bind(d.set.num, retailer, now).all();
  const { id } = await db.prepare(`
    INSERT INTO deals (title, set_num, retail_price, deal_price, retailer, url, image_url, note, featured, expires_at, created_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?) RETURNING id
  `).bind(row.title, row.set_num, row.retail_price, row.deal_price, retailer, d.url, d.set.image, d.note, d.featured, now + d.days * 864e5, now).first();
  const page = d.search ? "a search, not the exact page" : "the exact page";
  const code = d.store === "ebay" ? "your partner code is on it" : "no partner code for this store yet";
  return {
    content: `\u2705 ${old.results?.length ? "Deal updated" : "Deal posted"} (${retailer}, ${d.days} days): ${dealSummary(row)}${d.warn || ""}\nOpens ${page}; ${code}.\n<${d.url}>`,
    components: [{ type: 1, components: [{ type: 2, style: 4, label: "Remove", custom_id: `deal_remove:${id}:${user}` }] }]
  };
}
__name(publishDeal, "publishDeal");
async function editDiscordReply(body, reply) {
  const res = await fetch(`https://discord.com/api/v10/webhooks/${body.application_id}/${body.token}/messages/@original`, {
    method: "PATCH",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(reply)
  });
  if (!res.ok) console.error("Failed to edit deferred reply:", res.status);
}
__name(editDiscordReply, "editDiscordReply");
async function handleDealLinkDeferred(linkUrl, options, body, env) {
  let reply;
  try {
    reply = await makeDealFromLink(linkUrl, options, discordUser(body), env);
  } catch (e) {
    reply = { content: `\u274C Something went wrong: ${e.message}` };
  }
  await editDiscordReply(body, reply);
}
__name(handleDealLinkDeferred, "handleDealLinkDeferred");
// Every link sent is kept in deal_links, with what is known about it so far,
// so a deal can be finished from the buttons and nothing pasted is lost.
async function saveDealLink(raw, user, draft, env) {
  await env.PRICE_CACHE.prepare(`CREATE TABLE IF NOT EXISTS deal_links (
    id INTEGER PRIMARY KEY AUTOINCREMENT, raw TEXT NOT NULL, user_id TEXT, draft TEXT, created_at INTEGER NOT NULL)`).run();
  return (await env.PRICE_CACHE.prepare(
    "INSERT INTO deal_links (raw, user_id, draft, created_at) VALUES (?, ?, ?, ?) RETURNING id"
  ).bind(String(raw).slice(0, 2000), user, draft ? JSON.stringify(draft) : null, Date.now()).first()).id;
}
__name(saveDealLink, "saveDealLink");
async function loadDealLink(id, env) {
  const row = await env.PRICE_CACHE.prepare("SELECT draft FROM deal_links WHERE id = ?").bind(Number(id)).first();
  return row?.draft ? JSON.parse(row.draft) : null;
}
__name(loadDealLink, "loadDealLink");
var DEAL_NOISE = /^(lego|building|build|set|sets|toys?|kit|for|adults?|kids|boys|girls|ages?|gifts?|ideas?|with|and|the|a|an|of|to|in|w|pieces?|pcs?|model|bricks?|new|home|decor|play|collectible|display|\d{1,4})$/;
var dealWords = (t) => t.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[^a-z0-9]+/g, " ").trim().split(" ");
// Store pages often leave the set number out of the address. Finds sets whose
// names use the same words, best match first. Reads our own barcode list:
// Rebrickable's search came back empty from this server. Sets with fewer than
// five digits are long retired; between equal names the higher number is newer.
async function guessDealSets(text, env) {
  const all = dealWords(text);
  const words = [...new Set(all.filter((w) => w.length > 1 && !DEAL_NOISE.test(w)))].slice(0, 12);
  if (!words.length) return [];
  const rows = await env.PRICE_CACHE.prepare(
    "SELECT DISTINCT set_num, set_name FROM barcode_cache WHERE LENGTH(set_num) = 5"
  ).all();
  const have = new Set(all);
  return (rows.results || []).map((x) => {
    const name = dealWords(x.set_name || "").filter((w) => !/^(the|a|an|and|of|to|in|with|for)$/.test(w));
    const hits = name.filter((w) => have.has(w)).length;
    const real = name.some((w) => words.includes(w));
    return { num: x.set_num, name: x.set_name, score: real ? hits * hits / name.length : 0 };
  }).filter((x) => x.score >= 0.5).sort((a, b) => b.score - a.score || b.num - a.num).slice(0, 4);
}
__name(guessDealSets, "guessDealSets");
async function makeDealFromLink(linkUrl, options, user, env) {
  const link = readDealLink(linkUrl);
  if (!link) {
    await saveDealLink(linkUrl, user, null, env);
    return { content: "\u274C That doesn't look like a link." };
  }
  const given = opt(options, "price") ?? link.price;
  const price = given == null ? null : Number(given);
  const typed = String(opt(options, "set") || "").trim().replace(/-1$/, "");
  let set = null;
  for (const n of typed ? [typed] : link.nums) {
    if (/^[A-Za-z0-9]{3,12}$/.test(n)) set = await lookUpDealSet(n, env);
    if (set) break;
  }
  const d = {
    store: link.store,
    url: link.url,
    search: link.search,
    host: link.host,
    price: price > 0 ? price : null,
    set,
    guesses: set || typed ? [] : await guessDealSets(link.words, env),
    retail: Number(opt(options, "retail")) || null,
    days: Math.min(Math.max(Number(opt(options, "days")) || DEAL_DAYS, 1), 30),
    note: opt(options, "note") || null,
    featured: opt(options, "featured") ? 1 : 0,
    warn: link.price && price > 0 && Math.abs(link.price - price) >= 0.5 ? `\n\u26A0\uFE0F The link says $${link.price.toFixed(2)}, you typed $${price.toFixed(2)}.` : ""
  };
  const id = await saveDealLink(linkUrl, user, d, env);
  if (d.store && d.set && d.price) return publishDeal(d, user, env);
  const problem = price != null && !d.price ? "\u274C The price has to be more than 0.\n" : typed && !set ? `\u274C Couldn't find set ${typed}.\n` : "";
  return dealQuestion(id, user, d, problem);
}
__name(makeDealFromLink, "makeDealFromLink");
var dealButton = (label, custom_id, style = 1) => ({ type: 2, style, label: label.slice(0, 80), custom_id });
// What the bot still needs, with buttons that answer it.
function dealQuestion(id, user, d, problem = "") {
  const form = (num) => `deal_form:${id}:${user}:${num}`;
  const reply = (content, buttons) => ({ content: problem + content + (d.warn || ""), components: [{ type: 1, components: buttons }] });
  const price = d.price ? ` for $${d.price.toFixed(2)}` : "";
  if (d.store) {
    const at = DEAL_STORES[d.store][0];
    if (d.set) return reply(`**LEGO ${d.set.name}** (${d.set.num}) at ${at}. What's the price?`, [dealButton("Enter price", form(d.set.num))]);
    if (d.guesses.length) return reply(`${at} link saved${price}. Which set is it?`, [
      ...d.guesses.map((g) => dealButton(`${g.num} ${g.name}`, form(g.num))),
      dealButton("Another set", form(""), 2)
    ]);
    return reply(`${at} link saved${price}. I couldn't tell which set it is.`, [dealButton("Enter set and price", form(""))]);
  }
  const what = d.set ? `**LEGO ${d.set.name}** (${d.set.num})${price}. ` : "";
  const why = d.host.endsWith("slickdeals.net") ? "That's the Slickdeals page, not the store's."
    : /^(a\.co|amzn\.to|ebay\.us|walmrt\.us)$/.test(d.host) ? "That's a short link, which can carry someone else's code."
    : "I don't know that store.";
  const buttons = [dealButton("Paste store link", form(d.set?.num || ""))];
  if (d.set && d.price) buttons.push(dealButton("Post a search instead", `deal_search:${id}:${user}`, 2));
  return reply(`${what}${why} Open the deal at the store, copy the full address, and paste it here.`, buttons);
}
__name(dealQuestion, "dealQuestion");
// Type 7 replaces the message the button was on. Type 6 leaves it for now.
var discordEdit = (data) => new Response(JSON.stringify({ type: 7, data }), { headers: { "Content-Type": "application/json" } });
var discordLater = () => new Response(JSON.stringify({ type: 6 }), { headers: { "Content-Type": "application/json" } });
var NOT_YOUR_DEAL = "\u274C Only the person who sent the link can do that.";
var DEAL_GONE = "\u274C That deal is gone. Send the link again.";
async function openDealForm(customId, body, env) {
  const [, id, user, num] = customId.split(":");
  if (user !== discordUser(body)) return discordReply(NOT_YOUR_DEAL);
  const d = await loadDealLink(id, env);
  if (!d) return discordReply(DEAL_GONE);
  const box = (custom_id, label, value, required = true, placeholder) => ({
    type: 1,
    components: [{ type: 4, style: 1, custom_id, label, required, ...value ? { value: String(value) } : {}, ...placeholder ? { placeholder } : {} }]
  });
  return new Response(JSON.stringify({
    type: DISCORD_MODAL,
    data: {
      custom_id: `deal_form:${id}:${user}`,
      title: "Post this deal",
      components: [
        ...d.store ? [] : [box("link", "Store link", null, true, "https://www.walmart.com/ip/...")],
        box("price", "Deal price", d.price?.toFixed(2), true, "48.00"),
        box("set", "Set number", num, true, "10342"),
        box("retail", "Original price (if you know it)", (d.retail || (d.set?.num === num && d.set?.retail) || null)?.toFixed(2), false, "59.99")
      ]
    }
  }), { headers: { "Content-Type": "application/json" } });
}
__name(openDealForm, "openDealForm");
function submitDealForm(customId, body, env, ctx) {
  const [, id, user] = customId.split(":");
  if (user !== discordUser(body)) return discordReply(NOT_YOUR_DEAL);
  ctx.waitUntil((async () => {
    let reply;
    try {
      reply = await finishDeal(id, user, body, env);
    } catch (e) {
      reply = { content: `\u274C Something went wrong: ${e.message}` };
    }
    await editDiscordReply(body, reply);
  })());
  return discordLater();
}
__name(submitDealForm, "submitDealForm");
async function finishDeal(id, user, body, env) {
  const d = await loadDealLink(id, env);
  if (!d) return { content: DEAL_GONE, components: [] };
  const typed = Object.fromEntries(body.data.components.flatMap((r) => r.components).map((c) => [c.custom_id, String(c.value || "").trim()]));
  const money = (t) => {
    const n = Number(String(t || "").replace(/[$,\s]/g, ""));
    return n > 0 ? n : null;
  };
  d.warn = "";
  d.price = money(typed.price);
  d.retail = money(typed.retail);
  const num = typed.set.replace(/-1$/, "");
  if (d.set?.num !== num) d.set = /^[A-Za-z0-9]{3,12}$/.test(num) ? await lookUpDealSet(num, env) : null;
  let problem = "";
  if (!d.price) problem = "\u274C The price has to be a number above 0.\n";
  else if (!d.set) problem = `\u274C Couldn't find set ${num.slice(0, 20)}.\n`;
  if (!d.store) {
    const link = readDealLink(typed.link);
    await saveDealLink(typed.link, user, null, env);
    if (link?.store) Object.assign(d, { store: link.store, url: link.url, search: link.search });
    else {
      if (link) d.host = link.host;
      else problem = "\u274C That doesn't look like a link.\n";
    }
  }
  await env.PRICE_CACHE.prepare("UPDATE deal_links SET draft = ? WHERE id = ?").bind(JSON.stringify(d), Number(id)).run();
  return d.store && d.set && d.price ? publishDeal(d, user, env) : dealQuestion(id, user, d, problem);
}
__name(finishDeal, "finishDeal");
async function askDealStore(customId, body, env) {
  const [, id, user] = customId.split(":");
  if (user !== discordUser(body)) return discordReply(NOT_YOUR_DEAL);
  const buttons = Object.keys(DEAL_STORES).map((k) => dealButton(DEAL_STORES[k][0], `deal_pick:${id}:${user}:${k}`));
  return discordEdit({
    content: "Which store's search should it open? It posts when you tap one.",
    // Discord refuses a row of more than five.
    components: [buttons.slice(0, 3), buttons.slice(3)].map((components) => ({ type: 1, components }))
  });
}
__name(askDealStore, "askDealStore");
async function postDealSearch(customId, body, env) {
  const [, id, user, store] = customId.split(":");
  if (user !== discordUser(body)) return discordReply(NOT_YOUR_DEAL);
  const d = await loadDealLink(id, env);
  if (!d?.set || !d.price || !DEAL_STORES[store]) return discordEdit({ content: DEAL_GONE, components: [] });
  return discordEdit(await publishDeal({ ...d, store, search: true, url: DEAL_STORES[store][2](d.set.num) }, user, env));
}
__name(postDealSearch, "postDealSearch");
async function handleDealRemoveButton(customId, body, env) {
  const [, id, user] = customId.split(":");
  if (user !== discordUser(body)) return discordReply("\u274C Only the person who posted this can remove it.");
  await env.PRICE_CACHE.prepare("DELETE FROM deals WHERE id = ?").bind(Number(id)).run();
  return discordEdit({ content: "\u{1F5D1}\uFE0F Deal removed.", components: [] });
}
__name(handleDealRemoveButton, "handleDealRemoveButton");
var RSS_FEED_SOURCES = [
  { url: "https://brickset.com/feed", label: "Brickset" },
  { url: "https://www.jaysbrickblog.com/feed/", label: "Jay's Brick Blog" },
  { url: "http://feeds.feedburner.com/LegoEverlasting-LegoReviewsNews", label: "The Brick Fan" }
];
var RSS_NOISE_PATTERNS = [
  /^random (set|figure) of the day/i,
  /^this week's top news articles/i,
  /^what's hot this week/i,
  /^recent reviews$/i,
  /^vintage set of the week/i
];
function isRssNoise(title) {
  return RSS_NOISE_PATTERNS.some((re) => re.test(title.trim()));
}
__name(isRssNoise, "isRssNoise");
function extractSetNumber(title) {
  const m = title.match(/\b(\d{4,6})\b/);
  return m ? m[1] : null;
}
__name(extractSetNumber, "extractSetNumber");
function parseRssItems(xml) {
  const items = [];
  const itemBlocks = xml.split("<item>").slice(1);
  for (const block of itemBlocks) {
    const get = /* @__PURE__ */ __name((tag) => {
      const m = block.match(new RegExp(`<${tag}>([\\s\\S]*?)</${tag}>`));
      return m ? m[1].trim() : null;
    }, "get");
    const title = plainFeedText(get("title"));
    const link = get("link");
    const guid = get("guid");
    const pubDateRaw = get("pubDate");
    let description = get("description");
    const contentEncoded = get("content:encoded");
    if (!title || !link) continue;
    // Slickdeals' <description> is always plain CDATA text with no <img> at
    // all -- the actual thumbnail only ever appears inside <content:encoded>.
    // Try description first (feeds that do put an inline <img> there keep
    // working exactly as before), then fall back to content:encoded so
    // Slickdeals items stop posting to Discord with no picture.
    const imgSource = description && /src=['"][^'"]+['"]/.test(description) ? description : contentEncoded;
    let image = null;
    if (imgSource) {
      const imgMatch = imgSource.match(/src=['"]([^'"]+)['"]/);
      if (imgMatch) image = imgMatch[1];
    }
    if (description) {
      description = description.replace(/<img[^>]*>/gi, "").replace(/<[^>]+>/g, " ").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&amp;/g, "&").replace(/&quot;/g, '"').replace(/&#0?39;/g, "'").replace(/\s+/g, " ").trim();
      if (description.length > 280) description = description.slice(0, 277) + "...";
    }
    items.push({
      title,
      url: link,
      guid: guid || link,
      summary: description,
      image,
      pubDate: pubDateRaw ? Date.parse(pubDateRaw) : Date.now()
    });
  }
  return items;
}
__name(parseRssItems, "parseRssItems");
async function shortHash(str) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(str));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("").slice(0, 16);
}
__name(shortHash, "shortHash");
async function ensureGuidHashColumns(env) {
  try {
    await env.PRICE_CACHE.prepare("ALTER TABLE rss_seen ADD COLUMN guid_hash TEXT").run();
  } catch (_) {
  }
  try {
    await env.PRICE_CACHE.prepare("ALTER TABLE deal_seen ADD COLUMN guid_hash TEXT").run();
  } catch (_) {
  }
}
__name(ensureGuidHashColumns, "ensureGuidHashColumns");
async function checkRssForNewsCandidates(env) {
  if (!env.PRICE_CACHE) {
    console.error("No D1 binding for RSS check");
    return;
  }
  if (!env.DISCORD_BOT_TOKEN) {
    console.error("No DISCORD_BOT_TOKEN for RSS candidates");
    return;
  }
  await ensureGuidHashColumns(env);
  const MOD_CHANNEL_ID = "1518832709378510878";
  const fetches = await Promise.all(RSS_FEED_SOURCES.map(async (feed) => {
    try {
      const res = await fetch(feed.url, {
        headers: { "User-Agent": "BrikStax/2.4 (RSS reader)" }
      });
      if (!res.ok) {
        console.error(`RSS fetch failed for ${feed.label}:`, res.status);
        return [];
      }
      const xml = await res.text();
      return parseRssItems(xml).map((item) => ({ ...item, source: feed.label }));
    } catch (e) {
      console.error(`RSS fetch error for ${feed.label}:`, e.message);
      return [];
    }
  }));
  const allItems = fetches.flat().filter((item) => !isRssNoise(item.title)).sort((a, b) => b.pubDate - a.pubDate);
  const candidates = [];
  const seenSetNumsThisRun = /* @__PURE__ */ new Set();
  for (const item of allItems) {
    if (candidates.length >= 10) break;
    const setNum = extractSetNumber(item.title);
    if (setNum && seenSetNumsThisRun.has(setNum)) continue;
    try {
      const seen = await env.PRICE_CACHE.prepare(
        "SELECT guid FROM rss_seen WHERE guid = ?"
      ).bind(item.guid).first();
      if (seen) continue;
    } catch (e) {
      console.error("rss_seen check failed:", e.message);
    }
    candidates.push(item);
    if (setNum) seenSetNumsThisRun.add(setNum);
  }
  if (candidates.length === 0) {
    console.log("RSS check: no new candidates");
    return;
  }
  for (const item of candidates) {
    item.hash = await shortHash(item.guid);
    try {
      await env.PRICE_CACHE.prepare(`
        INSERT INTO rss_seen (guid, title, url, image_url, summary, suggested_at, guid_hash)
        VALUES (?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(guid) DO NOTHING
      `).bind(item.guid, item.title, item.url, item.image, item.summary, Date.now(), item.hash).run();
    } catch (e) {
      console.error("rss_seen insert failed:", e.message);
    }
  }
  const lines = candidates.map(
    (item, i) => `**${i + 1}.** [${item.source}] ${item.title}
${item.url}`
  ).join("\n\n");
  const components = [];
  for (let i = 0; i < candidates.length; i += 5) {
    components.push({
      type: 1,
      components: candidates.slice(i, i + 5).map((item, j) => ({
        type: 2,
        style: 3,
        label: `Post #${i + j + 1}`,
        custom_id: `rss_post:${item.hash}`
      }))
    });
  }
  try {
    const res = await fetch(
      `https://discord.com/api/v10/channels/${MOD_CHANNEL_ID}/messages`,
      {
        method: "POST",
        headers: {
          "Authorization": `Bot ${env.DISCORD_BOT_TOKEN}`,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          content: `\u{1F4F0} <@285276700562948106> **New LEGO articles found** \u2014 tap a button to post it to the news feed:

${lines}`,
          components,
          allowed_mentions: { users: ["285276700562948106"] }
        })
      }
    );
    const bodyText = await res.text().catch(() => "(no body)");
    console.log(`RSS candidates post response: ${res.status} \u2014 ${bodyText}`);
  } catch (e) {
    console.error("Failed to post RSS candidates to Discord:", e.message);
  }
}
__name(checkRssForNewsCandidates, "checkRssForNewsCandidates");
async function handleRssPostButton(customId, env) {
  const hash = customId.replace("rss_post:", "");
  try {
    const item = await env.PRICE_CACHE.prepare(
      "SELECT * FROM rss_seen WHERE guid_hash = ?"
    ).bind(hash).first();
    if (!item) {
      return discordReply("\u274C Couldn't find that article \u2014 it may have expired.");
    }
    await env.PRICE_CACHE.prepare(`
      INSERT INTO news (title, summary, url, image_url, posted_at, source, type)
      VALUES (?, ?, ?, ?, ?, 'discord', 'news')
    `).bind(item.title, item.summary, item.url, item.image_url, Date.now()).run();
    return discordReply(`\u2705 Posted: **${item.title}**`);
  } catch (e) {
    return discordReply(`\u274C DB error: ${e.message}`);
  }
}
__name(handleRssPostButton, "handleRssPostButton");
export {
  worker_default as default
};
//# sourceMappingURL=worker.js.map

