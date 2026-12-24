'use strict';
'require view';

return view.extend({
	render: function() {
		var url = 'http://' + window.location.hostname + ':8001/';
		var nodes = [
			E('p', {}, E('a', { 'href': url, 'target': '_blank', 'rel': 'noreferrer', 'class': 'btn cbi-button' }, url))
		];

		// Browsers block an http frame inside an https page.
		if (window.location.protocol === 'http:')
			nodes.push(E('iframe', { 'src': url, 'style': 'width:100%;height:85vh;border:0' }));

		return E('div', {}, nodes);
	},

	handleSave: null,
	handleSaveApply: null,
	handleReset: null
});
