'use strict';
'require view';
'require fs';
'require ui';
'require poll';

var NAMES = { xmm: 'XMM', qmodem: 'QModem', none: _('None') };

function readStatus() {
	return fs.exec('/usr/sbin/wan-mode', [ 'status' ]).then(function(res) {
		if (res.code !== 0)
			throw new Error(res.stderr || 'wan-mode: %d'.format(res.code));
		return JSON.parse(res.stdout);
	});
}

return view.extend({
	handleSave: null,
	handleSaveApply: null,
	handleReset: null,

	load: function() {
		return readStatus();
	},

	update: function(s) {
		this.cells.mode.textContent = NAMES[s.mode] || s.mode;
		this.cells.iface.textContent = s.interface;
		this.cells.ip.textContent = s.ip || '-';
		this.cells.message.textContent = s.message || '-';
		for (var mode in this.buttons)
			this.buttons[mode].disabled = s.busy || s.mode === mode;
	},

	handleSwitch: function(mode) {
		for (var m in this.buttons)
			this.buttons[m].disabled = true;
		return fs.exec('/usr/sbin/wan-mode', [ 'start', mode ]).then(function(res) {
			if (res.code !== 0)
				throw new Error(res.stderr || 'wan-mode: %d'.format(res.code));
		}).catch(function(e) {
			ui.addNotification(null, E('p', {}, [ e.message ]), 'error');
		});
	},

	render: function(s) {
		var self = this;
		this.cells = {};
		this.buttons = {};

		var row = function(key, label) {
			self.cells[key] = E('td', { 'class': 'td left' });
			return E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td left', 'width': '33%' }, [ label ]), self.cells[key]
			]);
		};
		var button = function(mode) {
			self.buttons[mode] = E('button', {
				'class': 'btn cbi-button cbi-button-apply',
				'click': function(ev) { ev.preventDefault(); return self.handleSwitch(mode); }
			}, [ _('Use %s').format(NAMES[mode]) ]);
			return self.buttons[mode];
		};

		var node = E('div', { 'class': 'cbi-map' }, [
			E('h2', {}, [ 'XMM / QModem' ]),
			E('div', { 'class': 'cbi-map-descr' }, [
				_('Choose what dials the modem. The connection drops for about half a minute. If no address arrives, the router goes back to the previous choice.')
			]),
			E('div', { 'class': 'cbi-section' }, [
				E('table', { 'class': 'table' }, [
					row('mode', _('In use')),
					row('iface', _('Interface')),
					row('ip', _('IPv4 address')),
					row('message', _('Last change'))
				]),
				E('ul', {}, [
					E('li', {}, [ _('XMM: Restart on the Interfaces page gives a new address. It does not watch the connection.') ]),
					E('li', {}, [ _('QModem: checks the connection about every 15 seconds and dials again when it drops.') ])
				]),
				E('div', { 'class': 'cbi-page-actions' }, [ button('xmm'), ' ', button('qmodem') ])
			])
		]);

		this.update(s);
		poll.add(function() {
			return readStatus().then(function(r) { self.update(r); }).catch(function() {});
		}, 3);
		return node;
	}
});
