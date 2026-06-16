<script lang="ts">
	import { supabase } from '$lib/supabase';
	import { onMount } from 'svelte';

	let stats = $state([
		{ name: 'Total Peserta', value: '0', detail: 'Loading...', icon: 'ph-bold ph-users', shadow: '#5C5B83' },
		{ name: 'Hadir Absensi', value: '0', detail: '0% Check-in', icon: 'ph-bold ph-calendar-check', shadow: '#A086D9' },
		{ name: 'Active Rooms', value: '0', detail: 'Sesi Berjalan', icon: 'ph-bold ph-heart', shadow: '#DC96D6' },
		{ name: 'Matches Made', value: '0', detail: 'Total Kecocokan', icon: 'ph-bold ph-sparkle', shadow: '#8E7B89' },
	]);

	let currentDate = $state('');
	let currentDay = $state('');

	onMount(() => {
		loadStats();

		// Set date display
		const now = new Date();
		currentDate = now.toLocaleDateString('id-ID', { weekday: 'long', year: 'numeric', month: 'long', day: 'numeric' });
		currentDay = now.toLocaleDateString('en-US', { month: 'short', year: 'numeric' });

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
		stats[0].detail = `${maleCount} L · ${femaleCount} P`;

		stats[1].value = (totalAbs || 0).toString();
		stats[1].detail = `${absPercentage}% Check-in Rate`;

		stats[2].value = (activeRooms || 0).toString();

		stats[3].value = (totalMatches || 0).toString();
	}

	// Weekly day picker
	const today = new Date();
	const weekDays = Array.from({ length: 7 }, (_, i) => {
		const d = new Date(today);
		d.setDate(today.getDate() - 3 + i);
		return {
			day: d.toLocaleDateString('en-US', { weekday: 'short' }),
			date: d.getDate(),
			isToday: d.toDateString() === today.toDateString()
		};
	});
</script>

<div class="space-y-6">
	<!-- Page Header -->
	<header>
		<p class="text-[0.7rem] font-black text-gray-400 uppercase tracking-widest mb-1">{currentDate}</p>
		<div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
			<div>
				<h2 class="text-2xl font-black tracking-tight text-black uppercase">Good morning, Admin 👋</h2>
				<p class="text-xs text-gray-500 font-bold uppercase tracking-tight mt-0.5">Berikut ringkasan sistem PDKT 2.0 hari ini.</p>
			</div>
			<!-- Search bar -->
			<div class="p-input flex items-center gap-3 py-2.5 px-4 shadow-[2px_2px_0px_#1E293B] w-full sm:w-72">
				<i class="ph-bold ph-magnifying-glass text-black text-base"></i>
				<input
					type="text"
					placeholder="Cari peserta, room..."
					class="bg-transparent border-none outline-none text-xs w-full placeholder:text-gray-400 font-bold"
				/>
			</div>
		</div>
	</header>

	<!-- Stat Cards -->
	<div class="grid grid-cols-2 lg:grid-cols-4 gap-4">
		{#each stats as stat}
			<div
				class="bg-white p-5 rounded-2xl border-4 border-black flex flex-col justify-between gap-4 min-h-[130px] relative overflow-hidden transition-all hover:-translate-x-0.5 hover:-translate-y-0.5 cursor-pointer"
				style="box-shadow: 6px 6px 0px {stat.shadow};"
			>
				<!-- Icon badge -->
				<div
					class="w-10 h-10 rounded-xl border-2 border-black flex items-center justify-center font-black"
					style="background: {stat.shadow}20; color: #1E293B;"
				>
					<i class="{stat.icon} text-lg"></i>
				</div>

				<div>
					<p class="text-[0.6rem] font-black uppercase tracking-widest text-gray-400">{stat.name}</p>
					<h3 class="text-3xl font-black mt-1 text-black uppercase tracking-tight">{stat.value}</h3>
					<p class="text-[0.65rem] font-bold mt-1 text-gray-500 uppercase tracking-wide">{stat.detail}</p>
				</div>
			</div>
		{/each}
	</div>

	<!-- Middle Row: Chart + Calendar -->
	<div class="grid grid-cols-1 lg:grid-cols-3 gap-5">
		<!-- Activity Chart – 2 cols -->
		<div class="bg-white border-4 border-black rounded-2xl p-6 shadow-[6px_6px_0px_#1E293B] lg:col-span-2 flex flex-col gap-6">
			<div class="flex items-center justify-between">
				<div>
					<h4 class="text-sm font-black text-black uppercase tracking-tight">Aktivitas Sistem</h4>
					<p class="text-[0.6rem] font-bold text-gray-400 uppercase tracking-wider mt-0.5">Ringkasan mingguan</p>
				</div>
				<div class="flex items-center gap-1.5">
					<button class="px-3 py-1 bg-primary text-white border-2 border-black rounded-lg text-[0.6rem] font-black uppercase tracking-wider shadow-[2px_2px_0px_#000]">Month</button>
					<button class="px-3 py-1 bg-white text-black border-2 border-black rounded-lg text-[0.6rem] font-black uppercase tracking-wider hover:bg-gray-100 shadow-[2px_2px_0px_#000] active:shadow-none transition-all active:translate-y-0.5 active:translate-x-0.5">Week</button>
					<button class="px-3 py-1 bg-white text-black border-2 border-black rounded-lg text-[0.6rem] font-black uppercase tracking-wider hover:bg-gray-100 shadow-[2px_2px_0px_#000] active:shadow-none transition-all active:translate-y-0.5 active:translate-x-0.5">Day</button>
				</div>
			</div>

			<!-- Bar chart mock -->
			<div class="flex items-end gap-3 h-40 px-2 border-b-2 border-black pb-3">
				{#each [
					{ label: 'Jan', h: 60, color: '#A086D9' },
					{ label: 'Feb', h: 45, color: '#DC96D6' },
					{ label: 'Mar', h: 80, color: '#5C5B83' },
					{ label: 'Apr', h: 35, color: '#8E7B89' },
					{ label: 'May', h: 70, color: '#A086D9' },
					{ label: 'Jun', h: 55, color: '#5C5B83' },
				] as bar}
					<div class="flex-1 flex flex-col items-center gap-2">
						<div
							class="w-full border-2 border-black rounded-t-lg transition-all duration-500 shadow-[2px_2px_0px_#000]"
							style="height: {bar.h}%; background: {bar.color};"
						></div>
						<span class="text-[0.55rem] font-black text-black uppercase tracking-wider">{bar.label}</span>
					</div>
				{/each}
			</div>

			<!-- Legend -->
			<div class="flex items-center gap-5 text-[0.65rem] font-black text-black uppercase tracking-wider">
				<span class="flex items-center gap-1.5"><span class="w-2.5 h-2.5 rounded-full bg-primary border border-black inline-block"></span> Peak Month</span>
				<span class="flex items-center gap-1.5"><span class="w-2.5 h-2.5 rounded-full bg-soft-periwinkle border border-black inline-block"></span> Current</span>
				<span class="flex items-center gap-1.5"><span class="w-2.5 h-2.5 rounded-full bg-plum border border-black inline-block"></span> Others</span>
			</div>
		</div>

		<!-- Right: Calendar widget -->
		<div class="bg-white border-4 border-black rounded-2xl p-6 shadow-[6px_6px_0px_#1E293B] flex flex-col gap-5">
			<div class="flex items-center justify-between">
				<h4 class="text-sm font-black text-black uppercase tracking-tight">Kalender</h4>
				<span class="text-[0.6rem] font-black text-gray-400 uppercase tracking-wider">{currentDay}</span>
			</div>

			<!-- Day picker -->
			<div class="grid grid-cols-7 gap-1.5 text-center">
				{#each weekDays as d}
					<div class="flex flex-col items-center gap-1 py-2 border-2 {d.isToday ? 'bg-primary text-white border-black shadow-[2px_2px_0px_#000]' : 'bg-white border-transparent hover:border-black hover:shadow-[1px_1px_0px_#000]'} rounded-xl cursor-pointer transition-all">
						<span class="text-[0.48rem] font-black uppercase {d.isToday ? 'text-white/80' : 'text-gray-400'}">{d.day}</span>
						<span class="text-[0.72rem] font-black">{d.date}</span>
					</div>
				{/each}
			</div>

			<!-- Attendance ring -->
			<div class="p-4 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000] flex items-center gap-4">
				<div class="relative w-14 h-14 flex-shrink-0 flex items-center justify-center">
					<svg class="w-full h-full -rotate-90" viewBox="0 0 48 48">
						<circle cx="24" cy="24" r="20" class="fill-transparent stroke-gray-200" stroke-width="4" />
						<circle cx="24" cy="24" r="20" class="fill-transparent stroke-primary" stroke-width="4" stroke-dasharray="125.6" stroke-dashoffset="35" stroke-linecap="round" />
					</svg>
					<span class="absolute text-[0.6rem] font-black text-black">72%</span>
				</div>
				<div>
					<p class="text-xs font-black text-black leading-snug uppercase tracking-tight">Attendance Rate</p>
					<p class="text-[0.6rem] font-bold text-emerald-600 mt-0.5 flex items-center gap-1">
						<i class="ph-bold ph-arrow-up-right font-black"></i> +4.2% dari kemarin
					</p>
				</div>
			</div>

			<!-- Quick sessions info -->
			<div class="space-y-2.5">
				<div class="flex items-center justify-between py-2 border-b-2 border-black">
					<div class="flex items-center gap-2.5">
						<div class="w-7 h-7 rounded-lg bg-soft-periwinkle/10 border-2 border-black flex items-center justify-center">
							<i class="ph-bold ph-heart text-soft-periwinkle text-xs"></i>
						</div>
						<span class="text-[0.72rem] font-bold text-black uppercase tracking-tight">Active Sessions</span>
					</div>
					<span class="text-[0.72rem] font-black text-black">{stats[2].value}</span>
				</div>
				<div class="flex items-center justify-between py-2">
					<div class="flex items-center gap-2.5">
						<div class="w-7 h-7 rounded-lg bg-plum/10 border-2 border-black flex items-center justify-center">
							<i class="ph-bold ph-sparkle text-plum text-xs"></i>
						</div>
						<span class="text-[0.72rem] font-bold text-black uppercase tracking-tight">Total Matches</span>
					</div>
					<span class="text-[0.72rem] font-black text-black">{stats[3].value}</span>
				</div>
			</div>
		</div>
	</div>

	<!-- Recent Activities table -->
	<div class="bg-white border-4 border-black rounded-2xl shadow-[6px_6px_0px_#1E293B] overflow-hidden">
		<div class="p-5 flex items-center justify-between border-b-4 border-black bg-gray-50">
			<div>
				<h4 class="text-sm font-black text-black uppercase tracking-tight">Aktivitas Terbaru</h4>
				<p class="text-[0.6rem] font-bold text-gray-500 uppercase tracking-wider mt-0.5">Live database events</p>
			</div>
			<button class="btn border-2 border-black shadow-[2px_2px_0px_#000] hover:bg-gray-100 text-[0.65rem] font-black uppercase py-1.5 px-3">
				View All
			</button>
		</div>

		<div class="overflow-x-auto">
			<table class="w-full text-left">
				<thead>
					<tr class="border-b-2 border-black bg-gray-100 text-black">
						<th class="px-5 py-3 font-black uppercase text-[0.6rem] tracking-wider">Event</th>
						<th class="px-5 py-3 font-black uppercase text-[0.6rem] tracking-wider">Lokasi</th>
						<th class="px-5 py-3 font-black uppercase text-[0.6rem] tracking-wider">Status</th>
					</tr>
				</thead>
				<tbody class="divide-y-2 divide-black">
					<tr class="hover:bg-gray-50 transition-colors">
						<td class="px-5 py-4">
							<div class="flex items-center gap-3">
								<div class="w-8 h-8 rounded-xl bg-plum/20 border-2 border-black flex items-center justify-center text-black font-black text-xs shrink-0">C1</div>
								<div>
									<p class="text-xs font-bold text-black uppercase tracking-tight">PDKT Camp Cengkareng</p>
									<p class="text-[0.58rem] font-bold text-gray-500 mt-0.5">142 Peserta</p>
								</div>
							</div>
						</td>
						<td class="px-5 py-4">
							<span class="text-xs font-bold text-black uppercase">Gedung A, Cengkareng</span>
						</td>
						<td class="px-5 py-4">
							<span class="px-2.5 py-1 bg-emerald-100 text-emerald-800 rounded-full text-[0.58rem] font-black uppercase tracking-wider border-2 border-black">Active</span>
						</td>
					</tr>
					<tr class="hover:bg-gray-50 transition-colors opacity-70">
						<td class="px-5 py-4">
							<div class="flex items-center gap-3">
								<div class="w-8 h-8 rounded-xl bg-soft-periwinkle/20 border-2 border-black flex items-center justify-center text-black font-black text-xs shrink-0">C2</div>
								<div>
									<p class="text-xs font-bold text-black uppercase tracking-tight">Taaruf Nasional Virtual</p>
									<p class="text-[0.58rem] font-bold text-gray-500 mt-0.5">Batch Online</p>
								</div>
							</div>
						</td>
						<td class="px-5 py-4">
							<span class="text-xs font-bold text-black uppercase">Virtual / Discord</span>
						</td>
						<td class="px-5 py-4">
							<span class="px-2.5 py-1 bg-amber-100 text-amber-800 rounded-full text-[0.58rem] font-black uppercase tracking-wider border-2 border-black">Pending</span>
						</td>
					</tr>
				</tbody>
			</table>
		</div>
	</div>
</div>
