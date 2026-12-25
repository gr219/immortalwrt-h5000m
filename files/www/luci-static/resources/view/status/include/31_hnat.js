'use strict';
'require baseclass';
'require fs';

return baseclass.extend({
	title: 'HNAT / PPE',

	load: function() {
		return L.resolveDefault(fs.exec_direct('/usr/libexec/hnat-status', [], 'json'), null);
	},

	render: function(s) {
		if (!s)
			return E('em', {}, [ _('Unable to read the NAT offload state') ]);

		var state = _('Disabled');
		if (s.hardware && s.engines > 0)
			state = _('Enabled (hardware)');
		else if (s.software)
			state = _('Enabled (software only)');

		var rows = [
			_('Status'), state,
			_('PPE engines'), s.engines,
			_('Connections in hardware (PPE)'), s.accelerated,
			_('Offloaded connections'), '%d / %d'.format(s.offloaded, s.total),
			_('Interfaces'), s.devices ? s.devices.split(',').join(', ') : '-'
		];

		var table = E('table', { 'class': 'table' });
		for (var i = 0; i < rows.length; i += 2)
			table.appendChild(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td left', 'width': '33%' }, [ rows[i] ]),
				E('td', { 'class': 'td left' }, [ String(rows[i + 1]) ])
			]));

		return table;
	}
});
