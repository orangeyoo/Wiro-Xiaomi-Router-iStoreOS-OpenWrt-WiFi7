/* Signature: orangeyoo@50848 | Version: orangeyoo@mi */
'use strict';
'require view';
'require rpc';
'require ui';

var callLedNfc = rpc.declare({ object: 'wiro', method: 'led_nfc' });
var callSetLed = rpc.declare({ object: 'wiro', method: 'set_led', params: ['mode'] });
var callSetNfc = rpc.declare({ object: 'wiro', method: 'set_nfc', params: ['enable'] });
var callBoard = rpc.declare({ object: 'system', method: 'board' });

return view.extend({
	load: function() {
		return Promise.all([callLedNfc(), L.resolveDefault(callBoard(), {})]);
	},

	render: function(data) {
		var d = (data && data[0]) || {};
		var board = (data && data[1]) || {};
		var model = board.model || board.hostname || '';
		var modelTxt = model ? (model + ' ') : '';
		var statusEl = E('span', { 'style': 'font-family:monospace' }, d.brightness + ' (' + d.mode + ')');

		function setMode(m, label) {
			return callSetLed(m).then(function(r) {
				if (r && r.ok) {
					statusEl.textContent = r.brightness + ' (' + r.mode + ')';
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
			E('div', { 'class': 'cbi-map-descr' }, '直调小米' + modelTxt + '原厂 PWM RGB 驱动 (/sys/class/leds/rgb/brightness) 与 FM11NC NFC 配置。'),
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
				E('h3', {}, 'NFC 碰一碰连网 (FM11NC)'),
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
