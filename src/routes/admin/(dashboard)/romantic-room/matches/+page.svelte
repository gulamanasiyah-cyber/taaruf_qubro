<script lang="ts">
	import { supabase } from '$lib/supabase';
	import { onMount } from 'svelte';

	let searchQuery = $state('');
	let records = $state<any[]>([]);
	let loading = $state(true);

	onMount(() => {
		loadData();
		const channel = supabase.channel('match-updates')
			.on('postgres_changes', { event: '*', schema: 'public', table: 'romantic_matches' }, () => loadData())
			.subscribe();
		return () => {
			supabase.removeChannel(channel);
		};
	});

	async function loadData() {
		loading = true;
		const { data, error } = await supabase.from('romantic_matches').select(`
			*,
			requester:generus!romantic_matches_requester_id_fkey(id, nama, jenis_kelamin, nomor_unik),
			target:generus!romantic_matches_target_id_fkey(id, nama, jenis_kelamin, nomor_unik)
		`).order('created_at', { ascending: false });
		
		let finalData = data;
		if (error) {
			console.error('Matches Load Error:', error);
			const { data: retryData } = await supabase.from('romantic_matches').select(`
				*,
				requester:requester_id(id, nama, jenis_kelamin, nomor_unik),
				target:target_id(id, nama, jenis_kelamin, nomor_unik)
			`).order('created_at', { ascending: false });
			finalData = retryData;
		}

		if (finalData) {
			records = finalData.map(m => ({
				...m,
				id: m.id.slice(0, 8).toUpperCase(),
				requester: m.requester?.nama || 'Unknown',
				reqGender: m.requester?.jenis_kelamin || '?',
				target: m.target?.nama || 'Unknown',
				tarGender: m.target?.jenis_kelamin || '?',
				date: new Date(m.created_at).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) + ', ' + new Date(m.created_at).toLocaleDateString()
			}));
		}
		loading = false;
	}

	const filteredMatches = $derived(
		records.filter(m => 
			m.requester.toLowerCase().includes(searchQuery.toLowerCase()) ||
			m.target.toLowerCase().includes(searchQuery.toLowerCase()) ||
			(m.outcome && m.outcome.toLowerCase().includes(searchQuery.toLowerCase()))
		)
	);

	function getOutcomeStyles(outcome: string) {
		if (!outcome) return 'bg-gray-50 text-gray-400 border-dashed border-gray-300';
		if (outcome === 'Lanjut - Lanjut') return 'bg-green-100 text-green-700 border-green-700';
		if (outcome.includes('Tidak Lanjut - Tidak Lanjut')) return 'bg-red-100 text-red-700 border-red-700';
		if (outcome.includes('Ragu')) return 'bg-orange-100 text-orange-700 border-orange-700';
		return 'bg-gray-100 text-gray-500 border-black';
	}

	function getGenderStyles(gender: string) {
		return gender === 'L' ? 'bg-soft-periwinkle border-black' : 'bg-plum border-black';
	}
</script>

<div class="space-y-10">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-6 pb-6 border-b-2 border-black/5">
		<div>
			<h2 class="text-3xl font-black uppercase tracking-tight">Laporan Kecocokan</h2>
			<p class="text-[0.75rem] font-bold text-gray-500 uppercase tracking-widest mt-1">Summary of matchmaking session outcomes</p>
		</div>
		<div class="flex flex-col sm:flex-row gap-3">
			<div class="p-input !py-3 !px-5 flex items-center gap-4 !w-full lg:!w-72">
				<i class="ph-bold ph-magnifying-glass text-gray-400 text-lg"></i>
				<input
					type="text"
					placeholder="Cari Peserta..."
					class="bg-transparent border-none outline-none font-bold text-[0.85rem] w-full placeholder:text-gray-300"
					bind:value={searchQuery}
				/>
			</div>
			<button class="w-14 h-14 shrink-0 btn !bg-white border-2 border-black flex items-center justify-center transition-all active:translate-y-1">
				<i class="ph-bold ph-sliders-horizontal text-xl"></i>
			</button>
			<button class="btn !bg-primary !text-white border-2 border-black font-black uppercase tracking-widest text-[0.7rem] px-8 h-14 flex items-center gap-2 transition-all active:translate-y-1">
				<i class="ph-bold ph-file-arrow-down text-xl"></i> Export CSV
			</button>
		</div>
	</header>

	<!-- Match List Table -->
	<div class="bg-white border-4 border-black">
		<div class="overflow-x-auto">
			<table class="w-full text-left border-collapse">
				<thead>
					<tr class="bg-gray-50 border-b-4 border-black">
						<th class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400">ID</th>
						<th class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400">Pemanggil</th>
						<th class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400 text-center">Outcome Status</th>
						<th class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400 text-right">Dipanggil</th>
						<th class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400 text-right">Waktu Sesi</th>
					</tr>
				</thead>
				<tbody class="divide-y-2 divide-black/5">
					{#each filteredMatches as match}
						<tr class="hover:bg-gray-50/50 transition-colors">
							<td class="px-8 py-6 text-[0.7rem] font-black text-gray-300">
								{match.id}
							</td>
							<td class="px-8 py-6">
								<div class="flex items-center gap-3">
									<div class="w-8 h-8 rounded-lg border-2 flex items-center justify-center text-white text-[0.6rem] font-black {getGenderStyles(match.reqGender)}">{match.reqGender}</div>
									<p class="font-black text-[0.85rem] uppercase">{match.requester}</p>
								</div>
							</td>
							<td class="px-8 py-6">
								<div class="flex justify-center">
									<span class="px-4 py-1.5 border-2 border-black rounded-xl text-[0.6rem] font-black uppercase tracking-widest text-center min-w-[200px] {getOutcomeStyles(match.outcome)}">
										{match.outcome || 'BELUM ADA HASIL'}
									</span>
								</div>
							</td>
							<td class="px-8 py-6 text-right">
								<div class="flex items-center justify-end gap-3">
									<p class="font-black text-[0.85rem] uppercase">{match.target}</p>
									<div class="w-8 h-8 rounded-lg border-2 flex items-center justify-center text-white text-[0.6rem] font-black {getGenderStyles(match.tarGender)}">{match.tarGender}</div>
								</div>
							</td>
							<td class="px-8 py-6 text-right">
								<p class="text-[0.65rem] font-bold text-gray-400 uppercase">{match.date}</p>
							</td>
						</tr>
					{:else}
						<tr>
							<td colspan="5" class="px-8 py-20 text-center opacity-30">
								<p class="text-xl font-black uppercase tracking-widest">Belum ada laporan kecocokan</p>
							</td>
						</tr>
					{/each}
				</tbody>
			</table>
		</div>
	</div>

	<div class="p-6 bg-gray-50 border-4 border-black border-dashed rounded-2xl flex items-center justify-between">
		<p class="text-[0.7rem] font-black text-gray-400 uppercase tracking-widest">
			Total {filteredMatches.length} Sesi Matchmaking Hari Ini
		</p>
		<p class="text-[0.7rem] font-black text-primary uppercase">
			Auto-Generated Result Report
		</p>
	</div>
</div>

