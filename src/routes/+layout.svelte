<script lang="ts">
	import '../app.css';
	let { children } = $props();
</script>

<svelte:head>
	<script src="https://unpkg.com/@phosphor-icons/web"></script>
</svelte:head>

{@render children()}
