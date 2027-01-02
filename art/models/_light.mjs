// A model made again with fewer corners, for a room that holds many of them. Same shapes, same chance numbers, same skins; only the round things have fewer sides.
// lighter(k,file,'straw_man','hall_straw_man',.6): runs the model's own file with coarser tools and gives back the one that is wanted under its new name
const few=(n,d,least)=>Math.max(least,Math.round(n*d));
export const lighter=(k,file,name,as,d=.6,o={})=>{
 const t={...k,
  surf:(f,nu,nv,c)=>k.surf(f,few(nu,d,Math.min(nu,6)),few(nv,d,Math.min(nv,4)),c),
  limb:(p,r,s=24,n=14,w)=>k.limb(p,r,few(s,d,Math.min(s,3)),few(n,d,Math.min(n,o.round||4)),w),
  tube:(p,r,s=20,n=8)=>k.tube(p,r,few(s,d,Math.min(s,3)),few(n,d,Math.min(n,o.round||4))),
  ball:(x,y,z,w=20,h=14)=>k.ball(x,y,z,few(w,d,Math.min(w,6)),few(h,d,Math.min(h,4))),
  lathe:(p,s=24)=>k.lathe(p,few(s,d,Math.min(s,8))),cyl:(a,b,h,s=16)=>k.cyl(a,b,h,few(s,d,Math.min(s,8))),
  strands:(l,a=6,b=4)=>k.strands(l,Math.max(2,Math.min(a,few(a,d,2))),3),
  model:(n,q)=>k.model(n==name?as:n+'__unused',q)};
 return [file(t)].flat().find(m=>m.name==as)};
