<script lang="ts">
	interface Participant {
		id: string;
		nama: string;
		usia: number;
		desa: string;
		pendidikan: string;
		foto: string | string[];
		is_hidden?: boolean;
	}

	interface Props {
		participant: Participant;
		onclick: () => void;
	}

	let { participant, onclick }: Props = $props();
</script>

<!-- svelte-ignore a11y_click_events_have_key_events -->
<!-- svelte-ignore a11y_no_static_element_interactions -->
<div 
	class="bg-white border-2 border-black rounded-xl overflow-hidden cursor-pointer hover:-translate-y-1 hover:-translate-x-1 transition-all group active:translate-x-0 active:translate-y-0 {participant.is_hidden ? 'opacity-70' : ''}" 
	{onclick}
>
	<div class="relative h-[180px] bg-gray-50 flex items-center justify-center border-b-2 border-black overflow-hidden">
		{#if participant.foto}
			{@const displayFoto = Array.isArray(participant.foto) ? participant.foto[0] : participant.foto}
			{#if displayFoto && displayFoto.length > 0}
				<img 
					src={displayFoto} 
					alt={participant.nama} 
					class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-500 {participant.is_hidden ? 'grayscale brightness-50' : ''}" 
				/>
			{:else}
				<i class="ph ph-user text-4xl text-gray-300"></i>
			{/if}
		{:else}
			<i class="ph ph-user text-4xl text-gray-300"></i>
		{/if}
		
		<div class="absolute top-2 left-2 px-2 py-1 bg-dusty-mauve rounded-md text-[0.6rem] font-black text-white border-2 border-black z-10">
			{participant.usia} TH
		</div>

		{#if participant.is_hidden}
			<div class="absolute inset-0 flex items-center justify-center bg-black/20 pointer-events-none">
				<span class="px-4 py-1.5 bg-red-600 text-white text-[0.7rem] font-black uppercase tracking-widest border-2 border-black -rotate-12 shadow-[4px_4px_0px_#000]">HIDDEN</span>
			</div>
		{/if}
	</div>
	
	<div class="p-3">
		<div class="flex items-center justify-between gap-2 mb-1">
			<h4 class="font-black text-[0.7rem] truncate uppercase leading-none">{participant.nama}</h4>
			<span class="text-[0.6rem] font-black bg-black text-white px-1.5 py-0.5 rounded uppercase">#{participant.id}</span>
		</div>
		<div class="flex items-center gap-1 mt-1">
			<span class="text-[0.6rem] font-bold text-gray-500 uppercase tracking-widest leading-none">{participant.desa}</span>
		</div>
	</div>
</div>
