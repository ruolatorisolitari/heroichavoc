-- filter.lua del tema havoc.
--
--   ::: {.due-colonne}       il contenuto va su due colonne, come il
--   ...                      bestiario di Heroic Havoc 1.6; dentro il
--   :::                      blocco un salto pagina diventa un salto
--                            di colonna (in Google Docs era così).

local GUTTER = '18pt'

function Div(el)
  if not FORMAT:match 'typst' or not el.classes:includes('due-colonne') then
    return nil
  end
  local blocks = { pandoc.RawBlock('typst', '#columns(2, gutter: ' .. GUTTER .. ')[') }
  for _, b in ipairs(el.content) do
    if b.t == 'RawBlock' and b.format == 'typst' and b.text:match('^#pagebreak') then
      table.insert(blocks, pandoc.RawBlock('typst', '#colbreak(weak: true)'))
    else
      table.insert(blocks, b)
    end
  end
  table.insert(blocks, pandoc.RawBlock('typst', ']'))
  return blocks
end
