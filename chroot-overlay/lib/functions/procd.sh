# Signature: orangeyoo@50848 | Version: orangeyoo@mi
# Wiro Chroot procd.sh Shim — Full USE_PROCD=1 service lifecycle support without PID 1 procd.
# Enables 95%+ of OpenWrt / iStore plugins (FastNet, Lucky, AdGuardHome, DDNS-Go, Alist, frpc, etc.)
# to natively start/stop/restart via standard /etc/init.d/<service>.

export PATH="/usr/sbin:/usr/bin:/sbin:/bin:${PATH:-}"
[ -f /usr/share/libubox/jshn.sh ] && . /usr/share/libubox/jshn.sh

PROCD_RUN_DIR="/tmp/run"
PROCD_LOG_DIR="/tmp/log"

_wiro_procd_sq() {
    printf "'"
    printf '%s' "$1" | sed "s/'/'\\\\''/g"
    printf "'"
}

procd_lock() { return 0; }
procd_open_trigger() { return 0; }
procd_close_trigger() { return 0; }
procd_add_reload_trigger() { return 0; }
procd_add_reload_interface_trigger() { return 0; }
procd_add_reload_mount_trigger() { return 0; }
procd_add_interface_trigger() { return 0; }
procd_add_raw_trigger() { return 0; }
procd_add_config_trigger() { return 0; }
procd_add_validation() { return 0; }
procd_open_validate() { return 0; }
procd_close_validate() { return 0; }
procd_open_data() { return 0; }
procd_close_data() { return 0; }
procd_set_config_changed() { return 0; }
procd_add_jail() { return 0; }
procd_add_jail_mount() { return 0; }
procd_add_jail_mount_rw() { return 0; }
procd_send_signal() {
    local svc="$1"
    local sig="${3:-HUP}"
    for pf in "$PROCD_RUN_DIR/procd_${svc}"_*.pid; do
        [ -f "$pf" ] || continue
        local p="$(cat "$pf" 2>/dev/null)"
        [ -n "$p" ] && kill "-${sig}" "$p" 2>/dev/null || true
    done
}

procd_kill() {
    local svc="$1"
    local inst="${2:-*}"
    for pf in "$PROCD_RUN_DIR/procd_${svc}_"${inst}.pid; do
        [ -f "$pf" ] || continue
        local p="$(cat "$pf" 2>/dev/null)"
        if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then
            kill "$p" 2>/dev/null || true
            sleep 1
            kill -0 "$p" 2>/dev/null && kill -9 "$p" 2>/dev/null || true
        fi
        rm -f "$pf"
    done
    return 0
}

procd_running() {
    local svc="$1"
    local inst="${2:-*}"
    for pf in "$PROCD_RUN_DIR/procd_${svc}_"${inst}.pid; do
        [ -f "$pf" ] || continue
        local p="$(cat "$pf" 2>/dev/null)"
        if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then
            return 0
        fi
    done
    return 1
}

procd_open_service() {
    _WIRO_SVC="$1"
    _WIRO_INST_IDX=0
    mkdir -p "$PROCD_RUN_DIR" "$PROCD_LOG_DIR"
    procd_kill "$_WIRO_SVC"
}

procd_close_service() {
    return 0
}

procd_open_instance() {
    _WIRO_INST_IDX=$(( ${_WIRO_INST_IDX:-0} + 1 ))
    _WIRO_INST="${1:-instance${_WIRO_INST_IDX}}"
    _WIRO_CMD=""
    _WIRO_ENV=""
    _WIRO_PIDFILE=""
    _WIRO_USER=""
    _WIRO_GROUP=""
}

procd_set_param() {
    local type="$1"; shift
    case "$type" in
        command)
            _WIRO_CMD=""
            for a in "$@"; do
                _WIRO_CMD="${_WIRO_CMD} $(_wiro_procd_sq "$a")"
            done
            ;;
        env)
            _WIRO_ENV=""
            for e in "$@"; do
                _WIRO_ENV="${_WIRO_ENV} $(_wiro_procd_sq "$e")"
            done
            ;;
        pidfile)
            _WIRO_PIDFILE="$1"
            ;;
        user)
            _WIRO_USER="$1"
            ;;
        group)
            _WIRO_GROUP="$1"
            ;;
    esac
}

procd_append_param() {
    local type="$1"; shift
    case "$type" in
        command)
            for a in "$@"; do
                _WIRO_CMD="${_WIRO_CMD} $(_wiro_procd_sq "$a")"
            done
            ;;
        env)
            for e in "$@"; do
                _WIRO_ENV="${_WIRO_ENV} $(_wiro_procd_sq "$e")"
            done
            ;;
    esac
}

procd_close_instance() {
    [ -n "$_WIRO_CMD" ] || return 0
    local svc="${_WIRO_SVC:-service}"
    local inst="${_WIRO_INST:-main}"
    local logf="$PROCD_LOG_DIR/procd_${svc}.log"
    local pidf="$PROCD_RUN_DIR/procd_${svc}_${inst}.pid"
    local cred=""
    if [ -n "$_WIRO_USER" ] || [ -n "$_WIRO_GROUP" ]; then
        cred="${_WIRO_USER:-0}${_WIRO_GROUP:+:${_WIRO_GROUP}}"
    fi
    if [ -n "$cred" ] && [ -x /sbin/start-stop-daemon ]; then
        local qcred="$(_wiro_procd_sq "$cred")"
        if [ -n "$_WIRO_ENV" ]; then
            ( eval "exec /sbin/start-stop-daemon -S -c ${qcred} -x /usr/bin/env --${_WIRO_ENV}${_WIRO_CMD}" ) >> "$logf" 2>&1 </dev/null &
        else
            ( eval "exec /sbin/start-stop-daemon -S -c ${qcred} -x /usr/bin/env --${_WIRO_CMD}" ) >> "$logf" 2>&1 </dev/null &
        fi
    elif [ -n "$_WIRO_ENV" ]; then
        ( eval "exec env${_WIRO_ENV}${_WIRO_CMD}" ) >> "$logf" 2>&1 </dev/null &
    else
        ( eval "exec${_WIRO_CMD}" ) >> "$logf" 2>&1 </dev/null &
    fi
    local pid=$!
    echo "$pid" > "$pidf"
    [ -n "$_WIRO_PIDFILE" ] && echo "$pid" > "$_WIRO_PIDFILE" 2>/dev/null || true
}

_procd_ubus_call() { return 0; }

procd_add_mdns() { return 0; }
procd_get_mountpoints() { return 0; }
procd_add_action_mount_trigger() { return 0; }

uci_validate_section() {
    local _package="$1"
    local _type="$2"
    local _name="$3"
    local _result
    shift 3
    if [ -x /sbin/validate_data ]; then
        _result="$(/sbin/validate_data "$_package" "$_type" "$_name" "$@" 2>/dev/null)"
        eval "$_result"
        return $?
    fi
    return 0
}

uci_load_validate() {
    local _package="$1"
    local _type="$2"
    local _name="$3"
    local _function="$4"
    local _option
    local _result
    shift 4
    if [ -x /sbin/validate_data ]; then
        _result="$(/sbin/validate_data "$_package" "$_type" "$_name" "$@" 2>/dev/null)"
        eval "$_result"
        [ -n "$_function" ] && "$_function" "$_name" "$?"
    else
        [ -n "$_function" ] && "$_function" "$_name" 0
    fi
}
