/* Signature: orangeyoo@50848 | Version: orangeyoo@mi */
'use strict';
'require view';
'require rpc';
'require ui';

var callLedNfc = rpc.declare({ object: 'wiro', method: 'led_nfc' });
var callSetLed = rpc.declare({ object: 'wiro', method: 'set_led', params: ['mode'] });
var callSetNfc = rpc.declare({ object: 'wiro', method: 'set_nfc', params: ['enable'] });
var callBoard = rpc.declare({ object: 'system', method: 'board' });

var MODE_NAMES = {
	blue: '蓝色常亮',
	orange: '橙色常亮',
	both: '蓝橙双亮',
	off: '熄灭',
	custom: '自定义 / 呼吸灯效'
};

function fmtReg(b, mode) {
	var n = parseInt(b, 10);
	var hex = (!isNaN(n) && n >= 0) ? ('0x' + ('00000000' + (n >>> 0).toString(16).toUpperCase()).slice(-8)) : String(b || '0');
	return hex + '（' + (MODE_NAMES[mode] || mode || '未知') + '）';
}

return view.extend({
	load: function() {
		return Promise.all([
			L.resolveDefault(callLedNfc(), {}),
			L.resolveDefault(callBoard(), {})
		]);
	},

	render: function(res) {
		var d = res[0] || {};
		var board = res[1] || {};
		var model = board.model || '小米路由器';
		var ledPath = d.led_path || '/sys/class/leds/rgb/brightness';
		var statusEl = E('span', { 'style': 'font-family:monospace' }, fmtReg(d.brightness, d.mode));

		function setMode(m, label) {
			return callSetLed(m).then(function(r) {
				if (r && r.ok) {
					statusEl.textContent = fmtReg(r.brightness, r.mode);
					ui.addNotification(null, E('p', '面板灯已切换为：' + label), 'info');
				} else {
					ui.addNotification(null, E('p', '切换失败：' + (r && r.error || '未知错误')), 'danger');
				}
			});
		}

		var nfcToggle = E('input', {
			'type': 'checkbox',
			'checked': d.nfc_enable === '1' ? 'checked' : null,
			'change': function(ev) {
				var en = ev.target.checked ? '1' : '0';
				callSetNfc(en).then(function(r) {
					ui.addNotification(null, E('p', r && r.ok ? ('NFC 碰一碰配置已' + (en === '1' ? '开启' : '关闭')) : '保存失败'), 'info');
				});
			}
		});

		return E('div', { 'class': 'cbi-map' }, [
			E('h2', {}, '面板 RGB 灯与 NFC 碰一碰'),
			E('div', { 'class': 'cbi-map-descr' }, '直调 ' + model + ' 原厂面板灯驱动 (' + ledPath + ') 与原厂 NFC 配置。'),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, '面板 RGB 状态灯'),
				E('div', { 'class': 'cbi-value' }, [
					E('label', { 'class': 'cbi-value-title' }, '当前亮度寄存器'),
					E('div', { 'class': 'cbi-value-field' }, statusEl)
				]),
				E('div', { 'class': 'cbi-value' }, [
					E('label', { 'class': 'cbi-value-title' }, '切换灯效'),
					E('div', { 'class': 'cbi-value-field', 'style': 'display:flex;gap:8px;flex-wrap:wrap' }, [
						E('button', { 'class': 'btn cbi-button cbi-button-action', 'click': function() { setMode('blue', '蓝色常亮'); } }, '蓝色常亮（正常）'),
						E('button', { 'class': 'btn cbi-button cbi-button-apply', 'click': function() { setMode('orange', '橙色常亮'); } }, '橙色常亮'),
						E('button', { 'class': 'btn cbi-button cbi-button-neutral', 'click': function() { setMode('both', '蓝橙双亮'); } }, '蓝橙双亮'),
						E('button', { 'class': 'btn cbi-button cbi-button-reset', 'click': function() { setMode('off', '熄灭面板灯'); } }, '熄灭面板灯')
					])
				])
			]),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, 'NFC 碰一碰连网'),
				E('div', { 'class': 'cbi-value' }, [
					E('label', { 'class': 'cbi-value-title' }, '启用 NFC 碰一碰'),
					E('div', { 'class': 'cbi-value-field' }, [ nfcToggle, E('span', { 'style': 'margin-left:8px' }, '直接读写小米原厂 /etc/config/nfc') ])
				])
			])
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
