#!/usr/bin/env python3
"""tools/beast_pack.py <name>...: assets/people/<name>.glb → .glb.xz (what is kept and uploaded), and unpacks it again for the films (tools/beast_skel.py). Owner: nights."""
import sys,lzma,subprocess
for n in sys.argv[1:]: b=open(f'assets/people/{n}.glb','rb').read();open(f'assets/people/{n}.glb.xz','wb').write(lzma.compress(b,preset=9|lzma.PRESET_EXTREME))
subprocess.run(['python3','tools/beast_skel.py'])
