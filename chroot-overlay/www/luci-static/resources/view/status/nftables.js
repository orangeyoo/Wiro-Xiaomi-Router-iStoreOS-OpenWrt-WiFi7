/* Signature: orangeyoo@50848 | Version: orangeyoo@mi */
'use strict';
'require view';
'require rpc';

var callIptables = rpc.declare({ object: 'wiro', method: 'iptables' });

return view.extend({
	load: function() { return callIptables(); },

	render: function(d) {
		d = d || {};
		return E('div', { 'class': 'cbi-map' }, [
			E('h2', {}, '防火墙状态（小米 BE7200 Pro 宿主机 iptables / fw3）'),
			E('div', { 'class': 'cbi-map-descr' }, '直读小米原厂内核实时 iptables Filter 与 NAT（端口转发/伪装）规则表。'),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, 'Filter 过滤规则表 (iptables -L -n -v)'),
				E('pre', { 'style': 'background:#0d1321;color:#cbd5e1;padding:14px;border-radius:8px;overflow:auto;max-height:420px;font-size:12px;line-height:1.45' }, d.filter || '暂无规则')
			]),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, 'NAT 地址转换与端口转发规则表 (iptables -t nat -L -n -v)'),
				E('pre', { 'style': 'background:#0d1321;color:#cbd5e1;padding:14px;border-radius:8px;overflow:auto;max-height:360px;font-size:12px;line-height:1.45' }, d.nat || '暂无规则')
			])
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
