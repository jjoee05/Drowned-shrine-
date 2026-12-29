"""python3 people/way.py -> src/shared/PeopleWay.luau: how each person walks and sounds, out of who they are (people/folk.py). voice = Roblox's own speech: 1 British man, 2 British woman, 7 and 8 Australian (those from further off). Owner: people chat."""
import sys;sys.path.insert(0,'people');from folk import FOLK
V=dict(wat=(1,-1,.92),nan=(2,-1.5,1.05),hob=(1,-2,.80),bess=(2,1,1.05),jory=(1,0,1.08),mags=(8,-1.5,.92),silas=(1,2,.86),enoch=(1,-3,.9),adela=(2,-1,.95),tam=(1,-3.5,.88),strake=(7,-1,1.12),osric=(1,3,1),fenella=(2,2,1.08),joan=(8,0,1.05),
 nib=(2,4,1.14),moll=(2,0,1.14),ezra=(1,1,.9),brimble=(1,1.5,.94),fitch=(7,2,1.1),ada=(8,1,1),dorcas=(2,-1.5,.9),tobias=(1,.5,.98),avery=(2,.5,.84),sim=(1,-5,.86),posy=(2,3.5,1.14),hugh=(1,-1.5,.8),ned=(7,0,1),ivy=(2,2,1),george=(1,-.5,.95),ruth=(2,-1,.95),
 alf=(7,-3,.95),dora=(2,3,1.04),fred=(1,-1.5,.94),ann=(8,-1,1),jack=(1,3,1.07),hester=(2,-2.5,.88),walter=(1,-3,.92),lil=(2,2.5,1),percy=(1,2,1.05),martha=(8,-1.5,1),ben=(1,2,1),edie=(2,1.5,.82),crake=(1,-4,.82),rafe=(1,3,1.08),granny=(2,1,.82),thief=(7,2.5,1.12))
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(min(1,max(0,(x-a)/(b-a))))
out=['--!strict','-- Made by people/way.py. How each person walks and sounds: age 0..1 (22 to 72), weight 0..1, male, pace = studs a second when nobody hurries them, voice = { Roblox voice, pitch in semitones, speed }. Owner: people chat.','return {']
for i,f in FOLK.items():
    a,w=f['age01'],f.get('weight',.5);p=4.5*(1-.32*ss(.62,1,a))*(1-.1*ss(.55,.95,w))*(f.get('studs',5.6)/5.6)**.5;v=V[i]
    out.append(f"\t{i} = {{ age = {a:.2f}, weight = {w:.2f}, male = {'true' if f['male'] else 'false'}, pace = {p:.2f}, voice = {{ {v[0]}, {v[1]}, {v[2]} }} }},")
out+=['} :: { [string]: { age: number, weight: number, male: boolean, pace: number, voice: { number } } }','']
open('src/shared/PeopleWay.luau','w').write('\n'.join(out))
