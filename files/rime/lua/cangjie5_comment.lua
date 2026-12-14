local M = {}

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
  local in_body = false
  for line in file:lines() do
    if in_body then
      local text, code = line:match("^([^\t]+)\t([^\t]+)")
      if text and code and #text > 0 then
        -- keep first code for each char
        if not map[text] then
          map[text] = code:gsub("%s+", "")
        end
      end
    elseif line:match("^%.%.%.") then
      in_body = true
    end
  end
  file:close()
  return map
end

function M.init(env)
  local dir = rime_api.get_user_data_dir()
  env.code_map = load_dict(dir .. "/cangjie5_8105.dict.yaml")
  if not env.code_map then
    env.code_map = load_dict(dir .. "/cangjie5.dict.yaml")
  end
end

function M.func(input, env)
  local ctx = env.engine.context
  local has_z = ctx.input and string.find(ctx.input, "z") ~= nil
  local cmap = env.code_map or {}
  for cand in input:iter() do
    if has_z then
      local code = cmap[cand.text]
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
