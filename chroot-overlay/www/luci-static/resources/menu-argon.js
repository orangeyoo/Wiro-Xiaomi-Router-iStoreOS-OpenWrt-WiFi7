'use strict';
'require baseclass';
'require ui';

return baseclass.extend({
	__init__: function () {
		this._bound = false;
		window.wiroReloadSidebarMenu = L.bind(this.reloadMenu, this);
		ui.menu.load().then(L.bind(this.render, this));
	},

	reloadMenu: function () {
		var self = this;
		var trUrl = L.url('admin/translations', L.env.lang || 'zh-cn') + '?_=' + Date.now();
		var trDone = window.fetch ? window.fetch(trUrl, { cache: 'no-store', credentials: 'same-origin' }).then(function (r) {
			return r.ok ? r.text() : '';
		}).then(function (js) {
			if (js && js.indexOf('window.TR=') !== -1) {
				try { (new Function(js))(); } catch (e) {}
			}
		}).catch(function () {}) : Promise.resolve();

		return trDone.then(function () {
			ui.menu.menu = null;
			return ui.menu.load(true);
		}).then(function (tree) {
			var children = ui.menu.getChildren(tree);
			for (var i = 0; i < children.length; i++) {
				var isActive = (L.env.requestpath.length ? children[i].name == L.env.requestpath[0] : i == 0);
				if (isActive)
					self.renderMainMenu(children[i], children[i].name);
			}
			return tree;
		});
	},

	render: function (tree) {
		var node = tree,
			url = '',
			children = ui.menu.getChildren(tree);

		for (var i = 0; i < children.length; i++) {
			var isActive = (L.env.requestpath.length ? children[i].name == L.env.requestpath[0] : i == 0);

			if (isActive)
				this.renderMainMenu(children[i], children[i].name);
		}

		if (L.env.dispatchpath.length >= 3) {
			for (var i = 0; i < 3 && node; i++) {
				node = node.children[L.env.dispatchpath[i]];
				url = url + (url ? '/' : '') + L.env.dispatchpath[i];
			}

			if (node)
				this.renderTabMenu(node, url);
		}

		if (!this._bound) {
			this._bound = true;
			var sideBtn = document.querySelector('a.showSide');
			var maskEl = document.querySelector('.darkMask');
			if (sideBtn)
				sideBtn.addEventListener('click', ui.createHandlerFn(this, 'handleSidebarToggle'));
			if (maskEl)
				maskEl.addEventListener('click', ui.createHandlerFn(this, 'handleSidebarToggle'));
		}
	},

	handleMenuExpand: function (ev) {
		var a = ev.target, slide = a.parentNode, slide_menu = a.nextElementSibling;
		var collapse = false;

		document.querySelectorAll('.main .main-left .nav > li >ul.active').forEach(function (ul) {
			$(ul).stop(true).slideUp("fast", function () {
				ul.classList.remove('active');
				ul.previousElementSibling.classList.remove('active');
			});
			if (!collapse && ul === slide_menu) {
				collapse = true;
			}
		});

		if (!slide_menu)
			return;

		if (!collapse) {
			$(slide).find(".slide-menu").slideDown("fast", function () {
				slide_menu.classList.add('active');
				a.classList.add('active');
			});
			a.blur();
		}
		ev.preventDefault();
		ev.stopPropagation();
	},

	renderMainMenu: function (tree, url, level) {
		var l = (level || 0) + 1,
			ul = E('ul', { 'class': level ? 'slide-menu' : 'nav' }),
			children = ui.menu.getChildren(tree);

		if (children.length == 0 || l > 2)
			return E([]);

		for (var i = 0; i < children.length; i++) {
			var isActive = ((L.env.dispatchpath[l] == children[i].name) && (L.env.dispatchpath[l - 1] == tree.name)),
				submenu = this.renderMainMenu(children[i], url + '/' + children[i].name, l),
				hasChildren = submenu.children.length,
				slideClass = hasChildren ? 'slide' : null,
				menuClass = hasChildren ? 'menu' : 'food';
			if (isActive) {
				ul.classList.add('active');
				slideClass += " active";
				menuClass += " active";
			}

			ul.appendChild(E('li', { 'class': slideClass }, [
				E('a', {
					'href': L.url(url, children[i].name),
					'click': (l == 1) ? ui.createHandlerFn(this, 'handleMenuExpand') : null,
					'class': menuClass,
					'data-title': children[i].title.replace(" ", "_"),
				}, [_(children[i].title)]),
				submenu
			]));
		}

		if (l == 1) {
			var container = document.querySelector('#mainmenu');
			if (container) {
				container.querySelectorAll(':scope > ul.nav').forEach(function (oldUl) {
					oldUl.remove();
				});
				container.appendChild(ul);
				container.style.display = '';
			}
		}
		return ul;
	},

	renderTabMenu: function (tree, url, level) {
		var container = document.querySelector('#tabmenu'),
			l = (level || 0) + 1,
			ul = E('ul', { 'class': 'tabs' }),
			children = ui.menu.getChildren(tree),
			activeNode = null;

		if (children.length == 0)
			return E([]);

		for (var i = 0; i < children.length; i++) {
			var isActive = (L.env.dispatchpath[l + 2] == children[i].name),
				activeClass = isActive ? ' active' : '',
				className = 'tabmenu-item-%s %s'.format(children[i].name, activeClass);

			ul.appendChild(E('li', { 'class': className }, [
				E('a', { 'href': L.url(url, children[i].name) }, [_(children[i].title)])
			]));

			if (isActive)
				activeNode = children[i];
		}

		container.appendChild(ul);
		container.style.display = '';

		if (activeNode)
			container.appendChild(this.renderTabMenu(activeNode, url + '/' + activeNode.name, l));

		return ul;
	},

	handleSidebarToggle: function (ev) {
		var showside = document.querySelector('a.showSide'),
			sidebar = document.querySelector('#mainmenu'),
			darkmask = document.querySelector('.darkMask'),
			scrollbar = document.querySelector('.main-right');

		if (showside.classList.contains('active')) {
			showside.classList.remove('active');
			sidebar.classList.remove('active');
			scrollbar.classList.remove('active');
			darkmask.classList.remove('active');
		}
		else {
			showside.classList.add('active');
			sidebar.classList.add('active');
			scrollbar.classList.add('active');
			darkmask.classList.add('active');
		}
	}
});
