local M = {}

local PAGE_SIZE = 5
local COMMON_LIMIT = 5000

local radical_map = {
  a="日", b="月", c="金", d="木", e="水", f="火", g="土", h="竹",
  i="戈", j="十", k="大", l="中", m="一", n="弓", o="人", p="心",
  q="手", r="口", s="尸", t="廿", u="山", v="女", w="田", x="難",
  y="卜", z="符", ["~"]="～"
}

local function code_to_radicals(code)
  if not code or code == "" then return "" end
  local out = {}
  for i = 1, #code do
    local ch = string.sub(code, i, i)
    out[#out+1] = radical_map[ch] or ch
  end
  return table.concat(out)
end

local function load_dict(path)
  local file = io.open(path, "r")
  if not file then return nil end
  local map = {}
  local order = {}
  local in_body = false
  for line in file:lines() do
    if in_body then
      local text, code, weight = line:match("^([^\t]+)\t([^\t]+)\t([^\t]+)")
      if not text then
        text, code = line:match("^([^\t]+)\t([^\t]+)")
      end
      if text and code and #text > 0 then
        local c = code:gsub("%s+", "")
        local w = tonumber(weight) or 0
        if not map[text] then
          map[text] = { {code=c, weight=w} }
          order[#order+1] = text
        else
          table.insert(map[text], {code=c, weight=w})
        end
      end
    elseif line:match("^%.%.%.") then
      in_body = true
    end
  end
  file:close()
  return map, order
end

local function build_common_set(map, order, limit)
  if not map or not order then return {} end
  local list = {}
  for i = 1, #order do
    local text = order[i]
    local entries = map[text]
    if entries and #entries > 0 then
      list[#list+1] = { text = text, weight = entries[1].weight or 0, idx = i }
    end
  end
  table.sort(list, function(a, b)
    if a.weight ~= b.weight then return a.weight > b.weight end
    return a.idx < b.idx
  end)
  local set = {}
  local n = math.min(limit, #list)
  for i = 1, n do
    set[list[i].text] = true
  end
  return set
end

local function has_exact_code(entries, input)
  if not entries or not input or input == "" then return false end
  for _, e in ipairs(entries) do
    if e.code == input then return true end
  end
  return false
end

-- check if input matches code as prefix; 'z' in input matches 1+ chars in code
local function match_prefix(input, code, ii, ci)
  ii = ii or 1
  ci = ci or 1
  if ii > #input then return true end -- input exhausted (prefix match)
  if ci > #code then return false end
  local ic = string.sub(input, ii, ii)
  if ic == "z" then
    for k = ci, #code do
      if match_prefix(input, code, ii + 1, k + 1) then return true end
    end
    return false
  else
    local cc = string.sub(code, ci, ci)
    if ic ~= cc then return false end
    return match_prefix(input, code, ii + 1, ci + 1)
  end
end

local function score_match(input, code)
  if not code or not input or input == "" then return -1 end
  if code == input then return 10000 end
  if not match_prefix(input, code, 1, 1) then return -1 end
  local literals = 0
  local zcount = 0
  for i = 1, #input do
    local ic = string.sub(input, i, i)
    if ic == "z" then zcount = zcount + 1 else literals = literals + 1 end
  end
  local gap = math.abs(#code - #input)
  return literals * 100 - gap * 10 - zcount
end

local function pick_code(entries, input)
  if not entries or #entries == 0 then return nil end
  if #entries == 1 or not input or input == "" then return entries[1] end
  local best = entries[1]
  local best_score = -999999
  for _, e in ipairs(entries) do
    local s = score_match(input, e.code)
    if s > best_score or (s == best_score and e.weight > best.weight) then
      best_score = s
      best = e
    end
  end
  if best_score < 0 then return entries[1] end
  return best
end

local function get_weight(entries)
  if not entries or #entries == 0 then return 0 end
  -- first entry is the default (dict is weight-sorted)
  return entries[1].weight or 0
end

function M.init(env)
  local dir = rime_api.get_user_data_dir()
  local map, order = load_dict(dir .. "/cangjie5_8105.dict.yaml")
  if not map then
    map, order = load_dict(dir .. "/cangjie5.dict.yaml")
  end
  env.code_map = map or {}
  env.common_set = build_common_set(env.code_map, order or {}, COMMON_LIMIT)
  local char_order = {}
  for i = 1, #(order or {}) do
    char_order[order[i]] = i
  end
  env.char_order = char_order
end

function M.func(input, env)
  local ctx = env.engine.context
  local has_z = ctx.input and string.find(ctx.input, "z") ~= nil
  local cmap = env.code_map or {}
  local inp = ctx.input or ""

  -- collect and sort by weight (stable) so candidates are always frequency-ordered
  local items = {}
  local i = 0
  for cand in input:iter() do
    i = i + 1
    local entries = cmap[cand.text]
    local w = get_weight(entries)
    if w == 0 and cand.quality then w = cand.quality end
    local e = nil
    if has_z then
      e = pick_code(entries, inp)
    end
    items[#items+1] = {cand = cand, w = w, idx = i, entry = e}
  end

  local char_order = env.char_order or {}
  table.sort(items, function(a, b)
    if a.w ~= b.w then return a.w > b.w end
    local oa = char_order[a.cand.text] or math.huge
    local ob = char_order[b.cand.text] or math.huge
    if oa ~= ob then return oa < ob end
    return a.idx < b.idx
  end)

  -- For complete codes without 'z': keep common exact-match chars that are
  -- already on page 1 where they are, and append the missing ones (weight
  -- order) to the end of page 1, evicting the tail of the original page 1.
  if not has_z and inp ~= "" then
    local common = env.common_set or {}
    local page_n = math.min(PAGE_SIZE, #items)
    local page_set = {}
    for j = 1, page_n do
      page_set[items[j].cand.text] = true
    end
    local promoted = {}
    for _, it in ipairs(items) do
      local text = it.cand.text
      if common[text] and not page_set[text] and has_exact_code(cmap[text], inp) then
        promoted[#promoted+1] = it
      end
    end
    if #promoted > 0 then
      local keep_count = math.max(0, PAGE_SIZE - #promoted)
      if keep_count > #items then keep_count = #items end
      local promoted_set = {}
      for _, it in ipairs(promoted) do
        promoted_set[it] = true
      end
      local ordered = {}
      for j = 1, keep_count do
        ordered[#ordered+1] = items[j]
      end
      for _, it in ipairs(promoted) do
        ordered[#ordered+1] = it
      end
      for j = keep_count + 1, #items do
        if not promoted_set[items[j]] then
          ordered[#ordered+1] = items[j]
        end
      end
      items = ordered
    end
  end

  for _, it in ipairs(items) do
    local cand = it.cand
    if has_z then
      local code = it.entry and it.entry.code or nil
      local hint = cand.comment or ""
      if code then
        local full = code_to_radicals(code)
        local comment = full
        if hint ~= "" and hint ~= full then
          comment = hint .. " 〔" .. full .. "〕"
        end
        local nc = Candidate(cand.type, cand.start, cand._end, cand.text, comment)
        nc.quality = cand.quality
        nc.preedit = cand.preedit
        yield(nc)
      else
        yield(cand)
      end
    else
      yield(cand)
    end
  end
end

return M
