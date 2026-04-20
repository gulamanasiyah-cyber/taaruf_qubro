<script lang="ts">
	interface Props {
		children?: any;
		title?: string;
		subtitle?: string;
		class?: string;
		background?: string;
	}

	let { 
		children, 
		title, 
		subtitle, 
		class: className = '',
		background = 'bg-white' 
	}: Props = $props();
</script>

<div class="wire-card {background} {className}">
	{#if title || subtitle}
		<div class="mb-4">
			{#if title}<h3 class="text-lg font-bold leading-tight">{title}</h3>{/if}
			{#if subtitle}<p class="text-[0.75rem] font-medium text-gray-400 mt-1">{subtitle}</p>{/if}
		</div>
	{/if}
	
	<div>
		{@render children?.()}
	</div>
</div>
