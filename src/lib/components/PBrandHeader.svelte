<script lang="ts">
	let { title = "", showBanner = false } = $props();
</script>

<div class="brand-header pt-12 pb-6 px-6 flex flex-col items-center text-center">

	{#if title}
		<h1 class="text-4xl text-brand-headline mb-4">{title}</h1>
	{/if}

	{#if showBanner}
		<div class="brush-banner text-brand-navy text-[0.65rem] font-black uppercase tracking-[0.25em]">
			Kenal dan Dekat Tumbuh Bersama
		</div>
	{/if}
</div>

<style>
	@reference "../../app.css";
</style>
