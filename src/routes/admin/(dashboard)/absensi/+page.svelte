<script lang="ts">
	import { supabase } from '$lib/supabase';
	import { onMount } from 'svelte';

	let checkInId = $state('');
	let records = $state<any[]>([]);
	let loading = $state(true);
	let stats = $state({ total: 0, present: 0 });

	onMount(() => {
		loadData();
		const channel = supabase.channel('absensi-updates')
			.on('postgres_changes', { event: '*', schema: 'public', table: 'absensi' }, () => loadData())
			.subscribe();
		return () => {
			supabase.removeChannel(channel);
		};
	});

	async function loadData() {
		loading = true;
		const [{ data: aData, error: aError }, { data: gData }] = await Promise.all([
			supabase.from('absensi').select(`
				*,
				generus:generus_id(*)
			`).order('timestamp', { ascending: false }).limit(10),
			supabase.from('generus').select('id', { count: 'exact' })
		]);

		if (aError) console.error('Absensi Load Error:', aError);

		if (aData) {
			records = aData.map(a => ({
				name: a.generus?.nama || 'Unknown',
				time: new Date(a.timestamp).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
				method: a.method,
				status: a.status
			}));
		}
		
		// Re-fetch proper count for stats
		const { count } = await supabase.from('absensi').select('*', { count: 'exact', head: true });
		const { count: totalCount } = await supabase.from('generus').select('*', { count: 'exact', head: true });
		stats.present = count || 0;
		stats.total = totalCount || 0;

		loading = false;
	}

	async function handleManualCheckIn() {
		if (!checkInId) return;

		// 1. Find generus by nomor unik
		const { data: userData, error: userError } = await supabase
			.from('generus')
			.select('id')
			.eq('nomor_unik', checkInId.trim())
			.single();

		if (userError || !userData) {
			alert('Peserta tidak ditemukan!');
			return;
		}

		// 2. Check if already checked in
		const { data: existing } = await supabase
			.from('absensi')
			.select('id')
			.eq('generus_id', userData.id)
			.single();

		if (existing) {
			alert('Peserta sudah melakukan check-in!');
			checkInId = '';
			return;
		}

		// 3. Insert record
		const { error: insError } = await supabase.from('absensi').insert({
			generus_id: userData.id,
			method: 'Manual',
			status: 'Hadir'
		});

		if (insError) {
			console.error(insError);
			return;
		}

		checkInId = '';
		loadData();
	}

	const attendanceRate = $derived(stats.total > 0 ? ((stats.present / stats.total) * 100).toFixed(1) : '0.0');
</script>

<div class="space-y-10">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-6">
		<div>
			<h2 class="text-3xl font-black uppercase tracking-tight">Absensi & Check-in</h2>
			<p class="text-[0.75rem] font-bold text-gray-500 uppercase tracking-widest mt-1">Real-time attendance tracking system</p>
		</div>
		<div class="flex items-center gap-6">
			<div class="text-right">
				<p class="text-[0.6rem] font-black text-gray-400 uppercase tracking-widest">Attendance Rate</p>
				<p class="text-2xl font-black">{attendanceRate}%</p>
			</div>
			<div class="w-12 h-12 bg-primary border-2 border-black rounded-lg flex items-center justify-center text-white">
				<i class="ph-bold ph-chart-line-up text-2xl"></i>
			</div>
		</div>
	</header>

	<div class="grid grid-cols-1 lg:grid-cols-3 gap-10">
		<!-- Left: Quick Check-in -->
		<div class="lg:col-span-1 space-y-6">
			<div class="bg-white border-4 border-black p-8">
				<h4 class="text-lg font-black uppercase tracking-tight mb-6">Manual Entry</h4>
				<form onsubmit={(e) => { e.preventDefault(); handleManualCheckIn(); }} class="space-y-4">
					<div class="p-form-group">
						<label class="p-label">Unique ID / Card Number</label>
						<input 
							type="text" 
							class="p-input !bg-gray-50"
							placeholder="PDKT-XXXX"
							bind:value={checkInId}
						/>
					</div>
					<button 
						type="submit"
						class="wire-btn w-full !bg-primary !text-white active:translate-y-1 active:translate-x-1 transition-all uppercase font-black"
					>
						Check In <i class="ph-bold ph-check-circle ml-2"></i>
					</button>
				</form>
			</div>

			<div class="bg-dusty-grape border-4 border-black p-8 text-white text-center">
				<div class="w-20 h-20 bg-white/10 border-2 border-white/20 rounded-2xl flex items-center justify-center mx-auto mb-6">
					<i class="ph-bold ph-qr-code text-4xl"></i>
				</div>
				<h4 class="text-lg font-black uppercase mb-2">QR Terminal</h4>
				<p class="text-[0.7rem] font-bold text-white/60 uppercase tracking-widest leading-relaxed">External tablet/scanner is connected to this terminal ID: ADM-01</p>
				<button class="mt-8 px-6 py-3 border-2 border-white/30 rounded-xl text-[0.7rem] font-black uppercase tracking-widest hover:bg-white/10 transition-colors">
					Reset Connection
				</button>
			</div>
		</div>

		<!-- Right: Recent Activity -->
		<div class="lg:col-span-2">
			<div class="bg-white border-4 border-black flex flex-col h-full">
				<div class="p-6 border-b-4 border-black flex items-center justify-between bg-gray-50">
					<h4 class="text-lg font-black uppercase tracking-tight">Recent Check-ins</h4>
					<button class="text-[0.7rem] font-black uppercase tracking-widest text-primary underline">View All Log</button>
				</div>
				<div class="flex-1 overflow-y-auto">
					<table class="w-full text-left border-collapse">
						<tbody class="divide-y-2 divide-black/5">
							{#each records as entry}
								<tr class="hover:bg-gray-50/50 transition-colors">
									<td class="px-8 py-5">
										<div class="flex items-center gap-4">
											<div class="w-10 h-10 bg-gray-100 rounded-lg flex items-center justify-center">
												<i class="ph ph-user text-xl text-gray-400"></i>
											</div>
											<div>
												<p class="font-black text-[0.85rem]">{entry.name}</p>
												<p class="text-[0.65rem] font-bold text-gray-400 uppercase tracking-widest">{entry.method}</p>
											</div>
										</div>
									</td>
									<td class="px-8 py-5 text-[0.75rem] font-bold text-gray-500">
										{entry.time}
									</td>
									<td class="px-8 py-5 text-right">
										<span class="px-3 py-1 bg-green-100 text-green-700 border-2 border-black rounded-md text-[0.6rem] font-black uppercase tracking-widest">
											{entry.status}
										</span>
									</td>
								</tr>
							{:else}
								<tr>
									<td colspan="3" class="px-8 py-20 text-center opacity-30">
										<p class="text-xl font-black uppercase tracking-widest">Belum ada absensi</p>
									</td>
								</tr>
							{/each}
						</tbody>
					</table>
				</div>
				<div class="p-6 border-t-4 border-black bg-gray-50 text-center">
					<p class="text-[0.75rem] font-black text-gray-400 uppercase tracking-tighter">Event Duration: 08:00 - 17:00 (Jakarta Time)</p>
				</div>
			</div>
		</div>
	</div>
</div>
