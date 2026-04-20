<script lang="ts">
	import { toast } from '$lib/toast';
	import { flip } from 'svelte/animate';
	import { fade, fly } from 'svelte/transition';
</script>

<div class="fixed top-6 right-6 z-[9999] flex flex-col gap-3 w-full max-w-[320px] pointer-events-none">
	{#each $toast as t (t.id)}
		<div
			animate:flip={{ duration: 300 }}
			in:fly={{ x: 50, duration: 400 }}
			out:fade={{ duration: 200 }}
			class="pointer-events-auto p-card !p-4 !rounded-2xl border-4 border-black flex items-center gap-4 shadow-[8px_8px_0px_0px_rgba(0,0,0,1)]
				{t.type === 'success' ? 'bg-primary text-white' : ''}
				{t.type === 'error' ? 'bg-red-500 text-white' : ''}
				{t.type === 'info' ? 'bg-white text-black' : ''}"
		>
			<div class="w-10 h-10 shrink-0 bg-black/20 rounded-xl flex items-center justify-center">
				{#if t.type === 'success'}
					<i class="ph-bold ph-check-circle text-xl"></i>
				{:else if t.type === 'error'}
					<i class="ph-bold ph-warning-circle text-xl"></i>
				{:else}
					<i class="ph-bold ph-info text-xl"></i>
				{/if}
			</div>
			<p class="text-[0.8rem] font-black uppercase leading-tight">{t.message}</p>
		</div>
	{/each}
</div>
