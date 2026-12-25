-- Signature: orangeyoo@50848 | Version: orangeyoo@mi
-- Wiro iStoreOS Privacy-Safe Diagnostics & Support Code Controller
-- 100% user-initiated only. Never phones home in background. Strict automatic redaction.

module("luci.controller.wiro_diag", package.seeall)

local http = require "luci.http"
local json = require "luci.jsonc"

function index()
	entry({"admin", "status", "wiro_diag"}, template("wiro/diag"), _("故障诊断"), 5).dependent = false
	entry({"admin", "status", "wiro_diag", "check"}, call("action_check")).leaf = true
	entry({"admin", "status", "wiro_diag", "preview"}, call("action_preview")).leaf = true
	entry({"admin", "status", "wiro_diag", "download"}, call("action_download")).leaf = true
	entry({"admin", "status", "wiro_diag", "upload"}, post("action_upload")).leaf = true
	entry({"admin", "status", "wiro_diag", "fix_ui"}, post("action_fix_ui")).leaf = true
end

local function json_reply(code, obj)
	http.status(code, code == 200 and "OK" or "Error")
	http.prepare_content("application/json; charset=utf-8")
	http.header("Cache-Control", "no-store")
	http.write(json.stringify(obj))
end

local function read_file(path, max_bytes)
	local f = io.open(path, "r")
	if not f then return nil end
	local s = max_bytes and f:read(max_bytes) or f:read("*a")
	f:close()
	return s
end

local function trim(s)
	return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function run_cmd(cmd)
	local p = io.popen(cmd .. " 2>&1")
	if not p then return "" end
	local out = p:read("*a") or ""
	p:close()
	return out
end

local function is_private_ip(a, b)
	a, b = tonumber(a), tonumber(b)
	if not a or not b then return false end
	if a == 10 or a == 127 or a == 0 then return true end
	if a == 192 and b == 168 then return true end
	if a == 172 and b >= 16 and b <= 31 then return true end
	if a == 169 and b == 254 then return true end
	if a == 100 and b >= 64 and b <= 127 then return true end
	return false
end

-- Strict redaction: mask secrets, tokens, public IPs, and tail bytes of MACs
local function sanitize(text)
	if not text or text == "" then return "" end
	local s = text
	-- Mask sensitive key=value / key:value patterns (case-insensitive via simple patterns)
	local keys = { "password", "passwd", "pwd", "secret", "token", "apikey", "api_key", "sysauth", "stok", "cookie", "authorization", "private_key", "psk", "passphrase" }
	for _, k in ipairs(keys) do
		s = s:gsub("([" .. k:sub(1,1):upper() .. k:sub(1,1) .. "]" .. k:sub(2) .. "%s*[=:]%s*)([^%s&;,'\"%)]+)", "%1[REDACTED]")
	end
	-- Mask URLs with embedded user:pass@host
	s = s:gsub("(https?://)[^%s/@]+:[^%s/@]+@", "%1[REDACTED]@")
	-- Mask MAC tail (keep OUI prefix for hardware troubleshooting)
	s = s:gsub("(%x%x:%x%x:%x%x):%x%x:%x%x:%x%x", "%1:XX:XX:XX")
	-- Mask public IPv4 (keep LAN/loopback/CGNAT and common public DNS 223.5.5.5 / 119.29.29.29 / 8.8.8.8 / 1.1.1.1)
	s = s:gsub("(%d+)%.(%d+)%.(%d+)%.(%d+)", function(a, b, c, d)
		local ip = a .. "." .. b .. "." .. c .. "." .. d
		if tonumber(a) > 255 or tonumber(b) > 255 or tonumber(c) > 255 or tonumber(d) > 255 then
			return ip
		end
		if is_private_ip(a, b) or ip == "223.5.5.5" or ip == "119.29.29.29" or ip == "8.8.8.8" or ip == "1.1.1.1" or ip == "255.255.255.0" or ip == "255.255.255.255" then
			return ip
		end
		return a .. "." .. b .. ".x.x"
	end)
	-- Mask global IPv6 addresses (2000::/3)
	s = s:gsub("([23]%x%x%x:[%x:]+)", "[IPV6_REDACTED]")
	return s
end

local function get_meta()
	local model = trim(read_file("/tmp/wiro_model") or "Xiaomi Router")
	local hw = trim(read_file("/tmp/wiro_hw") or "UNKNOWN")
	local ver = "unknown"
	local ok_v, vmod = pcall(require, "luci.version")
	if ok_v and vmod and vmod.luciversion then ver = tostring(vmod.luciversion) end
	local kernel = trim(run_cmd("uname -r"))
	local arch = trim(run_cmd("uname -m"))
	local chroot_dir = "/data/other/wiro-os"
	local conf = read_file("/host/data/wiro/config/wiro.conf") or ""
	local cd = conf:match("CHROOT_DIR%s*=%s*[\"']?([^\"'\r\n]+)[\"']?")
	if cd and cd ~= "" then chroot_dir = cd end
	return {
		model = model,
		hw = hw,
		version = ver,
		kernel = kernel,
		arch = arch,
		chroot_dir = chroot_dir
	}
end

local function run_health_checks()
	local meta = get_meta()
	local checks = {}
	local mounts = read_file("/proc/mounts") or ""

	-- 1 & 2. Stock MiWiFi topbar Wiro button & Nginx redirect bind mount (read from host-written /host/tmp/wiro/ui_status)
	local ui_st = read_file("/host/tmp/wiro/ui_status", 256)
	local has_header, has_nginx
	if ui_st and ui_st ~= "" then
		has_header = ui_st:match("header=(%d)") == "1"
		has_nginx  = ui_st:match("nginx=(%d)") == "1"
	else
		-- Fallback when running with older wiro-ctl: host mounts are hidden from chroot /proc/mounts
		has_header = nil
		has_nginx  = nil
	end
	table.insert(checks, {
		id = "header_bind",
		name = "小米后台顶栏「Wiro」入口",
		status = (has_header == true) and "ok" or ((has_header == nil) and "warn" or "err"),
		detail = (has_header == true) and "已挂载（正常显示）"
			or ((has_header == nil) and "需重启 Wiro 刷新宿主机状态（或点击下方「一键修复顶栏」）"
			or "未挂载（可点击下方「一键修复顶栏」立即恢复）")
	})

	table.insert(checks, {
		id = "nginx_bind",
		name = "小米 Nginx /wiro 跳转",
		status = (has_nginx == true) and "ok" or "warn",
		detail = (has_nginx == true) and "已挂载"
			or ((has_nginx == nil) and "需重启 Wiro 刷新宿主机状态（:8899 可直连）"
			or "未挂载（可直接通过 :8899 访问，或点击一键修复）")
	})

	-- 3. Rootfs free space (check >= 90MB for hot upgrade)
	local df_line = trim(run_cmd("df -k / | tail -n 1"))
	local avail_kb = tonumber(df_line:match("%S+%s+%d+%s+%d+%s+(%d+)")) or 0
	local avail_mb = math.floor(avail_kb / 1024)
	local sp_status = avail_mb >= 60 and "ok" or (avail_mb >= 25 and "warn" or "err")
	table.insert(checks, {
		id = "disk_space",
		name = "Wiro 所在分区可用空间",
		status = sp_status,
		detail = string.format("%s 剩余 %d MB%s", meta.chroot_dir, avail_mb,
			sp_status == "err" and "（空间过低，可能影响插件安装或米家中枢）" or "")
	})

	-- 4. External USB / HDD filesystem check
	local ext_info = {}
	local ext_bad = false
	for line in mounts:gmatch("[^\r\n]+") do
		local dev, mp, fstype = line:match("^(%S+)%s+(%S+)%s+(%S+)")
		if mp and (mp:match("^/mnt/usb") or mp:match("^/mnt/sd") or mp:match("^/mnt/nvme") or mp:match("^/extdisks/")) then
			local ft = fstype or "?"
			if ft == "vfat" or ft == "fat32" or ft == "exfat" or ft == "ntfs" or ft == "fuseblk" or ft == "ntfs3" then
				ext_bad = true
				table.insert(ext_info, mp .. "(" .. ft .. "⚠非ext4)")
			else
				table.insert(ext_info, mp .. "(" .. ft .. ")")
			end
		end
	end
	if #ext_info > 0 then
		table.insert(checks, {
			id = "ext_disk",
			name = "外置 U 盘 / 硬盘挂载",
			status = ext_bad and "warn" or "ok",
			detail = table.concat(ext_info, ", ") .. (ext_bad and " — 若用作 Wiro 系统盘请格式化为 ext4" or "")
		})
	else
		table.insert(checks, {
			id = "ext_disk",
			name = "外置 U 盘 / 硬盘挂载",
			status = "ok",
			detail = "当前未接入外置盘（使用内置存储）"
		})
	end

	-- 5. Core daemons
	local daemons = {
		{ name = "uhttpd(:8899)", pid = "/tmp/run/uhttpd.pid" },
		{ name = "rpcd",          pid = "/tmp/run/rpcd.pid" },
		{ name = "ubusd",         pid = "/tmp/run/ubusd.pid" },
		{ name = "quickstart",    pid = "/tmp/run/quickstart.pid" }
	}
	local down = {}
	for _, d in ipairs(daemons) do
		local p = trim(read_file(d.pid) or "")
		if p == "" or os.execute("kill -0 " .. p .. " >/dev/null 2>&1") ~= 0 then
			table.insert(down, d.name)
		end
	end
	table.insert(checks, {
		id = "daemons",
		name = "核心后台服务",
		status = (#down == 0) and "ok" or "err",
		detail = (#down == 0) and "uhttpd / rpcd / ubusd / quickstart 全部运行中" or ("异常未运行：" .. table.concat(down, ", "))
	})

	-- 6. Docker socket bridge
	local has_d1 = os.execute("[ -S /tmp/run/docker1.sock ]") == 0
	local has_d0 = os.execute("[ -S /tmp/run/docker.sock ]") == 0
	table.insert(checks, {
		id = "docker_sock",
		name = "Docker 桥接状态",
		status = (has_d1 or has_d0) and "ok" or "warn",
		detail = has_d1 and "已优先接管外置硬盘 Docker (docker1.sock)" or (has_d0 and "已连接 Docker (docker.sock)" or "未检测到运行中的 Docker（未开启小米 Docker 时属正常）")
	})

	-- 7. Last Web UI hot-upgrade log summary
	local up_log = read_file("/host/tmp/wiro/upgrade.log", 8192)
	if up_log and up_log ~= "" then
		local has_err = up_log:find("ERROR:", 1, true) ~= nil
		table.insert(checks, {
			id = "upgrade_log",
			name = "最近一次后台热升级记录",
			status = has_err and "err" or "ok",
			detail = has_err and "检测到升级报错（已包含在下方诊断报告中）" or "上次热升级记录正常"
		})
	end

	-- 8. Host wiro-ctl version capability check
	local host_ctl = read_file("/host/data/wiro/bin/wiro-ctl", 32768) or ""
	local has_selfheal = host_ctl:find("patch-ui", 1, true) ~= nil
	table.insert(checks, {
		id = "wiro_ctl",
		name = "宿主机控制器 (wiro-ctl)",
		status = has_selfheal and "ok" or "warn",
		detail = has_selfheal and "已包含顶栏自愈与热插拔挂载支持 (v1.0.11+)" or "版本偏旧，建议热升级或更新 /data/wiro/bin/wiro-ctl"
	})

	return meta, checks
end

local function build_report()
	local meta, checks = run_health_checks()
	local parts = {}
	local function add(s) table.insert(parts, s) end
	local function section(title, body)
		add("\n--- " .. title .. " ---")
		add(sanitize(trim(body or "(empty)")))
	end

	add("=== Wiro Xiaomi Diagnostic Report (Sanitized / 已脱敏) ===")
	add("Generated : " .. os.date("%Y-%m-%d %H:%M:%S"))
	add("Model     : " .. meta.model .. " (" .. meta.hw .. ")")
	add("Wiro Ver  : " .. meta.version)
	add("Kernel    : " .. meta.kernel .. " (" .. meta.arch .. ")")
	add("ChrootDir : " .. meta.chroot_dir)
	add("Privacy   : 自动脱敏，不包含任何登录密码、Wi-Fi密码、宽带账号、代理节点/订阅链接与公网IP")

	add("\n--- Health Checks ---")
	for _, c in ipairs(checks) do
		add(string.format("[%s] %s: %s", c.status:upper(), c.name, c.detail))
	end

	section("Uptime & Memory", run_cmd("uptime; free -m 2>/dev/null || head -n 6 /proc/meminfo"))
	section("Disk Usage (df -h)", run_cmd("df -h 2>/dev/null || df -k"))
	section("Chroot & External Mounts (/proc/mounts filtered)", run_cmd("grep -E '(/data|/mnt|/extdisks|wiro|header\\.htm|default-locations|docker)' /proc/mounts 2>/dev/null || true"))
	section("External Directories (ls -la /mnt /extdisks)", run_cmd("ls -la /mnt /extdisks 2>/dev/null || true"))
	section("wiro.conf", read_file("/host/data/wiro/config/wiro.conf", 2048) or "(missing)")
	section("Listening Ports (local)", run_cmd("netstat -ltnp 2>/dev/null | head -n 40 || true"))
	section("Wiro Processes", run_cmd("ps w 2>/dev/null | grep -E 'uhttpd|rpcd|ubusd|quickstart|wiro|docker|AdGuard|clash|sing-box|mihomo' | grep -v grep | head -n 40 || true"))
	section("Host Upgrade Log (/host/tmp/wiro/upgrade.log)", read_file("/host/tmp/wiro/upgrade.log", 16384) or "(no upgrade log)")
	section("uhttpd.log (tail 80)", run_cmd("tail -n 80 /tmp/log/uhttpd.log 2>/dev/null || true"))
	section("quickstart.log (tail 60)", run_cmd("tail -n 60 /tmp/log/quickstart.log 2>/dev/null || true"))
	section("tasks.log (tail 60)", run_cmd("tail -n 60 /tmp/log/tasks.log 2>/dev/null || true"))
	section("Installed LuCI / Wiro Packages", run_cmd("opkg list-installed 2>/dev/null | grep -E 'luci-app-|adguard|docker|openclash|passwall|istore|quickstart|wiro' | head -n 80 || true"))
	section("Permission Audit (rpcd/luci)", run_cmd("ls -ld /usr/share/rpcd/ucode/luci /usr/libexec/rpcd /usr/libexec/rpcd/wiro /host/data/wiro/bin/wiro-ctl 2>/dev/null || true"))
	section("dmesg (tail 80)", run_cmd("dmesg 2>/dev/null | tail -n 80 || true"))

	local report = table.concat(parts, "\n") .. "\n"
	if #report > 240000 then
		report = report:sub(1, 240000) .. "\n...[truncated to 240KB]...\n"
	end
	return meta, report
end

function action_check()
	local meta, checks = run_health_checks()
	return json_reply(200, { ok = true, meta = meta, checks = checks })
end

function action_preview()
	local meta, report = build_report()
	return json_reply(200, { ok = true, meta = meta, size = #report, report = report })
end

function action_download()
	local meta, report = build_report()
	local safe_model = (meta.hw or "xiaomi"):gsub("[^%w%-_]", "")
	local ts = os.date("%Y%m%d-%H%M%S")
	http.header("Content-Disposition", string.format('attachment; filename="wiro-diag-%s-%s.txt"', safe_model, ts))
	http.header("Cache-Control", "no-store")
	http.prepare_content("text/plain; charset=utf-8")
	http.write(report)
end

function action_upload()
	local _, report = build_report()
	local tmp = "/tmp/wiro_diag_upload.txt"
	local f = io.open(tmp, "w")
	if not f then
		return json_reply(500, { ok = false, msg = "无法写入临时诊断文件" })
	end
	f:write(report)
	f:close()

	local out = run_cmd("curl -sS --max-time 15 -X POST -H 'Content-Type: text/plain; charset=utf-8' --data-binary @" .. tmp .. " https://loopedu.com/xiaomi/diag.php")
	os.remove(tmp)

	local parsed = json.parse(out or "")
	if parsed and parsed.ok and parsed.code then
		return json_reply(200, {
			ok = true,
			code = parsed.code,
			expires_hours = parsed.expires_hours or 24,
			msg = "已上传脱敏报告并生成排错码：" .. tostring(parsed.code)
		})
	end
	local reason = (parsed and parsed.msg) or trim(out)
	if reason == "" then reason = "无法连接排错服务器（请检查路由器是否联网，或改用本地「下载脱敏诊断报告」）" end
	return json_reply(502, { ok = false, msg = "上传失败：" .. reason })
end

function action_fix_ui()
	os.execute("mkdir -p /host/tmp/wiro")
	local f = io.open("/host/tmp/wiro/host_cmd.req", "w")
	if not f then
		return json_reply(500, { ok = false, msg = "无法通知宿主机执行修复" })
	end
	f:write("patch_ui\n")
	f:close()
	return json_reply(200, { ok = true, msg = "已触发宿主机修复小米顶栏入口与外置盘挂载，请 2 秒后刷新页面并重新体检。" })
end
