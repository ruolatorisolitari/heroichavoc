-- filter.lua del tema havoc (vale anche per havoc-gazetteer).
--
-- 1. Due colonne
--    Il bestiario va su due colonne, come in tutti i titoli pubblicati: il
--    capitolo "Creature" (# Creature), dal titolo (che resta a tutta
--    larghezza) fino al primo titolo di livello 1 o 2 che lo segue. Altri capitoli: `due_colonne: [Titolo, ...]`
--    nel blocco YAML del sorgente (sostituisce la lista). Per un pezzo
--    qualsiasi: ::: {.due-colonne} ... :::. Dentro le due colonne un salto
--    pagina diventa un salto di colonna (in Google Docs era così).
--    Nei capitoli su due colonne vanno 2 voci per colonna, 4 per pagina
--    (`voci_per_colonna` nel blocco YAML per cambiarlo).
--
-- 2. Tabelle
--    scritte qui invece che dal writer Typst di pandoc, per avere la
--    composizione degli originali: larghe quanto la colonna di testo, con
--    le colonne in proporzione al contenuto, celle centrate in verticale e
--    allineate come nel sorgente (:---: centrato, il resto a sinistra).
--    Una tabella fino a table_keep_rows righe non si spezza tra due pagine
--    (gli originali le tengono intere). Lo stile (corpo, righe alterne,
--    spaziatura) sta in theme.typ e nelle opzioni table_*.
--    `colonne_larghe: true` nel blocco YAML: nessuna colonna più stretta
--    della sua parola più lunga (serve se una parola esce dalla cella).
--
-- 3. Illustrazioni
--    Un'immagine da sola in un paragrafo, con una classe di formato, è
--    composta come negli originali (Bjornfell 1.0) dalle funzioni ill-*
--    di theme.typ:
--      ![](../../impaginazione/arte/<id>/x.png){.banner}    scena a tutta colonna, 7:4
--      ![](../../impaginazione/arte/<id>/x.png){.vignetta}  tondo centrato tra i paragrafi
--      ![](../../impaginazione/arte/<id>/x.png){.tavola}    quadrato su una pagina sua, col numero
--      ![](../../impaginazione/arte/<id>/x.png){.mappa}     pagina intera al vivo, senza numero
--    Senza classe l'immagine resta com'è (adattata alla colonna).

local GUTTER = '18pt'
local colonne_larghe = false

local function is_typst()
  return FORMAT:match 'typst'
end

-- `per_col`: nei bestiari, quante voci (i titoli del livello più alto
-- dentro le colonne) stanno in una colonna; poi si va a capo colonna, così
-- ogni pagina ha 4 voci. Un salto esplicito nel sorgente ricomincia il conto.
local function two_columns(content, per_col)
  local blocks = { pandoc.RawBlock('typst', '#columns(2, gutter: ' .. GUTTER .. ')[') }
  local level
  if per_col then
    for _, b in ipairs(content) do
      if b.t == 'Header' and (not level or b.level < level) then level = b.level end
    end
  end
  local n = 0
  for _, b in ipairs(content) do
    if b.t == 'RawBlock' and b.format == 'typst' and b.text:match('^#pagebreak') then
      table.insert(blocks, pandoc.RawBlock('typst', '#colbreak(weak: true)'))
      n = 0
    else
      if level and b.t == 'Header' and b.level == level then
        if n > 0 and n % per_col == 0 then
          table.insert(blocks, pandoc.RawBlock('typst', '#colbreak(weak: true)'))
        end
        n = n + 1
      end
      table.insert(blocks, b)
    end
  end
  table.insert(blocks, pandoc.RawBlock('typst', ']'))
  return blocks
end

local function div_two_columns(el)
  if not el.classes:includes('due-colonne') then
    return nil
  end
  return two_columns(el.content)
end

local function chapters_two_columns(doc)
  local names = { ['Creature'] = true }
  if doc.meta.due_colonne then
    names = {}
    for _, v in ipairs(doc.meta.due_colonne) do
      names[pandoc.utils.stringify(v)] = true
    end
  end
  local per_col = 2
  if doc.meta.voci_per_colonna then
    per_col = tonumber(pandoc.utils.stringify(doc.meta.voci_per_colonna)) or 2
  end
  local out, buf, inside = {}, nil, false
  local function flush()
    if buf then
      for _, b in ipairs(two_columns(buf, per_col)) do table.insert(out, b) end
      buf = nil
    end
  end
  for _, b in ipairs(doc.blocks) do
    if b.t == 'Header' and b.level <= 2 and inside and not (b.level == 1 and names[pandoc.utils.stringify(b.content)]) then
      -- il salto pagina che chiude le colonne resta fuori
      local tail = {}
      while #buf > 0 and buf[#buf].t == 'RawBlock' and buf[#buf].text:match('^#pagebreak') do
        table.insert(tail, 1, table.remove(buf))
      end
      flush()
      for _, t in ipairs(tail) do table.insert(out, t) end
      inside = false
    end
    if b.t == 'Header' and b.level == 1 and names[pandoc.utils.stringify(b.content)] then
      -- il titolo del capitolo resta fuori, sopra le due colonne
      flush()
      table.insert(out, b)
      inside, buf = true, {}
    elseif inside then
      table.insert(buf, b)
    else
      table.insert(out, b)
    end
  end
  flush()
  doc.blocks = out
  return doc
end

-- Typst di un elenco di blocchi (il contenuto di una cella).
local function typst_of(blocks)
  local doc = pandoc.Pandoc(blocks)
  return pandoc.write(doc, 'typst'):gsub('%s+$', '')
end

local function longest_word(s)
  local m = 0
  for w in s:gmatch('%S+') do
    m = math.max(m, utf8.len(w) or #w)
  end
  return m
end

local ALIGN = {
  AlignCenter = 'center',
  AlignRight = 'right',
  AlignLeft = 'left',
  AlignDefault = 'left',
}

function Table(tbl)
  if not is_typst() then
    return nil
  end
  local ncols = #tbl.colspecs
  local rows = {}
  local function add_rows(list, header)
    for _, row in ipairs(list) do
      local cells = {}
      for _, cell in ipairs(row.cells) do
        table.insert(cells, cell)
      end
      table.insert(rows, { cells = cells, header = header })
    end
  end
  add_rows(tbl.head.rows, true)
  for _, body in ipairs(tbl.bodies) do
    add_rows(body.head, true)
    add_rows(body.body, false)
  end
  add_rows(tbl.foot.rows, false)

  -- peso di ogni colonna: la parola più lunga, o metà del testo medio
  local weight, total, count = {}, {}, {}
  for i = 1, ncols do weight[i], total[i], count[i] = 1, 0, 0 end
  for _, r in ipairs(rows) do
    for i, cell in ipairs(r.cells) do
      if i <= ncols and (cell.col_span or 1) == 1 then
        local s = pandoc.utils.stringify(cell.contents)
        weight[i] = math.max(weight[i], longest_word(s))
        total[i] = total[i] + (utf8.len(s) or #s)
        count[i] = count[i] + 1
      end
    end
  end
  local w, sum = {}, 0
  for i = 1, ncols do
    local avg = count[i] > 0 and total[i] / count[i] or 1
    w[i] = math.max(weight[i], avg / 2, 2)
    sum = sum + w[i]
  end
  -- Con `colonne_larghe`: se il testo lungo delle altre stringe una colonna sotto
  -- la sua parola più lunga (circa 6 pt a lettera in grassetto, più i margini
  -- della cella, su 339 pt), la parola esce sulla colonna accanto. Allargala.
  local cols = {}
  for i = 1, ncols do
    local min = (weight[i] * 6 + 9) / 339
    if colonne_larghe and ncols > 1 and min < 0.4 and w[i] / sum < min then
      w[i] = min * (sum - w[i]) / (1 - min)
    end
    table.insert(cols, string.format('%.2ffr', w[i]))
  end

  local aligns = {}
  for i, spec in ipairs(tbl.colspecs) do
    aligns[i] = (ALIGN[spec[1]] or 'left') .. ' + horizon'
  end

  -- Corpo e spaziatura dalle opzioni del tema (state "plain-options"):
  -- fino a table_narrow_max colonne 10 pt e righe ariose, oltre 9 pt e
  -- righe strette, da table_small_from colonne 8 pt.
  local out = { '#context {',
    '  let o = state("plain-options").get()',
    '  let n = ' .. ncols,
    '  let narrow = n <= o.at("table_narrow_max", default: 4)',
    '  let small = n >= o.at("table_small_from", default: 99)',
    '  set text(size: if small { o.at("table_small_size", default: 8pt) } else if narrow { o.at("font_size", default: 10pt) } else { o.at("table_size", default: 9pt) })',
    '  let keep = ' .. #rows .. ' <= o.at("table_keep_rows", default: 16)',
    '  block(breakable: not keep, table(',
    '  inset: (x: o.at("table_inset_x", default: 4.5pt), y: if narrow { o.at("table_inset_y", default: 5.2pt) } else { o.at("table_inset_y_wide", default: 2.3pt) }),',
    '  columns: (' .. table.concat(cols, ', ') .. ',),',
    '  align: (col, row) => (' .. table.concat(aligns, ', ') .. ',).at(col),' }
  local nhead = 0
  for _, r in ipairs(rows) do if r.header then nhead = nhead + 1 end end
  for ri, r in ipairs(rows) do
    local cells = {}
    for _, cell in ipairs(r.cells) do
      local body = '[' .. typst_of(cell.contents) .. ']'
      local cs, rs = cell.col_span or 1, cell.row_span or 1
      if cs > 1 or rs > 1 then
        body = string.format('table.cell(colspan: %d, rowspan: %d)%s', cs, rs, body)
      end
      table.insert(cells, body)
    end
    local line = '  ' .. table.concat(cells, ', ') .. ','
    if r.header and ri == 1 and nhead > 0 then
      line = '  table.header(' .. table.concat(cells, ', ') .. '),'
    end
    table.insert(out, line)
  end
  table.insert(out, '  ))')
  table.insert(out, '}')
  return pandoc.RawBlock('typst', table.concat(out, '\n'))
end

local FORMATS = { banner = true, vignetta = true, tavola = true, mappa = true }

local function lone_image(el)
  local img
  for _, x in ipairs(el.content) do
    if x.t == 'Image' and not img then
      img = x
    elseif x.t ~= 'Space' and x.t ~= 'SoftBreak' then
      return nil
    end
  end
  return img
end

local function illustration(img)
  if not img then return nil end
  for _, c in ipairs(img.classes) do
    if FORMATS[c] then
      local src = img.src:gsub('\\', '\\\\'):gsub('"', '\\"')
      return pandoc.RawBlock('typst', '#ill-' .. c .. '("' .. src .. '")')
    end
  end
  return nil
end

local function Para(el)
  if is_typst() then return illustration(lone_image(el)) end
end

local function Figure(el)
  if not is_typst() or #el.content ~= 1 then return nil end
  local b = el.content[1]
  if b.t == 'Plain' or b.t == 'Para' then return illustration(lone_image(b)) end
end

-- 4. Paragrafi interi
--    I paragrafi elencati in impaginazione/libri/<id>.interi (una chiave per
--    riga, scritta da strumenti/rifinisci.py) non si spezzano tra due pagine.
--    La chiave sono le prime 40 lettere e cifre ASCII del paragrafo, in
--    minuscolo.

local function key_of(text)
  return text:lower():gsub('[^0-9a-z]', ''):sub(1, 40)
end

local function keep_whole(doc)
  local src = PANDOC_STATE.input_files[1]
  if not src then return nil end
  local dir = pandoc.path.directory(src)
  local stem = pandoc.path.split_extension(pandoc.path.filename(src))
  local f = io.open(pandoc.path.join { dir, '..', '..', 'impaginazione', 'libri', stem .. '.interi' })
  if not f then return nil end
  local keys = {}
  for line in f:lines() do
    if line ~= '' then keys[line] = true end
  end
  f:close()
  local out = {}
  for _, b in ipairs(doc.blocks) do
    if b.t == 'Para' and keys[key_of(pandoc.utils.stringify(b))] then
      table.insert(out, pandoc.RawBlock('typst', '#par-intero['))
      table.insert(out, b)
      table.insert(out, pandoc.RawBlock('typst', ']'))
    else
      table.insert(out, b)
    end
  end
  doc.blocks = out
  return doc
end

-- Ordine: prima le illustrazioni, le tabelle e i blocchi ::: {.due-colonne}, poi i capitoli
-- su due colonne.
return {
  { Meta = function(m) colonne_larghe = m.colonne_larghe == true end },
  { Para = Para, Plain = Para, Figure = Figure },
  { Table = Table, Div = function(el) if is_typst() then return div_two_columns(el) end end },
  { Pandoc = function(doc) if is_typst() then return keep_whole(doc) end end },
  { Pandoc = function(doc) if is_typst() then return chapters_two_columns(doc) end end },
}
