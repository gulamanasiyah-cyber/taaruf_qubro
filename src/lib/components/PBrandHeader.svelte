<script lang="ts">
	import { rrStore } from '$lib/features/matching/rr_store.svelte';

	let { title = "", showBanner = false } = $props();
	const selectedCount = $derived(rrStore.totalCount);
</script>

<div class="brand-header pt-12 pb-6 px-6 flex flex-col items-center text-center relative">
	{#if selectedCount > 0}
		<div class="absolute right-6 top-10 flex flex-col items-center animate-in fade-in slide-in-from-top-4 duration-500">
			<div class="relative">
				<i class="ph-fill ph-heart text-3xl text-rose-500"></i>
				<span class="absolute -top-1 -right-1 w-5 h-5 bg-rose-500 text-white text-[0.6rem] font-bold rounded-full flex items-center justify-center border-2 border-white shadow-sm">
					{selectedCount}
				</span>
			</div>
		</div>
	{/if}

	{#if title}
		<h1 class="text-4xl text-brand-headline mb-2">{title}</h1>
	{/if}

	{#if showBanner}
		<div class="brush-banner text-brand-navy text-[0.6rem] font-black uppercase tracking-[0.2em] opacity-60">
			Kenal dan Dekat Tumbuh Bersama
		</div>
	{/if}
</div>

<style>
	@reference "../../app.css";
</style>
