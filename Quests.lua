local _, ns = ...

-- What your open quests ask you to bring ("0/10 Linen Cloth"): that many stay in the
-- bags, in whole stacks like a keep amount (Rules.HoldAmount), so a turn-in never goes
-- to a bank alt. Once the quest is turned in or dropped, the item goes as before.
-- Options can switch this off.
--
-- The quest log names an item, not its ID, so a bag item counts when its name is the
-- one in the objective. The log is read only when something asks and it changed since
-- the last read: QUEST_LOG_UPDATE just marks it stale.
local Quests = {}
ns.Quests = Quests

local needs = nil        -- [item name] = how many the open quests ask for; nil: read again
local logReadable = true -- false on a client without the quest log functions Hamal uses

-- Values the client hides from addons (some clients do in combat) are left alone.
local function hidden(value)
  return issecretvalue ~= nil and issecretvalue(value) == true
end

-- "3/10 Linen Cloth" or "Linen Cloth: 3/10" -> "Linen Cloth".
function Quests.ObjectiveItem(text)
  if type(text) ~= "string" then return nil end
  local name = text:gsub("%d+%s*/%s*%d+", ""):gsub("^[%s:]+", ""):gsub("[%s:]+$", "")
  if name == "" then return nil end
  return name
end

local function readLog()
  local out = {}
  local log = C_QuestLog
  if not (log and log.GetNumQuestLogEntries and log.GetInfo and log.GetQuestObjectives) then
    return out, false
  end
  for index = 1, (log.GetNumQuestLogEntries()) or 0 do
    local info = log.GetInfo(index)
    if info and not info.isHeader and not info.isHidden and info.questID then
      for _, objective in ipairs(log.GetQuestObjectives(info.questID) or {}) do
        local text, wanted = objective.text, objective.numRequired
        if objective.type == "item" and not hidden(text) and not hidden(wanted) then
          local name = Quests.ObjectiveItem(text)
          wanted = tonumber(wanted)
          if name and wanted and wanted > 0 then out[name] = (out[name] or 0) + wanted end
        end
      end
    end
  end
  return out, true
end

local function current()
  if not needs then needs, logReadable = readLog() end
  return needs
end

local function itemName(itemID)
  if C_Item and C_Item.GetItemNameByID then return C_Item.GetItemNameByID(itemID) end
  local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  return getInfo and (getInfo(itemID)) or nil
end

-- How many of this item your open quests ask for, or nil. Two quests that want the same
-- item add up: each turn-in takes its own.
function Quests.Need(itemID)
  local list = current()
  if next(list) == nil then return nil end
  local name = itemName(itemID)
  return name and list[name] or nil
end

-- For /hamal status: "Linen Cloth 10, Wool Cloth 60", "nothing" or why it can't tell.
function Quests.Describe()
  local list = current()
  if not logReadable then return "can't read the quest log on this client" end
  local names = {}
  for name in pairs(list) do names[#names + 1] = name end
  if #names == 0 then return "nothing" end
  table.sort(names)
  for i, name in ipairs(names) do names[i] = ("%s %d"):format(name, list[name]) end
  return table.concat(names, ", ")
end

-- A quest taken, turned in or dropped. Fires often (every looted item a quest counts), so
-- it only marks the log stale; at the mailbox the panel and bags refresh once, next frame.
ns.On("QUEST_LOG_UPDATE", function()
  needs = nil
  ns.UI.RequestRefresh()
end)
