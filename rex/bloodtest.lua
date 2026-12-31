-- Rex Lua integration for bloodtest (works on Rex for Mac and Rex for iOS)
-- Load from ~/.config/rex/init.lua:
--   dofile(os.getenv("HOME") .. "/bloodtest/rex/bloodtest.lua")

local BIN = os.getenv("BLOODTEST_BIN") or (os.getenv("HOME") .. "/bloodtest/bloodtest")

local function exec_json(argv)
  local res, err = rex.exec(argv)
  if not res then return nil, err end
  if res.exit_code ~= 0 then
    return nil, (res.stderr ~= "" and res.stderr or ("exit " .. tostring(res.exit_code)))
  end
  local ok, decoded = pcall(rex.json.decode, res.stdout)
  if not ok then return nil, "invalid json from bloodtest" end
  return decoded, nil
end

local function current_scope(ctx)
  if not ctx or not ctx.block_id then return "" end
  local proc = rex.block.call({ block_id = ctx.block_id, method = "process" })
  if proc and proc.foreground and proc.foreground.cwd and proc.foreground.cwd ~= "" then
    local cwd = proc.foreground.cwd
    local leaf = cwd:match("([^/]+)/*$")
    return leaf or cwd
  end
  return ""
end

rex.action{
  name = "bloodtest_capture",
  title = "BloodTest: Capture Memory",
  description = "Save a scoped memory tagged with the current Rex pane",
  category = "BloodTest",
  keywords = "memory note remember save",
  run = function(ctx)
    local title, why = rex.ui.input{
      title = "Memory title",
      placeholder = "Short fact, decision, or quirk...",
    }
    if not title or title == "" then return end
    local body = rex.ui.input{
      title = "Details",
      placeholder = "Full context (optional, defaults to title)",
    }
    if not body or body == "" then body = title end
    local scope_key = current_scope(ctx)
    local _, err = exec_json({
      BIN, "put",
      "--title", title,
      "--body", body,
      "--scope", scope_key ~= "" and "repo" or "global",
      "--scope-key", scope_key,
      "--source", "rex_lua",
    })
    if err then error(err) end
  end,
}

rex.action{
  name = "bloodtest_recall",
  title = "BloodTest: Recall Memory / Method / Skill",
  description = "Search unified memories, methods, and skills and send the selection to the active pane",
  category = "BloodTest",
  keywords = "memory search skill method brief",
  run = function(ctx)
    local q = rex.ui.input{
      title = "Search BloodTest",
      placeholder = "FTS5 query (leave empty for recent brief)",
    }
    if q == nil then return end
    local scope_key = current_scope(ctx)
    local data, err = exec_json({
      BIN, "search", q,
      "--scope", scope_key,
      "--limit", "15",
      "--json",
    })
    if err or not data then error(err or "search failed") end

    local items = {}
    local by_id = {}
    for _, m in ipairs(data.memories or {}) do
      local id = "mem:" .. m.id
      items[#items + 1] = { id = id, title = m.title, subtitle = m.snippet, detail = "memory/" .. m.kind }
      by_id[id] = m.title .. ": " .. m.snippet
    end
    for _, m in ipairs(data.methods or {}) do
      local id = "mth:" .. m.slug
      items[#items + 1] = { id = id, title = m.slug, subtitle = m.summary, detail = string.format("method %d✓/%d✗", m.pass_count or 0, m.fail_count or 0) }
      by_id[id] = "Use method `" .. m.slug .. "` (" .. m.summary .. ")"
    end
    for _, sk in ipairs(data.skills or {}) do
      local id = "sk:" .. sk.name
      items[#items + 1] = { id = id, title = sk.name, subtitle = sk.description, detail = "skill" }
      by_id[id] = "Read skill://" .. sk.name .. " (" .. sk.path .. ")"
    end

    if #items == 0 then return end
    local picked = rex.ui.pick{ title = "Insert into active pane", items = items }
    if not picked or not ctx.block_id then return end
    local text = by_id[picked]
    if text then
      rex.block.call({ block_id = ctx.block_id, method = "send", args = { text = text } })
    end
  end,
}

rex.action{
  name = "bloodtest_skill_pick",
  title = "BloodTest: Pick Skill",
  description = "Fuzzy-pick any indexed SKILL.md and insert its reference into the focused agent pane",
  category = "BloodTest",
  keywords = "skill pick agent",
  run = function(ctx)
    local data, err = exec_json({ BIN, "search", "", "--kind", "skill", "--limit", "100", "--json" })
    if err or not data then error(err or "failed to list skills") end
    local items = {}
    for _, sk in ipairs(data.skills or {}) do
      items[#items + 1] = {
        id = sk.name,
        title = sk.name,
        subtitle = sk.description,
        detail = tostring(sk.size_bytes or 0) .. "B",
      }
    end
    if #items == 0 then return end
    local name = rex.ui.pick{ title = "Select skill", items = items }
    if name and ctx.block_id then
      rex.block.call({ block_id = ctx.block_id, method = "send", args = { text = "Use skill://" .. name .. " " } })
    end
  end,
}

rex.action{
  name = "bloodtest_frustrations",
  title = "BloodTest: Browse Frustrated Sessions",
  description = "Pick a frustrated past agent session and inspect its trace or send its ID to the focused pane",
  category = "BloodTest",
  keywords = "session trace frustration browser history",
  run = function(ctx)
    local rows, err = exec_json({ BIN, "sessions", "list", "--frustrated", "--sort", "frustration", "--limit", "40", "--json" })
    if err or not rows then error(err or "failed to list sessions") end
    local items = {}
    for _, s in ipairs(rows) do
      items[#items + 1] = {
        id = s.session_id,
        title = s.title,
        subtitle = (s.project or "") .. " · " .. (s.first_user_msg or ""),
        detail = string.format("%s %.0f%% · %de", s.severity or "", (s.max_frustration or 0) * 100, s.tool_errors or 0),
      }
    end
    if #items == 0 then return end
    local sid = rex.ui.pick{ title = "Frustrated past sessions", items = items }
    if sid and ctx.block_id then
      rex.block.call({ block_id = ctx.block_id, method = "send", args = { text = "Inspect past session " .. sid .. " with session_trace " } })
    end
  end,
}
