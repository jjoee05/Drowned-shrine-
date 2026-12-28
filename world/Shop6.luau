--!nocheck
-- Step 6 of the one shop. Everything is in lib/shop_one.luau: one building, rooms added step by step.
local One = require("./lib/shop_one")
return function(Kit)
	require("./lib/shop_lib").init(Kit)
	return One.build(Kit.new("Shop6", 3), 6)
end
