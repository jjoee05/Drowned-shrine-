# six frames in one row: python3 tools/strip.py <out.jpg> <prefix>   (build/shots/<prefix>1_f.jpg ..)
import sys;from PIL import Image
o=Image.new('RGB',(6*300,220))
for i in range(6):
    a=Image.open(f'build/shots/{sys.argv[2]}{i+1}_f.jpg');w,h=a.size;c=a.crop((w//2-h*300//440,0,w//2+h*300//440,h)).resize((300,220));o.paste(c,(i*300,0))
o.save(sys.argv[1],quality=90)
