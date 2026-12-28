--!strict
local Signal = {}
Signal.__index = Signal
function Signal.new() return setmetatable({ _l = {} :: { [any]: (...any) -> () } }, Signal) end
function Signal.Connect(self: any, fn: (...any) -> ())
	local k = {}
	self._l[k] = fn
	return { Disconnect = function() self._l[k] = nil end }
end
function Signal.Fire(self: any, ...: any)
	for _, fn in table.clone(self._l) do task.spawn(fn, ...) end
end
return Signal
