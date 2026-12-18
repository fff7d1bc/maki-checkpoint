-- A compaction writes a handoff checkpoint for the next context, and every
-- later compaction updates the previous checkpoint instead of re-summarizing
-- it. Removing this package returns maki to its built-in compaction policy.

local P = require("prompts")

local function text_of(message)
  local parts = {}
  for _, block in ipairs(message.content) do
    if block.type == "text" then
      table.insert(parts, block.text)
    end
  end
  return table.concat(parts, "\n")
end

-- What maki sends with the layer's prompt: the host appends every line of
-- `req.instructions` the prompt does not contain, so they land last.
local function with_instructions(req, prompt)
  if not req.instructions then
    return prompt
  end
  return prompt .. "\n\nAdditional instructions:\n" .. req.instructions
end

-- The anchor only pays when the prompt alone leaves room for the summary. An
-- oversized checkpoint would fail every overflow retry, so it stays in the
-- transcript and the summarizer reads it as conversation instead.
local function fits(req, prompt)
  local estimate = req:estimate(req.system .. "\n\n" .. with_instructions(req, prompt))
  return estimate + (req.window - req.usable) <= req.usable
end

maki.api.set_slot("agent.compact", function(prev, req, ctx)
  req.system = req.system or P.system
  local owns = not req.prompt
  if owns then
    req.prompt = P.prompt
    if req.previous and not req.input then
      local anchored = {
        P.lead .. "\n" .. text_of(req.previous[#req.previous]),
        P.update,
        P.prompt,
      }
      local prompt = table.concat(anchored, "\n\n")
      if fits(req, prompt) then
        local msgs = req:messages()
        req.input = table.move(msgs, #req.previous + 1, #msgs, 1, {})
        req.prompt = prompt
      end
    end
  end
  local res = prev(req, ctx)
  if owns then
    res.messages = {
      { role = "user", display_text = "", content = { { type = "text", text = P.header } } },
      { role = "assistant", content = { { type = "text", text = res.summary } } },
    }
    res.resume = P.resume
  end
  return res
end)
