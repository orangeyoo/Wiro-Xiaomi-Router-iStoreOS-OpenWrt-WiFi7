/* Signature: orangeyoo@50848 | Version: orangeyoo@mi */
'use strict';
'require baseclass';
'require rpc';

var callWiroThermal = rpc.declare({
	object: 'wiro',
	method: 'thermal',
	expect: { zones: [] }
});

return baseclass.extend({
	title: _('芯片实时温度'),

	load: function() {
		return callWiroThermal();
	},

	// 自适应温度单位：原厂 sysfs 有的返回毫摄氏度(如 65700)，有的返回整数度(如 51)。
	// 大于 1000 视为毫度需 /1000，否则已是摄氏度。
	toCelsius: function(mc) {
		mc = Number(mc) || 0;
		return mc > 1000 ? mc / 1000 : mc;
	},

	render: function(zones) {
		var list = Array.isArray(zones) ? zones : [];
		if (!list.length)
			return E('div', { 'class': 'cbi-section-descr' }, '未检测到温度传感器');

		var self = this;
		var maxC = 0;
		list.forEach(function(z) {
			var c = self.toCelsius(z.mc);
			if (c > maxC) maxC = c;
		});

		var table = E('table', { 'class': 'table' }, [
			E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td left', 'width': '33%' }, '最高温度'),
				E('td', { 'class': 'td left' }, E('strong', { 'style': 'color:' + (maxC >= 80 ? '#f5365c' : maxC >= 70 ? '#fb6340' : '#2dce89') }, maxC.toFixed(1) + ' °C'))
			])
		]);

		list.forEach(function(z) {
			var c = self.toCelsius(z.mc);
			var pct = Math.min(100, Math.max(5, Math.round((c / 95) * 100)));
			table.appendChild(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td left', 'width': '33%' }, z.name),
				E('td', { 'class': 'td left' }, [
					E('div', { 'class': 'cbi-progressbar', 'title': c.toFixed(1) + ' °C' }, [
						E('div', { 'style': 'width:' + pct + '%' })
					])
				])
			]));
		});

		return table;
	}
});
