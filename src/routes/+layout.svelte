<script lang="ts">
	import '../app.css';
	import PToast from '$lib/components/P-Toast.svelte';
	let { children } = $props();
</script>

<svelte:head>
	<script src="https://unpkg.com/@phosphor-icons/web"></script>
</svelte:head>

<PToast />
{@render children()}
