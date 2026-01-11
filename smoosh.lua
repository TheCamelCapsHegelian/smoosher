-- smoosh.lua
-- Lua backend for smoosh.sty Step
A: inspect box lines

local node = node
local node_id = node.id
local glyph_id = node_id("glyph")
local hlist_id = node_id("hlist")
local vlist_id = node_id("vlist")
local glue_id = node_id("glue")

local M = {}

-- helper: traverse a node list and yield each node (iterator)
local function traverse(head)
  return node.traverse, head, nil
end

-- convert scaled points to TeX dimensions (as string)
local function sp_to_pt(sp)
  -- tex.sp is 65536 sp per pt? Actually sp units: 65536 sp = 1 pt (pdftex/xetex/luatex)
  -- But TeX uses sp as internal; to present a pt string we can use tex.sp or request TeX to format it.
  -- We'll return sp as integer; TeX side can convert with \dimexpr <number>sp\relax
  return tostring(sp)
end

-- Main inspector: given a TeX box number, count lines and widths
function M.inspect_box(boxnum)
  local b = tex.box[boxnum]
  if not b then
    texio.write_nl("fitlines: box " .. boxnum .. " not found")
    token.set_macro("fitlines@numlines", "0", true)
    token.set_macro("fitlines@maxwidthsp", "0", true)
    token.set_macro("fitlines@lastwidthsp", "0", true)
    return
  end

  local head = b.list
  if not head then
    texio.write_nl("fitlines: box " .. boxnum .. " empty")
    token.set_macro("fitlines@numlines", "0", true)
    token.set_macro("fitlines@maxwidthsp", "0", true)
    token.set_macro("fitlines@lastwidthsp", "0", true)
    return
  end

  -- iterate through children of the vbox; hlists correspond to lines
  local numlines = 0
  local maxwidth = 0
  local lastwidth = 0
  local widths = {}

  for n in traverse(head) do
    if n.id == hlist_id then
      numlines = numlines + 1
      local w = n.width or 0
      widths[numlines] = w
      if w > maxwidth then maxwidth = w end
      lastwidth = w
    elseif n.id == vlist_id then
      -- nested vbox: may need to traverse inside (rare for simple paragraphs)
      -- We won't recursively count; typically paragraph -> top-level hlist children
    end
  end

  -- store results in macros (sp units)
  token.set_macro("fitlines@numlines", tostring(numlines), true)
  token.set_macro("fitlines@maxwidthsp", tostring(maxwidth), true)
  token.set_macro("fitlines@lastwidthsp", tostring(lastwidth), true)

  -- store a comma separated list of widths for optional debug
  local liststr = ""
  for i=1,#widths do
    if i>1 then liststr = liststr .. "," end
    liststr = liststr .. tostring(widths[i])
  end
  token.set_macro("fitlines@widthslist", liststr, true)

  -- debug log
  texio.write_nl("fitlines.inspect_box: box="..boxnum.." lines="..numlines..
    " max="..maxwidth.." last="..lastwidth)
end

return M