#!/usr/bin/env python3
"""python3 tools/look_stage.py Forge  -> build/look/Forge.json : runs world/<Name>.luau in plain Luau (no Lune) and lists its parts, lights and markers for tools/look_still.mjs. Owner: look."""
import os,shutil,subprocess,sys,tempfile
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));name=sys.argv[1]
exe=next(p for p in ['../bin/luau','../luaubuild/luau',shutil.which('luau')] if p and os.path.exists(p))
fake=open('tools/tests/look_fake.luau').read()
gen=open('src/shared/gen/Models.luau').read()
loose='''
for _, d in PROPS do setmetatable(d, { __index = function() return "any" end }) end
PROPS.CornerWedgePart, PROPS.SpotLight, PROPS.SurfaceLight, PROPS.SurfaceGui, PROPS.TextLabel = PROPS.Part, PROPS.PointLight, PROPS.PointLight, PROPS.Folder, PROPS.Folder
OBJ.__newindex = function(s, k, v)
	if k == "Name" then rawset(s, "_n", v) elseif k == "Parent" then
		local old = rawget(s, "_parent")
		if old then table.remove(old._k, table.find(old._k, s)) end
		rawset(s, "_parent", v)
		if v then table.insert(v._k, s) end
	else s._p[k] = v end
end
function methods.AddTag() end
local E = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, n) return { Name = n } end }) end })
local function lib(n)
	if n == "@lune/roblox" then return { Instance = Instance, Vector3 = Vector3, CFrame = setmetatable({ new = function(a, b, c) if typeof(b) == "Vector3" then return CFrame.lookAt(a, b) end return CFrame.new(a, b, c) end }, { __index = CFrame }), Color3 = Color3, Enum = E, UDim2 = { new = function() return 0 end }, Font = { fromEnum = function() return 0 end } } end
	if n == "@lune/process" then return { env = {} } end
	if string.find(n, "gen/Models") then return MODELS() end
	local own = OWN[string.match(n, "[^/]+$")]
	if own then return own(lib) end
	error("require " .. n)
end
'''
own='local OWN = {}\n'+''.join(f'OWN["{f[:-5]}"] = function(require)\n{open("src/shared/"+f).read()}\nend\n' for f in ('ForgeHeat.luau',) if os.path.exists('src/shared/'+f))
src=fake+own+'local function MODELS()\n'+gen+'\nend\n'+loose+'\nlocal Kit=(function(require)\n'+open('world/lib/Kit.luau').read()+'\nend)(lib)\nlocal make=(function(require)\n'+open(f'world/{name}.luau').read()+'''\nend)(lib)
local function n(v) return string.format("%.5g", v) end
local function v3(v) return n(v.X)..","..n(v.Y)..","..n(v.Z) end
local function mat(c) return "["..v3(c.XVector)..","..v3(c.YVector)..","..v3(c.ZVector)..","..v3(c.Position).."]" end
local parts, lights, marks = {}, {}, {}
for _, d in make(Kit):GetDescendants() do
	if d._parent._n == "Markers" then table.insert(marks, string.format('"%s":{"m":%s,"fov":%s}', d._n, mat(d.CFrame), tostring(d._a.Fov or 40)))
	elseif string.find(d._c, "Light") then table.insert(lights, string.format('{"m":%s,"kind":"%s","c":"%s","b":%s,"r":%s,"a":%s,"sh":%s}', mat(d._parent.CFrame), d._c, d.Color:ToHex(), n(d.Brightness), n(d.Range), tostring(d._p.Angle or 0), tostring(d._p.Shadows == true)))
	elseif d._p.Size and (d._p.Transparency or 0) < 0.99 then table.insert(parts, string.format('{"m":%s,"s":[%s],"c":"%s","mat":"%s","t":%s,"sh":%s,"e":%s}', mat(d.CFrame), v3(d.Size), d.Color:ToHex(), d._p.Material.Name, n(d._p.Transparency or 0), tostring(d._p.CastShadow ~= false), d._a.Mesh and '"'..d._a.Mesh..'"' or "null")) end
end
print('{"parts":['..table.concat(parts, ",")..'],"lights":['..table.concat(lights, ",")..'],"marks":{'..table.concat(marks, ",").."}}")
'''
with tempfile.NamedTemporaryFile('w',suffix='.luau',delete=False) as t:t.write(src)
r=subprocess.run([exe,t.name],capture_output=True,text=True);os.unlink(t.name)
if r.returncode:sys.exit(r.stderr[-2000:])
os.makedirs('build/look',exist_ok=True);out=r.stdout[r.stdout.index('{"parts"'):];open(f'build/look/{name}.json','w').write(out);print(name,out.count('"mat"'),'parts',r.stdout[:r.stdout.index('{"parts"')])
