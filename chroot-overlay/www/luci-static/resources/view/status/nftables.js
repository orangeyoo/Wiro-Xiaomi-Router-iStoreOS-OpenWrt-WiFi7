/* Signature: orangeyoo@50848 | Version: orangeyoo@mi */
'use strict';
'require view';
'require rpc';

var callIptables = rpc.declare({ object: 'wiro', method: 'iptables' });
var callBoard = rpc.declare({ object: 'system', method: 'board' });

return view.extend({
	load: function() {
		return Promise.all([
			callIptables(),
			L.resolveDefault(callBoard(), {})
		]);
	},

	render: function(data) {
		var d = (data && data[0]) || {};
		var board = (data && data[1]) || {};
		var model = board.model || board.hostname || '';
		var modelTxt = model ? ('（' + model + '）') : '';
		var backend = d.mode === 'nftables' ? 'nftables' : 'iptables';
		return E('div', { 'class': 'cbi-map' }, [
			E('h2', {}, '防火墙状态' + modelTxt + ' 宿主机 ' + backend),
			E('div', { 'class': 'cbi-map-descr' }, d.note || ('直读小米原厂内核实时 ' + backend + ' Filter 与 NAT（端口转发/伪装）规则表。')),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, 'Filter 过滤规则表 (' + backend + ')'),
				E('pre', { 'style': 'background:#0d1321;color:#cbd5e1;padding:14px;border-radius:8px;overflow:auto;max-height:420px;font-size:12px;line-height:1.45' }, d.filter || '暂无规则')
			]),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, 'NAT 地址转换与端口转发规则表 (' + backend + ' nat)'),
				E('pre', { 'style': 'background:#0d1321;color:#cbd5e1;padding:14px;border-radius:8px;overflow:auto;max-height:360px;font-size:12px;line-height:1.45' }, d.nat || '暂无规则')
			])
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
