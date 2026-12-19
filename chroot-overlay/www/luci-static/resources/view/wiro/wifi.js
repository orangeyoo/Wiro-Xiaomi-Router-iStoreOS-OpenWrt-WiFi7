/* Signature: orangeyoo@50848 | Version: orangeyoo@mi */
'use strict';
'require view';
'require rpc';
'require ui';

var callWifi = rpc.declare({ object: 'wiro', method: 'wifi' });
var callSetRoaming = rpc.declare({ object: 'wiro', method: 'set_roaming', params: ['k', 'v'] });

return view.extend({
	load: function() { return callWifi(); },

	render: function(d) {
		d = d || {};
		var radios = d.radios || [], ifs = d.ifaces || [];
		var state = {
			k: ifs.some(function(i) { return i.mode === 'ap' && i.k === '1'; }),
			v: ifs.some(function(i) { return i.mode === 'ap' && i.v === '1'; }),
			busy: false
		};

		var styleEl = E('style', {}, [
			'.wiro-pill-row{display:flex;align-items:center;justify-content:space-between;padding:14px 16px;border-bottom:1px solid rgba(128,128,128,0.14);gap:16px;}',
			'.wiro-pill-row:last-child{border-bottom:none;}',
			'.wiro-pill-meta{flex:1;min-width:0;}',
			'.wiro-pill-title{font-size:14px;font-weight:600;margin-bottom:3px;}',
			'.wiro-pill-desc{font-size:12px;opacity:0.72;line-height:1.4;}',
			'.wiro-pill-ctrl{display:flex;align-items:center;gap:10px;flex-shrink:0;}',
			'.wiro-pill-badge{font-size:12px;font-weight:500;min-width:46px;text-align:right;opacity:0.8;}',
			'.wiro-pill-switch{position:relative;display:inline-flex;align-items:center;width:48px;height:26px;border-radius:999px;border:none;padding:3px;cursor:pointer;background:#cbd5e1;transition:background .22s ease,opacity .15s ease;outline:none;box-sizing:border-box;}',
			'.wiro-pill-switch.is-on{background:#4f6ef7;}',
			'.wiro-pill-switch.is-busy{opacity:0.55;cursor:wait;}',
			'.wiro-pill-knob{width:20px;height:20px;border-radius:50%;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,0.28);transform:translateX(0);transition:transform .22s ease;pointer-events:none;}',
			'.wiro-pill-switch.is-on .wiro-pill-knob{transform:translateX(22px);}'
		].join(''));

		var kvCells = [];

		function syncIfTable() {
			kvCells.forEach(function(cell) {
				if (cell.mode === 'ap') {
					cell.el.textContent = 'k=' + (state.k ? '1' : '0') + ' v=' + (state.v ? '1' : '0') + ' r=' + (cell.r || '0');
				}
			});
		}

		function makePillRow(key, title, desc) {
			var badge = E('span', { 'class': 'wiro-pill-badge' }, state[key] ? '已开启' : '已关闭');
			var btn = E('button', {
				'type': 'button',
				'role': 'switch',
				'aria-checked': state[key] ? 'true' : 'false',
				'class': 'wiro-pill-switch' + (state[key] ? ' is-on' : '')
			}, [ E('span', { 'class': 'wiro-pill-knob' }) ]);

			function paint(on, busy) {
				btn.className = 'wiro-pill-switch' + (on ? ' is-on' : '') + (busy ? ' is-busy' : '');
				btn.setAttribute('aria-checked', on ? 'true' : 'false');
				badge.textContent = busy ? '应用中...' : (on ? '已开启' : '已关闭');
			}

			btn.addEventListener('click', function() {
				if (state.busy) return;
				var prev = state[key];
				var next = !prev;
				state[key] = next;
				state.busy = true;
				paint(next, true);

				callSetRoaming(state.k ? '1' : '0', state.v ? '1' : '0').then(function(r) {
					state.busy = false;
					if (r && r.ok) {
						paint(next, false);
						syncIfTable();
						ui.addNotification(null, E('p', title + (next ? ' 已开启，' : ' 已关闭，') + (r.msg || '正在平滑重载 Wi-Fi')), 'info');
					} else {
						state[key] = prev;
						paint(prev, false);
						ui.addNotification(null, E('p', (r && r.error) || '切换失败，已恢复原状态'), 'error');
					}
				}).catch(function() {
					state.busy = false;
					state[key] = prev;
					paint(prev, false);
					ui.addNotification(null, E('p', '请求失败，已恢复原状态'), 'error');
				});
			});

			return E('div', { 'class': 'wiro-pill-row' }, [
				E('div', { 'class': 'wiro-pill-meta' }, [
					E('div', { 'class': 'wiro-pill-title' }, title),
					E('div', { 'class': 'wiro-pill-desc' }, desc)
				]),
				E('div', { 'class': 'wiro-pill-ctrl' }, [ badge, btn ])
			]);
		}

		var radioRows = [
			E('tr', { 'class': 'tr table-titles' }, [
				E('th', { 'class': 'th' }, '射频'),
				E('th', { 'class': 'th' }, '频段'),
				E('th', { 'class': 'th' }, '信道'),
				E('th', { 'class': 'th' }, '频宽 (htmode)'),
				E('th', { 'class': 'th' }, '功率 / 国家码')
			])
		];
		radios.forEach(function(r) {
			radioRows.push(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td' }, E('strong', {}, r.id)),
				E('td', { 'class': 'td' }, r.band || 'Wi-Fi'),
				E('td', { 'class': 'td' }, r.channel || 'auto'),
				E('td', { 'class': 'td' }, r.htmode || '-'),
				E('td', { 'class': 'td' }, (r.txpwr || '默认') + ' / ' + (r.country || 'CN'))
			]));
		});

		var ifRows = [
			E('tr', { 'class': 'tr table-titles' }, [
				E('th', { 'class': 'th' }, 'SSID'),
				E('th', { 'class': 'th' }, '射频'),
				E('th', { 'class': 'th' }, '加密方式'),
				E('th', { 'class': 'th' }, '802.11k / v / r'),
				E('th', { 'class': 'th' }, '状态')
			])
		];
		ifs.forEach(function(i) {
			var kvTd = E('td', { 'class': 'td', 'style': 'font-family:monospace' }, 'k=' + (i.k || '0') + ' v=' + (i.v || '0') + ' r=' + (i.r || '0'));
			kvCells.push({ el: kvTd, mode: i.mode, r: i.r });
			ifRows.push(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td' }, E('strong', {}, i.ssid)),
				E('td', { 'class': 'td' }, i.device),
				E('td', { 'class': 'td' }, i.encryption || 'open'),
				kvTd,
				E('td', { 'class': 'td' }, i.disabled === '1' ? '已关闭' : '已开启')
			]));
		});

		return E('div', { 'class': 'cbi-map' }, [
			styleEl,
			E('h2', {}, '无线漫游与原厂 Wi-Fi 7 配置'),
			E('div', { 'class': 'cbi-map-descr' }, '小米原厂后台未开放 802.11k/v 开关。此处直写原厂 Wi-Fi 7 闭源驱动配置 (/etc/config/wireless)，点击胶囊开关即刻生效并保留满血性能与米家 Mesh。'),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, '802.11k / v 无缝漫游（点击即刻生效）'),
				E('div', { 'class': 'cbi-section-node' }, [
					makePillRow('k', '802.11k 邻居报告', '向手机/平板下发周边 AP 信道与信号列表，大幅缩短漫游扫描耗时'),
					makePillRow('v', '802.11v BSS 切换管理', '终端信号变弱时由路由器主动引导无缝切换至更优节点，减少粘滞断流')
				])
			]),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, '射频状态'),
				E('table', { 'class': 'table' }, radioRows)
			]),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, 'SSID 列表'),
				E('table', { 'class': 'table' }, ifRows)
			])
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
