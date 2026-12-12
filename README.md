# Background Wi-Fi (KOReader plugin)

Stops the "Connecting to Wi-Fi…" freeze on Kobo when something needs the network, most
noticeably on startup when KOReader reopens your last book and **Progress sync** (or
another plugin) tries to go online. The connection now happens in the background and
you can keep reading.

**Needs:** Kobo, KOReader 2026.03+, ZenOS / Zen UI (it reuses ZenOS's background Wi-Fi
worker). Without ZenOS the plugin does nothing.

## Why it freezes

With *Network → Action when Wi-Fi is off* set to **turn on**, KOReader calls
`NetworkMgr:turnOnWifiAndWaitForConnection`, which loads the Wi-Fi driver, starts
wpa_supplicant and scans for networks on the UI thread. ZenOS runs the Wi-Fi toggle and
resume-reconnect in a background worker, but not this path. This plugin routes it there.
`goOnlineToRun` (used for things that must finish before KOReader can continue) still
blocks, as it has to.

## Install

- **Plugin store (AppStore):** gear icon → Install from URL → `VeryRandomness/backgroundwifi.koplugin`
- **By hand:** copy this folder to `.adds/koreader/plugins/backgroundwifi.koplugin` and restart KOReader.

## Test

`luajit spec/selfcheck.lua`
