local fs,process,roblox=require("@lune/fs"),require("@lune/process"),require("@lune/roblox")
local Kit=require("../world/lib/Kit") local V=Kit.V
local area=process.args[1]
local m=roblox.deserializeModel(fs.readFile("build/maps/"..area..".rbxm"))[1]
local O=Kit.offset(area)
local B={}
for _,p in m:GetDescendants() do if p:IsA("BasePart") and p.CanCollide and not (p.Parent and p.Parent.Name=="Markers") and p.Name~="Climb" then
 local c,s=p.CFrame,p.Size/2
 local e=V(math.abs(c.RightVector.X)*s.X+math.abs(c.UpVector.X)*s.Y+math.abs(c.LookVector.X)*s.Z,math.abs(c.RightVector.Y)*s.X+math.abs(c.UpVector.Y)*s.Y+math.abs(c.LookVector.Y)*s.Z,math.abs(c.RightVector.Z)*s.X+math.abs(c.UpVector.Z)*s.Y+math.abs(c.LookVector.Z)*s.Z)
 table.insert(B,{c=c,s=s,e=e,p=c.Position-O,w=p.ClassName=="WedgePart",n=p.Name.."/"..p.Material.Name,i=c:Inverse()}) end end
local grid={} for _,b in B do for gx=math.floor((b.p.X-b.e.X)/8),math.floor((b.p.X+b.e.X)/8) do for gz=math.floor((b.p.Z-b.e.Z)/8),math.floor((b.p.Z+b.e.Z)/8) do local k=gx.."_"..gz grid[k]=grid[k] or {} table.insert(grid[k],b) end end end
local function cell(x,z) return grid[math.floor(x/8).."_"..math.floor(z/8)] or {} end
local function inside(b,v) local q=b.i*(v+O) if math.abs(q.X)>b.s.X or math.abs(q.Y)>b.s.Y or math.abs(q.Z)>b.s.Z then return false end
 if b.w and q.Y/b.s.Y>q.Z/b.s.Z then return false end return true end
local function floorAt(x,z,y0,y1) -- first solid from y0 down to y1
 local l={} for _,b in cell(x,z) do if math.abs(b.p.X-x)<=b.e.X and math.abs(b.p.Z-z)<=b.e.Z and b.p.Y-b.e.Y<=y0 and b.p.Y+b.e.Y>=y1 then table.insert(l,b) end end
 local y=y0 while y>y1 do for _,b in l do if inside(b,V(x,y,z)) then return y,b end end y-=0.1 end return nil end
local function body(x,y,z,r) for _,o in {{0,0},{r,0},{-r,0},{0,r},{0,-r}} do for _,h in {1.6,3,4.6} do for _,b in cell(x+o[1],z+o[2]) do if inside(b,V(x+o[1],y+h,z+o[2])) then return b end end end end end
local function walk(name,pts,step)
 local y=pts[1][3] local worst,at,blk,holes=0,"",{},0 local ys={}
 for i=2,#pts do local a,b=pts[i-1],pts[i] local L=math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2) for k=0,math.floor(L/0.5) do local t=k*0.5/L local x,z=a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t
  local f=floorAt(x,z,y+3,y-9) if not f then holes+=1 table.insert(blk,string.format("HOLE %.0f,%.1f,%.0f",x,y,z)) continue end
  if f-y>worst then worst,at=f-y,string.format("%.0f,%.0f y%.1f",x,z,f) end
  local h=body(x,f,z,0.8) if h then table.insert(blk,string.format("block %.0f,%.1f,%.0f %s",x,f,z,h.n)) end y=f if k%16==0 then table.insert(ys,string.format("%.1f",y)) end end end
 print(name,"rise",string.format("%.1f at %s",worst,at),"ys",table.concat(ys," ")) local seen={} local c=0 for _,s in blk do if not seen[s] and c<12 then seen[s]=1 c+=1 print("   ",s) end end if #blk>12 then print("    ...",#blk) end return y end
return_={walk=walk,floorAt=floorAt,body=body,m=m,O=O}
local mode=process.args[2]
if area=="Area_church" then
 walk("yard-nave-altar",{{4,100,3},{-7,80},{0,60},{0,44},{0,-50},{0,-56}})
 walk("beam1",{{0,6,-2},{-6,5},{-9,4},{-22.6,-7.3},{-25.4,-8},{-25.4,14},{-25.4,18}})
 walk("beam2",{{0,-14,-2},{6,-14},{9,-12.1},{22.8,-1.9},{25.4,2}})
 walk("beam3",{{0,26,-2},{6,26},{9,26.7},{22.4,28.4},{25.4,28}})
 walk("bell3",{{0,-37,-2},{-9,-38},{-25.4,-36}})
 walk("bell4 ambulatory",{{0,-49.5,-2},{10,-51},{14,-55},{25.4,-56}})
 walk("lever",{{0,-40,-2},{8.5,-44}}) walk("lever2",{{0,-40,-2},{-8.5,-44}})
 walk("behind altar",{{0,-60,0.6},{0,-73},{-20,-73},{-25,-58},{-25.4,-52}})
 walk("aisleR",{{22.6,40,-2},{22.6,8},{21,0},{21,-20},{21,-50}}) walk("aisleL",{{-22.6,40,-2},{-22.6,-60}})
else
 local fnf=nil
 local R = {{ -22, 3 }, { 42, 24, "rock" }, { 42, 42, "ladder" }, { -8, 58, "rock" }, { -28, 60, "bridge" }, { -46, 64, "rock" }, { -46, 82, "ladder" },{ 10, 104, "timber" }, { 10, 124, "ladder" }, { 48, 138, "rock" }, { 48, 154, "ladder" }, { -12, 178, "timber" }, { -32, 180, "bridge" }, { -50, 186, "rock" },{ -50, 204, "ladder" }, { -4, 222, "rock" }, { -4, 238, "ladder" }, { 30, 256, "rock" }}
 local function ss(a,b,x) x=math.clamp((x-a)/(b-a),0,1) return x*x*(3-2*x) end
 local function face(x, y) return -0.3 * y + 66 * ss(56, 118, math.abs(x)) - 6 * ss(60, 0, math.abs(x)) end
 local out=tonumber(mode) or 2.5
 for i=2,#R do local a,b=R[i-1],R[i] if b[3]~="ladder" then local p={} for k=0,8 do local t=k/8 local x,y=a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t p[k+1]={x,face(x,y)+out,y+1} end walk(i.." "..b[3],p) else
   local z=face(b[1],b[2])+6.4 local s="" for d=-6,6,1 do local f=floorAt(b[1],z+d,b[2]+4,b[2]-6) s..=string.format("%d:%s ",d,f and string.format("%.1f",f-b[2]) or "-") end
   local s2="" for d=-4,6,1 do local f=floorAt(b[1],z+d,a[2]+5,a[2]-6) s2..=string.format("%d:%s ",d,f and string.format("%.1f",f-a[2]) or "-") end
   local bl="" for y=a[2]+1,b[2]+4,1 do local h=body(b[1],y-1.6,z+1.4,0.7) if h then bl..=string.format("%.0f(%s) ",y-a[2],h.n) end end
   print(i.." ladder x"..b[1].." top "..b[2],"\n   top by z",s,"\n   foot by z",s2,"\n   climb blocked at",bl) end end
 for _,mk in m:FindFirstChild("Markers"):GetChildren() do local p=mk.CFrame.Position-O local f=floorAt(p.X,p.Z,p.Y+4,p.Y-12) local h=f and body(p.X,f,p.Z,0.8) if not f or math.abs(f-p.Y)>1.5 or h then print(mk.Name,"floor",f and string.format("%.1f",f-p.Y),"body",h and h.n) end end
end
if process.args[3]=="top" then for z=-66,-104,-3 do local s=z..": " for x=-10,44,3 do local f=floorAt(x,z,268,230) s..=f and string.format("%.0f ",f) or "--- " end print(s) end end
