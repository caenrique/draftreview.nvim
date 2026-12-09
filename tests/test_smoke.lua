-- Proves the runner finds the plugin: the module loads from the runtimepath.
local T = MiniTest.new_set()

T["requires the plugin module"] = function()
  MiniTest.expect.equality(type(require("draftreview")), "table")
end

return T
