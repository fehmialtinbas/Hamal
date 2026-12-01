-- A small fake of the WoW client: bags, cursor, the Send Mail form and the mail server.
-- It models only what Hamal touches, closely enough to test the mailing flow offline.
local unpack = unpack or table.unpack

local Mock = {}

-- Widgets -----------------------------------------------------------------------

local Frame = {}
-- Methods only some widgets have, which Hamal checks for before calling: absent unless
-- a test adds them to a frame.
local ABSENT = { EnumerateValidItems = true, GetBagID = true }
local FrameMT = {
  __index = function(_, key)
    local method = Frame[key]
    if method then return method end
    if ABSENT[key] then return nil end
    -- Layout and styling methods we don't model (SetPoint, SetBackdrop...) are no-ops;
    -- plain fields (lowercase) stay nil.
    if type(key) == "string" and key:match("^%u") then
      return function() end
    end
    return nil
  end,
}

local function fireScript(frame, script, ...)
  local fn = frame.scripts[script]
  if fn then fn(frame, ...) end
  local hooks = frame.hooks[script]
  if hooks then
    for i = 1, #hooks do hooks[i](frame, ...) end
  end
end

Frame.FireScript = fireScript
function Frame:SetScript(script, fn) self.scripts[script] = fn end
function Frame:GetScript(script) return self.scripts[script] end
function Frame:HookScript(script, fn)
  self.hooks[script] = self.hooks[script] or {}
  table.insert(self.hooks[script], fn)
end
function Frame:RegisterEvent(event) self.events[event] = true end
function Frame:UnregisterEvent(event) self.events[event] = nil end
function Frame:Show()
  if not self.shown then
    self.shown = true
    fireScript(self, "OnShow")
  end
end
function Frame:Hide()
  if self.shown then
    self.shown = false
    fireScript(self, "OnHide")
  end
end
function Frame:SetShown(on)
  if on then self:Show() else self:Hide() end
end
function Frame:IsShown() return self.shown end
function Frame:HasFocus() return self.focus == true end
-- Anchors are recorded so tests can see where a frame was put.
function Frame:SetPoint(...)
  self.points = self.points or {}
  table.insert(self.points, { ... })
end
function Frame:ClearAllPoints() self.points = {} end
function Frame:GetPoint(i)
  local p = self.points and self.points[i or 1]
  if not p then return nil end
  local relativeTo = type(p[2]) == "table" and p[2] or nil
  if relativeTo then return p[1], p[2], p[3], p[4], p[5] end
  return p[1], self.parent, p[1], p[2], p[3]
end
function Frame:SetSize(width, height) self.width, self.height = width, height end
function Frame:GetWidth() return self.width end
function Frame:GetHeight() return self.height end
-- Alpha and scale multiply down the parent chain, as in the game.
function Frame:SetAlpha(alpha) self.alpha = alpha end
function Frame:SetScale(scale) self.scale = scale end
function Frame:GetEffectiveAlpha()
  local own = self.alpha or 1
  return self.parent and own * self.parent:GetEffectiveAlpha() or own
end
function Frame:GetEffectiveScale()
  local own = self.scale or 1
  return self.parent and own * self.parent:GetEffectiveScale() or own
end
function Frame:SetChecked(on) self.checked = not not on end
function Frame:GetChecked() return self.checked == true end
function Frame:GetName() return self.name end
function Frame:GetParent() return self.parent end
function Frame:SetParent(parent) self.parent = parent end
function Frame:SetID(id) self.id = id end
function Frame:GetID() return self.id or 0 end
function Frame:CreateTexture() return Mock.newFrame("Texture", nil, self) end
function Frame:IsVisible()
  if not self.shown then return false end
  if self.parent then return self.parent:IsVisible() end
  return true
end
function Frame:SetText(text)
  local old = self.text
  self.text = text or ""
  if self.objType == "EditBox" and old ~= self.text then
    fireScript(self, "OnTextChanged", false)
  end
end
function Frame:GetText() return self.text end
function Frame:SetEnabled(on) self.enabled = not not on end
function Frame:Enable() self.enabled = true end
function Frame:Disable() self.enabled = false end
function Frame:IsEnabled() return self.enabled end
function Frame:CreateFontString() return Mock.newFrame("FontString", nil, self) end
function Frame:Click(button)
  if not self.enabled then return end
  if self.objType == "CheckButton" then self.checked = not self.checked end
  fireScript(self, "OnClick", button or "LeftButton")
end

function Mock.newFrame(objType, name, parent)
  local frame = setmetatable({
    objType = objType, name = name, parent = parent, shown = true, text = "", enabled = true,
    scripts = {}, hooks = {}, events = {},
  }, FrameMT)
  table.insert(Mock.world.frames, frame)
  if name then _G[name] = frame end
  return frame
end

-- World -------------------------------------------------------------------------

local World = {}
World.__index = World

function Mock.new()
  local w = setmetatable({
    frames = {}, timers = {}, bags = {}, bagSize = {}, items = {}, mail = {}, sent = {}, printed = {},
    cursor = nil, money = 100000, hardware = false, requireHardware = false, pending = false,
    failNext = false, playerName = "Main Character", playerClass = "ROGUE", playerLevel = 22,
    playerFaction = "Horde", realmName = "PvP", gameRules = { [213] = true }, region = 3, realmID = 1,
  }, World)
  Mock.world = w
  for bag = 0, 4 do w.bagSize[bag] = 16 end
  return w
end

function World:installGlobals()
  local w = self

  _G.CreateFrame = function(objType, name, parent) return Mock.newFrame(objType, name, parent) end
  _G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) table.insert(w.printed, msg) end }
  _G.C_Timer = { After = function(_, fn) table.insert(w.timers, fn) end }
  -- Forever: characters have a first and a last name; UnitFullName returns both.
  _G.WOW_PROJECT_ID = 18
  _G.UnitName = function() return (w.playerName:match("^(%S+)")) end
  _G.UnitFullName = function() return w.playerName:match("^(%S+)%s*(.-)$") end
  _G.UnitClass = function() return "Rogue", w.playerClass end
  _G.UnitLevel = function() return w.playerLevel end
  _G.UnitFactionGroup = function() return w.playerFaction end
  -- One realm per ruleset, named after it (as AceDB profile keys show: "Name - PvP").
  _G.GetRealmName = function() return w.realmName end
  _G.GetCurrentRegion = function() return w.region end
  _G.GetRealmID = function() return w.realmID end
  _G.C_GameRules = { IsGameRuleActive = function(rule) return w.gameRules[rule] == true end }
  _G.BrotherBags = w.brotherBags
  _G.RAID_CLASS_COLORS = {}
  _G.ITEM_QUALITY_COLORS = {}
  _G.MenuUtil = {
    CreateContextMenu = function(owner, generator)
      local entries = {}
      local root = {}
      function root.CreateTitle(_, label) entries[#entries + 1] = { title = label } end
      function root.CreateDivider() end
      function root.CreateRadio(_, label, isSelected, setSelected, data)
        entries[#entries + 1] = { text = label, selected = isSelected(data), pick = function() setSelected(data) end }
      end
      generator(owner, root)
      w.menu = entries
    end,
  }
  _G.NUM_BAG_SLOTS = 4
  _G.ATTACHMENTS_MAX_SEND = 12
  _G.Enum = {
    BagIndex = { ReagentBag = 5 },
    -- A test can take the game-rule list away (w.noGameRules) to see Hamal stay safe.
    GameRule = not w.noGameRules and { HardcoreRuleset = 10, PvPRuleset = 213, RPRuleset = 214 } or nil,
    PlayerInteractionType = { MailInfo = 17 },
  }
  _G.unpack = unpack -- the game's Lua 5.1 has it as a global
  _G.C_AddOns = { GetAddOnMetadata = function() return "@project-version@" end }
  -- The game's error frame; only installed when a test asks for it.
  w.errors = {}
  _G.geterrorhandler = w.useErrorHandler and function()
    return function(err) table.insert(w.errors, err) end
  end or nil
  _G.SlashCmdList = {}
  _G.HamalDB = w.savedDB -- Hamal's saved data from earlier sessions, if a test gives some
  _G.GetMoney = function() return w.money end
  -- Forever's client has no coin icons; a test can ask for them.
  _G.GetCoinTextureString = w.coinIcons and function(copper) return "<" .. copper .. " coins>" end or nil
  _G.SetSendMailMoney = function() end
  _G.SetSendMailCOD = function() end
  _G.IsShiftKeyDown = function() return w.shift end
  _G.IsAltKeyDown = function() return w.alt end -- the Option key on a Mac
  _G.IsMacClient = function() return w.mac == true end
  _G.IsControlKeyDown = function() return w.ctrl end
  -- Only answers during a click (World:AltClickBagItem).
  _G.GetMouseButtonClicked = function() return w.mouseButton end
  -- The game routes every modified click on an item through this; nothing in the
  -- default UI takes a plain Alt-click on a bag item.
  _G.HandleModifiedItemClick = function() return false end
  _G.UISpecialFrames = {}
  _G.YES, _G.NO = "Yes", "No"
  _G.StaticPopupDialogs = {}
  _G.StaticPopup_Show = function(which, _, _, data)
    w.popup = { which = which, data = data }
  end
  _G.GetCursorInfo = function()
    if w.cursor then return "item", w.cursor.itemID end
  end

  w.calls = { info = 0, request = 0, questLog = 0 }

  -- The quest log (World:TakeQuest): headers and quests in log order. Objective texts
  -- read "0/10 Linen Cloth" as on newer clients. A test can take it away (w.noQuestLog).
  w.questLog = w.questLog or {}
  _G.C_QuestLog = not w.noQuestLog and {
    GetNumQuestLogEntries = function()
      w.calls.questLog = w.calls.questLog + 1
      local quests = 0
      for _, q in ipairs(w.questLog) do
        if not q.header then quests = quests + 1 end
      end
      return #w.questLog, quests
    end,
    GetInfo = function(index)
      local q = w.questLog[index]
      if not q then return nil end
      if q.header then return { title = q.header, isHeader = true } end
      return { title = q.title, questID = q.questID, isHeader = false, isHidden = q.hidden == true }
    end,
    GetQuestObjectives = function(questID)
      for _, q in ipairs(w.questLog) do
        if q.questID == questID then
          local list = {}
          for i, o in ipairs(q.objectives) do
            local have = o.type == "item" and math.min(w:CountInBags(o.itemID), o.numRequired) or 0
            list[i] = {
              type = o.type, numRequired = o.numRequired, numFulfilled = have, finished = have >= o.numRequired,
              text = o.text or ("%d/%d %s"):format(have, o.numRequired, w.items[o.itemID].name),
            }
          end
          return list
        end
      end
      return {}
    end,
  } or nil
  _G.C_Item = {
    -- Items the test defined count as cached; anything else would need the server.
    IsItemDataCachedByID = function(id) return w.items[id] ~= nil end,
    GetItemMaxStackSizeByID = function(id)
      local d = w.items[id]
      return d and d.stack
    end,
    RequestLoadItemDataByID = function() w.calls.request = w.calls.request + 1 end,
    -- The game's names of item classes and subclasses (only the ones the tests use).
    GetItemClassInfo = function(classID)
      return ({ [0] = "Consumable", [2] = "Weapon", [4] = "Armor", [7] = "Trade Goods",
        [12] = "Quest", [15] = "Miscellaneous" })[classID]
    end,
    GetItemSubClassInfo = function(classID, subclassID)
      local names = {
        [0] = { [1] = "Potion" },
        [7] = { [0] = "Trade Goods", [5] = "Cloth", [6] = "Leather", [7] = "Metal & Stone", [9] = "Herb" },
      }
      return names[classID] and names[classID][subclassID]
    end,
    GetItemInfoInstant = function(id)
      local d = w.items[id]
      if not d then return nil end
      return id, nil, nil, nil, 100000 + id, d.classID, d.subclassID
    end,
    -- name, link, quality, level, minLevel, type, subType, stackCount, equipLoc, texture,
    -- sellPrice, classID, subclassID, bindType, expansionID, setID, isCraftingReagent
    GetItemInfo = function(id)
      local d = w.items[id]
      if not d then return nil end
      return d.name, "[" .. d.name .. "]", d.quality, 1, 1, nil, nil, d.stack, "", 100000 + id,
        0, d.classID, d.subclassID, 0, 0, nil, d.reagent == true
    end,
  }

  _G.C_Container = {
    GetContainerNumSlots = function(bag) return w.bagSize[bag] or 0 end,
    GetContainerItemInfo = function(bag, slot)
      w.calls.info = w.calls.info + 1
      local it = w.bags[bag] and w.bags[bag][slot]
      if not it then return nil end
      local d = w.items[it.itemID]
      return {
        itemID = it.itemID, stackCount = it.count, isLocked = it.locked, isBound = it.bound,
        quality = d.quality, hyperlink = "[" .. d.name .. "]", itemName = d.name, iconFileID = 100000 + it.itemID,
      }
    end,
    -- Picking up: the item stays in its bag slot, locked, while it is on the cursor.
    -- With an item on the cursor, clicking another stack of the same item merges them
    -- (up to the stack size; the rest stays where it was). Both slots stay locked until
    -- the "server" confirms the move a moment later.
    PickupContainerItem = function(bag, slot)
      local it = w.bags[bag] and w.bags[bag][slot]
      local held = w.cursor
      if held then
        if it == held then
          held.locked = false
          w.cursor = nil
          return
        end
        if not it or it.itemID ~= held.itemID or it.locked then return end
        local room = w.items[it.itemID].stack - it.count
        local moved = math.min(room, held.count)
        if moved <= 0 then return end
        it.count = it.count + moved
        held.count = held.count - moved
        if held.count == 0 then w.bags[held.bag][held.slot] = nil end
        w.cursor = nil
        it.locked, held.locked = true, held.count > 0
        w.moves = (w.moves or 0) + 1
        if not w.stuckLocks then
          table.insert(w.timers, function()
            it.locked, held.locked = false, false
            w:Fire("BAG_UPDATE_DELAYED")
          end)
        end
        return
      end
      if not it or it.locked then return end
      it.locked = true
      w.cursor = it
    end,
  }

  _G.CursorHasItem = function() return w.cursor ~= nil end
  _G.ClearCursor = function()
    if w.cursor then
      w.cursor.locked = false
      w.cursor = nil
    end
  end

  _G.GetSendMailItem = function(i)
    local it = w.mail[i]
    if not it then return nil end
    local d = w.items[it.itemID]
    return d.name, it.itemID, 0, it.count, d.quality
  end
  -- 30 copper per attached stack, plus an optional per-mail fee a test can set.
  _G.GetSendMailPrice = function()
    local n = 0
    for i = 1, 12 do
      if w.mail[i] then n = n + 1 end
    end
    if n == 0 then return 30 end
    return (w.postageBase or 0) + n * 30
  end
  _G.ClickSendMailItemButton = function(i, clear)
    if clear then
      local it = w.mail[i]
      if it then
        it.locked = false
        w.mail[i] = nil
      end
      return
    end
    local it = w.cursor
    if not it or w.mail[i] or it.noMail then return end
    w.mail[i] = it
    w.cursor = nil
  end

  _G.SendMail = function(to, subject)
    assert(type(subject) == "string" and subject ~= "", "SendMail needs a subject")
    if w.requireHardware and not w.hardware then
      w:Fire("ADDON_ACTION_BLOCKED", "Hamal", "SendMail()")
      return
    end
    if w.pending then return end -- the client ignores sends until the last one is answered
    w.pending = true
    if w.failNext then
      w.failNext = false
      table.insert(w.timers, function()
        w.pending = false
        w:Fire("MAIL_FAILED")
      end)
      return
    end
    local items = {}
    for i = 1, 12 do
      local it = w.mail[i]
      if it then
        items[#items + 1] = it
        w.bags[it.bag][it.slot] = nil
      end
    end
    w.mail = {}
    w.money = w.money - (w.postageBase or 0) - 30 * #items
    table.insert(w.sent, { to = to, subject = subject, items = items })
    table.insert(w.timers, function()
      w.pending = false
      _G.SendMailNameEditBox:SetText("") -- the default UI clears the form after a send
      w:Fire("MAIL_SEND_SUCCESS")
    end)
  end

  _G.hooksecurefunc = function(tbl, name, fn)
    if type(tbl) == "string" then
      tbl, name, fn = _G, tbl, name
    end
    local original = tbl[name]
    tbl[name] = function(...)
      local results = { original(...) }
      fn(...)
      return unpack(results)
    end
  end

  -- No bag windows until a test shows some (World:ShowCombinedBags, World:ShowBagWindow).
  _G.ContainerFrameCombinedBags = nil
  for i = 1, 13 do _G["ContainerFrame" .. i] = nil end
  _G.UIParent = Mock.newFrame("Frame", "UIParent")
  _G.GameTooltip = Mock.newFrame("GameTooltip", "GameTooltip", _G.UIParent)
  _G.GameTooltip.lines = {}
  rawset(_G.GameTooltip, "AddLine", function(self, text) table.insert(self.lines, text) end)
  rawset(_G.GameTooltip, "ClearLines", function(self) self.lines = {} end)
  rawset(_G.GameTooltip, "SetOwner", function(self, owner)
    self.owner = owner
    self.lines = {}
  end)
  rawset(_G.GameTooltip, "GetOwner", function(self) return self.owner end)
  -- Like the game: filling the tooltip with an item starts it over.
  rawset(_G.GameTooltip, "SetBagItem", function(self) self.lines = {} end)
  -- A 140 x 140 minimap centred at (1800, 900), and the cursor a test can move.
  _G.Minimap = Mock.newFrame("Frame", "Minimap", _G.UIParent)
  _G.Minimap:SetSize(140, 140)
  rawset(_G.Minimap, "GetCenter", function() return 1800, 900 end)
  _G.GetCursorPosition = function() return w.cursorX or 0, w.cursorY or 0 end
  _G.GetMinimapShape = w.minimapShape and function() return w.minimapShape end or nil
  _G.MailFrame = Mock.newFrame("Frame", "MailFrame")
  _G.SendMailFrame = Mock.newFrame("Frame", "SendMailFrame", _G.MailFrame)
  _G.SendMailNameEditBox = Mock.newFrame("EditBox", "SendMailNameEditBox", _G.SendMailFrame)
  _G.MailFrameTab2 = Mock.newFrame("Button", "MailFrameTab2", _G.MailFrame)
  _G.MailFrame.shown = false -- closed until OpenMailbox()
end

function World:DefineItem(id, name, classID, subclassID, quality, stack)
  self.items[id] = { name = name, classID = classID, subclassID = subclassID, quality = quality or 1, stack = stack or 20 }
end

-- How many separate stacks of an item, and their sizes, sorted.
function World:StackSizes(itemID)
  local sizes = {}
  for _, slots in pairs(self.bags) do
    for _, it in pairs(slots) do
      if it.itemID == itemID then sizes[#sizes + 1] = it.count end
    end
  end
  table.sort(sizes)
  return table.concat(sizes, ",")
end

function World:Put(bag, slot, itemID, count, opts)
  self.bags[bag] = self.bags[bag] or {}
  self.bags[bag][slot] = {
    itemID = itemID, count = count or 1, bag = bag, slot = slot,
    bound = opts and opts.bound, noMail = opts and opts.noMail,
  }
end

-- Put `stacks` stacks of an item into the first free bag slots.
function World:Fill(itemID, stacks, count, opts)
  for _ = 1, stacks do
    local placed = false
    for bag = 0, 4 do
      for slot = 1, self.bagSize[bag] do
        if not (self.bags[bag] and self.bags[bag][slot]) then
          self:Put(bag, slot, itemID, count, opts)
          placed = true
          break
        end
      end
      if placed then break end
    end
    assert(placed, "bags are full")
  end
end

function World:StacksInBags(itemID)
  local n = 0
  for _, slots in pairs(self.bags) do
    for _, it in pairs(slots) do
      if it.itemID == itemID then n = n + 1 end
    end
  end
  return n
end

function World:LockedInBags()
  local n = 0
  for _, slots in pairs(self.bags) do
    for _, it in pairs(slots) do
      if it.locked then n = n + 1 end
    end
  end
  return n
end

function World:CountInBags(itemID)
  local n = 0
  for _, bag in pairs(self.bags) do
    for _, it in pairs(bag) do
      if it.itemID == itemID then n = n + it.count end
    end
  end
  return n
end

-- Accept a quest. objectives: { { type = "item", itemID = 2589, numRequired = 10 } ... }
-- (or a `text` of its own). opts: { header = "Elwynn Forest", hidden = true }.
function World:TakeQuest(questID, objectives, opts)
  opts = opts or {}
  if opts.header then table.insert(self.questLog, { header = opts.header }) end
  table.insert(self.questLog, {
    questID = questID, title = "Quest " .. questID, objectives = objectives, hidden = opts.hidden,
  })
  self:Fire("QUEST_LOG_UPDATE")
end

-- Turn a quest in or drop it.
function World:DropQuest(questID)
  for i, q in ipairs(self.questLog) do
    if q.questID == questID then
      table.remove(self.questLog, i)
      break
    end
  end
  self:Fire("QUEST_LOG_UPDATE")
end

function World:Fire(event, ...)
  for _, frame in ipairs(self.frames) do
    if frame.events[event] then
      local fn = frame.scripts.OnEvent
      if fn then fn(frame, event, ...) end
    end
  end
end

-- Run every pending C_Timer callback (and any they schedule), in order.
function World:Flush()
  local guard = 0
  while #self.timers > 0 do
    guard = guard + 1
    assert(guard < 1000, "timers keep scheduling timers")
    local fn = table.remove(self.timers, 1)
    fn()
  end
end

-- Hover an item in the bags (the game's or a bag addon's: both show it with
-- GameTooltip:SetBagItem) and get the lines added to its tooltip.
function World:HoverBagItem(bag, slot)
  local tooltip = _G.GameTooltip
  self.slotOwners = self.slotOwners or {}
  local key = bag * 1000 + slot
  self.slotOwners[key] = self.slotOwners[key] or Mock.newFrame("Button", nil, _G.UIParent)
  tooltip:SetOwner(self.slotOwners[key])
  tooltip:SetBagItem(bag, slot)
  tooltip:Show()
  return table.concat(tooltip.lines, "\n")
end

local function itemLink(it)
  return it and ("|cffffffff|Hitem:%d::::::::|h[item]|h|r"):format(it.itemID) or nil
end

-- Alt-click on a bag item, with the mouse over it (so its tooltip is up): the game hands
-- the click to HandleModifiedItemClick. Returns the tooltip lines afterwards.
function World:AltClickBagItem(bag, slot, mouseButton)
  self:HoverBagItem(bag, slot)
  self.alt, self.mouseButton = true, mouseButton or "LeftButton"
  _G.HandleModifiedItemClick(itemLink(self.bags[bag] and self.bags[bag][slot]))
  self.alt, self.mouseButton = false, nil
  return table.concat(_G.GameTooltip.lines, "\n")
end

-- Alt-click on a chat link of an item: no bag slot under the mouse.
function World:AltClickLink(itemID)
  _G.GameTooltip:Hide()
  self.alt, self.mouseButton = true, "LeftButton"
  _G.HandleModifiedItemClick(itemLink({ itemID = itemID }))
  self.alt, self.mouseButton = false, nil
end

local function bagButton(name, parent, bag, slot)
  local button = Mock.newFrame("Button", name, parent)
  button:SetID(slot)
  if bag then rawset(button, "GetBagID", function() return bag end) end
  return button
end

-- The combined backpack of newer clients: one window, buttons that know their bag.
function World:ShowCombinedBags(shown)
  local frame = Mock.newFrame("Frame", "ContainerFrameCombinedBags", _G.UIParent)
  frame.shown = false
  local buttons = {}
  for bag = 0, 4 do
    for slot = 1, self.bagSize[bag] do
      buttons[#buttons + 1] = bagButton(nil, frame, bag, slot)
    end
  end
  rawset(frame, "EnumerateValidItems", function() return ipairs(buttons) end)
  frame.buttons = buttons
  if shown ~= false then frame:Show() end
  return frame
end

-- One window per bag (older clients): ContainerFrame1Item1..., the bag is the window's ID.
function World:ShowBagWindow(index, bag)
  local name = "ContainerFrame" .. index
  local frame = Mock.newFrame("Frame", name, _G.UIParent)
  frame:SetID(bag)
  frame.size = self.bagSize[bag]
  frame.buttons = {}
  for slot = 1, frame.size do
    -- The game numbers them from the bottom: Item1 is the last slot.
    frame.buttons[slot] = bagButton(name .. "Item" .. (frame.size - slot + 1), frame, nil, slot)
  end
  return frame
end

function World:OpenMailbox()
  _G.MailFrame:Show()
  _G.SendMailFrame.shown = true
  self:Fire("MAIL_SHOW")
end

function World:CloseMailbox()
  _G.MailFrame:Hide()
end

-- What a mailbox addon such as DaylightUI does: keeps the game's mail window open but
-- see-through and tiny in a corner, and shows a window of its own instead.
function World:ParkMailWindow()
  _G.MailFrame:SetAlpha(0)
  _G.MailFrame:SetScale(0.001)
end

-- The player typing into the "To:" box.
function World:Type(text)
  local box = _G.SendMailNameEditBox
  box.text = text
  box:FireScript("OnTextChanged", true)
end

-- A real mouse click: hardware-event-only APIs are allowed during it.
function World:Click(button)
  self.hardware = true
  button:Click()
  self.hardware = false
end

function World:RightClick(button)
  self.hardware = true
  button:Click("RightButton")
  self.hardware = false
end

function World:ShiftClick(button)
  self.shift = true
  self:Click(button)
  self.shift = false
end

-- The player confirms the last StaticPopup.
function World:AcceptPopup()
  local popup = assert(self.popup, "no popup is open")
  self.popup = nil
  _G.StaticPopupDialogs[popup.which].OnAccept(nil, popup.data)
end

-- The player types into an edit box and presses Enter.
function World:Enter(box, value)
  box.text = value
  box:FireScript("OnEnterPressed")
end

-- The player picks up a bag item and drops it on `target`.
function World:DragItem(bag, slot, target)
  _G.C_Container.PickupContainerItem(bag, slot)
  target:FireScript("OnReceiveDrag")
end

function World:Printed(pattern)
  for _, msg in ipairs(self.printed) do
    if msg:find(pattern) then return true end
  end
  return false
end

-- The player picks the menu entry whose text contains `label`.
function World:PickMenu(label)
  for _, entry in ipairs(self.menu or {}) do
    if entry.pick and entry.text:find(label, 1, true) then
      self.menu = nil
      entry.pick()
      return
    end
  end
  error("no menu entry " .. label)
end

-- Loads the addon files in TOC order, like the client does, then logs in.
function Mock.loadAddon(world)
  world:installGlobals()
  local ns = {}
  for line in io.lines("Hamal.toc") do
    line = line:gsub("\r", "")
    if line ~= "" and not line:match("^#") then
      local chunk = assert(loadfile(line))
      chunk("Hamal", ns)
    end
  end
  world:Fire("ADDON_LOADED", "Hamal")
  world:Fire("PLAYER_LOGIN")
  return ns
end

return Mock
