/* Signature: orangeyoo@50848 | Version: orangeyoo@mi */
'use strict';
'require view';
'require rpc';
'require ui';

var callClients = rpc.declare({ object: 'wiro', method: 'clients', expect: { clients: [] } });
var callRename = rpc.declare({ object: 'wiro', method: 'rename_client', params: ['mac', 'name'] });

return view.extend({
	load: function() { return callClients(); },

	render: function(list) {
		list = Array.isArray(list) ? list : [];

		var tbody = E('tbody', {});
		function renderRows(filter) {
			tbody.innerHTML = '';
			var q = (filter || '').trim().toLowerCase();
			var items = list.filter(function(c) {
				if (!q) return true;
				return [c.ip, c.mac, c.vendor, c.hostname, c.alias].some(function(v) {
					return String(v || '').toLowerCase().indexOf(q) !== -1;
				});
			});
			if (!items.length) {
				tbody.appendChild(E('tr', { 'class': 'tr' }, [ E('td', { 'class': 'td', 'colspan': '6' }, '暂无匹配终端') ]));
				return;
			}
			items.forEach(function(c) {
				var disp = c.alias || c.hostname || c.vendor || '未知设备';
				tbody.appendChild(E('tr', { 'class': 'tr' }, [
					E('td', { 'class': 'td' }, E('span', { 'style': 'font-weight:700;color:' + (c.online ? '#2dce89' : '#8898aa') }, c.online ? '在线' : '离线')),
					E('td', { 'class': 'td' }, E('strong', {}, disp)),
					E('td', { 'class': 'td', 'style': 'font-family:monospace' }, c.ip),
					E('td', { 'class': 'td', 'style': 'font-family:monospace' }, c.mac),
					E('td', { 'class': 'td' }, c.vendor),
					E('td', { 'class': 'td' }, E('button', {
						'class': 'btn cbi-button cbi-button-action',
						'click': function() {
							var next = window.prompt('修改 ' + c.mac + ' 的中文备注名（留空清除）：', c.alias || '');
							if (next === null) return;
							callRename(c.mac, next.trim()).then(function(r) {
								if (r && r.ok) {
									c.alias = next.trim();
									renderRows(searchInput.value);
									ui.addNotification(null, E('p', '备注名已保存'), 'info');
								} else {
									ui.addNotification(null, E('p', '保存失败：' + (r && r.error || '未知错误')), 'danger');
								}
							}).catch(function(err) {
								ui.addNotification(null, E('p', '请求失败：' + err), 'danger');
							});
						}
					}, '改名'))
				]));
			});
		}

		var searchInput = E('input', {
			'type': 'text',
			'class': 'cbi-input-text',
			'placeholder': '搜索 IP / MAC / 厂商 / 备注...',
			'input': function(ev) { renderRows(ev.target.value); }
		});
		renderRows('');

		return E('div', { 'class': 'cbi-map' }, [
			E('h2', {}, '终端设备管理（40,465 条离线 OUI 中文品牌库）'),
			E('div', { 'class': 'cbi-map-descr' }, '直读小米原厂 ARP 与 DHCP 租约表，离线精准识别设备中文厂商，支持自定义中文备注名。'),
			E('div', { 'class': 'cbi-section' }, [
				E('div', { 'style': 'margin-bottom:12px;display:flex;gap:8px;align-items:center' }, [
					searchInput,
					E('button', {
						'class': 'btn cbi-button cbi-button-neutral',
						'click': function() {
							callClients().then(function(nl) { list = Array.isArray(nl) ? nl : []; renderRows(searchInput.value); });
						}
					}, '刷新列表')
				]),
				E('table', { 'class': 'table' }, [
					E('thead', {}, [
						E('tr', { 'class': 'tr table-titles' }, [
							E('th', { 'class': 'th' }, '状态'),
							E('th', { 'class': 'th' }, '设备名称 / 备注'),
							E('th', { 'class': 'th' }, 'IP 地址'),
							E('th', { 'class': 'th' }, 'MAC 地址'),
							E('th', { 'class': 'th' }, '厂商（离线 OUI）'),
							E('th', { 'class': 'th' }, '操作')
						])
					]),
					tbody
				])
			])
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
