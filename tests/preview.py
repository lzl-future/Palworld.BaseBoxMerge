from pathlib import Path
import json

root=Path(__file__).resolve().parents[1]
from lupa.lua54 import LuaRuntime
dest=root/'art'
dest.mkdir(parents=True,exist_ok=True)
lua=LuaRuntime()
lua.globals().scripts=(root/'BaseBoxMerge/Scripts').as_posix()
lua.execute("package.path=scripts..'/?.lua;'..package.path")
draws=[]
lua.globals().emit=lambda *command: draws.append(command)
lua.execute((root/'tests/render.lua').read_text(encoding='utf8'))
(dest/'draw.json').write_text(json.dumps(draws,ensure_ascii=False),encoding='utf8')
