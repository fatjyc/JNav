"""Run with Python + lupa; the current directory is the addon being tested."""
from pathlib import Path
from xml.etree import ElementTree
import base64
import zlib
import time
import sys
from lupa.lua51 import LuaRuntime

tests = Path(__file__).resolve().parent
lua = LuaRuntime(encoding=None)
g = lua.globals()
g.debugprofilestop = lambda: time.perf_counter()*1000
g.C_EncodingUtil = lua.table_from({
    b'DecodeBase64': base64.b64decode,
    b'DecompressString': lambda data, method: zlib.decompress(data),
})
lua.execute(b'Enum={CompressionMethod={Zlib=1}}')

def load_terrain(ns):
    for entry in ElementTree.parse("SPF/Files.xml").getroot():
        file = Path('SPF') / entry.attrib['file']
        lua.execute(file.read_bytes(), b'JNav', ns, name=str(file))

if len(sys.argv)>1:
    def export(points):
        with open(sys.argv[1], 'w') as f:
            for i in range(1,len(points)+1):
                p = points[i]
                print(p.x,p.y,p.z,file=f)
    g.exportRoute = export
g.loadTerrain = load_terrain
lua.execute((tests/'terrain.lua').read_bytes())
lua.execute((tests/'run.lua').read_bytes())
