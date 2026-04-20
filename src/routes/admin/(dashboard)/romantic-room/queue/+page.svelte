<script lang="ts">
	import PDrawer from '$lib/components/PDrawer.svelte';
	import PButton from '$lib/components/P-Button.svelte';
	import { supabase } from '$lib/supabase';
	import { onMount } from 'svelte';

	let isAssignModalOpen = $state(false);
	let selectedPair = $state<any>(null);
	let queue = $state<any[]>([]);
	let availableRooms = $state<any[]>([]);
	let loading = $state(true);

	onMount(() => {
		loadData();
		const channel = supabase.channel('queue-updates')
			.on('postgres_changes', { event: '*', schema: 'public', table: 'romantic_queue' }, () => loadData())
			.on('postgres_changes', { event: '*', schema: 'public', table: 'romantic_rooms' }, () => loadData())
			.subscribe();
		
		return () => {
			supabase.removeChannel(channel);
		};
	});

	async function loadData() {
		loading = true;
		const [{ data: qData, error: qError }, { data: rData }] = await Promise.all([
			supabase.from('romantic_queue').select(`
				*,
				requester:generus!romantic_queue_requester_id_fkey(id, nama, jenis_kelamin, nomor_unik),
				target:generus!romantic_queue_target_id_fkey(id, nama, jenis_kelamin, nomor_unik)
			`).eq('status', 'Waiting').order('created_at', { ascending: true }),
			supabase.from('romantic_rooms').select('*').eq('status', 'Kosong')
		]);

		if (qError) {
			console.error('Queue Load Error:', qError);
			// Fallback to simpler join if constraint name is different
			const { data: retryData } = await supabase.from('romantic_queue').select(`
				*,
				requester:requester_id(id, nama, jenis_kelamin, nomor_unik),
				target:target_id(id, nama, jenis_kelamin, nomor_unik)
			`).eq('status', 'Waiting').order('created_at', { ascending: true });
			queue = retryData || [];
		} else {
			queue = qData || [];
		}
		
		availableRooms = rData || [];
		loading = false;
	}

	function openAssignModal(pair: any) {
		selectedPair = pair;
		isAssignModalOpen = true;
	}

	async function handleAssign(roomId: string) {
		if (!selectedPair) return;

		// 1. Move from queue to matches (Berlangsung)
		const { error: matchError } = await supabase.from('romantic_matches').insert({
			requester_id: selectedPair.requester_id,
			target_id: selectedPair.target_id,
			room_id: roomId,
			status: 'Berlangsung',
			started_at: new Date().toISOString()
		});

		if (matchError) {
			console.error('Error creating match:', matchError);
			return;
		}

		// 2. Update Room status
		await supabase.from('romantic_rooms').update({ status: 'Terisi' }).eq('id', roomId);

		// 3. Update Queue status
		await supabase.from('romantic_queue').update({ status: 'Assigned' }).eq('id', selectedPair.id);

		isAssignModalOpen = false;
		loadData();
	}

	function getGenderStyles(gender: string) {
		return gender === 'L' ? 'bg-soft-periwinkle' : 'bg-plum';
	}

	function calculateWaitTime(createdAt: string) {
		const mins = Math.floor((new Date().getTime() - new Date(createdAt).getTime()) / 60000);
		return `Wait ${mins}m`;
	}
</script>

<div class="space-y-10">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-6 pb-6 border-b-2 border-black/5">
		<div>
			<h2 class="text-3xl font-black uppercase tracking-tight">Antrian Romantic Room</h2>
			<p class="text-[0.75rem] font-bold text-gray-500 uppercase tracking-widest mt-1">Manage waiting list and room assignments</p>
		</div>
		<div class="flex gap-4">
			<a href="/admin/romantic-room" class="btn !bg-white hover:!bg-gray-50 border-2 border-black flex items-center">
				<i class="ph-bold ph-arrow-left mr-2"></i> Back to Rooms
			</a>
		</div>
	</header>

	<!-- Queue Table -->
	<div class="bg-white border-4 border-black">
		<div class="p-6 border-b-4 border-black bg-gray-50 flex items-center justify-between">
			<h4 class="text-lg font-black uppercase">Daftar Tunggu Pasangan</h4>
			<div class="flex items-center gap-2">
				<div class="w-2.5 h-2.5 rounded-full bg-green-500 border border-black animate-pulse"></div>
				<span class="text-[0.65rem] font-black uppercase tracking-widest">Live Updates</span>
			</div>
		</div>
		<div class="overflow-x-auto">
			<table class="w-full text-left border-collapse">
				<thead>
					<tr class="border-b-2 border-black">
						<th class="px-8 py-4 text-[0.65rem] font-black uppercase tracking-widest text-gray-400">Pemanggil</th>
						<th class="px-8 py-4 text-[0.65rem] font-black uppercase tracking-widest text-gray-400">Dipanggil</th>
						<th class="px-8 py-4 text-[0.65rem] font-black uppercase tracking-widest text-gray-400">Wait Time</th>
						<th class="px-8 py-4 text-[0.65rem] font-black uppercase tracking-widest text-gray-400 text-right">Action</th>
					</tr>
				</thead>
				<tbody class="divide-y-2 divide-black/5">
					{#each queue as item}
						<tr class="hover:bg-gray-50/50 transition-colors">
							<td class="px-8 py-6">
								<div class="flex items-center gap-3">
									<div class="w-8 h-8 rounded-full border-2 border-black flex items-center justify-center text-white text-[0.6rem] font-black shadow-[2px_2px_0px_black] {getGenderStyles(item.requester.jenis_kelamin)}">{item.requester.jenis_kelamin}</div>
									<p class="font-black text-[0.85rem] uppercase">{item.requester.nama}</p>
								</div>
							</td>
							<td class="px-8 py-6">
								<div class="flex items-center gap-3">
									<div class="w-8 h-8 rounded-full border-2 border-black flex items-center justify-center text-white text-[0.6rem] font-black shadow-[2px_2px_0px_black] {getGenderStyles(item.target.jenis_kelamin)}">{item.target.jenis_kelamin}</div>
									<p class="font-black text-[0.85rem] uppercase">{item.target.nama}</p>
								</div>
							</td>
							<td class="px-8 py-6">
								<span class="text-[0.8rem] font-bold text-gray-500">{calculateWaitTime(item.created_at)}</span>
							</td>
							<td class="px-8 py-6 text-right">
								<button 
									class="px-5 py-2.5 bg-primary text-white border-2 border-black rounded-xl text-[0.7rem] font-black uppercase tracking-widest hover:-translate-y-0.5 transition-all active:translate-y-0"
									onclick={() => openAssignModal(item)}
								>
									Assign Room
								</button>
							</td>
						</tr>
					{:else}
						<tr>
							<td colspan="4" class="px-8 py-20 text-center opacity-30">
								<p class="text-xl font-black uppercase tracking-widest">Tidak ada antrian</p>
							</td>
						</tr>
					{/each}
				</tbody>
			</table>
		</div>
	</div>
</div>

<!-- Modal: Assign Pair to Room -->
<PDrawer isOpen={isAssignModalOpen} onClose={() => isAssignModalOpen = false} title="Assign to Room">
	{#if selectedPair}
		<div class="p-8 space-y-10">
			<!-- Pair Preview -->
			<div class="bg-gray-50 border-4 border-black border-dashed p-6 rounded-3xl">
				<p class="text-[0.6rem] font-black text-gray-400 uppercase tracking-widest mb-4 text-center">Selected Pairing</p>
				<div class="flex items-center justify-center gap-6">
					<div class="text-center">
						<div class="w-12 h-12 rounded-full border-2 border-black flex items-center justify-center text-white font-black mx-auto mb-2 {getGenderStyles(selectedPair.requester.jenis_kelamin)}">{selectedPair.requester.jenis_kelamin}</div>
						<p class="text-xs font-black uppercase whitespace-nowrap">{selectedPair.requester.nama}</p>
					</div>
					<i class="ph-fill ph-heart text-plum text-2xl animate-pulse"></i>
					<div class="text-center">
						<div class="w-12 h-12 rounded-full border-2 border-black flex items-center justify-center text-white font-black mx-auto mb-2 {getGenderStyles(selectedPair.target.jenis_kelamin)}">{selectedPair.target.jenis_kelamin}</div>
						<p class="text-xs font-black uppercase whitespace-nowrap">{selectedPair.target.nama}</p>
					</div>
				</div>
			</div>

			<!-- Room Selection -->
			<div class="space-y-6">
				<h5 class="text-xs font-black uppercase tracking-widest text-gray-400">Available Rooms</h5>
				<div class="grid grid-cols-1 gap-4">
					{#each availableRooms as room}
						<button 
							class="w-full p-6 border-4 border-black bg-white flex items-center justify-between group hover:bg-gray-50 transition-all active:translate-y-1"
							onclick={() => handleAssign(room.id)}
						>
							<div class="text-left">
								<p class="text-[0.6rem] font-black text-gray-400 uppercase tracking-widest">{room.id}</p>
								<p class="text-lg font-black uppercase">{room.name}</p>
							</div>
							<div class="w-10 h-10 bg-gray-100 border-2 border-black rounded-lg flex items-center justify-center group-hover:bg-primary group-hover:text-white transition-colors">
								<i class="ph-bold ph-arrow-right text-xl"></i>
							</div>
						</button>
					{/each}
				</div>
			</div>

			{#if availableRooms.length === 0}
				<div class="text-center py-10 opacity-50">
					<i class="ph-bold ph-ghost text-4xl mb-4"></i>
					<p class="text-sm font-black uppercase">No rooms available right now</p>
				</div>
			{/if}
		</div>
	{/if}
</PDrawer>
