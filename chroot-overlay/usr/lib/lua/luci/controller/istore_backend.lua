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
  local has_docker = nixio.fs.access("/var/run/docker.sock")

  -- 1. System config partition (/data) -> dynamically detect real UBIFS/MTD device from /proc/mounts
  local dtot, dus, dpc = stat_kb("/host/data/wiro")
  if dtot > 0 then
    local ddev, dfs = "data:cfg", "ubifs"
    local dmf = io.open("/proc/mounts", "r")
    if dmf then
      for line in dmf:lines() do
        local d, m, t = line:match("^(%S+)%s+(%S+)%s+(%S+)")
        if m == "/data" or m == "/host/data/wiro" then
          if d and d ~= "" then ddev, dfs = d, (t or "ubifs"); break end
        end
      end
      dmf:close()
    end
    local dname = ddev:gsub("^/dev/", "")
    disks[#disks + 1] = {
      name = dname,
      venderModel = "小米系统配置区 (/data)",
      path = ddev,
      total = hkb(dtot),
      size = hkb(dtot),
      used = hkb(dus),
      usage = dpc,
      isSystemRoot = true,
      isDockerRoot = false,
      childrens = { {
        mountPoint = "/data",
        path = ddev,
        name = dname,
        filesystem = dfs,
        total = hkb(dtot),
        used = hkb(dus),
        usage = dpc,
        uuid = "miwifi-data-cfg",
        isSystemRoot = true
      } }
    }
  end

  -- 2. Wiro rootfs storage (auto-detected: /data/other on 512MB Pro models, or USB/M.2 ext4 on <512MB models)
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
    isDockerRoot = has_docker,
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

local function read_cpu_temp_c()
  local fs = require "nixio.fs"
  local best = nil
  local iter = fs.dir("/sys/class/thermal")
  if iter then
    for entry in iter do
      if entry:match("^thermal_zone%d+$") then
        local raw = fs.readfile("/sys/class/thermal/" .. entry .. "/temp")
        local v = raw and tonumber((raw:gsub("%s+", "")))
        if v and v > 0 then
          local c
          if v < 200 then
            c = v
          elseif v < 1500 then
            c = v / 10
          else
            c = v / 1000
          end
          if c >= 5 and c <= 150 then
            if not best or c > best then best = c end
          end
        end
      end
    end
  end
  return best and math.floor(best + 0.5) or 0
end

function istore_backend()
  local pre_uri = http.getenv("REQUEST_URI") or ""
  local req_method = http.getenv("REQUEST_METHOD") or "GET"
  local disk_status = (req_method == "GET") and string.find(pre_uri, "nas/disk/status", 1, true)
  local cpu_temp = (req_method == "GET") and string.find(pre_uri, "system/cpu/temperature", 1, true)
  if disk_status or cpu_temp then
    if not get_session() then
      http.status(401, "Unauthorized")
      return
    end
    http.status(200, "OK")
    http.header("Content-Type", "application/json")
    if disk_status then
      http.write(stub_disk_status())
    else
      local jsonc = require "luci.jsonc"
      http.write(jsonc.stringify({ success = 0, result = { temperature = read_cpu_temp_c() } }))
    end
    return
  end

  -- WIRO_BE7200_HOOK_START (GET-only hooks; let quickstart:3038 handle port_list, interface_config & docker_status natively)
  local wcmd = nil
  if req_method == "GET" then
    if string.find(pre_uri, "lanctrl/listDevices", 1, true) then
      wcmd = "list_devices"
    elseif string.find(pre_uri, "network/statistics", 1, true) then
      wcmd = "net_stats"
    end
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
      input[#input+1] = string.sub(k, start_len+1, string.len(k)):gsub("_", "-") .. ": " .. v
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
  local patch_sys_status = (num == 200) and (req_method == "GET") and string.find(pre_uri, "system/status", 1, true)
  local filter_ports = (num == 200) and (req_method == "GET") and (
    string.find(pre_uri, "network/port/list", 1, true) or
    string.find(pre_uri, "network/interface/config", 1, true)
  )
  if patch_sys_status or filter_ports then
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
    local jsonc = require "luci.jsonc"
    local parsed = jsonc.parse(raw_body)
    if patch_sys_status and type(parsed) == "table" and type(parsed.result) == "table" then
      local cur_t = tonumber(parsed.result.cpuTemperature) or 0
      if cur_t < 5 then
        local real_t = read_cpu_temp_c()
        if real_t > 0 then
          parsed.result.cpuTemperature = real_t
          http.write(jsonc.stringify(parsed))
          return
        end
      end
      http.write(raw_body)
      return
    end
    local function is_virtual_port(name)
      if type(name) ~= "string" then return false end
      return name:match("^soc%d") or name:match("^wifi%d") or name:match("^wl%d")
          or name:match("^miwifi") or name == "lo" or name:match("^docker")
          or name:match("^veth") or name:match("^tailscale") or name:match("^br%-")
    end
    local function clean_port_list(arr)
      if type(arr) ~= "table" then return arr end
      local out = {}
      for _, p in ipairs(arr) do
        if type(p) == "table" then
          local pn = p.name or p.device or p.portName
          if not is_virtual_port(pn) then
            if p.linkState ~= nil and p.linkState ~= "UP" then
              p.linkSpeed = ""
              p.duplex = ""
            end
            out[#out + 1] = p
          end
        else
          out[#out + 1] = p
        end
      end
      return out
    end
    if type(parsed) == "table" and type(parsed.result) == "table" then
      if type(parsed.result.devices) == "table" then
        parsed.result.devices = clean_port_list(parsed.result.devices)
        http.write(jsonc.stringify(parsed))
        return
      elseif #parsed.result > 0 and type(parsed.result[1]) == "table" then
        parsed.result = clean_port_list(parsed.result)
        http.write(jsonc.stringify(parsed))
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
