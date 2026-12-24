-- Signature: orangeyoo@50848 | Version: orangeyoo@mi
-- Hardened tasks-lib.lua: strict task_id whitelist, shellquote, no FD leak.

module("luci.controller.tasks-lib", package.seeall)

local function valid_task_id(id)
  return type(id) == "string" and id ~= "" and id:match("^[%w_%-]+$") ~= nil
end

function index()
  entry({"admin", "system", "tasks"}, call("tasks_status")).dependent = false
  entry({"admin", "system", "tasks", "status"}, call("tasks_status")).dependent = false
  entry({"admin", "system", "tasks", "log"}, call("tasks_log")).dependent = false
  entry({"admin", "system", "tasks", "stop"}, post("tasks_stop")).dependent = false
end

function tasks_status()
  local taskd = require("luci.model.tasks")
  local task_id = luci.http.formvalue("task_id") or ""
  if task_id ~= "" and not valid_task_id(task_id) then
    luci.http.status(400, "Bad Request")
    luci.http.write("invalid task_id")
    return
  end
  local status = taskd.status(task_id)
  luci.http.prepare_content("application/json")
  luci.http.write_json(status)
end

function tasks_log()
  local ltn12 = require("luci.ltn12")
  local nixio = require("nixio")
  local task_id = luci.http.formvalue("task_id") or ""
  if not valid_task_id(task_id) then
    luci.http.status(400, "Bad Request")
    luci.http.write("invalid task_id")
    return
  end
  local offset = tonumber(luci.http.formvalue("offset")) or 0
  if offset < 0 then offset = 0 end
  local wait = 100
  local logpath = "/var/log/tasks/" .. task_id .. ".log"
  local logfd = io.open(logpath, "rb")
  if logfd == nil then
    luci.http.status(404, "Not Found")
    luci.http.write("log not found")
    return
  end
  local size = logfd:seek("end") or 0
  if size < offset then
    logfd:close()
    luci.http.status(205, "Reset Content")
    luci.http.write("reset offset")
    return
  end

  local i = 0
  while i < wait do
    if size > offset then
      break
    end
    nixio.nanosleep(0, 10000000)
    size = logfd:seek("end") or 0
    i = i + 1
  end
  if i == wait then
    logfd:close()
    luci.http.status(204, "No Content")
    luci.http.prepare_content("application/octet-stream")
    return
  end
  logfd:seek("set", offset)

  local write_log = function()
    local buffer = logfd:read(4096)
    if buffer and #buffer > 0 then
      return buffer
    else
      logfd:close()
      return nil
    end
  end

  luci.http.prepare_content("application/octet-stream")
  ltn12.pump.all(write_log, luci.http.write)
end

function tasks_stop()
  local sys = require("luci.sys")
  local util = require("luci.util")
  local nixio = require("nixio")
  local task_id = luci.http.formvalue("task_id") or ""
  if not valid_task_id(task_id) then
    luci.http.status(400, "Bad Request")
    luci.http.write("invalid task_id")
    return
  end
  if sys.call("/etc/init.d/tasks task_del " .. util.shellquote(task_id) .. " >/dev/null 2>&1") ~= 0 then
    nixio.nanosleep(2, 10000000)
  end
  luci.http.status(204, "No Content")
end
