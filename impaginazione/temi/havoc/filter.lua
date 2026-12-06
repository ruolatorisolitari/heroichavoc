-- filter.lua del tema havoc (vale anche per havoc-gazetteer).
--
-- 1. Due colonne
--    Il bestiario va su due colonne, come in tutti i titoli pubblicati: il
--    capitolo "Creature" (# Creature), dal titolo (che resta a tutta
--    larghezza) fino al primo titolo di livello 1 o 2 che lo segue. Altri capitoli: `due_colonne: [Titolo, ...]`
--    nel blocco YAML del sorgente (sostituisce la lista). Per un pezzo
--    qualsiasi: ::: {.due-colonne} ... :::. Dentro le due colonne un salto
--    pagina diventa un salto di colonna (in Google Docs era così).
--
-- 2. Tabelle
--    scritte qui invece che dal writer Typst di pandoc, per avere la
--    composizione degli originali: larghe quanto la colonna di testo, con
--    le colonne in proporzione al contenuto, celle centrate in verticale e
--    allineate come nel sorgente (:---: centrato, il resto a sinistra).
--    Una tabella fino a table_keep_rows righe non si spezza tra due pagine
--    (gli originali le tengono intere). Lo stile (corpo, righe alterne,
--    spaziatura) sta in theme.typ e nelle opzioni table_*.

local GUTTER = '18pt'

local function is_typst()
  return FORMAT:match 'typst'
end

local function two_columns(content)
  local blocks = { pandoc.RawBlock('typst', '#columns(2, gutter: ' .. GUTTER .. ')[') }
  for _, b in ipairs(content) do
    if b.t == 'RawBlock' and b.format == 'typst' and b.text:match('^#pagebreak') then
      table.insert(blocks, pandoc.RawBlock('typst', '#colbreak(weak: true)'))
    else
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
  local out, buf, inside = {}, nil, false
  local function flush()
    if buf then
      for _, b in ipairs(two_columns(buf)) do table.insert(out, b) end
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
  local cols = {}
  for i = 1, ncols do
    local avg = count[i] > 0 and total[i] / count[i] or 1
    local w = math.max(weight[i], avg / 2, 2)
    table.insert(cols, string.format('%.2ffr', w))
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

-- Ordine: prima le tabelle e i blocchi ::: {.due-colonne}, poi i capitoli
-- su due colonne.
return {
  { Table = Table, Div = function(el) if is_typst() then return div_two_columns(el) end end },
  { Pandoc = function(doc) if is_typst() then return chapters_two_columns(doc) end end },
}
