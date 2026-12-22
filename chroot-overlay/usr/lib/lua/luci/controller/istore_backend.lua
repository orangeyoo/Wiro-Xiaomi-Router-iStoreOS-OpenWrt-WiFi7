-- Signature: orangeyoo@50848 | Version: orangeyoo@mi
-- Copyright 2022 xiaobao <xiaobao@linkease.com>
-- Licensed to the public under the MIT License

local http = require "luci.http"
local nixio = require "nixio"
local ltn12 = require "luci.ltn12"
local table = require "table"
local util = require "luci.util"

module("luci.controller.istore_backend", package.seeall)

local BLOCKSIZE = 2048
local ISTOREOS_PORT = 3038

function index()
    entry({"istore"}, call("istore_backend")).leaf=true
end

local function sink_socket(sock, io_err)
  if sock then
    return function(chunk, err)
      if not chunk then
        return 1
      else
        return sock:send(chunk)
      end
    end
  else
    return ltn12.sink.error(io_err or "unable to send socket")
  end
end

local function session_retrieve(sid, allowed_users)
  local sdat = util.ubus("session", "get", { ubus_rpc_session = sid })
  if type(sdat) == "table" and
      type(sdat.values) == "table" and
      type(sdat.values.token) == "string" and
      (not allowed_users or
      util.contains(allowed_users, sdat.values.username))
  then
      return sid, sdat.values
  end
  return nil, nil
end

local function get_session()
  local sid
  local key
  local sdat
  for _, key in ipairs({"sysauth_https", "sysauth_http", "sysauth"}) do
    sid = http.getcookie(key)
    if sid then
      sid, sdat = session_retrieve(sid, nil)
      if sid and sdat then
        return sid, sdat
      end
    end
  end
  return nil, nil
end

local function chunksource(sock, buffer)
	buffer = buffer or ""
	return function()
		local output
		local _, endp, count = buffer:find("^([0-9a-fA-F]+);?.-\r\n")
		while not count and #buffer <= 1024 do
			local newblock, code = sock:recv(1024 - #buffer)
			if not newblock then
				return nil, code
			end
			buffer = buffer .. newblock
			_, endp, count = buffer:find("^([0-9a-fA-F]+);?.-\r\n")
		end
		count = tonumber(count, 16)
		if not count then
			return nil, -1, "invalid encoding"
		elseif count == 0 then
			return nil
		elseif count + 2 <= #buffer - endp then
			output = buffer:sub(endp+1, endp+count)
			buffer = buffer:sub(endp+count+3)
			return output
		else
			output = buffer:sub(endp+1, endp+count)
			buffer = ""
			if count - #output > 0 then
				local remain, code = sock:recvall(count-#output)
				if not remain then
					return nil, code
				end
				output = output .. remain
				count, code = sock:recvall(2)
			else
				count, code = sock:recvall(count+2-#buffer+endp)
			end
			if not count then
				return nil, code
			end
			return output
		end
	end
end

-- SBE1V1K board stubs: eMMC has no parted-exported disk tree and dockerd is
-- optional, so answer these two wizard endpoints locally instead of proxying
-- (the real backend hangs on docker status without dockerd running).
local function stub_docker_status()
  local dr = "/data/other/docker"
  local f1 = io.popen("uci -q get dockerd.globals.data_root")
  if f1 then
    local v = f1:read("*l")
    f1:close()
    if v and #v > 1 then dr = v end
  end
  local st = "stopped"
  local f2 = io.popen("[ -S /var/run/docker.sock ] && echo 1")
  if f2 then
    local pid = f2:read("*l")
    f2:close()
    if pid and #pid > 0 then st = "running" end
  end
  return '{"result":{"path":"' .. dr .. '","status":"' .. st .. '"}}'
end

local function stub_disk_status()
  local jsonc = require "luci.jsonc"
  local function hkb(kb)
    if kb >= 1073741824 then return string.format("%.1fTB", kb / 1073741824) end
    if kb >= 1048576 then return string.format("%.1fGB", kb / 1048576) end
    if kb >= 1024 then return string.format("%.1fMB", kb / 1024) end
    return string.format("%.1fKB", kb)
  end
  local function stat_kb(path)
    local sv = nixio.fs.statvfs(path)
    if sv and sv.blocks and sv.blocks > 0 then
      local bs = tonumber(sv.frsize or sv.bsize or 4096)
      local tot = math.floor((bs * tonumber(sv.blocks)) / 1024)
      local av = math.floor((bs * tonumber(sv.bavail or sv.bfree or 0)) / 1024)
      local us = math.max(0, tot - av)
      local pc = tot > 0 and math.floor((us * 100) / tot) or 0
      return tot, us, pc
    end
    return 0, 0, 0
  end

  local disks = {}

  -- 1. System config partition (/data) -> shown in "系统根目录"
  local dtot, dus, dpc = stat_kb("/host/data/wiro")
  if dtot > 0 then
    disks[#disks + 1] = {
      name = "ubi22:cfg",
      venderModel = "小米系统配置区 (/data)",
      path = "/dev/ubi22_0",
      total = hkb(dtot),
      size = hkb(dtot),
      used = hkb(dus),
      usage = dpc,
      isSystemRoot = true,
      isDockerRoot = false,
      childrens = { {
        mountPoint = "/data",
        path = "/dev/ubi22_0",
        name = "cfg",
        filesystem = "ubifs",
        total = hkb(dtot),
        used = hkb(dus),
        usage = dpc,
        uuid = "miwifi-data-cfg",
        isSystemRoot = true
      } }
    }
  end

  -- 2. Independent expansion partition (auto-detected Wiro install root) -> shown in "已挂载磁盘"
  local tot, us, pc = stat_kb("/")
  local rdev, rmnt, rfs = "/data/other", "/data/other", "ubifs"
  local rmf = io.open("/proc/mounts", "r")
  if rmf then
    for line in rmf:lines() do
      local d, m, t = line:match("^(%S+)%s+(%S+)%s+(%S+)")
      if m == "/data/other" or m == "/" then
        if d and d ~= "rootfs" and d ~= "overlay" then
          rdev, rfs = d, (t or "ubifs")
          if m == "/data/other" then rmnt = "/data/other"; break end
        end
      end
    end
    rmf:close()
  end
  local rname = rdev:gsub("^/dev/", ""):gsub("^mapper/", "")
  disks[#disks + 1] = {
    name = rname,
    venderModel = "独立扩展分区 · Wiro/iStore",
    path = rdev,
    total = hkb(tot),
    size = hkb(tot),
    used = hkb(us),
    usage = pc,
    isSystemRoot = false,
    isDockerRoot = true,
    childrens = { {
      mountPoint = rmnt,
      path = rdev,
      name = rname,
      filesystem = rfs,
      total = hkb(tot),
      used = hkb(us),
      usage = pc,
      uuid = "wiro-data-other",
      isSystemRoot = false
    } }
  }

  local mf = io.open("/proc/mounts", "r")
  if mf then
    local seen = {}
    for line in mf:lines() do
      local dev, mnt, fstype = line:match("^(%S+)%s+(%S+)%s+(%S+)")
      if dev and mnt and (dev:match("^/dev/sd") or dev:match("^/dev/nvme") or dev:match("^/dev/mmcblk")) then
        if not seen[mnt] and (mnt:match("^/mnt/") or mnt:match("^/extdisks/") or mnt:match("^/tmp/mountd/")) then
          seen[mnt] = true
          local et, eu, ep = stat_kb(mnt)
          if et > 0 then
            local bname = dev:gsub("^/dev/", "")
            disks[#disks + 1] = {
              name = bname,
              venderModel = "外接存储设备 (" .. bname .. ")",
              path = dev,
              total = hkb(et),
              size = hkb(et),
              used = hkb(eu),
              usage = ep,
              isSystemRoot = false,
              isDockerRoot = false,
              childrens = { {
                mountPoint = mnt,
                path = dev,
                name = bname,
                filesystem = fstype,
                total = hkb(et),
                used = hkb(eu),
                usage = ep,
                uuid = "ext-" .. bname,
                isSystemRoot = false
              } }
            }
          end
        end
      end
    end
    mf:close()
  end

  return jsonc.stringify({ result = { disks = disks } })
end

function istore_backend()
  local pre_uri = http.getenv("REQUEST_URI") or ""
  local disk_status = string.find(pre_uri, "nas/disk/status", 1, true)
  local docker_status = string.find(pre_uri, "guide/docker/status", 1, true)
  if disk_status or docker_status then
    -- Answered here, not by istored, so the check the proxy below relies on
    -- (the session forwarded as X-Forwarded-Sid) has to be made here: the
    -- /istore node is a root-level entry without sysauth of its own, and
    -- up to 1.1.3 these two answers went to anyone who asked.
    if not get_session() then
      http.status(401, "Unauthorized")
      return
    end
    http.status(200, "OK")
    http.header("Content-Type", "application/json")
    if disk_status then
      http.write(stub_disk_status())
    else
      http.write(stub_docker_status())
    end
    return
  end

  -- WIRO_BE7200_HOOK_START
  local wcmd = nil
  -- QuickStart system info card reads result.cpuTemperature from the upstream
  -- istored, which cannot read thermal sensors on Xiaomi stock kernels and
  -- returns 0. Let the response pass through, then inject the real value from
  -- the model-agnostic wiro thermal adapter below (see inject_temp).
  local inject_temp = string.find(pre_uri, "system/status", 1, true) and true or false
  if string.find(pre_uri, "network/port/list", 1, true) then
    wcmd = "port_list"
  elseif string.find(pre_uri, "network/interface/config", 1, true) then
    wcmd = "interface_config"
  elseif string.find(pre_uri, "lanctrl/listDevices", 1, true) then
    wcmd = "list_devices"
  elseif string.find(pre_uri, "u/network/statistics", 1, true) then
    wcmd = "net_stats"
  end
  if wcmd and nixio.fs.access("/usr/libexec/wiro-be7200-istore", "x") then
    if not get_session() then
      http.status(401, "Unauthorized")
      return
    end
    local wp = io.popen("/usr/libexec/wiro-be7200-istore " .. wcmd .. " 2>/dev/null")
    local wout = wp and wp:read("*a") or ""
    if wp then wp:close() end
    if wout and #wout > 2 then
      http.status(200, "OK")
      http.header("Content-Type", "application/json; charset=utf-8")
      http.write(wout)
      return
    end
  end
  -- WIRO_BE7200_HOOK_END

  local sock = nixio.connect("127.0.0.1", ISTOREOS_PORT)
  if not sock then
    http.status(500, "connect failed")
    return
  end
  local input = {}
  input[#input+1] = http.getenv("REQUEST_METHOD") .. " " .. http.getenv("REQUEST_URI") .. " HTTP/1.1"
  local req = http.context.request
  local start = "HTTP_"
  local start_len = string.len(start)
  local ctype = http.getenv("CONTENT_TYPE")
  if ctype then
    input[#input+1] = "Content-Type: " .. ctype
  end
  for k, v in pairs(req.message.env) do
    if string.sub(k, 1, start_len) == start and not string.find(k, "FORWARDED") then
      input[#input+1] = string.sub(k, start_len+1, string.len(k)) .. ": " .. v
    end
  end
  local sid, sdat = get_session()
  if sdat ~= nil then
    input[#input+1] = "X-Forwarded-Sid: " .. sid
    input[#input+1] = "X-Forwarded-Token: " .. sdat.token
  end
  -- input[#input+1] = "X-Forwarded-For: " .. http.getenv("REMOTE_HOST") ..":".. http.getenv("REMOTE_PORT")
  local num = tonumber(http.getenv("CONTENT_LENGTH")) or 0
  input[#input+1] = "Content-Length: " .. tostring(num)
  input[#input+1] = "\r\n"
  local source = ltn12.source.cat(ltn12.source.string(table.concat(input, "\r\n")), http.source())
  local ret = ltn12.pump.all(source, sink_socket(sock, "write sock error"))
  if ret ~= 1 then
    sock:close()
    http.status(500, "proxy error")
    return
  end

  local linesrc = sock:linesource()
  local line, code, error = linesrc()
  if not line then
    sock:close()
    http.status(500, "response parse failed")
    return
  end

  local protocol, status, msg = line:match("^([%w./]+) ([0-9]+) (.*)")
  if not protocol then
    sock:close()
    http.status(500, "response protocol error")
    return
  end
  num = tonumber(status) or 0
  http.status(num, msg)

  local chunked = 0
  line = linesrc()
  while line and line ~= "" do
    local key, val = line:match("^([%w-]+)%s?:%s?(.*)")
    if key and key ~= "Status" then
      if key == "Transfer-Encoding" and val == "chunked" then
        chunked = 1
      end
      if key ~= "Connection" and key ~= "Transfer-Encoding" and key ~= "Content-Length" then
        http.header(key, val)
      end
    end
    line = linesrc()
  end
  if not line then
    sock:close()
    http.status(500, "parse header failed")
    return
  end

  local body_buffer = linesrc(true)
  local enrich_qs = (num == 200) and string.find(pre_uri, "lanctrl/listDevices", 1, true) and nixio.fs.access("/usr/share/wiro/enrich_clients.uc", "x")
  -- Both the client enrichment and the temperature injection need the full
  -- body buffered before writing it back to the client.
  local need_buffer = enrich_qs or ((num == 200) and inject_temp)
  if need_buffer then
    local chunks = {}
    local sink = ltn12.sink.table(chunks)
    if chunked == 1 then
      ltn12.pump.all(chunksource(sock, body_buffer), sink)
    else
      local body_source = ltn12.source.cat(ltn12.source.string(body_buffer), sock:blocksource())
      ltn12.pump.all(body_source, sink)
    end
    sock:close()
    local raw_body = table.concat(chunks)

    -- WIRO: inject live CPU temperature into the QuickStart system status.
    -- Replace the existing cpuTemperature value (or insert it if absent),
    -- leaving every other field from istored untouched.
    if inject_temp then
      local temp = nil
      if nixio.fs.access("/usr/libexec/wiro-be7200-istore", "x") then
        local tp = io.popen("/usr/libexec/wiro-be7200-istore system_status 2>/dev/null")
        local tout = tp and tp:read("*a") or ""
        if tp then tp:close() end
        temp = tout:match('"cpuTemperature"%s*:%s*(%-?%d+)')
      end
      if temp then
        local patched = raw_body:gsub('("cpuTemperature"%s*:%s*)%-?%d+', '%1' .. temp, 1)
        if patched == raw_body then
          -- field not present: insert it right after the opening of result
          patched = raw_body:gsub('("result"%s*:%s*%b{})', function(res)
            return res:gsub('}%s*$', ', "cpuTemperature":' .. temp .. '}')
          end, 1)
        end
        http.write(patched)
        return
      end
      http.write(raw_body)
      return
    end

    local tmp_in = "/tmp/wiro_qs_in_" .. tostring(nixio.getpid()) .. ".json"
    local wf = io.open(tmp_in, "w")
    if wf then
      wf:write(raw_body)
      wf:close()
      local p = io.popen("/usr/share/wiro/enrich_clients.uc --quickstart < " .. tmp_in .. " 2>/dev/null")
      local enriched = p and p:read("*a") or nil
      if p then p:close() end
      os.remove(tmp_in)
      if enriched and #enriched > 2 then
        http.write(enriched)
        return
      end
    end
    http.write(raw_body)
    return
  end

  if chunked == 1 then
    ltn12.pump.all(chunksource(sock, body_buffer), http.write)
  else
    local body_source = ltn12.source.cat(ltn12.source.string(body_buffer), sock:blocksource())
    ltn12.pump.all(body_source, http.write)
  end

  sock:close()
end
