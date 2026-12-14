-- siproc-tmp.lua -- find TMP1, TMP2 ... placeholders in PDF drawings
--
-- Part of the siproc package.  Copyright (C) 2026 <YOUR NAME>
-- This work may be distributed and/or modified under the conditions of the
-- LaTeX Project Public License, version 1.3c or later.
--
-- Usage:   texlua siproc-tmp.lua [-q] [folder or file.pdf ...]
--
-- Write TMP1, TMP2 ... as plain text where a compound number should go in
-- a drawing (ChemDraw and the like), and export it as PDF.  This script
-- looks at every PDF in the folder (default: images), finds where those
-- placeholders sit, and writes <folder>/siproc-placeholders.tex.  siproc
-- reads that file, covers each placeholder and prints the compound number
-- there, so the drawings never have to be edited when the numbers change.
-- Run it again after you change a drawing; with --shell-escape siproc runs
-- it by itself.
--
-- It only needs texlua, which comes with every TeX distribution.

local VERSION = "1.0"
local INDEX = "siproc-placeholders.tex"

local quiet = false
local function say(...)
  if not quiet then print("siproc-tmp: " .. string.format(...)) end
end

-- ---------------------------------------------------------------------
-- Matrices: {a, b, c, d, e, f}, row vectors as in the PDF reference
-- ---------------------------------------------------------------------
local IDENTITY = { 1, 0, 0, 1, 0, 0 }

local function mul(m, n)        -- m first, then n
  return {
    m[1] * n[1] + m[2] * n[3],         m[1] * n[2] + m[2] * n[4],
    m[3] * n[1] + m[4] * n[3],         m[3] * n[2] + m[4] * n[4],
    m[5] * n[1] + m[6] * n[3] + n[5],  m[5] * n[2] + m[6] * n[4] + n[6],
  }
end

local function apply(m, x, y)
  return m[1] * x + m[3] * y + m[5], m[2] * x + m[4] * y + m[6]
end

-- ---------------------------------------------------------------------
-- Access to PDF objects through pdfe (references are followed)
-- ---------------------------------------------------------------------
local T_NULL, T_BOOL, T_INT, T_NUM, T_NAME, T_STRING, T_ARRAY, T_DICT,
      T_STREAM, T_REF = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10

local function resolve(t, v, d)
  local guard = 0
  while t == T_REF and guard < 32 do
    t, v, d = pdfe.getfromreference(v)
    guard = guard + 1
  end
  return t, v, d
end

local function dget(dict, key)          -- type, value, detail
  if not dict then return nil end
  return resolve(pdfe.getfromdictionary(dict, key))
end

local function dnumber(dict, key)
  local t, v = dget(dict, key)
  if t == T_INT or t == T_NUM then return v end
end

local function dname(dict, key)
  local t, v = dget(dict, key)
  if t == T_NAME then return v end
end

local function ddict(dict, key)
  local t, v, d = dget(dict, key)
  if t == T_DICT then return v end
  if t == T_STREAM then return d end
end

local function dstream(dict, key)
  local t, v = dget(dict, key)
  if t == T_STREAM then return v end
end

-- array -> list of {type, value, detail}, references followed
local function aitems(arr)
  local out = {}
  if not arr then return out end
  for i, item in ipairs(pdfe.arraytotable(arr)) do
    local t, v, d = resolve(item[1], item[2], item[3])
    out[i] = { t, v, d }
  end
  return out
end

local function darray(dict, key)
  local t, v = dget(dict, key)
  if t == T_ARRAY then return v end
end

local function numbers(arr)
  local out = {}
  for i, it in ipairs(aitems(arr)) do
    out[i] = (it[1] == T_INT or it[1] == T_NUM) and it[2] or 0
  end
  return out
end

local function read_stream(s)
  local data = pdfe.readwholestream(s, true)
  return data or ""
end

-- ---------------------------------------------------------------------
-- Tokenizer for content streams and CMaps
-- ---------------------------------------------------------------------
local ESC = { n = "\n", r = "\r", t = "\t", b = "\b", f = "\f",
              ["("] = "(", [")"] = ")", ["\\"] = "\\" }

local function lexer(data)
  local pos, n = 1, #data

  local function skip_space()
    while pos <= n do
      local c = data:byte(pos)
      if c == 37 then                                     -- % comment
        local e = data:find("[\r\n]", pos)
        pos = e and e + 1 or n + 1
      elseif c == 32 or c == 10 or c == 13 or c == 9 or c == 12 or c == 0 then
        pos = pos + 1
      else
        break
      end
    end
  end

  local function literal()
    pos = pos + 1
    local depth, buf = 1, {}
    while pos <= n do
      local c = data:byte(pos)
      if c == 92 then                                     -- backslash
        local d = data:sub(pos + 1, pos + 1)
        if ESC[d] then
          buf[#buf + 1] = ESC[d]; pos = pos + 2
        elseif d:match("[0-7]") then
          local oct = data:match("^[0-7][0-7]?[0-7]?", pos + 1)
          buf[#buf + 1] = string.char(tonumber(oct, 8) % 256)
          pos = pos + 1 + #oct
        elseif d == "\r" then
          pos = pos + 2
          if data:sub(pos, pos) == "\n" then pos = pos + 1 end
        elseif d == "\n" then
          pos = pos + 2
        else
          buf[#buf + 1] = d; pos = pos + 2
        end
      elseif c == 40 then
        depth = depth + 1; buf[#buf + 1] = "("; pos = pos + 1
      elseif c == 41 then
        depth = depth - 1; pos = pos + 1
        if depth == 0 then break end
        buf[#buf + 1] = ")"
      else
        local s, e = data:find("^[^\\()]+", pos)
        buf[#buf + 1] = data:sub(s, e); pos = e + 1
      end
    end
    return table.concat(buf)
  end

  local function hexstring()
    local e = data:find(">", pos, true) or (n + 1)
    local hex = data:sub(pos + 1, e - 1):gsub("[^%x]", "")
    pos = e + 1
    if #hex % 2 == 1 then hex = hex .. "0" end
    return (hex:gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end))
  end

  local function name()
    local s, e = data:find("^/[^%s%(%)<>%[%]{}/%%%z]*", pos)
    pos = e + 1
    return (data:sub(s + 1, e):gsub("#(%x%x)", function(h)
      return string.char(tonumber(h, 16)) end))
  end

  local next_token

  -- An inline image: BI <parameters> ID <data> EI.  The data can contain
  -- anything, "EI" included, so its length is worked out from the
  -- parameters when the data is not compressed; otherwise the EI that is
  -- followed by ordinary content-stream text is taken.
  local COMPONENTS = { G = 1, DeviceGray = 1, RGB = 3, DeviceRGB = 3,
                       CMYK = 4, DeviceCMYK = 4, I = 1, Indexed = 1 }
  local function inline_image()
    local params = {}
    while true do
      local kind, value = next_token()
      if not kind then return end
      if kind == "op" and value == "ID" then break end
      if kind == "name" then
        local k2, v2 = next_token()
        if not k2 then return end
        if k2 == "[" then
          local arr = {}
          while true do
            local k3, v3 = next_token()
            if not k3 or k3 == "]" then break end
            arr[#arr + 1] = v3
          end
          params[value] = arr
        elseif k2 == "op" then
          params[value] = (v2 == "true")
        else
          params[value] = v2
        end
      end
    end
    pos = pos + 1                       -- the white-space byte after ID
    local w = params.W or params.Width
    local h = params.H or params.Height
    local filter = params.F or params.Filter
    if type(w) == "number" and type(h) == "number" and not filter then
      local bpc = params.BPC or params.BitsPerComponent or 8
      local cs = params.CS or params.ColorSpace
      local comps = 1
      if type(cs) == "string" then comps = COMPONENTS[cs] or 1 end
      if params.IM or params.ImageMask then comps, bpc = 1, 1 end
      local len = math.ceil(w * bpc * comps / 8) * h
      local s, e = data:find("^[%s%z]*EI", pos + len)
      if s then pos = e + 1; return end
    end
    local from = pos
    while true do
      local s, e = data:find("EI", from, true)
      if not s then pos = n + 1; return end
      local before = s > 1 and data:sub(s - 1, s - 1) or " "
      local after = data:sub(e + 1, e + 16)
      if before:match("[%s%z]") and (after == "" or after:match("^[%s%z]"))
         and not after:find("[%z\1-\8\14-\31\127-\255]") then
        pos = e + 1
        return
      end
      from = s + 1
    end
  end

  next_token = function()
    skip_space()
    if pos > n then return nil end
    local c = data:sub(pos, pos)
    if c == "(" then return "str", literal() end
    if c == "<" then
      if data:sub(pos + 1, pos + 1) == "<" then pos = pos + 2; return "<<" end
      return "str", hexstring()
    end
    if c == ">" then
      if data:sub(pos + 1, pos + 1) == ">" then pos = pos + 2; return ">>" end
      pos = pos + 1; return "junk"
    end
    if c == "[" then pos = pos + 1; return "[" end
    if c == "]" then pos = pos + 1; return "]" end
    if c == "{" or c == "}" or c == ")" then pos = pos + 1; return "junk" end
    if c == "/" then return "name", name() end
    local s, e = data:find("^[^%s%(%)<>%[%]{}/%%%z]+", pos)
    if not s then pos = pos + 1; return "junk" end
    local word = data:sub(s, e)
    pos = e + 1
    local num = tonumber(word)
    if num then return "num", num end
    if word == "BI" then inline_image(); return "op", "EI" end
    return "op", word
  end

  return next_token
end

-- Run a content stream / CMap through the tokenizer: calls handler(op,
-- operands) for every operator.  Arrays become Lua tables, dictionaries
-- are skipped (only marked content and inline images use them here).
local function parse(data, handler)
  local next_token = lexer(data)
  local stack, frames = {}, {}
  while true do
    local kind, value = next_token()
    if not kind then break end
    if kind == "num" or kind == "str" or kind == "name" then
      local item = (kind == "name") and { name = value } or value
      if kind == "str" then item = { str = value } end
      stack[#stack + 1] = item
    elseif kind == "[" or kind == "<<" then
      frames[#frames + 1] = { stack = stack, kind = kind }
      stack = {}
    elseif kind == "]" or kind == ">>" then
      local frame = table.remove(frames)
      if frame then
        local inner = stack
        stack = frame.stack
        if frame.kind == "[" then stack[#stack + 1] = { array = inner }
        else stack[#stack + 1] = { dict = true } end
      end
    elseif kind == "op" then
      if #frames == 0 then
        handler(value, stack)
        stack = {}
      else
        stack[#stack + 1] = { op = value }      -- e.g. true/false in a dict
      end
    end
  end
end

-- ---------------------------------------------------------------------
-- Unicode helpers
-- ---------------------------------------------------------------------
local function utf16be_to_utf8(s)
  local out, i = {}, 1
  while i + 1 <= #s do
    local u = s:byte(i) * 256 + s:byte(i + 1)
    i = i + 2
    if u >= 0xD800 and u <= 0xDBFF and i + 1 <= #s then
      local l = s:byte(i) * 256 + s:byte(i + 1)
      if l >= 0xDC00 and l <= 0xDFFF then
        u = 0x10000 + (u - 0xD800) * 0x400 + (l - 0xDC00)
        i = i + 2
      end
    end
    out[#out + 1] = utf8.char(u)
  end
  return table.concat(out)
end

local function bytes_to_int(s)
  local v = 0
  for i = 1, #s do v = v * 256 + s:byte(i) end
  return v
end

local GLYPH = {
  space = " ", zero = "0", one = "1", two = "2", three = "3", four = "4",
  five = "5", six = "6", seven = "7", eight = "8", nine = "9",
  hyphen = "-", minus = "-", endash = "-", period = ".", comma = ",",
  colon = ":", semicolon = ";", parenleft = "(", parenright = ")",
  bracketleft = "[", bracketright = "]", plus = "+", equal = "=",
  slash = "/", underscore = "_", quotesingle = "'", quoteright = "'",
  asterisk = "*", numbersign = "#",
}

local function glyph_to_unicode(g)
  local base = g:gsub("%..*$", ""):gsub("_.*$", "")
  if #base == 1 and base:match("%a") then return base end
  if GLYPH[base] then return GLYPH[base] end
  local hex = base:match("^uni(%x%x%x%x)$") or base:match("^u(%x%x%x%x%x?%x?)$")
  if hex then return utf8.char(tonumber(hex, 16)) end
  return "?"
end

-- ---------------------------------------------------------------------
-- CMaps: ToUnicode (code -> text) and embedded encodings (code -> CID)
-- ---------------------------------------------------------------------
local function parse_cmap(data)
  local cm = { uni = {}, cid = {}, ranges = {} }
  parse(data, function(op, args)
    if op == "endcodespacerange" then
      for i = 1, #args - 1, 2 do
        local lo, hi = args[i].str, args[i + 1].str
        if lo and hi then
          cm.ranges[#cm.ranges + 1] = { len = #lo, lo = bytes_to_int(lo), hi = bytes_to_int(hi) }
        end
      end
    elseif op == "endbfchar" then
      for i = 1, #args - 1, 2 do
        local src, dst = args[i].str, args[i + 1]
        if src and dst then
          if dst.str then cm.uni[bytes_to_int(src)] = utf16be_to_utf8(dst.str)
          elseif dst.name then cm.uni[bytes_to_int(src)] = glyph_to_unicode(dst.name) end
        end
      end
    elseif op == "endbfrange" then
      for i = 1, #args - 2, 3 do
        local lo, hi, dst = args[i].str, args[i + 1].str, args[i + 2]
        if lo and hi and dst then
          local a, b = bytes_to_int(lo), bytes_to_int(hi)
          if b - a <= 65535 then
            if dst.array then
              for k = 0, b - a do
                local d = dst.array[k + 1]
                if d and d.str then cm.uni[a + k] = utf16be_to_utf8(d.str) end
              end
            elseif dst.str and #dst.str >= 2 then
              local prefix = dst.str:sub(1, -3)
              local last = bytes_to_int(dst.str:sub(-2))
              for k = 0, b - a do
                local u = last + k
                cm.uni[a + k] = utf16be_to_utf8(prefix .. string.char((u // 256) % 256, u % 256))
              end
            end
          end
        end
      end
    elseif op == "endcidchar" then
      for i = 1, #args - 1, 2 do
        if args[i].str and type(args[i + 1]) == "number" then
          cm.cid[bytes_to_int(args[i].str)] = args[i + 1]
        end
      end
    elseif op == "endcidrange" then
      for i = 1, #args - 2, 3 do
        local lo, hi, c = args[i].str, args[i + 1].str, args[i + 2]
        if lo and hi and type(c) == "number" then
          local a, b = bytes_to_int(lo), bytes_to_int(hi)
          if b - a <= 65535 then
            for k = 0, b - a do cm.cid[a + k] = c + k end
          end
        end
      end
    end
  end)
  return cm
end

-- ---------------------------------------------------------------------
-- Fonts
-- ---------------------------------------------------------------------
-- rough widths for the standard fonts that are used without /Widths
local function guess_width(ch)
  if ch:match("%d") then return 0.556 end
  if ch == " " then return 0.278 end
  if ch:match("%u") then return 0.667 end
  return 0.5
end

local function load_font(fd)
  local font = { scale = 0.001, cap = 0.72, bytes = 1 }
  font.subtype = dname(fd, "Subtype") or "Type1"

  local tu = dstream(fd, "ToUnicode")
  if tu then
    local ok, cm = pcall(parse_cmap, read_stream(tu))
    if ok then font.tu = cm.uni end
  end

  local desc
  if font.subtype == "Type0" then
    font.bytes = 2
    local t, v = dget(fd, "Encoding")
    if t == T_STREAM then
      local ok, cm = pcall(parse_cmap, read_stream(v))
      if ok then
        if #cm.ranges > 0 then font.ranges = cm.ranges end
        if next(cm.cid) then font.cidmap = cm.cid end
      end
    end
    local df = aitems(darray(fd, "DescendantFonts"))[1]
    if df then
      desc = (df[1] == T_DICT) and df[2] or nil
    end
    font.dw = (desc and dnumber(desc, "DW")) or 1000
    font.w = {}
    local w = aitems(desc and darray(desc, "W"))
    local i = 1
    while i <= #w do
      local first = w[i][2]
      local nxt = w[i + 1]
      if nxt and nxt[1] == T_ARRAY then
        for k, num in ipairs(numbers(nxt[2])) do font.w[first + k - 1] = num end
        i = i + 2
      elseif nxt and w[i + 2] then
        local last, width = nxt[2], w[i + 2][2]
        if type(first) == "number" and type(last) == "number" and last - first <= 65535 then
          for c = first, last do font.w[c] = width end
        end
        i = i + 3
      else
        break
      end
    end
    font.fdesc = desc and ddict(desc, "FontDescriptor")
  else
    font.first = dnumber(fd, "FirstChar") or 0
    local warr = darray(fd, "Widths")
    font.widths = warr and numbers(warr) or nil
    font.fdesc = ddict(fd, "FontDescriptor")
    font.missing = font.fdesc and dnumber(font.fdesc, "MissingWidth") or 0
    if font.subtype == "Type3" then
      local fm = darray(fd, "FontMatrix")
      local m = fm and numbers(fm) or { 0.001, 0, 0, 0.001, 0, 0 }
      font.scale = m[1] ~= 0 and m[1] or 0.001
    end
    -- base encoding: ASCII (Standard, WinAnsi and MacRoman agree on the
    -- letters and digits), then the /Differences of the font
    font.enc = {}
    for c = 32, 126 do font.enc[c] = string.char(c) end
    local t, v = dget(fd, "Encoding")
    if t == T_DICT then
      local code = 0
      for _, it in ipairs(aitems(darray(v, "Differences"))) do
        if it[1] == T_INT or it[1] == T_NUM then
          code = math.floor(it[2])
        elseif it[1] == T_NAME then
          -- a name that says nothing (a84, g12 ...) keeps the ASCII guess
          local u = glyph_to_unicode(it[2])
          if u ~= "?" then font.enc[code] = u end
          code = code + 1
        end
      end
    end
  end

  if font.fdesc and font.subtype ~= "Type3" then
    -- some writers (cairo) put the top of the font box here: only a
    -- plausible cap height is believed
    local cap = dnumber(font.fdesc, "CapHeight")
    if cap and cap >= 500 and cap <= 800 then font.cap = cap / 1000 end
  end
  return font
end

-- split a string into character codes
local function codes(font, s)
  local out, i = {}, 1
  if font.bytes == 1 then
    for k = 1, #s do out[k] = s:byte(k) end
    return out
  end
  while i <= #s do
    local len = 2
    if font.ranges then
      len = nil
      for l = 1, 4 do
        if i + l - 1 <= #s then
          local v = bytes_to_int(s:sub(i, i + l - 1))
          for _, r in ipairs(font.ranges) do
            if r.len == l and v >= r.lo and v <= r.hi then len = l; break end
          end
        end
        if len then break end
      end
      len = len or 1
    end
    out[#out + 1] = bytes_to_int(s:sub(i, i + len - 1))
    i = i + len
  end
  return out
end

local function char_of(font, code)
  if font.tu and font.tu[code] then return font.tu[code] end
  if font.enc then return font.enc[code] or "?" end
  return "?"
end

local function width_of(font, code, ch)
  if font.subtype == "Type0" then
    local cid = font.cidmap and font.cidmap[code] or code
    return (font.w[cid] or font.dw) * 0.001
  end
  if font.widths then
    local w = font.widths[code - font.first + 1]
    if w then return w * font.scale end
    return font.missing * font.scale
  end
  return guess_width(ch)
end

-- ---------------------------------------------------------------------
-- The content stream interpreter: collects every glyph with its place
-- ---------------------------------------------------------------------
local function run(data, resources, ctm, glyphs, cache, depth)
  if depth > 12 then return end
  local fonts = ddict(resources, "Font")
  local xobjects = ddict(resources, "XObject")

  local gs = { ctm = ctm, font = nil, size = 0, tc = 0, tw = 0, th = 1, tl = 0, ts = 0 }
  local saved = {}
  local tm, tlm = IDENTITY, IDENTITY

  local function copy(g)
    local c = {}
    for k, v in pairs(g) do c[k] = v end
    return c
  end

  local function get_font(name)
    local key = tostring(fonts) .. "/" .. name
    if cache[key] == nil then
      local fd = fonts and ddict(fonts, name)
      cache[key] = fd and load_font(fd) or false
    end
    return cache[key] or nil
  end

  local function show(s)
    local font = gs.font
    if not font then return end
    local fs, th = gs.size, gs.th
    for _, code in ipairs(codes(font, s)) do
      local ch = char_of(font, code)
      local w0 = width_of(font, code, ch)
      local trm = mul(mul({ fs * th, 0, 0, fs, 0, gs.ts }, tm), gs.ctm)
      local x0, y0 = apply(trm, 0, 0)
      local x1, y1 = apply(trm, w0, 0)
      local xt, yt = apply(trm, 0, font.cap)
      local size = math.sqrt(trm[3] * trm[3] + trm[4] * trm[4])
      glyphs[#glyphs + 1] = {
        ch = ch, x0 = x0, y0 = y0, x1 = x1, y1 = y1,
        xt = xt, yt = yt, size = size,
      }
      local tx = (w0 * fs + gs.tc) * th
      if font.bytes == 1 and code == 32 then tx = tx + gs.tw * th end
      tm = mul({ 1, 0, 0, 1, tx, 0 }, tm)
    end
  end

  local function td(x, y)
    tlm = mul({ 1, 0, 0, 1, x, y }, tlm)
    tm = tlm
  end

  local function num(a, i) local v = a[i]; return type(v) == "number" and v or 0 end

  parse(data, function(op, a)
    if op == "q" then
      saved[#saved + 1] = copy(gs)
    elseif op == "Q" then
      gs = table.remove(saved) or gs
    elseif op == "cm" and #a >= 6 then
      gs.ctm = mul({ num(a,1), num(a,2), num(a,3), num(a,4), num(a,5), num(a,6) }, gs.ctm)
    elseif op == "BT" then
      tm, tlm = IDENTITY, IDENTITY
    elseif op == "Tf" and #a >= 2 then
      gs.font = a[1].name and get_font(a[1].name) or nil
      gs.size = num(a, 2)
    elseif op == "Tc" then gs.tc = num(a, 1)
    elseif op == "Tw" then gs.tw = num(a, 1)
    elseif op == "Tz" then gs.th = num(a, 1) / 100
    elseif op == "TL" then gs.tl = num(a, 1)
    elseif op == "Ts" then gs.ts = num(a, 1)
    elseif op == "Td" then td(num(a, 1), num(a, 2))
    elseif op == "TD" then gs.tl = -num(a, 2); td(num(a, 1), num(a, 2))
    elseif op == "Tm" and #a >= 6 then
      tlm = { num(a,1), num(a,2), num(a,3), num(a,4), num(a,5), num(a,6) }
      tm = tlm
    elseif op == "T*" then td(0, -gs.tl)
    elseif op == "Tj" then
      if a[1] and a[1].str then show(a[1].str) end
    elseif op == "'" then
      td(0, -gs.tl)
      if a[1] and a[1].str then show(a[1].str) end
    elseif op == '"' then
      gs.tw, gs.tc = num(a, 1), num(a, 2)
      td(0, -gs.tl)
      if a[3] and a[3].str then show(a[3].str) end
    elseif op == "TJ" then
      if a[1] and a[1].array then
        for _, item in ipairs(a[1].array) do
          if type(item) == "number" then
            tm = mul({ 1, 0, 0, 1, -item / 1000 * gs.size * gs.th, 0 }, tm)
          elseif item.str then
            show(item.str)
          end
        end
      end
    elseif op == "Do" and a[1] and a[1].name and xobjects then
      local t, v, d = dget(xobjects, a[1].name)
      if t == T_STREAM and d and dname(d, "Subtype") == "Form" then
        local fm = darray(d, "Matrix")
        local m = fm and numbers(fm) or IDENTITY
        local res = ddict(d, "Resources") or resources
        run(read_stream(v), res, mul(m, gs.ctm), glyphs, cache, depth + 1)
      end
    end
  end)
end

-- ---------------------------------------------------------------------
-- Glyphs -> words -> placeholders
-- ---------------------------------------------------------------------
local function find_placeholders(glyphs)
  -- lines: glyphs on (nearly) the same baseline, then sorted left to right
  local list = {}
  for _, g in ipairs(glyphs) do
    if g.size > 0 and g.ch ~= " " then list[#list + 1] = g end
  end
  table.sort(list, function(p, q)
    if math.abs(p.y0 - q.y0) > 0.3 * math.max(p.size, q.size) then
      return p.y0 > q.y0
    end
    return p.x0 < q.x0
  end)

  local found = {}
  local i = 1
  while i <= #list do
    -- one word: neighbours closer than 0.35 em, same line and similar size
    local word = { list[i] }
    local j = i + 1
    while j <= #list do
      local prev, g = word[#word], list[j]
      local gap = g.x0 - prev.x1
      local s = math.max(prev.size, g.size)
      if math.abs(g.y0 - prev.y0) <= 0.3 * s and gap > -0.4 * s and gap < 0.35 * s
         and math.abs(g.size - prev.size) <= 0.3 * s then
        word[#word + 1] = g
        j = j + 1
      else
        break
      end
    end
    -- T M P digits, anywhere in the word
    local k = 1
    while k <= #word - 3 do
      if word[k].ch == "T" and word[k + 1].ch == "M" and word[k + 2].ch == "P"
         and word[k + 3].ch:match("^%d$") then
        local digits, e = "", k + 3
        while e <= #word and word[e].ch:match("^%d$") do
          digits = digits .. word[e].ch
          e = e + 1
        end
        local x0, x1, yb, yt = math.huge, -math.huge, math.huge, -math.huge
        local size = 0
        for m = k, e - 1 do
          local g = word[m]
          x0 = math.min(x0, g.x0, g.x1, g.xt)
          x1 = math.max(x1, g.x0, g.x1, g.xt)
          yb = math.min(yb, g.y0, g.y1)
          yt = math.max(yt, g.yt, g.y0, g.y1)
          size = math.max(size, g.size)
        end
        found[#found + 1] = { n = tonumber(digits), x0 = x0, x1 = x1,
                              yb = yb, yt = yt, size = size }
        k = e
      else
        k = k + 1
      end
    end
    i = j
  end
  return found
end

-- ---------------------------------------------------------------------
-- One PDF file -> its placeholders, as fractions of the page box
-- ---------------------------------------------------------------------
local function inherited(page, key, getter)
  local node, guard = page, 0
  while node and guard < 64 do
    local v = getter(node, key)
    if v then return v end
    node = ddict(node, "Parent")
    guard = guard + 1
  end
end

local function box_of(page, key)
  local arr = inherited(page, key, darray)
  if not arr then return nil end
  local b = numbers(arr)
  if #b < 4 then return nil end
  return { math.min(b[1], b[3]), math.min(b[2], b[4]),
           math.max(b[1], b[3]), math.max(b[2], b[4]) }
end

local function scan(path)
  local doc = pdfe.open(path)
  if not doc then error("not a PDF file") end
  if pdfe.getstatus(doc) < 0 then
    pdfe.unencrypt(doc, "", nil)          -- a file locked only against editing
    if pdfe.getstatus(doc) < 0 then
      pdfe.close(doc); error("encrypted with a password")
    end
  end
  local page = pdfe.getpage(doc, 1)
  if not page then pdfe.close(doc); error("no page") end

  -- graphicx uses the crop box (which defaults to the media box)
  local media = box_of(page, "MediaBox") or { 0, 0, 612, 792 }
  local box = box_of(page, "CropBox") or media
  box = { math.max(box[1], media[1]), math.max(box[2], media[2]),
          math.min(box[3], media[3]), math.min(box[4], media[4]) }
  local rotate = (inherited(page, "Rotate", dnumber) or 0) % 360

  local resources = inherited(page, "Resources", ddict)
  local glyphs, cache = {}, {}
  local t, v = dget(page, "Contents")
  local streams = {}
  if t == T_STREAM then
    streams[1] = v
  elseif t == T_ARRAY then
    for _, it in ipairs(aitems(v)) do
      if it[1] == T_STREAM then streams[#streams + 1] = it[2] end
    end
  end
  local parts = {}
  for i, s in ipairs(streams) do parts[i] = read_stream(s) end
  -- the parts of /Contents form one stream together
  run(table.concat(parts, "\n"), resources, IDENTITY, glyphs, cache, 0)
  pdfe.close(doc)

  local w, h = box[3] - box[1], box[4] - box[2]
  if w <= 0 or h <= 0 then error("empty page box") end
  local result = {}
  for _, p in ipairs(find_placeholders(glyphs)) do
    local fx0, fx1 = (p.x0 - box[1]) / w, (p.x1 - box[1]) / w
    local fyb, fyt = (p.yb - box[2]) / h, (p.yt - box[2]) / h
    if rotate == 90 then
      fx0, fx1, fyb, fyt = fyb, fyt, 1 - fx1, 1 - fx0
    elseif rotate == 180 then
      fx0, fx1, fyb, fyt = 1 - fx1, 1 - fx0, 1 - fyt, 1 - fyb
    elseif rotate == 270 then
      fx0, fx1, fyb, fyt = 1 - fyt, 1 - fyb, fx0, fx1
    end
    result[#result + 1] = { n = p.n, x0 = fx0, x1 = fx1, yb = fyb, yt = fyt,
                            size = p.size }
  end
  table.sort(result, function(a, b)
    if a.n ~= b.n then return a.n < b.n end
    if math.abs(a.yb - b.yb) > 1e-6 then return a.yb > b.yb end
    return a.x0 < b.x0
  end)
  local bw, bh = w, h
  if rotate == 90 or rotate == 270 then bw, bh = h, w end
  return result, bw, bh
end

-- ---------------------------------------------------------------------
-- Folders and the index file
-- ---------------------------------------------------------------------
local function md5_of(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local data = f:read("a")
  f:close()
  return md5.sumhexa(data):upper()
end

local function fmt(x)
  return string.format("%.5f", x)
end

local function scan_folder(folder)
  local attr = lfs.attributes(folder)
  if not attr or attr.mode ~= "directory" then
    say("no folder called '%s'", folder)
    return false
  end
  local files = {}
  for entry in lfs.dir(folder) do
    if entry:lower():match("%.pdf$") then files[#files + 1] = entry end
  end
  table.sort(files)

  local lines = {
    "% siproc placeholder index, written by siproc-tmp.lua " .. VERSION .. ".",
    "% Do not edit: run  texlua siproc-tmp.lua " .. folder .. "  again after changing a drawing.",
    "% \\siproctmpfile{file}{MD5}{number of placeholders, -1 = could not be read}",
    "% \\siproctmp{file}{n}{left}{right}{baseline}{top}{size in bp}  (fractions of the page)",
  }
  local with = 0
  for _, file in ipairs(files) do
    local path = folder .. "/" .. file
    local sum = md5_of(path) or ""
    local ok, res = pcall(scan, path)
    if not ok then
      say("%s: could not be read (%s)", path, tostring(res):gsub("^.-:%d+: ", ""))
      lines[#lines + 1] = string.format("\\siproctmpfile{%s}{%s}{-1}", file, sum)
    else
      lines[#lines + 1] = string.format("\\siproctmpfile{%s}{%s}{%d}", file, sum, #res)
      local names = {}
      for _, p in ipairs(res) do
        lines[#lines + 1] = string.format("\\siproctmp{%s}{%d}{%s}{%s}{%s}{%s}{%s}",
          file, p.n, fmt(p.x0), fmt(p.x1), fmt(p.yb), fmt(p.yt), fmt(p.size))
        names[#names + 1] = "TMP" .. p.n
      end
      if #res > 0 then
        with = with + 1
        say("%s: %s", path, table.concat(names, ", "))
      end
    end
  end
  local text = table.concat(lines, "\n") .. "\n"

  local index = folder .. "/" .. INDEX
  local old
  local f = io.open(index, "rb")
  if f then old = f:read("a"); f:close() end
  if old ~= text then
    f = io.open(index, "wb")
    if not f then say("cannot write %s", index); return false end
    f:write(text)
    f:close()
    say("wrote %s (%d PDF files, %d with placeholders)", index, #files, with)
  else
    say("%s is up to date (%d PDF files, %d with placeholders)", index, #files, with)
  end
  return true
end

-- ---------------------------------------------------------------------
-- Main
-- ---------------------------------------------------------------------
local targets, seen = {}, {}
for _, a in ipairs(arg) do
  if a == "-q" then
    quiet = true
  elseif a == "-h" or a == "--help" then
    print("usage: texlua siproc-tmp.lua [-q] [folder or file.pdf ...]   (default: images)")
    os.exit(0)
  else
    local folder = a:gsub("\\", "/"):gsub("/+$", "")
    if folder:lower():match("%.pdf$") then
      folder = folder:match("^(.*)/[^/]*$") or "."
    end
    if folder == "" then folder = "." end
    if not seen[folder] then seen[folder] = true; targets[#targets + 1] = folder end
  end
end
if #targets == 0 then targets[1] = "images" end

local ok = true
for _, folder in ipairs(targets) do
  ok = scan_folder(folder) and ok
end
os.exit(ok and 0 or 1)
