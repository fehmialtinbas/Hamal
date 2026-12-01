-- Run from the repository root:  lua tests/run.lua
package.path = "./tests/?.lua;" .. package.path

local T = require("harness")

require("spec_rules")
require("spec_commands")
require("spec_mailer")
require("spec_config")
require("spec_realms")
require("spec_safety")
require("spec_robustness")
require("spec_standalone")
require("spec_quiet")
require("spec_stacking")
require("spec_ingame")
require("spec_otherwindows")
require("spec_access")
require("spec_look")
require("spec_bagmarks")
require("spec_keep")
require("spec_quests")

os.exit(T.report() and 0 or 1)
