<script lang="ts">
	import { supabase } from "$lib/supabase";
	import { onMount } from "svelte";

	let searchQuery = $state("");
	let records = $state<any[]>([]);
	let loading = $state(true);

	onMount(() => {
		loadData();
		const channel = supabase
			.channel("result-updates")
			.on(
				"postgres_changes",
				{ event: "*", schema: "public", table: "romantic_results" },
				() => loadData(),
			)
			.on(
				"postgres_changes",
				{ event: "*", schema: "public", table: "romantic_queue" },
				() => loadData(),
			)
			.subscribe();
		return () => {
			supabase.removeChannel(channel);
		};
	});

	async function loadData() {
		loading = true;
		// Kita ambil data dari romantic_results tapi di-join dengan antrean untuk melihat keputusan mereka
		const { data, error } = await supabase
			.from("romantic_results")
			.select(
				`
			*,
			requester:generus!romantic_results_requester_id_fkey(id, nama, jenis_kelamin, nomor_unik),
			target:generus!romantic_results_target_id_fkey(id, nama, jenis_kelamin, nomor_unik)
		`,
			)
			.order("created_at", { ascending: false });

		let finalData = data;
		if (error) {
			console.error("Results Load Error:", error);
			const { data: retryData } = await supabase
				.from("romantic_results")
				.select(
					`
				*,
				requester:requester_id(id, nama, jenis_kelamin, nomor_unik),
				target:target_id(id, nama, jenis_kelamin, nomor_unik)
			`,
				)
				.order("created_at", { ascending: false });
			finalData = retryData;
		}

		// Ambil preferensi dari romantic_queue untuk melengkapi "hasil itu"
		// Ambil preferensi dari romantic_queue untuk melengkapi "hasil itu"
		const { data: queueData } = await supabase
			.from("romantic_queue")
			.select("*")
			.order("created_at", { ascending: false }); // Penting: ambil yang terbaru dulu

		console.log("DEBUG: All Results:", finalData);
		console.log("DEBUG: All Queue Items:", queueData);

		if (finalData) {
			records = finalData.map((m) => {
				// Cari data di antrean. Karena sudah di-order DESC, .find() akan ambil yang terbaru.
				const qMatch = queueData?.find(
					(q) =>
						q.requester_id === m.requester_id &&
						q.target_id === m.target_id,
				);

				if (qMatch) {
					console.log(`MATCH FOUND for Result ${m.id}: Queue ID ${qMatch.id}, Status: ${qMatch.session_status}`);
				} else {
					console.warn(`NO MATCH FOUND for Result ${m.id} (Pair: ${m.requester_id} -> ${m.target_id})`);
				}

				// Ambil keputusan masing-masing
				const status_req = qMatch?.status_requester || "Waiting";
				const status_tar = qMatch?.status_direquest || "Waiting";

				// Derived outcome text
				let derivedOutcome = "PENDING";
				if (status_req === "Lanjut" && status_tar === "Lanjut")
					derivedOutcome = "MATCH";
				else if (
					status_req === "Tidak Lanjut" ||
					status_tar === "Tidak Lanjut"
				)
					derivedOutcome = "ZONK";
				else if (status_req === "Waiting" || status_tar === "Waiting")
					derivedOutcome = "WAITING";

				return {
					...m,
					id: m.id.slice(0, 8).toUpperCase(),
					requester: m.requester?.nama || "Unknown",
					reqGender: m.requester?.jenis_kelamin || "?",
					target: m.target?.nama || "Unknown",
					tarGender: m.target?.jenis_kelamin || "?",
					status_req,
					status_tar,
					derivedOutcome,
					date:
						new Date(m.created_at).toLocaleTimeString([], {
							hour: "2-digit",
							minute: "2-digit",
						}) +
						", " +
						new Date(m.created_at).toLocaleDateString(),
				};
			});
		}

		loading = false;
	}

	const filteredMatches = $derived(
		records.filter(
			(m) =>
				m.requester.toLowerCase().includes(searchQuery.toLowerCase()) ||
				m.target.toLowerCase().includes(searchQuery.toLowerCase()) ||
				(m.outcome &&
					m.outcome
						.toLowerCase()
						.includes(searchQuery.toLowerCase())),
		),
	);

	function getOutcomeStyles(outcome: string) {
		if (!outcome || outcome === "WAITING")
			return "bg-gray-50 text-gray-400 border-dashed border-gray-300";
		if (outcome === "MATCH")
			return "bg-green-100 text-green-700 border-green-700";
		if (outcome === "ZONK") return "bg-red-100 text-red-700 border-red-700";
		return "bg-gray-100 text-gray-500 border-black";
	}

	function getGenderStyles(gender: string) {
		return gender === "L"
			? "bg-soft-periwinkle border-black"
			: "bg-plum border-black";
	}
</script>

<div class="space-y-6">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-4 px-2 md:px-0 mb-6">
		<div>
			<h2 class="text-2xl font-black tracking-tight text-black uppercase">Laporan Kecocokan</h2>
			<p class="text-xs text-gray-500 font-bold tracking-wider uppercase mt-1">Summary of matchmaking session outcomes</p>
		</div>
		<div class="flex flex-col sm:flex-row items-center gap-3 w-full lg:max-w-3xl">
			<div class="p-input flex-1 flex items-center gap-2.5 py-2 px-3.5 shadow-[2px_2px_0px_#1E293B] w-full">
				<i class="ph-bold ph-magnifying-glass text-black text-lg"></i>
				<input
					type="text"
					placeholder="Cari Peserta..."
					class="bg-transparent border-none outline-none font-bold text-xs w-full placeholder:text-gray-400 text-black uppercase"
					bind:value={searchQuery}
				/>
			</div>
			<div class="flex gap-2 w-full sm:w-auto">
				<button class="w-9 h-9 bg-white border-2 border-black rounded-lg flex items-center justify-center text-black hover:bg-gray-50 transition-all cursor-pointer shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5">
					<i class="ph-bold ph-sliders-horizontal text-base"></i>
				</button>
				<button class="px-4 py-2 bg-primary text-white border-2 border-black rounded-lg text-xs font-black uppercase tracking-wider transition-all shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 flex items-center justify-center gap-1.5 h-9">
					<i class="ph-bold ph-file-arrow-down text-base"></i> Export CSV
				</button>
			</div>
		</div>
	</header>

	<!-- Match List Container -->
	<div class="bg-white border-4 border-black rounded-2xl shadow-[6px_6px_0px_#1E293B] overflow-hidden mb-6">
		<!-- Desktop Table View -->
		<div class="hidden lg:block overflow-x-auto">
			<table class="w-full text-left border-collapse">
				<thead>
					<tr class="bg-gray-100 border-b-2 border-black text-black text-center font-black">
						<th class="px-6 py-4 text-[0.6rem] uppercase tracking-wider text-left">Bilik</th>
						<th class="px-6 py-4 text-[0.6rem] uppercase tracking-wider">Hasil</th>
						<th class="px-6 py-4 text-[0.6rem] uppercase tracking-wider">Keputusan Pemanggil</th>
						<th class="px-6 py-4 text-[0.6rem] uppercase tracking-wider">Keputusan Dipanggil</th>
						<th class="px-6 py-4 text-[0.6rem] uppercase tracking-wider text-left">Pemanggil</th>
						<th class="px-6 py-4 text-[0.6rem] uppercase tracking-wider">Status Akhir</th>
						<th class="px-6 py-4 text-[0.6rem] uppercase tracking-wider text-left">Dipanggil</th>
						<th class="px-6 py-4 text-[0.6rem] uppercase tracking-wider text-right">Waktu Sesi</th>
					</tr>
				</thead>
				<tbody class="divide-y-2 divide-black text-center">
					{#each filteredMatches as match}
						{@const isMatch = match.status_req === "Lanjut" && match.status_tar === "Lanjut"}
						{@const isZonk = match.status_req === "Tidak Lanjut" || match.status_tar === "Tidak Lanjut"}
						{@const isPending = match.status_req === "Waiting" || match.status_tar === "Waiting"}

						<tr class="hover:bg-gray-50 transition-colors">
							<td class="px-6 py-4 text-left">
								<div class="flex flex-col">
									<span class="text-xs font-black text-black uppercase">{match.room_id || "N/A"}</span>
									<span class="text-[0.55rem] font-bold text-gray-500 uppercase tracking-wide mt-0.5">{match.session_duration_minutes || 0} Menit</span>
								</div>
							</td>
							<td class="px-6 py-4">
								<div class="flex items-center justify-center">
									{#if isMatch}
										<div class="px-2.5 py-0.5 bg-emerald-100 text-black text-[0.55rem] font-black uppercase rounded-full border-2 border-black flex items-center gap-1 shadow-[1px_1px_0px_#000]">
											<i class="ph-fill ph-heart text-red-500"></i> MATCH!
										</div>
									{:else}
										<span class="px-2.5 py-0.5 text-[0.55rem] font-black uppercase rounded-full border-2 border-black {isZonk ? 'bg-red-100 text-black shadow-[1px_1px_0px_#000]' : 'bg-white text-gray-400 border-dashed'}">
											{isZonk ? 'ZONK' : 'WAITING'}
										</span>
									{/if}
								</div>
							</td>
							<td class="px-6 py-4">
								<span class="px-2 py-0.5 text-[0.55rem] font-black uppercase rounded-full border-2 border-black {match.status_req === 'Lanjut' ? 'bg-emerald-100 text-black shadow-[1px_1px_0px_#000]' : 'bg-white text-gray-400 border-dashed'}">
									{match.status_req}
								</span>
							</td>
							<td class="px-6 py-4">
								<span class="px-2 py-0.5 text-[0.55rem] font-black uppercase rounded-full border-2 border-black {match.status_tar === 'Lanjut' ? 'bg-emerald-100 text-black shadow-[1px_1px_0px_#000]' : 'bg-white text-gray-400 border-dashed'}">
									{match.status_tar}
								</span>
							</td>
							<td class="px-6 py-4 text-left">
								<div class="flex items-center gap-2.5">
									<div class="w-6.5 h-6.5 rounded-full border-2 border-black flex items-center justify-center text-white text-[0.55rem] font-black shadow-[1px_1px_0px_#000] {match.reqGender === 'L' ? 'bg-soft-periwinkle' : 'bg-plum'}">
										{match.reqGender}
									</div>
									<p class="font-black text-black uppercase text-xs">{match.requester}</p>
								</div>
							</td>
							<td class="px-6 py-4">
								<div class="flex justify-center">
									<span class="px-3 py-0.5 border-2 border-black rounded-full text-[0.55rem] font-black uppercase tracking-wider text-center min-w-[70px] shadow-[2px_2px_0px_#000] {getOutcomeStyles(match.derivedOutcome)}">
										{match.derivedOutcome}
									</span>
								</div>
							</td>
							<td class="px-6 py-4 text-left">
								<div class="flex items-center gap-2.5">
									<div class="w-6.5 h-6.5 rounded-full border-2 border-black flex items-center justify-center text-white text-[0.55rem] font-black shadow-[1px_1px_0px_#000] {match.tarGender === 'L' ? 'bg-soft-periwinkle' : 'bg-plum'}">
										{match.tarGender}
									</div>
									<p class="font-black text-black uppercase text-xs">{match.target}</p>
								</div>
							</td>
							<td class="px-6 py-4 text-right">
								<p class="text-[0.6rem] font-black text-gray-500 uppercase tracking-wide">
									{match.date}
								</p>
							</td>
						</tr>
					{:else}
						<tr>
							<td colspan="8" class="px-6 py-16 text-center opacity-30">
								<p class="text-sm font-black uppercase tracking-wider text-black">Belum ada laporan kecocokan</p>
							</td>
						</tr>
					{/each}
				</tbody>
			</table>
		</div>

		<!-- Mobile Card View -->
		<div class="lg:hidden divide-y-2 divide-black">
			{#each filteredMatches as m}
				{@const isMatch = m.status_req === "Lanjut" && m.status_tar === "Lanjut"}
				{@const isZonk = m.status_req === "Tidak Lanjut" || m.status_tar === "Tidak Lanjut"}
				
				<div class="p-5 space-y-4 bg-white">
					<div class="flex justify-between items-start">
						<div class="flex flex-col">
							<span class="text-xs font-black text-black uppercase">{m.room_id || "N/A"}</span>
							<span class="text-[0.55rem] font-bold text-gray-500 uppercase mt-0.5">{m.date}</span>
						</div>
						<div class="flex flex-col items-end gap-2">
							{#if isMatch}
								<span class="px-2 py-0.5 bg-emerald-100 text-black text-[0.55rem] font-black uppercase rounded-full border-2 border-black flex items-center gap-1 shadow-[1px_1px_0px_#000]"><i class="ph-fill ph-heart text-red-500"></i> MATCH!</span>
							{:else}
								<span class="px-2 py-0.5 text-[0.55rem] font-black uppercase rounded-full border-2 border-black {isZonk ? 'bg-red-100 text-black shadow-[1px_1px_0px_#000]' : 'bg-white text-gray-400 border-dashed'}">{isZonk ? 'ZONK' : 'WAITING'}</span>
							{/if}
						</div>
					</div>

					<!-- Pair Display -->
					<div class="flex items-center gap-4 bg-ghost-white border-2 border-black p-4 rounded-xl shadow-[2px_2px_0px_#000]">
						<div class="flex-1 flex flex-col items-center gap-1.5 text-center">
							<div class="w-8 h-8 border-2 border-black rounded-full flex items-center justify-center text-white text-xs font-black shadow-[1px_1px_0px_#000] {m.reqGender === 'L' ? 'bg-soft-periwinkle' : 'bg-plum'}">
								{m.reqGender}
							</div>
							<p class="text-[0.65rem] font-black text-black uppercase max-w-[80px] truncate leading-tight">{m.requester}</p>
							<span class="text-[0.45rem] font-black px-1.5 py-0.2 border-2 border-black rounded uppercase shadow-[1px_1px_0px_#000] {m.status_req === 'Lanjut' ? 'bg-emerald-100 text-black' : 'bg-white text-gray-400 border-dashed'}">{m.status_req}</span>
						</div>

						<i class="ph-bold ph-caret-right text-black"></i>

						<div class="flex-1 flex flex-col items-center gap-1.5 text-center">
							<div class="w-8 h-8 border-2 border-black rounded-full flex items-center justify-center text-white text-xs font-black shadow-[1px_1px_0px_#000] {m.tarGender === 'L' ? 'bg-soft-periwinkle' : 'bg-plum'}">
								{m.tarGender}
							</div>
							<p class="text-[0.65rem] font-black text-black uppercase max-w-[80px] truncate leading-tight">{m.target}</p>
							<span class="text-[0.45rem] font-black px-1.5 py-0.2 border-2 border-black rounded uppercase shadow-[1px_1px_0px_#000] {m.status_tar === 'Lanjut' ? 'bg-emerald-100 text-black' : 'bg-white text-gray-400 border-dashed'}">{m.status_tar}</span>
						</div>
					</div>

					<div class="flex items-center justify-between pt-2">
						<span class="text-[0.55rem] font-bold text-gray-500 uppercase italic">{m.session_duration_minutes || 0} Menit Durasi</span>
						<span class="px-2.5 py-0.5 border-2 border-black rounded-full text-[0.55rem] font-black uppercase tracking-wider shadow-[2px_2px_0px_#000] {getOutcomeStyles(m.derivedOutcome)}">
							{m.derivedOutcome}
						</span>
					</div>
				</div>
			{:else}
				<div class="px-6 py-16 text-center opacity-30">
					<p class="text-xs font-black uppercase tracking-wider text-black">Belum ada laporan</p>
				</div>
			{/each}
		</div>
	</div>

	<div class="p-4 bg-white border-2 border-black rounded-xl flex items-center justify-between text-xs font-black text-black uppercase tracking-wider shadow-[2px_2px_0px_#000]">
		<p>Total {filteredMatches.length} Sesi Matchmaking Hari Ini</p>
		<p class="text-primary">Auto-Generated Result Report</p>
	</div>
</div>
