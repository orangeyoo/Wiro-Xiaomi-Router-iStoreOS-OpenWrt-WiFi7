module("luci.controller.istorex", package.seeall)

function index()
    if luci.sys.call("pgrep quickstart >/dev/null") == 0 then
        entry({"admin", "istorex"}, call("istorex_template")).leaf = true
        if nixio.fs.access("/usr/lib/lua/luci/view/istorex/main_dev.htm") then
            entry({"admin", "istorex_dev"}, call("istorex_template_dev")).leaf = true
        end
    else
        entry({"admin", "istorex"}, call("redirect_fallback")).leaf = true
    end
    entry({"admin", "istorex_api", "status"}, call("istorex_api_status")).dependent = false
    entry({"admin", "istorex_api", "update"}, call("istorex_api_update")).dependent = false
    entry({"admin", "istorex_api", "upload-bg"}, call("istorex_api_uploadbg")).dependent = false
end

local function user_id()
    local jsonc = require "luci.jsonc"
    local fs = require "nixio.fs"
    local data = fs.readfile("/etc/.app_store.id")
    local id
    if data ~= nil then
        id = jsonc.parse(data)
    end
    if id == nil then
        fs.unlink("/etc/.app_store.id")
        id = { arch = "", uid = "" }
    end
    id.version = (fs.readfile("/etc/.app_store.version") or "?"):gsub("[\r\n]", "")
    return id
end

function get_config_data()
    local uci = require "luci.model.uci".cursor()
    return {
        model = uci:get_first("istorex", "istorex", "model"),
        enabled = uci:get_first("istorex", "istorex", "enabled"),
    }
end

function get_params()
    local config = get_config_data()
    return {
        prefix = luci.dispatcher.build_url(unpack({ "admin", "istorex" })),
        id = user_id(),
        model = config.model,
    }
end

function get_dev_params()
    local config = get_config_data()
    return {
        prefix = luci.dispatcher.build_url(unpack({ "admin", "istorex_dev" })),
        id = user_id(),
        model = config.model,
    }
end

function redirect_fallback()
    luci.http.redirect(luci.dispatcher.build_url("admin", "status"))
end

function istorex_template()
    luci.template.render("istorex/main", get_params())
end

function istorex_template_dev()
    luci.template.render("istorex/main_dev", get_dev_params())
end

function istorex_api_status()
    local result = get_config_data()
    luci.http.prepare_content("application/json")
    luci.http.write_json({
        success = 0,
        result = result,
    })
end

function istorex_api_update()
    local http = require "luci.http"
    if not require("luci.model.istore_write_auth").check() then
        http.status(401, "Unauthorized")
        http.prepare_content("application/json")
        http.write_json({ success = 401, error = "unauthorized" })
        return
    end
    local jsonc = require "luci.jsonc"
    local uci = require "luci.model.uci".cursor()
    local req = jsonc.parse(http.content() or "")
    local data = {}
    if type(req) ~= "table" or type(req.model) ~= "string" or
       (req.model ~= "router" and req.model ~= "wizard") then
        data.error = "invalid request"
    else
        uci:set("istorex", "@istorex[0]", "model", req.model)
        uci:commit("istorex")
        data.success = 0
    end
    http.prepare_content("application/json")
    http.write_json(data)
end

function istorex_api_uploadbg()
    local http = require "luci.http"
    if not require("luci.model.istore_write_auth").check() then
        http.status(401, "Unauthorized")
        http.prepare_content("application/json")
        http.write_json({ success = 401, error = "unauthorized" })
        return
    end
    local fs = require "nixio.fs"
    local fd
    local finished = false
    local tmpdir = "/www/luci-static/istorex/image"
    local filename = ""
    fs.mkdirr(tmpdir)
    http.setfilehandler(
        function(meta, chunk, eof)
            if not fd and meta then
                filename = fs.basename(meta.file or "bg.gif")
                fd = io.open(tmpdir .. "/bg.gif", "wb")
            end
            if fd and chunk then
                fd:write(chunk)
            end
            if fd and eof then
                fd:close()
                fd = nil
                finished = true
            end
        end
    )
    http.formvalue("file")
    if fd then fd:close() end
    http.prepare_content("application/json")
    http.write_json({
        success = finished,
        result = { filename = filename }
    })
end
