/* Signature: orangeyoo@50848 | Version: orangeyoo@mi */
'use strict';
'require view';
'require rpc';

var callFlash = rpc.declare({ object: 'wiro', method: 'flash' });
var callBoard = rpc.declare({ object: 'system', method: 'board' });

function fmtBytes(b) {
	if (!b || b < 0) return '0 B';
	var u = ['B', 'KB', 'MB', 'GB'], i = 0, v = Number(b);
	while (v >= 1024 && i < u.length - 1) { v /= 1024; i++; }
	return (v >= 100 || i === 0 ? v.toFixed(0) : v.toFixed(1)) + ' ' + u[i];
}

return view.extend({
	load: function() {
		return Promise.all([
			L.resolveDefault(callFlash(), {}),
			L.resolveDefault(callBoard(), {})
		]);
	},

	render: function(res) {
		var d = res[0] || {};
		var board = res[1] || {};
		var model = board.model || '小米路由器';
		var ubis = d.ubi || [], mtds = d.mtd || [], mnts = (d.mounts || []).filter(function(m) {
			return m && m.mount !== '/' && String(m.fs || '').indexOf('/dev/mapper/') !== 0;
		});
		var totalBad = ubis.reduce(function(s, u) { return s + (u.bad_pebs || 0); }, 0);
		var maxEc = ubis.reduce(function(m, u) { return Math.max(m, u.max_ec || 0); }, 0);

		var ubiRows = [
			E('tr', { 'class': 'tr table-titles' }, [
				E('th', { 'class': 'th' }, 'UBI 设备'),
				E('th', { 'class': 'th' }, '坏块数'),
				E('th', { 'class': 'th' }, '最大擦除计数 (max_ec)'),
				E('th', { 'class': 'th' }, '逻辑块 (已用/总计)'),
				E('th', { 'class': 'th' }, '页大小 / LEB')
			])
		];
		ubis.forEach(function(u) {
			var used = Math.max(0, (u.total_lebs || 0) - (u.avail_lebs || 0));
			ubiRows.push(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td' }, E('strong', {}, u.dev)),
				E('td', { 'class': 'td' }, String(u.bad_pebs || 0)),
				E('td', { 'class': 'td' }, String(u.max_ec || 0)),
				E('td', { 'class': 'td' }, used + ' / ' + (u.total_lebs || 0)),
				E('td', { 'class': 'td' }, (u.page || 0) + ' B / ' + (u.leb || 0) + ' B')
			]));
		});

		var mntRows = [
			E('tr', { 'class': 'tr table-titles' }, [
				E('th', { 'class': 'th' }, '挂载点'),
				E('th', { 'class': 'th' }, '文件系统'),
				E('th', { 'class': 'th' }, '已用 / 总计'),
				E('th', { 'class': 'th' }, '使用率')
			])
		];
		mnts.forEach(function(m) {
			var pct = parseInt(m.pct, 10) || 0;
			mntRows.push(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td' }, E('strong', {}, m.mount)),
				E('td', { 'class': 'td' }, m.fs),
				E('td', { 'class': 'td' }, fmtBytes((m.used_kb || 0) * 1024) + ' / ' + fmtBytes((m.total_kb || 0) * 1024)),
				E('td', { 'class': 'td' }, E('div', { 'class': 'cbi-progressbar', 'title': m.pct }, [ E('div', { 'style': 'width:' + pct + '%' }) ]))
			]));
		});

		var mtdRows = [
			E('tr', { 'class': 'tr table-titles' }, [
				E('th', { 'class': 'th' }, '设备'),
				E('th', { 'class': 'th' }, '分区名'),
				E('th', { 'class': 'th' }, '大小'),
				E('th', { 'class': 'th' }, '擦除块')
			])
		];
		mtds.forEach(function(m) {
			var sz = parseInt(m.size_hex, 16) || 0, eb = parseInt(m.erase_hex, 16) || 0;
			mtdRows.push(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td' }, m.dev),
				E('td', { 'class': 'td' }, E('strong', {}, m.name)),
				E('td', { 'class': 'td' }, fmtBytes(sz) + ' (' + m.size_hex + ')'),
				E('td', { 'class': 'td' }, fmtBytes(eb))
			]));
		});

		return E('div', { 'class': 'cbi-map' }, [
			E('h2', {}, '闪存健康度（' + model + '）'),
			E('div', { 'class': 'cbi-map-descr' }, '直读 ' + model + ' 原厂 UBI 坏块与磨损计数：累计坏块 ' + totalBad + ' 个，最高单块擦除计数 (max_ec) = ' + maxEc + '。'),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, 'UBI 卷组磨损状态'),
				E('table', { 'class': 'table' }, ubiRows)
			]),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, '关键分区可用空间'),
				E('table', { 'class': 'table' }, mntRows)
			]),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, 'MTD 分区表 (' + mtds.length + ' 个)'),
				E('table', { 'class': 'table' }, mtdRows)
			])
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
