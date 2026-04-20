import { writable } from 'svelte/store';

export type ToastType = 'success' | 'error' | 'info';

export interface Toast {
	id: number;
	message: string;
	type: ToastType;
}

function createToastStore() {
	const { subscribe, update } = writable<Toast[]>([]);

	function show(message: string, type: ToastType = 'info') {
		const id = Date.now();
		update(all => [{ id, message, type }, ...all]);
		
		setTimeout(() => {
			update(all => all.filter(t => t.id !== id));
		}, 3000);
	}

	return {
		subscribe,
		success: (m: string) => show(m, 'success'),
		error: (m: string) => show(m, 'error'),
		info: (m: string) => show(m, 'info')
	};
}

export const toast = createToastStore();
