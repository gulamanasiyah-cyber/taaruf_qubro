<script lang="ts">
	import { supabase } from '$lib/supabase';
	import { onMount } from 'svelte';

	let stats = $state([
		{ name: 'Total Peserta', value: '0', detail: 'Loading...', icon: 'ph-bold ph-users' },
		{ name: 'Hadir Absensi', value: '0', detail: '0% Check-in', icon: 'ph-bold ph-calendar-check' },
		{ name: 'Romantic Rooms', value: '0', detail: 'Active Sessions', icon: 'ph-bold ph-heart' },
		{ name: 'Matches Made', value: '0', detail: 'Total Results', icon: 'ph-bold ph-sparkles' },
	]);

	onMount(() => {
		loadStats();
		
		// Realtime subscription for stats
		const channels = [
			supabase.channel('stats-generus').on('postgres_changes', { event: '*', schema: 'public', table: 'generus' }, () => loadStats()),
			supabase.channel('stats-absensi').on('postgres_changes', { event: '*', schema: 'public', table: 'absensi' }, () => loadStats()),
			supabase.channel('stats-rooms').on('postgres_changes', { event: '*', schema: 'public', table: 'romantic_rooms' }, () => loadStats())
		].map(c => c.subscribe());

		return () => channels.forEach(c => supabase.removeChannel(c));
	});

	async function loadStats() {
		const [
			{ count: totalGen, data: genData },
			{ count: totalAbs },
			{ count: activeRooms },
			{ count: totalMatches }
		] = await Promise.all([
			supabase.from('generus').select('*', { count: 'exact' }),
			supabase.from('absensi').select('*', { count: 'exact', head: false }),
			supabase.from('romantic_rooms').select('*', { count: 'exact' }).eq('status', 'In Use'),
			supabase.from('match_results').select('*', { count: 'exact' })
		]);

		const maleCount = genData?.filter(g => g.jenis_kelamin === 'L').length || 0;
		const femaleCount = (totalGen || 0) - maleCount;
		const absPercentage = totalGen ? Math.round(((totalAbs || 0) / totalGen) * 100) : 0;

		stats[0].value = (totalGen || 0).toString();
		stats[0].detail = `${maleCount} L / ${femaleCount} P`;
		
		stats[1].value = (totalAbs || 0).toString();
		stats[1].detail = `${absPercentage}% Check-in Rate`;
		
		stats[2].value = (activeRooms || 0).toString();
		
		stats[3].value = (totalMatches || 0).toString();
	}
</script>

<div class="space-y-10">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-6">
		<div>
			<h2 class="text-3xl font-black uppercase tracking-tight">Main Dashboard</h2>
			<p class="text-[0.75rem] font-bold text-gray-500 uppercase tracking-widest mt-1 text-primary">Sistem Administrasi PDKT 2.0 Central • LIVE DATA</p>
		</div>
		<div class="flex gap-3">
			<button class="btn !bg-white hover:!bg-primary/5 border-2 border-black/10 group transition-all">
				<i class="ph-bold ph-export mr-2 group-hover:text-primary"></i> Export Data
			</button>
			<button class="btn !bg-black !text-white !border-black hover:scale-105 active:scale-95 transition-all">
				<i class="ph-bold ph-gear mr-2"></i> Settings
			</button>
		</div>
	</header>

	<!-- Stats Grid -->
	<div class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-4 gap-6">
		{#each stats as stat}
			<div class="bg-white border-4 border-black p-6 relative overflow-hidden group hover:bg-soft-periwinkle/5 transition-all cursor-default">
				<div class="absolute -right-4 -top-4 opacity-[0.03] transition-transform group-hover:scale-110 group-hover:opacity-[0.08] text-black">
					<i class="{stat.icon} text-8xl"></i>
				</div>
				<div class="relative">
					<p class="text-[0.65rem] font-black text-gray-400 uppercase tracking-[0.2em] mb-4">{stat.name}</p>
					<h3 class="text-4xl font-black mb-2">{stat.value}</h3>
					<p class="text-[0.7rem] font-bold text-soft-periwinkle uppercase tracking-wider">{stat.detail}</p>
				</div>
			</div>
		{/each}
	</div>

	<!-- Recent Activity / Info -->
	<div class="grid grid-cols-1 lg:grid-cols-2 gap-10 pt-10">
		<!-- Active Events -->
		<div class="bg-white border-4 border-black p-8">
			<div class="flex items-center justify-between mb-8">
				<h4 class="text-xl font-black uppercase tracking-tight">Active Events</h4>
				<span class="p-badge !bg-green-100 !text-green-700 !border-green-700">LIVE NOW</span>
			</div>
			<div class="space-y-6">
				<div class="p-4 border-2 border-dashed border-gray-200 rounded-xl flex items-center justify-between">
					<div class="flex items-center gap-4">
						<div class="w-12 h-12 bg-gray-100 rounded-lg flex items-center justify-center font-black text-xs">C01</div>
						<div>
							<p class="font-black text-[0.85rem]">PDKT CAMP CENGKARENG</p>
							<p class="text-[0.7rem] font-bold text-gray-400">142 Participants • Batch 2024</p>
						</div>
					</div>
					<i class="ph ph-caret-right text-gray-300"></i>
				</div>
				<div class="p-4 border-2 border-gray-100 rounded-xl flex items-center justify-between opacity-50">
					<div class="flex items-center gap-4">
						<div class="w-12 h-12 bg-gray-100 rounded-lg flex items-center justify-center font-black text-xs text-gray-300">C02</div>
						<div>
							<p class="font-black text-[0.85rem]">TAARUF NASIONAL</p>
							<p class="text-[0.7rem] font-bold text-gray-400">Upcoming June • Online</p>
						</div>
					</div>
					<i class="ph ph-lock text-gray-300"></i>
				</div>
			</div>
		</div>

		<!-- Quick Actions -->
		<div class="bg-dusty-grape border-4 border-black p-8 text-white">
			<h4 class="text-xl font-black uppercase tracking-tight mb-8">Quick Operations</h4>
			<div class="grid grid-cols-2 gap-4">
				<button class="p-6 bg-white/10 hover:bg-white/20 border-2 border-white/20 rounded-2xl flex flex-col items-center gap-3 transition-colors">
					<i class="ph-bold ph-qr-code text-3xl"></i>
					<span class="text-[0.65rem] font-black uppercase tracking-widest text-center">Open Scanner</span>
				</button>
				<button class="p-6 bg-white/10 hover:bg-white/20 border-2 border-white/20 rounded-2xl flex flex-col items-center gap-3 transition-colors">
					<i class="ph-bold ph-heart-plus text-3xl"></i>
					<span class="text-[0.65rem] font-black uppercase tracking-widest text-center">New Matchmaking</span>
				</button>
				<button class="p-6 bg-white/10 hover:bg-white/20 border-2 border-white/20 rounded-2xl flex flex-col items-center gap-3 transition-colors">
					<i class="ph-bold ph-megaphone text-3xl"></i>
					<span class="text-[0.65rem] font-black uppercase tracking-widest text-center">Broadcast Sesi</span>
				</button>
				<button class="p-6 bg-white/10 hover:bg-white/20 border-2 border-white/20 rounded-2xl flex flex-col items-center gap-3 transition-colors">
					<i class="ph-bold ph-shield-warning text-3xl"></i>
					<span class="text-[0.65rem] font-black uppercase tracking-widest text-center">Report Logs</span>
				</button>
			</div>
		</div>
	</div>
</div>
