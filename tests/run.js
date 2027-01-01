// Runs tests.lua in the Lua VM fengari, with the addon files loaded in .toc order.
const fs = require("fs"), path = require("path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require("fengari");
const addon = path.join(__dirname, "..", "ProfessionGuide");

function run(locale) {
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);
  const load = (file, args) => {
    const src = fs.readFileSync(file);
    if (lauxlib.luaL_loadbuffer(L, new Uint8Array(src), src.length, to_luastring("@" + path.basename(file))) !== lua.LUA_OK)
      throw new Error(to_jsstring(lua.lua_tostring(L, -1)));
    args();
    const n = lua.lua_gettop(L) - 1;
    if (lua.lua_pcall(L, n, 0, 0) !== lua.LUA_OK) throw new Error(to_jsstring(lauxlib.luaL_tolstring(L, -1)));
  };
  lua.lua_pushstring(L, to_luastring(locale));
  lua.lua_setglobal(L, to_luastring("TEST_LOCALE"));
  lua.lua_newtable(L);
  lua.lua_setglobal(L, to_luastring("NS"));
  load(path.join(__dirname, "mock.lua"), () => {});
  const toc = fs.readFileSync(path.join(addon, "ProfessionGuide.toc"), "utf8").split(/\r?\n/).filter(l => l && !l.startsWith("#"));
  for (const f of toc)
    load(path.join(addon, f.replace(/\\/g, "/")), () => {
      lua.lua_pushstring(L, to_luastring("ProfessionGuide"));
      lua.lua_getglobal(L, to_luastring("NS"));
    });
  load(path.join(__dirname, "tests.lua"), () => {});
}

try {
  for (const locale of ["enUS", "deDE"]) { console.log("== " + locale); run(locale); }
} catch (e) { console.error("FAILED: " + e.message); process.exit(1); }
