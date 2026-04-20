export default {
	content: ['./src/**/*.{html,js,svelte,ts}'],
	theme: {
		extend: {
			colors: {
				black: '#1E293B',
				white: '#FFFFFF',
				primary: '#5B54A3',
				accent: '#FACC15',
				'gray-50': '#F8FAFC',
				'gray-100': '#F1F5F9',
				'gray-200': '#E2E8F0',
				'gray-300': '#CBD5E1',
				'gray-400': '#94A3B8',
				'gray-500': '#64748B',
				'gray-900': '#0F172A'
			},
			borderWidth: {
				'3': '3px',
				'thick': '2px'
			},
			boxShadow: {
				'flat': '4px 4px 0px 0px #1E293B',
				'flat-sm': '2px 2px 0px 0px #1E293B'
			},
			borderRadius: {
				'md': '12px',
				'lg': '24px'
			}
		}
	},
	plugins: []
};
