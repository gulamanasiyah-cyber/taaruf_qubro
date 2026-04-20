<script lang="ts">
	import { page } from '$app/state';

	interface Props {
		selectedMatchCount?: number;
	}

	let { selectedMatchCount = 0 }: Props = $props();

	const navItems = [
		{ href: '/catalog', icon: 'ph ph-magnifying-glass', activeIcon: 'ph-fill ph-magnifying-glass', label: 'Cari' },
		{ href: '/matches', icon: 'ph ph-heart', activeIcon: 'ph-fill ph-heart', label: 'RR' },
		{ href: '/profile', icon: 'ph ph-user-circle', activeIcon: 'ph-fill ph-user-circle', label: 'Profil' }
	];
</script>

<div class="fixed bottom-0 left-1/2 -translate-x-1/2 w-full max-w-[400px] h-[75px] bg-white border-t border-gray-100 flex justify-around items-center px-6 z-[999]">
	{#each navItems as item}
		{@const isActive = page.url.pathname.startsWith(item.href)}
		<a 
			href={item.href} 
			class="relative flex flex-col items-center justify-center w-14 h-14 rounded-2xl transition-all {isActive ? 'text-primary bg-primary/5' : 'text-gray-300 hover:text-gray-400'}"
		>
			<i class="{isActive ? item.activeIcon : item.icon} text-2xl"></i>
			
			{#if item.href === '/matches' && selectedMatchCount > 0}
				<span class="absolute top-2 right-2 w-4 h-4 bg-rose-500 text-white text-[0.5rem] font-black rounded-full flex items-center justify-center border-2 border-white">
					{selectedMatchCount}
				</span>
			{/if}
			
			<span class="text-[0.6rem] font-bold mt-0.5 {isActive ? 'opacity-100' : 'opacity-0'} transition-opacity">
				{item.label}
			</span>
		</a>
	{/each}
</div>

<style>
	/* Navigation icons use consistent Phosphor styling */
</style>
