'use strict';
'require view';
'require rpc';
'require ui';
'require poll';

var callAdgStatus = rpc.declare({
	object: 'wiro',
	method: 'adg_status',
	expect: {}
});

var callAdgCtl = rpc.declare({
	object: 'wiro',
	method: 'adg_ctl',
	params: ['action'],
	expect: {}
});

function pillStyle(active) {
	return [
		'display:inline-flex;align-items:center;gap:8px;padding:7px 16px;border-radius:999px;cursor:pointer;font-weight:600;font-size:13px;border:1px solid ',
		active ? '#2dce89;background:rgba(45,206,137,0.14);color:#1f9d6b;' : '#d1d7e0;background:rgba(0,0,0,0.03);color:#666;',
		'transition:all .18s ease;user-select:none;'
	].join('');
}

function dotStyle(active) {
	return 'width:9px;height:9px;border-radius:50%;display:inline-block;background:' + (active ? '#2dce89' : '#adb5bd') + ';';
}

return view.extend({
	load: function() {
		return callAdgStatus();
	},

	renderCard: function(st) {
		var self = this;
		var running = !!st.running;
		var enabled = !!st.enabled;
		var initialized = !!st.initialized;
		var dnsRedir = !!st.dns_redirect;
		var webPort = st.web_port || '3000';
		var dnsPort = st.dns_port || '';
		var panelUrl = 'http://' + window.location.hostname + ':' + webPort + '/';

		var doAction = function(act) {
			return callAdgCtl(act).then(function(res) {
				if (res && res.ok === false) {
					ui.addNotification(null, E('p', {}, res.msg || '操作失败'), 'warning');
				} else if (res && res.msg) {
					ui.addNotification(null, E('p', {}, res.msg), 'info');
				}
				return callAdgStatus().then(function(nst) {
					var root = document.getElementById('wiro-adg-root');
					if (root) {
						root.innerHTML = '';
						root.appendChild(self.renderCard(nst));
					}
				});
			}).catch(function(err) {
				ui.addNotification(null, E('p', {}, '请求失败: ' + err), 'error');
			});
		};

		var badgeText = !running ? '未运行' : (initialized ? ('运行中 (PID ' + (st.pid || '-') + ')') : '运行中 · 待完成首次初始化向导');
		var badgeBg = !running ? '#8898aa' : (initialized ? '#2dce89' : '#fb6340');

		return E('div', {}, [
			E('div', { 'class': 'cbi-section', 'style': 'padding:20px 24px;' }, [
				E('div', { 'style': 'display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:14px;margin-bottom:18px;' }, [
					E('div', {}, [
						E('div', { 'style': 'display:flex;align-items:center;gap:10px;' }, [
							E('h3', { 'style': 'margin:0;font-size:18px;' }, 'AdGuard Home 去广告与 DNS 防护'),
							E('span', {
								'style': 'display:inline-block;padding:3px 11px;border-radius:999px;font-size:12px;font-weight:600;color:#fff;background:' + badgeBg + ';'
							}, badgeText)
						]),
						E('p', { 'style': 'margin:6px 0 0 0;color:#6c757d;font-size:13px;' },
							'深度适配小米原厂系统：配置文件持久化保存于 ' + (st.yaml || '/etc/adguardhome.yaml') + '，支持 LAN 53 端口透明接管并保留局域网每台终端真实 IP。')
					]),
					E('div', { 'style': 'display:flex;flex-wrap:wrap;gap:8px;' }, [
						running ? E('a', {
							'class': 'cbi-button cbi-button-apply',
							'href': panelUrl,
							'target': '_blank',
							'rel': 'noopener noreferrer',
							'style': 'text-decoration:none;font-weight:600;'
						}, initialized ? ('打开 AdGuard Home 管理面板 (:' + webPort + ')') : ('进入首次初始化向导 (:' + webPort + ')')) : E('span'),
						!running
							? E('button', { 'class': 'cbi-button cbi-button-save', 'click': function() { doAction('start'); } }, '启动服务')
							: E('button', { 'class': 'cbi-button cbi-button-action', 'click': function() { doAction('restart'); } }, '重启服务'),
						running
							? E('button', { 'class': 'cbi-button cbi-button-reset', 'click': function() { doAction('stop'); } }, '停止服务')
							: E('span')
					])
				]),

				E('div', { 'style': 'display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:12px;margin-bottom:18px;' }, [
					E('div', { 'style': 'padding:12px 16px;border-radius:10px;background:rgba(94,114,228,0.07);' }, [
						E('div', { 'style': 'font-size:12px;color:#6c757d;' }, 'Web 管理端口'),
						E('div', { 'style': 'font-size:16px;font-weight:700;margin-top:4px;' }, ':' + webPort + (initialized ? ' (已初始化)' : ' (初始化向导)'))
					]),
					E('div', { 'style': 'padding:12px 16px;border-radius:10px;background:rgba(94,114,228,0.07);' }, [
						E('div', { 'style': 'font-size:12px;color:#6c757d;' }, 'DNS 监听端口'),
						E('div', { 'style': 'font-size:16px;font-weight:700;margin-top:4px;' }, dnsPort ? (':' + dnsPort) : '待在向导中设置 (推荐 5353)')
					]),
					E('div', { 'style': 'padding:12px 16px;border-radius:10px;background:rgba(94,114,228,0.07);' }, [
						E('div', { 'style': 'font-size:12px;color:#6c757d;' }, '全屋 DNS 接管状态'),
						E('div', { 'style': 'font-size:16px;font-weight:700;margin-top:4px;color:' + (dnsRedir ? '#1f9d6b' : '#6c757d') + ';' },
							dnsRedir ? ('已接管 (LAN :53 → :' + dnsPort + ')') : '未开启 (当前走小米原厂 DNS)')
					])
				]),

				E('div', { 'style': 'display:flex;flex-wrap:wrap;gap:14px;align-items:center;padding-top:10px;border-top:1px solid rgba(0,0,0,0.06);' }, [
					E('div', {
						'style': pillStyle(enabled),
						'click': function() { doAction(enabled ? 'disable' : 'enable'); }
					}, [
						E('span', { 'style': dotStyle(enabled) }),
						E('span', {}, '开机自动启动：' + (enabled ? '已开启' : '已关闭'))
					]),
					E('div', {
						'style': pillStyle(dnsRedir),
						'click': function() { doAction(dnsRedir ? 'dns_off' : 'dns_on'); }
					}, [
						E('span', { 'style': dotStyle(dnsRedir) }),
						E('span', {}, '接管全屋 DNS 广告过滤：' + (dnsRedir ? '已开启' : '点击开启'))
					])
				])
			]),

			E('div', { 'class': 'cbi-section', 'style': 'padding:16px 24px;' }, [
				E('h4', { 'style': 'margin:0 0 8px 0;font-size:15px;' }, '小米路由器专属配置说明（必看）'),
				E('ol', { 'style': 'margin:0;padding-left:18px;line-height:1.8;font-size:13px;color:#495057;' }, [
					E('li', {}, '首次安装后点击上方「进入首次初始化向导 (:3000)」按钮，在向导中将「网页管理界面」端口保持为 3000（切勿改为 80 或 8899）。'),
					E('li', {}, '由于 53 端口已被小米原厂系统 dnsmasq 占用，向导中的「DNS 服务器」监听端口请填写 5353（报错端口占用时改填 5353 即可立即通过）。'),
					E('li', {}, '完成向导后回到本页，点击开启「接管全屋 DNS 广告过滤」胶囊按钮，局域网所有手机/电脑的 DNS 请求会自动透明转发给 AdGuard Home，且能在 AdGuard Home 后台看到每台终端的真实内网 IP；关闭或停止服务时秒回小米原厂 DNS，绝不断网。')
				])
			])
		]);
	},

	render: function(st) {
		var self = this;
		var root = E('div', { 'id': 'wiro-adg-root', 'class': 'cbi-map' }, [
			this.renderCard(st || {})
		]);

		poll.add(function() {
			return callAdgStatus().then(function(nst) {
				var el = document.getElementById('wiro-adg-root');
				if (el) {
					el.innerHTML = '';
					el.appendChild(self.renderCard(nst || {}));
				}
			});
		}, 6);

		return root;
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
