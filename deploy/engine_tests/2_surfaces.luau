-- does the real engine accept our run-time surfaces, and does a clone keep its images? (client/SurfaceMaps.luau depends on both). Owner: look
local RS = game:GetService("ReplicatedStorage")
local AssetService = game:GetService("AssetService")
local Gen = require(RS.Shared.SurfaceGen)
local good = 0
local function try(what, fn)
	local ok, r = pcall(fn)
	print(if ok then "OK  " else "FAIL", what, r)
	if ok then good += 1 end
	return ok and r or nil
end
local images = {}
local function image(n, data)
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
	assert(img, "CreateEditableImage gave nil: Allow Mesh / Image APIs is off, or no memory")
	img:WritePixelsBuffer(Vector2.zero, img.Size, data)
	table.insert(images, img)
	return Content.fromObject(img)
end
for _, kind in Gen.kinds do
	local sa = try("surface " .. kind, function()
		local t = os.clock()
		local m = Gen.make(kind, 256)
		t = os.clock() - t
		local s = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = image(256, m.color), NormalMap = image(256, m.normal), RoughnessMap = image(256, m.rough) })
		print("     made in", math.round(t * 1000), "ms")
		return s
	end)
	if sa then
		try("colour can be set", function()
			sa.Color = Color3.fromHex("#80583a")
			return sa.Color
		end)
		try("clone keeps its images", function()
			local c = sa:Clone()
			assert((c :: any).ColorMapContent.Object ~= nil, "the clone lost its image: give every piece its own CreateSurfaceAppearanceAsync")
			return "yes"
		end)
	end
end
for name, e in { ShadowSoftness = 0.45, ExposureCompensation = 0.1 } do
	try("Lighting." .. name, function()
		(game:GetService("Lighting") :: any)[name] = e
		return e
	end)
end
for _, img in images do img:Destroy() end
return good
