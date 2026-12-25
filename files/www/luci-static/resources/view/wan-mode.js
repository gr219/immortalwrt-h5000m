'use strict';
'require view';
'require fs';
'require ui';
'require poll';

var NAMES = { xmm: 'XMM', qmodem: 'QModem', none: _('None') };

// Colours come from the theme, with fallbacks for themes other than Argon.
var CSS = [
	'.wm-body { display: flex; flex-direction: column; gap: 1.25rem; padding: 1.25rem var(--section-inset, 1.25rem); }',
	'.wm-muted { color: var(--muted-text, inherit); font-size: .8125rem; line-height: 1.5; }',
	'.wm-ip { display: inline-block; font-size: 1.5rem; font-weight: 600; line-height: 1.5; font-variant-numeric: tabular-nums; }',
	'.wm-ip.spinning { font-size: 1rem; font-weight: normal; line-height: 2.25rem; }',
	'.wm-error { color: var(--danger, #c33); }',
	'.wm-options { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(16rem, 100%), 1fr)); gap: 1rem; }',
	'.wm-option { display: flex; flex-direction: column; gap: .5rem; padding: 1rem 1.25rem; border: 1px solid var(--border-color, rgba(128, 128, 128, .35)); border-radius: var(--radius-panel, .375rem); }',
	'.wm-option.active { border-color: var(--link-color, currentColor); box-shadow: inset 0 0 0 1px var(--link-color, currentColor); }',
	'.wm-head { display: flex; align-items: center; justify-content: space-between; gap: .5rem; font-size: 1rem; font-weight: 600; }',
	'.wm-badge { color: var(--link-color, inherit); font-size: .75rem; }',
	'.wm-action { margin-top: auto; padding-top: .5rem; }',
	'.wm-action .btn { margin: 0; }',
	'.wm-body [hidden] { display: none; }'
].join('\n');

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
		this.last = s;
		// The background job needs a moment before it reports itself as busy.
		var busy = s.busy || Date.now() < this.pendingUntil;

		this.ip.textContent = busy ? _('Waiting for a new address…') : (s.ip || _('No address'));
		this.ip.classList.toggle('spinning', busy);
		this.via.textContent = _('%s on interface %s').format(NAMES[s.mode] || s.mode, s.interface);
		this.error.textContent = s.message;
		this.error.hidden = busy || !s.failed;

		for (var mode in this.options) {
			var o = this.options[mode], active = s.mode === mode;
			o.card.classList.toggle('active', active);
			o.badge.hidden = !active;
			o.use.hidden = active;
			o.use.disabled = busy;
			o.restart.hidden = !active;
			o.restart.disabled = busy;
		}
	},

	// action: xmm, qmodem or restart
	handleStart: function(action) {
		var self = this;
		this.pendingUntil = Date.now() + 5000;
		this.update(this.last);
		return fs.exec('/usr/sbin/wan-mode', [ 'start', action ]).then(function(res) {
			if (res.code !== 0)
				throw new Error(res.stderr || 'wan-mode: %d'.format(res.code));
		}).catch(function(e) {
			self.pendingUntil = 0;
			self.update(self.last);
			ui.addNotification(null, E('p', {}, [ e.message ]), 'error');
		});
	},

	button: function(label, action) {
		var self = this;
		return E('button', {
			'class': 'btn cbi-button cbi-button-apply',
			'click': function(ev) { ev.preventDefault(); return self.handleStart(action); }
		}, [ label ]);
	},

	option: function(mode, text) {
		var o = {
			badge: E('span', { 'class': 'wm-badge' }, [ _('In use') ]),
			use: this.button(_('Use %s').format(NAMES[mode]), mode),
			restart: this.button(_('Restart'), 'restart')
		};
		o.card = E('div', { 'class': 'wm-option' }, [
			E('div', { 'class': 'wm-head' }, [ E('span', {}, [ NAMES[mode] ]), o.badge ]),
			E('div', { 'class': 'wm-muted' }, [ text ]),
			E('div', { 'class': 'wm-action' }, [ o.use, o.restart ])
		]);
		this.options[mode] = o;
		return o.card;
	},

	render: function(s) {
		var self = this;
		this.pendingUntil = 0;
		this.options = {};
		this.ip = E('div', { 'class': 'wm-ip', 'aria-live': 'polite' });
		this.via = E('div', { 'class': 'wm-muted' });
		this.error = E('div', { 'class': 'wm-error', 'role': 'alert' });

		var node = E('div', { 'class': 'cbi-map' }, [
			E('style', {}, [ CSS ]),
			E('h2', {}, [ 'XMM / QModem' ]),
			E('div', { 'class': 'cbi-section' }, [
				E('div', { 'class': 'wm-body' }, [
					E('div', {}, [
						E('div', { 'class': 'wm-muted' }, [ _('IPv4 address') ]),
						this.ip,
						this.via,
						this.error
					]),
					E('div', { 'class': 'wm-options' }, [
						this.option('qmodem', _('Checks the connection about every 15 seconds and dials again when it drops. Restart gives a new address.')),
						this.option('xmm', _('Does not watch the connection, so restart it yourself when it drops. Restart gives a new address.'))
					]),
					E('div', { 'class': 'wm-muted' }, [
						_('Switching or restarting drops the connection for about half a minute. If a switch gets no address, the router goes back to the previous choice.')
					])
				])
			])
		]);

		this.update(s);
		poll.add(function() {
			return readStatus().then(function(r) { self.update(r); }).catch(function() {});
		}, 3);
		return node;
	}
});
