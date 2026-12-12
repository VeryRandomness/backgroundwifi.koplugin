--[[
When something needs the network (e.g. Progress sync on book open at startup) and
"Action when Wi-Fi is off" is "turn on", KOReader calls turnOnWifiAndWaitForConnection,
which runs the whole Kobo Wi-Fi bring-up + scan on the UI thread behind a
"Connecting to Wi-Fi…" box. ZenOS already has a background Wi-Fi worker, but only
routes the Wi-Fi toggle and resume-restore through it. This sends that path there too.
]]
local Device = require("device")
local NetworkMgr = require("ui/network/manager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")

if Device:isKobo() and not NetworkMgr._bgwifi_patched then
    NetworkMgr._bgwifi_patched = true
    local orig_wait = NetworkMgr.turnOnWifiAndWaitForConnection
    local orig_go_online = NetworkMgr.goOnlineToRun
    -- goOnlineToRun must block (it runs in finalizers) and reads our return value: leave it stock.
    local blocking = 0

    NetworkMgr.goOnlineToRun = function(self, ...)
        blocking = blocking + 1
        local ok, result = pcall(orig_go_online, self, ...)
        blocking = blocking - 1
        if not ok then error(result, 0) end
        return result
    end

    NetworkMgr.turnOnWifiAndWaitForConnection = function(self, callback)
        -- Without ZenOS's worker (or when already connected) keep stock behavior.
        if blocking > 0 or not self._zen_nonblocking_wifi or (self:isWifiOn() and self:isConnected()) then
            return orig_wait(self, callback)
        end
        logger.info("BackgroundWifi: connecting in the background")
        if self.showWifiStarting and not self.pending_connection then self:showWifiStarting() end
        -- Non-interactive: callback runs once connected; failures just turn Wi-Fi back off.
        self:toggleWifiOn(callback, nil, false)
    end
end

return WidgetContainer:extend{ name = "backgroundwifi", is_doc_only = false }
