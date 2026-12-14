import { defineConfig } from 'cf/config';

export default defineConfig({
	worker: {
		name: 'flowdesk-frontend',
		compatibilityDate: '2026-12-14'
	}
});
