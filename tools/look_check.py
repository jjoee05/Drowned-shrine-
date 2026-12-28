#!/usr/bin/env python3
"""python3 tools/look_check.py [path/to/luau]   Runs the light, effects and surface modules in plain Luau against a small, strict fake Roblox. Owner: look.
The fake knows only the classes and properties written in PROPS below: a wrong name, a wrong type or a value out of range fails. It draws nothing: it proves that the code runs, not how it looks.
The luau binary is looked for in the argument, ../bin/luau, ../luaubuild/luau and PATH. (Lune is not needed.)"""
import os,re,shutil,subprocess,sys,tempfile
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');os.chdir(root)
exe=next((p for p in [*sys.argv[1:2],'../bin/luau','../luaubuild/luau',shutil.which('luau')] if p and os.path.exists(p)),None)
if not exe:sys.exit('no luau binary found')
MODS={'Shared.Moods':'src/shared/Moods.luau','Shared.Signal':'src/shared/Signal.luau','Shared.vendor.spr':'src/shared/vendor/spr.luau','Shared.SurfaceGen':'src/shared/SurfaceGen.luau',
 'Client.Atmosphere':'src/client/Atmosphere.luau','Client.SurfaceMaps':'src/client/SurfaceMaps.luau','Client.FX':'src/client/FX/init.luau','Client.FX.Engine':'src/client/FX/Engine.luau','Client.FX.Recipes':'src/client/FX/Recipes.luau','Client.FX.Curves':'src/client/FX/Curves.luau'}
src=open('tools/tests/look_fake.luau').read()+'\n'
for k,f in MODS.items():
    if os.path.exists(f):src+=f'MODULES["{k}"] = function(script, require, game, workspace, task, warn, RunService)\n{re.sub(r"^--!.*$","",open(f).read(),flags=re.M)}\nend\n'
src+=open('tools/tests/look_cases.luau').read()
with tempfile.NamedTemporaryFile('w',suffix='.luau',delete=False) as t:t.write(src)
os.makedirs("build",exist_ok=True);r=subprocess.run([exe,t.name],capture_output=True,text=True);open("build/look_check.luau","w").write(src);os.unlink(t.name);print(r.stdout,end='');print(r.stderr[-3000:],end='')
sys.exit(0 if r.returncode==0 and 'ALL GOOD' in r.stdout else 1)
