-- istore_write_auth: istorex 写接口会话校验（v1.0.9，兼容 OpenWrt 23.05 sysauth_http/sysauth_https）
local http = require "luci.http"
local util = require "luci.util"
local M = {}

function M.check()
	local sid
	for _, key in ipairs({ "sysauth_https", "sysauth_http", "sysauth" }) do
		sid = http.getcookie(key)
		if sid and sid ~= "" then break end
	end
	if not sid or sid == "" then return false end
	local ok, sess = pcall(util.ubus, "session", "list", { ubus_rpc_session = sid })
	if not ok or type(sess) ~= "table" then return false end
	return sess.ubus_rpc_session == sid or sess[sid] ~= nil
end

return M
