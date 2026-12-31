/* Signature: orangeyoo@50848 | Version: orangeyoo@mi */
'use strict';
'require view';
'require rpc';
'require ui';

var callPrivacy = rpc.declare({ object: 'wiro', method: 'privacy' });
var callSetPrivacy = rpc.declare({ object: 'wiro', method: 'set_privacy', params: ['enable'] });

return view.extend({
	load: function() {
		return L.resolveDefault(callPrivacy(), { enabled: true, active_count: 0 });
	},

	render: function(d) {
		d = d || {};
		var state = {
			enabled: d.enabled !== false,
			count: parseInt(d.active_count, 10) || 0,
			busy: false
		};

		var styleEl = E('style', {}, [
			'.wiro-pill-row{display:flex;align-items:center;justify-content:space-between;padding:16px 18px;gap:16px;}',
			'.wiro-pill-meta{flex:1;min-width:0;}',
			'.wiro-pill-title{font-size:15px;font-weight:600;margin-bottom:4px;}',
			'.wiro-pill-desc{font-size:12.5px;opacity:0.76;line-height:1.55;}',
			'.wiro-pill-ctrl{display:flex;align-items:center;gap:10px;flex-shrink:0;}',
			'.wiro-pill-badge{font-size:12px;font-weight:500;min-width:68px;text-align:right;opacity:0.85;}',
			'.wiro-pill-switch{position:relative;display:inline-flex;align-items:center;width:48px;height:26px;border-radius:999px;border:none;padding:3px;cursor:pointer;background:#cbd5e1;transition:background .22s ease,opacity .15s ease;outline:none;box-sizing:border-box;}',
			'.wiro-pill-switch.is-on{background:#4f6ef7;}',
			'.wiro-pill-switch.is-busy{opacity:0.55;cursor:wait;}',
			'.wiro-pill-knob{width:20px;height:20px;border-radius:50%;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,0.28);transform:translateX(0);transition:transform .22s ease;pointer-events:none;}',
			'.wiro-pill-switch.is-on .wiro-pill-knob{transform:translateX(22px);}',
			'.wiro-priv-note{padding:12px 18px;border-top:1px solid rgba(128,128,128,0.14);font-size:12px;opacity:0.72;line-height:1.6;}'
		].join(''));

		var badge = E('span', { 'class': 'wiro-pill-badge' }, state.enabled ? '已开启' : '已关闭');
		var btn = E('button', {
			'type': 'button',
			'role': 'switch',
			'aria-checked': state.enabled ? 'true' : 'false',
			'class': 'wiro-pill-switch' + (state.enabled ? ' is-on' : '')
		}, [ E('span', { 'class': 'wiro-pill-knob' }) ]);

		var statusNote = E('div', { 'class': 'wiro-priv-note' });

		function paint(on, busy) {
			btn.className = 'wiro-pill-switch' + (on ? ' is-on' : '') + (busy ? ' is-busy' : '');
			btn.setAttribute('aria-checked', on ? 'true' : 'false');
			badge.textContent = busy ? '应用中...' : (on ? '已开启' : '已关闭');
			statusNote.textContent = on
				? ('当前状态：隐私防护已启用（已生效 ' + state.count + ' 项内存级可逆防护），不影响米家智能中枢、官方 Mesh 与正常上网。')
				: '当前状态：已关闭，系统保持原厂默认行为。';
		}

		paint(state.enabled, false);

		btn.addEventListener('click', function() {
			if (state.busy) return;
			var prev = state.enabled;
			var next = !prev;
			state.enabled = next;
			state.busy = true;
			paint(next, true);

			callSetPrivacy(next ? '1' : '0').then(function(r) {
				state.busy = false;
				if (r && r.ok) {
					state.enabled = !!r.enabled;
					state.count = parseInt(r.active_count, 10) || 0;
					paint(state.enabled, false);
					ui.addNotification(null, E('p', '隐私防护已' + (state.enabled ? '开启' : '关闭') + '并即时生效'), 'info');
				} else {
					state.enabled = prev;
					paint(prev, false);
					ui.addNotification(null, E('p', '切换失败，已恢复原状态'), 'error');
				}
			}).catch(function() {
				state.busy = false;
				state.enabled = prev;
				paint(prev, false);
				ui.addNotification(null, E('p', '请求失败，已恢复原状态'), 'error');
			});
		});

		return E('div', { 'class': 'cbi-map' }, [
			styleEl,
			E('h2', {}, '隐私防护'),
			E('div', { 'class': 'cbi-map-descr' }, '采用内存级可逆防护机制（不改动原厂系统分区），默认开启，可随时自由切换。'),
			E('div', { 'class': 'cbi-section' }, [
				E('div', { 'class': 'wiro-pill-row' }, [
					E('div', { 'class': 'wiro-pill-meta' }, [
						E('div', { 'class': 'wiro-pill-title' }, '启用隐私防护'),
						E('div', { 'class': 'wiro-pill-desc' }, '关闭或卸载 Wiro 后自动恢复原厂默认状态；开启后不影响米家 App、米家智能中枢与官方 Mesh。')
					]),
					E('div', { 'class': 'wiro-pill-ctrl' }, [ badge, btn ])
				]),
				statusNote
			])
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
