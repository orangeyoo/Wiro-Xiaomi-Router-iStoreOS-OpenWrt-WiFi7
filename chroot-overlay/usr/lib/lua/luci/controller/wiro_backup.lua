-- Signature: orangeyoo@50848 | Version: orangeyoo@mi
-- Wiro iStoreOS Backup, Restore, Hot-Upgrade & Clean Uninstall Controller

module("luci.controller.wiro_backup", package.seeall)

local http = require "luci.http"
local nixio = require "nixio"
local fs = require "nixio.fs"
local sys = require "luci.sys"

function index()
	entry({"admin", "system", "wiro_backup"}, template("wiro/backup"), _("备份与升级"), 70).dependent = false
	entry({"admin", "system", "wiro_backup", "download"}, call("action_download")).leaf = true
	entry({"admin", "system", "wiro_backup", "restore"}, post("action_restore")).leaf = true
	entry({"admin", "system", "wiro_backup", "upgrade"}, post("action_upgrade")).leaf = true
	entry({"admin", "system", "wiro_backup", "uninstall"}, post("action_uninstall")).leaf = true
end

local function json_reply(code, tbl)
	http.status(code, code == 200 and "OK" or "Error")
	http.prepare_content("application/json; charset=utf-8")
	http.write_json(tbl)
end

local function save_upload(dest_path)
	local fp
	local got = false
	http.setfilehandler(function(meta, chunk, eof)
		if not fp and meta and meta.name == "archive" then
			fp = io.open(dest_path, "wb")
		end
		if fp and chunk then
			fp:write(chunk)
			got = true
		end
		if fp and eof then
			fp:close()
			fp = nil
		end
	end)
	-- Trigger form parsing so setfilehandler runs
	http.formvalue("archive")
	if fp then fp:close() end
	return got and fs.stat(dest_path, "size") or 0
end

function action_download()
	local model = (fs.readfile("/tmp/wiro_model") or "MiWiFi"):gsub("[^%w%-_]+", "-")
	local ts = os.date("%Y%m%d-%H%M")
	local tmp = "/tmp/wiro-backup-out.tar.gz"
	os.remove(tmp)

	-- Collect existing safe Wiro config paths
	local paths = {}
	local candidates = {
		"etc/config",
		"etc/openclash",
		"etc/passwall",
		"host/data/wiro/config"
	}
	for _, p in ipairs(candidates) do
		if fs.access("/" .. p) then
			paths[#paths + 1] = p
		end
	end
	if #paths == 0 then
		return json_reply(500, { ok = false, msg = "未找到可备份的配置目录" })
	end

	local cmd = "tar -czf " .. tmp .. " --exclude='etc/openclash/core' --exclude='etc/openclash/*.dat' --exclude='etc/openclash/*.mmdb' -C / " .. table.concat(paths, " ") .. " 2>/dev/null"
	local rc = os.execute(cmd)
	if rc ~= 0 or not fs.access(tmp) then
		return json_reply(500, { ok = false, msg = "打包备份失败" })
	end

	http.header("Content-Disposition", string.format('attachment; filename="wiro-backup-%s-%s.tar.gz"', model, ts))
	http.prepare_content("application/gzip")
	local f = io.open(tmp, "rb")
	if f then
		while true do
			local buf = f:read(16384)
			if not buf then break end
			http.write(buf)
		end
		f:close()
	end
	os.remove(tmp)
end

function action_restore()
	local tmp = "/tmp/wiro-restore-upload.tar.gz"
	os.remove(tmp)
	local sz = save_upload(tmp)
	if not sz or sz < 100 then
		os.remove(tmp)
		return json_reply(400, { ok = false, msg = "未收到有效的备份文件" })
	end

	-- Security check 1: reject symlinks, hardlinks, and special device nodes via tar -tvzf
	local pv = io.popen("tar -tvzf " .. tmp .. " 2>/dev/null")
	if not pv then
		os.remove(tmp)
		return json_reply(400, { ok = false, msg = "无法解析压缩包" })
	end
	for vline in pv:lines() do
		local ftype = vline:sub(1, 1)
		if (ftype ~= "-" and ftype ~= "d") or vline:find(" %-> ") or vline:find(" link to ") then
			pv:close()
			os.remove(tmp)
			return json_reply(400, { ok = false, msg = "备份包包含非法软链/硬链或特殊文件，已拒绝导入" })
		end
	end
	pv:close()

	-- Security check 2: validate tar archive & reject path traversal / unexpected paths
	local p = io.popen("tar -tzf " .. tmp .. " 2>/dev/null")
	if not p then
		os.remove(tmp)
		return json_reply(400, { ok = false, msg = "无法解析压缩包" })
	end
	local count = 0
	for line in p:lines() do
		count = count + 1
		if line:match("^/") or line:match("%.%.") then
			p:close()
			os.remove(tmp)
			return json_reply(400, { ok = false, msg = "备份包包含非法路径，已拒绝导入" })
		end
		if not (line:match("^etc/config") or line:match("^etc/openclash") or line:match("^etc/passwall") or line:match("^host/data/wiro/config")) then
			p:close()
			os.remove(tmp)
			return json_reply(400, { ok = false, msg = "不是有效的 Wiro 配置备份包：" .. line })
		end
	end
	p:close()

	if count == 0 then
		os.remove(tmp)
		return json_reply(400, { ok = false, msg = "备份包为空或格式损坏" })
	end

	local rc = os.execute("tar -xzf " .. tmp .. " -C / 2>/dev/null")
	os.remove(tmp)
	os.execute("rm -rf /tmp/luci-indexcache* /tmp/luci-modulecache/* 2>/dev/null")

	if rc ~= 0 then
		return json_reply(500, { ok = false, msg = "解压还原失败" })
	end
	return json_reply(200, { ok = true, files = count, msg = string.format("已成功还原 %d 项配置，刷新页面即可生效", count) })
end

function action_upgrade()
	local stage = "/host/tmp/wiro/upgrade.tar.gz"
	os.execute("mkdir -p /host/tmp/wiro")
	os.remove(stage)

	local sz = save_upload(stage)
	if not sz or sz < 1048576 then
		os.remove(stage)
		return json_reply(400, { ok = false, msg = "上传文件过小，请上传完整的 wiro-os-arm64.tar.gz 底包" })
	end

	-- Validate it is a genuine Wiro rootfs tarball
	local ok_pkg = os.execute("tar -tzf " .. stage .. " rootfs/bin/is-opkg rootfs/usr/libexec/wiro-be7200-istore >/dev/null 2>&1")
	if ok_pkg ~= 0 then
		os.remove(stage)
		return json_reply(400, { ok = false, msg = "校验失败：这不是有效的 Wiro iStoreOS 底包 (wiro-os-arm64.tar.gz)" })
	end

	-- Pre-sync the new wiro-ctl to host and drop deploy lock BEFORE signaling bridge,
	-- so the upgrade always executes the latest upgrade logic and cron boot.sh never races it.
	-- Write both hyphen (.wiro-deploy.lock, checked by boot.sh) and underscore (.wiro_deploy.lock) locks.
	os.execute("date +%s > /host/tmp/.wiro-deploy.lock 2>/dev/null; cp -f /host/tmp/.wiro-deploy.lock /host/tmp/.wiro_deploy.lock 2>/dev/null")
	os.execute("tar -xzOf " .. stage .. " rootfs/usr/share/wiro/wiro-ctl > /host/tmp/wiro/wiro-ctl.new 2>/dev/null && [ -s /host/tmp/wiro/wiro-ctl.new ] && cp -f /host/tmp/wiro/wiro-ctl.new /host/data/wiro/bin/wiro-ctl && chmod 755 /host/data/wiro/bin/wiro-ctl && rm -f /host/tmp/wiro/wiro-ctl.new || true")

	local f = io.open("/host/tmp/wiro/host_cmd.req", "w")
	if not f then
		os.remove(stage)
		return json_reply(500, { ok = false, msg = "无法通知宿主机执行升级" })
	end
	f:write("wiro_upgrade\n")
	f:close()
	return json_reply(200, { ok = true, msg = "底包校验通过！宿主机正在保留配置原地热升级 Wiro，约 15~25 秒后请刷新页面。" })
end

function action_uninstall()
	local confirm = http.formvalue("confirm")
	if confirm ~= "WIRO_UNINSTALL" then
		return json_reply(400, { ok = false, msg = "缺少卸载确认参数" })
	end
	os.execute("mkdir -p /host/tmp/wiro")
	local f = io.open("/host/tmp/wiro/host_cmd.req", "w")
	if not f then
		return json_reply(500, { ok = false, msg = "无法通知宿主机执行卸载" })
	end
	f:write("wiro_uninstall\n")
	f:close()
	return json_reply(200, { ok = true, msg = "已触发纯净卸载，Wiro 正在停止并恢复纯净小米原厂后台，请返回路由器原厂管理地址" })
end
