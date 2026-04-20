<script lang="ts">
	import PDrawer from '$lib/components/PDrawer.svelte';
	import PButton from '$lib/components/P-Button.svelte';
	import { supabase } from '$lib/supabase';
	import { onMount } from 'svelte';

	let searchQuery = $state('');
	let isCreateModalOpen = $state(false);
	let loading = $state(true);
	let rooms = $state<any[]>([]);
	
	let newRoomName = $state('');
	let newRoomId = $state('');
	let newRoomLocation = $state('');

	onMount(() => {
		loadData();
		const channel = supabase.channel('room-monitor')
			.on('postgres_changes', { event: '*', schema: 'public', table: 'romantic_rooms' }, () => loadData())
			.on('postgres_changes', { event: '*', schema: 'public', table: 'romantic_matches' }, () => loadData())
			.subscribe();
		
		return () => {
			supabase.removeChannel(channel);
		};
	});

	async function loadData() {
		loading = true;
		const { data, error } = await supabase
			.from('romantic_rooms')
			.select(`
				*,
				matches:romantic_matches(
					*,
					requester:generus!romantic_matches_requester_id_fkey(nama),
					target:generus!romantic_matches_target_id_fkey(nama)
				)
			`)
			.order('id');
		
		if (data) {
			rooms = data.map(r => {
				const activeMatch = r.matches?.find((m: any) => m.status === 'Berlangsung');
				return {
					...r,
					activeMatch,
					participants: activeMatch ? [activeMatch.requester.nama, activeMatch.target.nama] : ['-', '-'],
					timeRemaining: activeMatch ? calculateElapsed(activeMatch.started_at) : 'Waiting',
					displayStatus: r.status === 'Terisi' ? 'Active' : (r.status === 'Kosong' ? 'Available' : r.status)
				};
			});
		}
		loading = false;
	}

	function calculateElapsed(startedAt: string) {
		const diff = Math.floor((new Date().getTime() - new Date(startedAt).getTime()) / 60000);
		return `${diff}m elapsed`;
	}

	async function handleCreateRoom() {
		if (!newRoomId || !newRoomName) return;
		
		const { error } = await supabase.from('romantic_rooms').insert({
			id: newRoomId,
			nama: newRoomName,
			lokasi: newRoomLocation,
			status: 'Kosong'
		});

		if (error) {
			alert('Gagal membuat bilik: ' + error.message);
			return;
		}

		isCreateModalOpen = false;
		newRoomName = '';
		newRoomId = '';
		newRoomLocation = '';
		loadData();
	}

	async function handleDeleteRoom(id: string) {
		if (!confirm('Hapus bilik ini?')) return;
		await supabase.from('romantic_rooms').delete().eq('id', id);
		loadData();
	}

	async function toggleRoomStatus(room: any) {
		const nextStatus = room.status === 'Nonaktif' ? 'Kosong' : 'Nonaktif';
		await supabase.from('romantic_rooms').update({ status: nextStatus }).eq('id', room.id);
		loadData();
	}

	const filteredRooms = $derived(
		rooms.filter(r => r.nama.toLowerCase().includes(searchQuery.toLowerCase()) || r.id.toLowerCase().includes(searchQuery.toLowerCase()))
	);

	const stats = $derived({
		active: rooms.filter(r => r.status === 'Terisi').length,
		available: rooms.filter(r => r.status === 'Kosong').length
	});
</script>

<div class="space-y-10">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-6 pb-4 border-b-2 border-black/5">
		<div>
			<h2 class="text-3xl font-black uppercase tracking-tight">Romantic Room Monitor</h2>
			<p class="text-[0.75rem] font-bold text-gray-500 uppercase tracking-widest mt-1">Live Monitoring for Matchmaking Sessions</p>
		</div>
		<div class="flex flex-col sm:flex-row gap-3">
			<div class="p-input !py-3 !px-5 flex items-center gap-4 !w-full lg:!w-72">
				<i class="ph-bold ph-magnifying-glass text-gray-400 text-lg"></i>
				<input
					type="text"
					placeholder="Cari Bilik..."
					class="bg-transparent border-none outline-none font-bold text-[0.85rem] w-full placeholder:text-gray-300"
					bind:value={searchQuery}
				/>
			</div>
			<button 
				class="btn !bg-primary !text-white border-2 border-black font-black uppercase tracking-widest text-[0.7rem] px-6 h-14 transition-all active:translate-y-1"
				onclick={() => isCreateModalOpen = true}
			>
				<i class="ph-bold ph-plus-circle mr-2 text-xl"></i> Create Room
			</button>
		</div>
	</header>

	<div class="flex items-center justify-between font-black text-[0.65rem] text-gray-400 uppercase tracking-[0.3em]">
		<span>Active Sessions: {stats.active}</span>
		<span>Bilik Tersedia: {stats.available}</span>
	</div>

	<div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
		{#each filteredRooms as s}
			<div class="bg-white border-4 border-black p-6 flex flex-col justify-between hover:-translate-y-1 transition-all relative overflow-hidden group {s.status === 'Nonaktif' ? 'opacity-50 grayscale' : ''}">
				{#if s.status === 'Terisi'}
					<div class="absolute top-0 right-0 w-24 h-24 -mr-12 -mt-12 bg-green-500 rotate-45 border-b-4 border-black z-0"></div>
				{/if}
				
				<div class="relative z-10">
					<div class="flex justify-between items-start mb-6">
						<div>
							<h4 class="text-xl font-black uppercase leading-tight">{s.nama}</h4>
							<p class="text-[0.7rem] font-bold text-gray-400 uppercase tracking-widest mt-1">ID: {s.id} • {s.lokasi || 'Tanpa Lokasi'}</p>
						</div>
						<span class="px-2 py-1 text-[0.6rem] font-black uppercase border-2 border-black {s.status === 'Terisi' ? 'bg-green-100 text-green-700' : 'bg-orange-100 text-orange-700'}">
							{s.displayStatus}
						</span>
					</div>

					<div class="space-y-4 mb-8">
						<div class="flex items-center gap-3">
							<div class="w-8 h-8 rounded-full bg-soft-periwinkle border-2 border-black flex items-center justify-center text-white text-[0.6rem] font-black">L</div>
							<span class="text-[0.8rem] font-black">{s.participants[0]}</span>
						</div>
						<div class="flex items-center gap-6 px-1">
							<div class="w-0.5 h-4 bg-gray-200"></div>
							<i class="ph-fill ph-heart text-plum text-sm"></i>
						</div>
						<div class="flex items-center gap-3">
							<div class="w-8 h-8 rounded-full bg-plum border-2 border-black flex items-center justify-center text-white text-[0.6rem] font-black">P</div>
							<span class="text-[0.8rem] font-black">{s.participants[1]}</span>
						</div>
					</div>

					<div class="pt-6 border-t-2 border-black border-dashed flex items-center justify-between">
						<div>
							<p class="text-[0.6rem] font-black text-gray-400 uppercase tracking-widest">Elapsed</p>
							<p class="text-lg font-black {s.timeRemaining === 'Waiting' ? 'text-gray-300' : 'text-primary'}">{s.timeRemaining}</p>
						</div>
						<div class="flex gap-2">
							<button 
								class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-gray-50 hover:bg-gray-100 transition-all {s.status === 'Nonaktif' ? 'text-primary' : 'text-gray-400'}"
								title={s.status === 'Nonaktif' ? 'Aktifkan Bilik' : 'Nonaktifkan Bilik'}
								onclick={() => toggleRoomStatus(s)}
							>
								<i class="ph-bold {s.status === 'Nonaktif' ? 'ph-eye' : 'ph-eye-slash'}"></i>
							</button>
							<button 
								class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-gray-50 hover:bg-gray-100 text-red-500 transition-all"
								title="Hapus Bilik"
								onclick={() => handleDeleteRoom(s.id)}
							>
								<i class="ph-bold ph-trash-simple"></i>
							</button>
						</div>
					</div>
				</div>
			</div>
		{:else}
			{#if loading}
				{#each Array(6) as _}
					<div class="bg-gray-100 border-4 border-black rounded-2xl h-64 animate-pulse"></div>
				{/each}
			{:else}
				<div class="col-span-full py-20 text-center border-4 border-dashed border-black rounded-3xl">
					<p class="text-xl font-black uppercase text-gray-300">Tidak ada bilik ditemukan</p>
				</div>
			{/if}
		{/each}
	</div>
</div>

<!-- Modal: Create Room -->
<PDrawer isOpen={isCreateModalOpen} onClose={() => isCreateModalOpen = false} title="Add New Bilik">
	<div class="p-10 space-y-8 pb-16">
		<div class="p-form-group">
			<label class="p-label uppercase text-xs">Nama Bilik / Room Name</label>
			<input 
				type="text" 
				class="p-input !bg-gray-50 focus:!bg-white" 
				placeholder="Contoh: Bilik Al-Jannah" 
				bind:value={newRoomName}
			/>
		</div>
		<div class="p-form-group">
			<label class="p-label uppercase text-xs">Room ID (Unique)</label>
			<input 
				type="text" 
				class="p-input !bg-gray-50 focus:!bg-white" 
				placeholder="Contoh: RM-05" 
				bind:value={newRoomId}
			/>
		</div>
		<div class="p-form-group">
			<label class="p-label uppercase text-xs">Lokasi / Detail Tempat</label>
			<input 
				type="text" 
				class="p-input !bg-gray-50 focus:!bg-white" 
				placeholder="Contoh: Gedung A Lt. 2" 
				bind:value={newRoomLocation}
			/>
		</div>

		<div class="bg-gray-50 border-2 border-dashed border-black/10 p-6 rounded-2xl flex items-center gap-4">
			<i class="ph-bold ph-info text-2xl text-gray-400"></i>
			<p class="text-[0.7rem] font-bold text-gray-400 leading-relaxed uppercase tracking-wider">Bilik baru akan otomatis tersedia untuk matchmaking setelah dibuat.</p>
		</div>

		<div class="pt-6">
			<PButton variant="primary" fullWidth onclick={handleCreateRoom}>
				SIMPAN & CREATE ROOM <i class="ph-bold ph-check-circle ml-2"></i>
			</PButton>
		</div>
	</div>
</PDrawer>
