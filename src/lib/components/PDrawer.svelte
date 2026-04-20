<script lang="ts">
	import { fly, fade } from 'svelte/transition';

	interface Props {
		isOpen: boolean;
		onClose: () => void;
		title?: string;
		children?: any;
		maxWidth?: string;
	}

	let { isOpen, onClose, title, children, maxWidth = 'max-w-4xl' }: Props = $props();

	const maxWidthMap: Record<string, string> = {
		'max-w-4xl': 'lg:max-w-4xl',
		'max-w-5xl': 'lg:max-w-5xl',
		'max-w-6xl': 'lg:max-w-6xl',
		'max-w-7xl': 'lg:max-w-7xl',
		'max-w-full': 'lg:max-w-[95vw]'
	};

	function handleKeydown(event: KeyboardEvent) {
		if (event.key === 'Escape' && isOpen) {
			onClose();
		}
	}
</script>

<svelte:window onkeydown={handleKeydown} />

{#if isOpen}
	<!-- Backdrop -->
	<!-- svelte-ignore a11y_click_events_have_key_events -->
	<!-- svelte-ignore a11y_no_static_element_interactions -->
	<div
		class="fixed inset-0 bg-black/40 z-[9998] backdrop-blur-[2px]"
		transition:fade={{ duration: 200 }}
		onclick={onClose}
	></div>

	<!-- Drawer content -->
	<div
		class="fixed bottom-0 left-1/2 -translate-x-1/2 w-full max-w-[400px] bg-white z-[9999] rounded-t-[24px] border-t-4 border-x-4 border-black flex flex-col max-h-[95vh] overflow-hidden lg:bottom-auto lg:top-1/2 lg:left-1/2 lg:-translate-x-1/2 lg:-translate-y-1/2 lg:w-[90%] {maxWidthMap[maxWidth] || 'lg:max-w-4xl'} lg:rounded-2xl lg:border-4"
		transition:fly={{ y: 500, duration: 400 }}
	>
		<!-- Handle Bar (Mobile) -->
		<div class="flex justify-center p-4 lg:hidden">
			<div class="w-12 h-1.5 bg-gray-200 rounded-full border border-black/5"></div>
		</div>

		{#if title}
			<div class="px-8 py-5 border-b-2 border-black flex justify-between items-center bg-gray-50/50">
				<h3 class="text-xl font-black uppercase tracking-tight">{title}</h3>
				<button 
					onclick={onClose} 
					class="w-10 h-10 flex items-center justify-center border-2 border-black rounded-lg bg-white hover:bg-gray-100 transition-all active:translate-y-0.5 active:translate-x-0.5 shadow-[2px_2px_0px_#000] active:shadow-none"
				>
					<i class="ph-bold ph-x text-lg"></i>
				</button>
			</div>
		{/if}

		<div class="flex-1 overflow-y-auto w-full grainy-bg">
			{@render children?.()}
		</div>
	</div>
{/if}

