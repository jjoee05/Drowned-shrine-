# python3 still.py <page dir> <out.jpg> W H cols 'json list of shots'   one contact sheet
import sys,json,threading,http.server,functools,cv2,numpy as np
from playwright.sync_api import sync_playwright
d,out,W,H,cols,js=sys.argv[1:7];W,H,cols=int(W),int(H),int(cols);shots=json.loads(js)
class Q(http.server.SimpleHTTPRequestHandler):
    def log_message(*a):pass
s=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Q,directory=d));threading.Thread(target=s.serve_forever,daemon=True).start()
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']);g=b.new_page(viewport={'width':W,'height':H});g.on('console',lambda m:m.type in('error','warning') and print('page:',m.text[:300]));g.goto(f'http://127.0.0.1:{s.server_port}/index.html#still',wait_until='commit');g.wait_for_function('window.ready||document.getElementById("wt")?.textContent.includes("not")',timeout=180000);im=[]
    print('walker stuck:',g.evaluate('walkTest()'))
    for o in shots:
        if not o.pop('ui',0):g.evaluate("for(const i of['top','bot'])document.getElementById(i).style.visibility='hidden'")
        else:g.evaluate("for(const i of['top','bot'])document.getElementById(i).style.visibility=''")
        g.evaluate('o=>shot(o)',o);im.append(cv2.imdecode(np.frombuffer(g.screenshot(type='jpeg',quality=90,timeout=120000),np.uint8),1))
    b.close()
while len(im)%cols:im.append(im[0]*0)
cv2.imwrite(out,cv2.vconcat([cv2.hconcat(im[i:i+cols]) for i in range(0,len(im),cols)]),[1,88])
