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

<div class="space-y-10">
	<header
		class="flex flex-col lg:flex-row lg:items-center justify-between gap-6 pb-6 border-b-2 border-black/5"
	>
		<div class="text-center lg:text-left">
			<h2 class="text-2xl md:text-3xl font-black uppercase tracking-tight">
				Laporan Kecocokan
			</h2>
			<p
				class="text-[0.65rem] md:text-[0.75rem] font-bold text-gray-500 uppercase tracking-widest mt-1"
			>
				Summary of matchmaking session outcomes
			</p>
		</div>
		<div class="flex flex-col sm:flex-row items-center gap-3 w-full lg:max-w-3xl px-4 md:px-0">
			<div
				class="p-input !py-3 !px-5 flex items-center gap-4 !w-full lg:!w-72"
			>
				<i class="ph-bold ph-magnifying-glass text-gray-400 text-lg"
				></i>
				<input
					type="text"
					placeholder="Cari Peserta..."
					class="bg-transparent border-none outline-none font-bold text-[0.85rem] w-full placeholder:text-gray-300"
					bind:value={searchQuery}
				/>
			</div>
			<div class="flex gap-3 w-full sm:w-auto">
				<button
					class="w-14 h-14 shrink-0 btn !bg-white border-2 border-black flex items-center justify-center transition-all active:translate-y-1 shadow-[4px_4px_0px_#000] active:shadow-none"
				>
					<i class="ph-bold ph-sliders-horizontal text-xl"></i>
				</button>
				<button
					class="flex-1 btn !bg-primary !text-white border-2 border-black font-black uppercase tracking-widest text-[0.7rem] px-8 h-14 flex items-center justify-center gap-2 transition-all active:translate-y-1 shadow-[4px_4px_0px_#000] active:shadow-none"
				>
					<i class="ph-bold ph-file-arrow-down text-xl"></i> Export CSV
				</button>
			</div>
		</div>
	</header>

	<!-- Match List Container -->
	<div class="bg-white border-4 border-black mb-10 overflow-hidden">
		<!-- Desktop Table View -->
		<div class="hidden lg:block overflow-x-auto">
			<table class="w-full text-left border-collapse">
				<thead>
					<tr class="bg-gray-50 border-b-4 border-black text-center">
						<th
							class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400 text-left"
							>Bilik</th
						>
						<th
							class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400"
							>Hasil</th
						>
						<th
							class="px-8 py-4 text-[0.65rem] font-black uppercase tracking-widest text-gray-400"
							>Keputusan Pemanggil</th
						>
						<th
							class="px-8 py-4 text-[0.65rem] font-black uppercase tracking-widest text-gray-400"
							>Keputusan Dipanggil</th
						>
						<th
							class="px-4 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400"
							>Pemanggil</th
						>
						<th
							class="px-2 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400"
							>Status Akhir</th
						>
						<th
							class="px-4 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400 text-left"
							>Dipanggil</th
						>
						<th
							class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400 text-right"
							>Waktu Sesi</th
						>
					</tr>
				</thead>
				<tbody class="divide-y-2 divide-black/5">
					{#each filteredMatches as match}
						{@const isMatch =
							match.status_req === "Lanjut" &&
							match.status_tar === "Lanjut"}
						{@const isZonk =
							match.status_req === "Tidak Lanjut" ||
							match.status_tar === "Tidak Lanjut"}
						{@const isPending =
							match.status_req === "Waiting" ||
							match.status_tar === "Waiting"}

						<tr class="hover:bg-gray-50/50 transition-colors">
							<td class="px-8 py-6">
								<div class="flex flex-col">
									<span
										class="text-[0.8rem] font-black uppercase"
										>{match.room_id || "N/A"}</span
									>
									<span
										class="text-[0.6rem] font-bold text-gray-400 uppercase tracking-tighter italic"
										>{match.session_duration_minutes || 0} Menit</span
									>
								</div>
							</td>
							<td class="px-8 py-6">
								<div class="flex items-center">
									{#if isMatch}
										<div
											class="px-3 py-1.5 bg-green-500 text-white text-[0.65rem] font-black uppercase rounded-lg border-2 border-black shadow-[2px_2px_0px_#000] flex items-center gap-2"
										>
											<i class="ph-fill ph-heart"></i> MATCH!
										</div>
									{:else if isZonk}
										<div
											class="px-3 py-1.5 bg-red-400 text-black text-[0.65rem] font-black uppercase rounded-lg border-2 border-black opacity-60"
										>
											ZONK
										</div>
									{:else if isPending}
										<div
											class="px-3 py-1.5 bg-gray-100 text-gray-400 text-[0.65rem] font-black uppercase rounded-lg border-2 border-black border-dashed"
										>
											WAITING
										</div>
									{:else}
										<div
											class="px-3 py-1.5 bg-orange-300 text-black text-[0.65rem] font-black uppercase rounded-lg border-2 border-black"
										>
											PENDING
										</div>
									{/if}
								</div>
							</td>
							<td class="px-8 py-6">
								<span
									class="px-3 py-1 text-[0.65rem] font-bold uppercase rounded-full border-2 border-black {match.status_req ===
									'Lanjut'
										? 'bg-green-400'
										: 'bg-gray-100'}"
								>
									{match.status_req}
								</span>
							</td>
							<td class="px-8 py-6">
								<span
									class="px-3 py-1 text-[0.65rem] font-bold uppercase rounded-full border-2 border-black {match.status_tar ===
									'Lanjut'
										? 'bg-green-400'
										: 'bg-gray-100'}"
								>
									{match.status_tar}
								</span>
							</td>
							<td class="px-8 py-6">
								<div class="flex items-center gap-3">
									<div
										class="w-8 h-8 rounded-lg border-2 flex items-center justify-center text-white text-[0.6rem] font-black {getGenderStyles(
											match.reqGender,
										)}"
									>
										{match.reqGender}
									</div>
									<p
										class="font-black text-[0.85rem] uppercase"
									>
										{match.requester}
									</p>
								</div>
							</td>
							<td class="px-2 py-6">
								<div class="flex justify-center">
									<span
										class="px-4 py-1.5 border-2 border-black rounded-xl text-[0.6rem] font-black uppercase tracking-widest text-center min-w-[120px] {getOutcomeStyles(
											match.derivedOutcome,
										)}"
									>
										{match.derivedOutcome}
									</span>
								</div>
							</td>
							<td class="px-8 py-6 text-right">
								<div
									class="flex items-center justify-end gap-3"
								>
									<p
										class="font-black text-[0.85rem] uppercase"
									>
										{match.target}
									</p>
									<div
										class="w-8 h-8 rounded-lg border-2 flex items-center justify-center text-white text-[0.6rem] font-black {getGenderStyles(
											match.tarGender,
										)}"
									>
										{match.tarGender}
									</div>
								</div>
							</td>
							<td class="px-8 py-6 text-right">
								<p
									class="text-[0.65rem] font-bold text-gray-400 uppercase"
								>
									{match.date}
								</p>
							</td>
						</tr>
					{:else}
						<tr>
							<td
								colspan="5"
								class="px-8 py-20 text-center opacity-30"
							>
								<p
									class="text-xl font-black uppercase tracking-widest"
								>
									Belum ada laporan kecocokan
								</p>
							</td>
						</tr>
					{/each}
				</tbody>
			</table>
		</div>

		<!-- Mobile Card View -->
		<div class="lg:hidden divide-y-4 divide-black">
			{#each filteredMatches as match}
				{@const isMatch = match.status_req === "Lanjut" && match.status_tar === "Lanjut"}
				{@const isZonk = match.status_req === "Tidak Lanjut" || match.status_tar === "Tidak Lanjut"}
				
				<div class="p-6 space-y-6 bg-white">
					<div class="flex justify-between items-start">
						<div class="flex flex-col">
							<span class="text-xs font-black uppercase">{match.room_id || "N/A"}</span>
							<span class="text-[0.6rem] font-bold text-gray-400 uppercase">{match.date}</span>
						</div>
						<div class="flex flex-col items-end gap-2">
							{#if isMatch}
								<span class="px-2 py-1 bg-green-500 text-white text-[0.55rem] font-black uppercase border-2 border-black shadow-[2px_2px_0px_#000]">MATCH!</span>
							{:else if isZonk}
								<span class="px-2 py-1 bg-red-400 text-white text-[0.55rem] font-black uppercase border-2 border-black">ZONK</span>
							{:else}
								<span class="px-2 py-1 bg-gray-100 text-gray-400 text-[0.55rem] font-black uppercase border-2 border-black border-dashed">WAITING</span>
							{/if}
						</div>
					</div>

					<!-- Pair Display -->
					<div class="flex items-center gap-4 bg-gray-50 border-2 border-black border-dashed p-4 rounded-xl">
						<div class="flex-1 flex flex-col items-center gap-2 text-center">
							<div class="w-8 h-8 rounded-lg border-2 flex items-center justify-center text-white text-[0.55rem] font-black {getGenderStyles(match.reqGender)}">
								{match.reqGender}
							</div>
							<p class="text-[0.65rem] font-black uppercase leading-tight">{match.requester}</p>
							<span class="text-[0.45rem] font-black px-1.5 py-0.5 border border-black rounded uppercase {match.status_req === 'Lanjut' ? 'bg-green-400' : 'bg-white text-gray-400'}">{match.status_req}</span>
						</div>

						<i class="ph-bold ph-caret-right text-gray-300"></i>

						<div class="flex-1 flex flex-col items-center gap-2 text-center">
							<div class="w-8 h-8 rounded-lg border-2 flex items-center justify-center text-white text-[0.55rem] font-black {getGenderStyles(match.tarGender)}">
								{match.tarGender}
							</div>
							<p class="text-[0.65rem] font-black uppercase leading-tight">{match.target}</p>
							<span class="text-[0.45rem] font-black px-1.5 py-0.5 border border-black rounded uppercase {match.status_tar === 'Lanjut' ? 'bg-green-400' : 'bg-white text-gray-400'}">{match.status_tar}</span>
						</div>
					</div>

					<div class="flex items-center justify-between pt-2">
						<span class="text-[0.55rem] font-bold text-gray-400 uppercase italic">{match.session_duration_minutes || 0} Menit Durasi</span>
						<span class="px-4 py-1.5 border-2 border-black rounded-lg text-[0.55rem] font-black uppercase tracking-widest {getOutcomeStyles(match.derivedOutcome)}">
							{match.derivedOutcome}
						</span>
					</div>
				</div>
			{:else}
				<div class="px-8 py-20 text-center opacity-30">
					<p class="text-xl font-black uppercase tracking-widest">Belum ada laporan</p>
				</div>
			{/each}
		</div>
	</div>

	<div
		class="p-6 bg-gray-50 border-4 border-black border-dashed rounded-2xl flex items-center justify-between"
	>
		<p
			class="text-[0.7rem] font-black text-gray-400 uppercase tracking-widest"
		>
			Total {filteredMatches.length} Sesi Matchmaking Hari Ini
		</p>
		<p class="text-[0.7rem] font-black text-primary uppercase">
			Auto-Generated Result Report
		</p>
	</div>
</div>
