'use strict';
'require view';
'require rpc';

var callNetDump = rpc.declare({ object: 'network.interface', method: 'dump', expect: { interface: [] } });

return view.extend({
	load: function() { return callNetDump(); },

	render: function(ifaces) {
		var list = Array.isArray(ifaces) ? ifaces : [];
		var miBase = 'http://' + window.location.hostname + '/';

		var rows = [
			E('tr', { 'class': 'tr table-titles' }, [
				E('th', { 'class': 'th' }, '接口'),
				E('th', { 'class': 'th' }, '设备'),
				E('th', { 'class': 'th' }, '协议'),
				E('th', { 'class': 'th' }, 'IPv4 地址'),
				E('th', { 'class': 'th' }, '状态')
			])
		];
		list.forEach(function(it) {
			var ip = (it['ipv4-address'] && it['ipv4-address'][0]) ? (it['ipv4-address'][0].address + '/' + it['ipv4-address'][0].mask) : '-';
			rows.push(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td' }, E('strong', {}, String(it.interface || '').toUpperCase())),
				E('td', { 'class': 'td', 'style': 'font-family:monospace' }, it.l3_device || it.device || '-'),
				E('td', { 'class': 'td' }, it.proto || '-'),
				E('td', { 'class': 'td', 'style': 'font-family:monospace' }, ip),
				E('td', { 'class': 'td' }, E('span', { 'style': 'color:#2dce89;font-weight:700' }, it.up ? '运行中' : '未连接'))
			]));
		});

		return E('div', { 'class': 'cbi-map' }, [
			E('h2', {}, '小米原厂网络与硬件加速（防冲突托管）'),
			E('div', { 'class': 'cbi-map-descr' }, '为确保 4×2.5G 线速、高通闭源 PPE 硬件卸载、Wi-Fi 7 与米家 Mesh 零冲突，WAN 拨号、LAN/DHCP、端口转发 (NAT) 与防火墙规则统一由小米原厂系统唯一管理，Wiro 不再重复接管。'),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, '当前实时网络接口（只读同步自宿主机）'),
				E('table', { 'class': 'table' }, rows)
			]),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, '高通 IPQ5424 原厂硬件加速引擎'),
				E('div', { 'class': 'cbi-section-descr' }, '已由小米原厂 6.6.47 内核自动接管高通闭源 PPE / ECM / SFE 硬件加速，无需开启开源版 TurboACC，满血跑满 2.5G 与 Wi-Fi 7。')
			]),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, '一键跳转小米原厂设置'),
				E('div', { 'style': 'display:flex;gap:10px;flex-wrap:wrap;padding:6px 0' }, [
					E('a', { 'class': 'btn cbi-button cbi-button-apply', 'href': miBase, 'target': '_blank' }, '上网设置 (WAN / 拨号 / DHCP) ↗'),
					E('a', { 'class': 'btn cbi-button cbi-button-action', 'href': miBase, 'target': '_blank' }, '端口转发 (NAT) / 防火墙 / Mesh ↗'),
					E('a', { 'class': 'btn cbi-button cbi-button-neutral', 'href': '/cgi-bin/luci/admin/status/nftables' }, '查看宿主机实时防火墙规则 (iptables) →')
				])
			])
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
