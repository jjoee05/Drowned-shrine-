--!nocheck
return function(Kit)
	local kit = Kit.new("Bench", 31)
	local V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look
	local S = 4
	local O = V(-7500, 60, 4000)
	local function p(x, y, z) return O + V(x, y, z) * S end
	local function at(x, y, z, rx, ry, rz) return CF(p(x, y, z)) * A(rx or 0, ry or 0, rz or 0) end
	kit:prop("bench_floor", at(0, 0, 0), nil, S)
	kit:prop("bench_wall", at(0, 0, 2.6), nil, S)
	kit:prop("bench_window", at(-5.75, 4.95, 2.6), nil, S)
	kit:prop("bench_beam", at(0, 9.6, -1.9), nil, S)
	kit:prop("bench_top", at(0, 0, 0), nil, S)
	kit:prop("bench_vice", at(-4.3, 2.75, -0.35), nil, S)
	kit:prop("bench_vice_jaw", at(-4.3, 2.75, -0.95), nil, S)
	kit:prop("bench_vice_screw", at(-4.3, 2.7, -1.2,0,180,0)* CF(0,0,0), nil, S)
	kit:light(at(2.2, 6.6, -2.6), { color = "#ffc27a", brightness = 2.4, range = 58, shadow = true })
	kit:light(at(-5.0, 6.8, -3.2), { color = "#9fb4ff", brightness = 2.2, range = 60 })
	return kit.model
end
