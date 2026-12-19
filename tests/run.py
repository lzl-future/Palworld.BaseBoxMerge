"""Requires Python with lupa (Lua 5.4). Never opens the game or its settings."""
from pathlib import Path
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parents[1]
from lupa.lua54 import LuaRuntime

scripts=root/'BaseBoxMerge'/'Scripts'
for file in scripts.glob('*.lua'):
    text=file.read_text(encoding='utf8')
    assert 'pe_' not in text and 'PalEase' not in text and 'GetInventoryData' not in text, file
    LuaRuntime().compile(text, name=file.name)
with TemporaryDirectory() as tmp:
    for suite in ['storage.lua','specialization.lua','storage_categories.lua','storage_read.lua','keys.lua','boot.lua']:
        lua = LuaRuntime()
        lua.globals().ini=(Path(tmp)/'settings.ini').as_posix()
        lua.globals().script_dir=scripts.as_posix()
        lua.execute('package.path=script_dir.."/?.lua"')
        lua.execute((root/'tests'/suite).read_text(encoding='utf8'), name=suite)
