-- lune run tools/tests/folk_walk : nobody creeps. The knee of the leg he stands on, how much a flat foot slides, how high he is carried (client/Anim/_gait), on ten real bodies at three speeds. Needs build/folk (python3 tools/folk_bones.py). Owner: characters.
local Pose=require("../folk_pose")
local V=require("@lune/roblox").Vector3
local function ang(a,b,c) local u,v=(a-b).Unit,(c-b).Unit return 180-math.deg(math.acos(math.clamp(u:Dot(v),-1,1))) end
local bad=0
for _,sp in {2.4,3.4,4.4} do local S={mid=0,n=0,hit=0,hn=0,sl=0,sn=0,lo=0,hi=0,float=0} for _,w in {"silas","wat","sim","hollow","moll","nib","jack","brack","granny","hob"} do
 local P=Pose.new(w,{seed=9,attrs={}}) P:play("walk") P.s.speed=sp local last,down={}, {} local hmin,hmax=9,0
 for i=1,300 do P:step(1/60) if i>120 then local W,m=P:solve(),P.rig.mem local h=W.Hips.Position.Y hmin,hmax=math.min(hmin,h),math.max(hmax,h)
  for _,k in {"R","L"} do local p=(m.phase+(k=="R" and 0 or .5))%1 local a=ang(W["Thigh"..k].Position,W["Shin"..k].Position,W["Foot"..k].Position)
   if math.abs(p-0.31)<0.02 then S.mid+=a S.n+=1 end if p<0.03 then S.hit+=a S.hn+=1 end
   if p>0.12 and p<0.34 then local f=P.s.root:Inverse() local x=W["Foot"..k].Position if last[k] then local v=(x-last[k])*V.new(1,0,1) local body=V.new(0,0,sp/60) S.sl+=math.min((v-body).Magnitude,(v).Magnitude) S.sn+=1 end last[k]=x S.float=math.max(S.float,x.Y-(down[k] or x.Y)) down[k]=down[k] or x.Y else last[k]=nil down[k]=nil end
  end end end S.lo+=(P.rig.mem.hip-hmin)/10 S.hi+=(P.rig.mem.hip-hmax)/10 end
 local knee, slide = S.mid/S.n, S.sl/S.sn
 print(string.format("speed %.1f: knee under load %.0f, at heel strike %.0f; flat foot slides %.4f a frame, rises %.3f; hips %.2f to %.2f under standing",sp,knee,S.hit/S.hn,slide,S.float,S.lo,S.hi))
 if knee > 25 then bad += 1 print("FAIL they creep") end
 if slide > 0.003 then bad += 1 print("FAIL feet slide") end
 if S.float > 0.08 then bad += 1 print("FAIL the standing foot leaves the ground") end
end
print(bad == 0 and "FOLK WALK OK" or bad .. " FAULTS")
if bad > 0 then require("@lune/process").exit(1) end
