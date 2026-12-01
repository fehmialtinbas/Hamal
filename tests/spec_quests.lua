local T = require("harness")
local F = require("fixtures")

-- What open quests ask for ("0/10 Linen Cloth") stays in the bags until the quest is
-- turned in or dropped.

local function sentCounts(w)
  local counts = {}
  for i, mail in ipairs(w.sent) do counts[i] = #mail.items end
  return table.concat(counts, ",")
end

local function sendAll(w, ns)
  w:OpenMailbox()
  w:Click(ns.UI.sendAllButton)
  w:Flush()
end

local function linenQuest(questID, amount)
  return questID, { { type = "item", itemID = F.LINEN, numRequired = amount } }
end

local function itemRow(ui, itemID)
  for _, row in ipairs(ui.itemRows) do
    if row:IsShown() and row.entry and row.entry.itemID == itemID then return row end
  end
end

T.describe("Quest needs", function()
  T.it("reads the item name from an objective", function()
    local _, ns = F.setup()
    local name = ns.Quests.ObjectiveItem
    T.eq(name("0/10 Linen Cloth"), "Linen Cloth")
    T.eq(name("Linen Cloth: 3/10"), "Linen Cloth", "older wording")
    T.eq(name("Bolt of Linen Cloth: 0/5"), "Bolt of Linen Cloth", "not the shorter name inside it")
    T.eq(name(""), nil)
    T.eq(name(nil), nil)
  end)

  T.it("leaves what an open quest asks for and mails the rest", function()
    local w, ns = F.withVault()
    w:Put(0, 1, F.LINEN, 20)
    w:Put(0, 2, F.LINEN, 12)
    w:Put(0, 3, F.LINEN, 20)
    w:TakeQuest(linenQuest(100, 10))
    sendAll(w, ns)
    T.eq(sentCounts(w), "2")
    T.eq(w:StackSizes(F.LINEN), "12", "the smallest stack that covers 10")
  end)

  T.it("sends it again once the quest is turned in", function()
    local w, ns = F.withVault()
    w:Fill(F.LINEN, 3, 20)
    w:TakeQuest(linenQuest(100, 10))
    sendAll(w, ns)
    T.eq(w:StacksInBags(F.LINEN), 1, "one stays while the quest is open")
    w:CloseMailbox()
    w:DropQuest(100)
    sendAll(w, ns)
    T.eq(w:StacksInBags(F.LINEN), 0, "and goes after")
  end)

  T.it("reads the older objective wording too", function()
    local w, ns = F.withVault()
    w:Fill(F.LINEN, 2, 20)
    w:TakeQuest(100, { { type = "item", itemID = F.LINEN, numRequired = 10, text = "Linen Cloth: 3/10" } })
    sendAll(w, ns)
    T.eq(w:StacksInBags(F.LINEN), 1)
  end)

  T.it("adds up quests that want the same item and a keep amount", function()
    local w, ns = F.withVault()
    w:TakeQuest(linenQuest(100, 10))
    w:TakeQuest(linenQuest(101, 5))
    T.eq(ns.Rules.HoldAmount(ns.db, F.LINEN), 15, "two turn-ins")
    ns.Items.SetKeep(ns.db, F.LINEN, 20)
    T.eq(ns.Rules.HoldAmount(ns.db, F.LINEN), 35, "20 left after both")
  end)

  T.it("counts only item objectives of quests you can see", function()
    local w, ns = F.withVault()
    w:TakeQuest(100, { { type = "monster", numRequired = 10, text = "0/10 Linen Cloth" } }, { header = "Elwynn Forest" })
    w:TakeQuest(101, { { type = "item", itemID = F.LINEN, numRequired = 10 } }, { hidden = true })
    w:TakeQuest(102, { { type = "item", itemID = F.LINEN, numRequired = 0 } })
    T.eq(ns.Quests.Need(F.LINEN), nil)
    w:Fill(F.LINEN, 2, 20)
    sendAll(w, ns)
    T.eq(w:StacksInBags(F.LINEN), 0)
  end)

  T.it("doesn't combine stacks when the quest wants less than a stack", function()
    local w, ns = F.withVault()
    w:Put(0, 1, F.LINEN, 7)
    w:Put(0, 2, F.LINEN, 12)
    w:Put(0, 3, F.LINEN, 5)
    w:Put(0, 4, F.LINEN, 20)
    w:TakeQuest(linenQuest(100, 10))
    sendAll(w, ns)
    T.eq(w.moves, nil, "one combined stack of 20 would stay whole")
    T.eq(sentCounts(w), "3")
    T.eq(w:StackSizes(F.LINEN), "12")
  end)

  T.it("says so in the bag tooltip", function()
    local w, ns = F.withVault()
    w:Put(0, 1, F.LINEN, 20)
    w:Put(0, 2, F.LINEN, 12)
    w:TakeQuest(linenQuest(100, 10))
    T.eq(w:HoverBagItem(0, 1), "Hamal: goes to Vault Keeper (a quest needs 10)", "away from the mailbox")
    ns.Items.SetKeep(ns.db, F.LINEN, 20)
    T.eq(w:HoverBagItem(0, 1), "Hamal: goes to Vault Keeper (you keep 20 + 10 for a quest)")
    ns.Items.SetKeep(ns.db, F.LINEN, nil)
    w:OpenMailbox()
    w:Flush()
    T.eq(w:HoverBagItem(0, 2), "Hamal: stays in your bags (a quest needs 10)\nAlt-click: keep all of it this time")
    T.eq(w:HoverBagItem(0, 1), "Hamal: goes to Vault Keeper (a quest needs 10)\nAlt-click: keep it this time")
  end)

  T.it("shows on the Items tab", function()
    local w, ns = F.withVault()
    w:Put(0, 1, F.LINEN, 20)
    w:TakeQuest(linenQuest(100, 10))
    SlashCmdList.HAMAL("")
    ns.Config.ShowTab("items")
    T.truthy(itemRow(ns.Config.widgets, F.LINEN).dest:GetText():find("10 for a quest", 1, true))
  end)

  T.it("can be switched off in Options", function()
    local w, ns = F.withVault()
    w:Fill(F.LINEN, 2, 20)
    w:TakeQuest(linenQuest(100, 10))
    SlashCmdList.HAMAL("")
    ns.Config.ShowTab("options")
    local check = ns.Config.widgets.questCheck
    T.truthy(check:GetChecked(), "on by default")
    w:Click(check)
    T.eq(ns.db.options.questNeeds, false)
    T.eq(w:HoverBagItem(0, 1), "Hamal: goes to Vault Keeper")
    sendAll(w, ns)
    T.eq(w:StacksInBags(F.LINEN), 0)
  end)

  T.it("lists what open quests ask for in /hamal status", function()
    local w = F.withVault()
    w:TakeQuest(linenQuest(100, 10))
    SlashCmdList.HAMAL("status")
    T.truthy(w:Printed("open quests ask for: Linen Cloth 10 %(left in your bags: on%)"))
  end)

  T.it("reads the quest log once per change, and only when asked", function()
    local w, ns = F.withVault()
    w:Fill(F.LINEN, 20, 20)
    w:TakeQuest(linenQuest(100, 10))
    w.calls.questLog = 0
    for _ = 1, 50 do w:Fire("QUEST_LOG_UPDATE") end
    w:Flush()
    T.eq(w.calls.questLog, 0, "not read away from the mailbox")
    w:OpenMailbox()
    w:Flush()
    T.eq(w.calls.questLog, 1, "once at the mailbox")
    for _ = 1, 20 do w:Fire("QUEST_LOG_UPDATE") end
    w:Flush()
    T.eq(w.calls.questLog, 2, "once more after a burst of changes")
    T.truthy(ns.Quests.Need(F.LINEN) == 10)
  end)

  T.it("mails as before on a client without the quest log", function()
    local w, ns = F.setup(function(w) w.noQuestLog = true end)
    local key = F.addMule(ns, "Vault Keeper")
    ns.Mules.ToggleCategory(ns.db, key, "cloth")
    w:Fill(F.LINEN, 2, 20)
    sendAll(w, ns)
    T.eq(w:StacksInBags(F.LINEN), 0)
    SlashCmdList.HAMAL("status")
    T.truthy(w:Printed("open quests ask for: can't read the quest log on this client"))
  end)
end)
