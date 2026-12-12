-- Run from the repo root: luajit spec/selfcheck.lua
local calls = {}
local mgr = {
    is_on = false, is_conn = false,
    isWifiOn = function(self) return self.is_on end,
    isConnected = function(self) return self.is_conn end,
    turnOnWifiAndWaitForConnection = function() calls[#calls + 1] = "orig"; return "info" end,
    toggleWifiOn = function(_, cb, _lp, interactive) calls[#calls + 1] = { "bg", cb, interactive } end,
}
mgr.goOnlineToRun = function(self) return self:turnOnWifiAndWaitForConnection(nil) end
package.loaded["device"] = { isKobo = function() return true end }
package.loaded["ui/network/manager"] = mgr
package.loaded["ui/widget/container/widgetcontainer"] = { extend = function(_, t) return t end }
package.loaded["logger"] = { info = function() end }
package.loaded["gettext"] = function(s) return s end
dofile("main.lua")
dofile("main.lua") -- second load must not double-wrap
local cb = function() end

mgr:turnOnWifiAndWaitForConnection(cb)
assert(calls[1] == "orig", "no ZenOS worker -> stock")

mgr._zen_nonblocking_wifi = true
calls = {}
assert(mgr:turnOnWifiAndWaitForConnection(cb) == nil)
assert(calls[1][1] == "bg" and calls[1][2] == cb and calls[1][3] == false, "offline -> background, non-interactive")

calls = {}
assert(mgr:goOnlineToRun() == "info" and calls[1] == "orig", "goOnlineToRun stays blocking")

calls = {}
mgr:turnOnWifiAndWaitForConnection(cb)
assert(calls[1][1] == "bg", "flag reset after goOnlineToRun")

calls = {}
mgr.is_on, mgr.is_conn = true, true
mgr:turnOnWifiAndWaitForConnection(cb)
assert(calls[1] == "orig", "already connected -> stock")
print("ok")
