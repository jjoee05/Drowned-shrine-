local fs, R, process = require("@lune/fs"), require("@lune/roblox"), require("@lune/process")
for _, r in R.deserializeModel(fs.readFile(process.args[1])) do
	local l = r:GetDescendants() table.insert(l, 1, r)
	for _, d in l do
		if d.ClassName == "SurfaceAppearance" or d.ClassName == "MaterialVariant" then print(d.ClassName, d:GetFullName(), "pack", d.TexturePack, "color", pcall(function() return d.ColorMap end)) else print(d.ClassName, d:GetFullName()) end
	end
end
