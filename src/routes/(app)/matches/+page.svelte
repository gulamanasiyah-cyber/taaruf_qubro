<script lang="ts">
	import { rrStore } from "$lib/features/matching/rr_store.svelte";
	import PButton from "$lib/components/P-Button.svelte";
	import PBottomNav from "$lib/components/PBottomNav.svelte";
	import { goto } from "$app/navigation";
	import { onMount } from "svelte";
	import { supabase } from "$lib/supabase";
	import { toast } from "$lib/toast";

	let isRROpen = $state(true);
	let checkingStatus = $state(true);
	let mySelections = $state<any[]>([]);
	let currentUserProfile = $state<any>(null);
	let activeTab = $state("pilihan"); // 'pilihan' or 'panggilan'
	let mutualMatches = $state<any[]>([]);
	let incomingCalls = $state<any[]>([]);

	onMount(async () => {
		await loadData();
	});

	async function loadData() {
		checkingStatus = true;

		// 1. Check System Settings (RR Gate)
		const { data: systemSettings } = await supabase
			.from("system_settings")
			.select("*")
			.single();

		if (systemSettings) {
			const isPastOpening =
				systemSettings.rr_open_at &&
				new Date() >= new Date(systemSettings.rr_open_at);
			isRROpen = systemSettings.rr_enabled || isPastOpening;
		}

		// 2. Get current session
		const {
			data: { session },
		} = await supabase.auth.getSession();

		// 3. Fetch My Selections and Matches
		if (session) {
			const { data: profile } = await supabase
				.from("generus")
				.select("id, nama, user_id")
				.eq("user_id", session.user.id)
				.single();

			currentUserProfile = profile;

			if (profile) {
				// Fetch selections (who I selected)
				const { data: sels } = await supabase
					.from("romantic_queue")
					.select(
						`
						id, 
						target_id, 
						target:generus!romantic_queue_target_id_fkey(
							*, 
							daerah(nama), 
							desa(nama)
						)
					`,
					)
					.eq("requester_id", profile.id);

				// Fetch matches (mutual)
				const { data: matches } = await supabase
					.from("romantic_matches")
					.select(
						`
						*,
						requester:generus!romantic_matches_requester_id_fkey(*),
						target:generus!romantic_matches_target_id_fkey(*)
					`,
					)
					.or(
						`requester_id.eq.${profile.id},target_id.eq.${profile.id}`,
					)
					.eq("status", "active");

				// Process selections with match status
				if (sels) {
					mySelections = sels.map((s) => {
						const isMatched = matches?.some(
							(m) =>
								(m.requester_id === profile.id &&
									m.target_id === s.target_id) ||
								(m.target_id === profile.id &&
									m.requester_id === s.target_id),
						);

						return {
							id: s.id,
							db_id: s.target_id,
							nama: s.target.nama,
							usia:
								new Date().getFullYear() -
								new Date(s.target.tanggal_lahir).getFullYear(),
							foto: Array.isArray(s.target.foto)
								? s.target.foto[0]
								: s.target.foto?.split(",")[0] || "",
							desa: s.target.desa?.nama || "-",
							isMatched,
						};
					});
				}

				// Process mutual matches for "Panggilan" tab
				if (matches) {
					mutualMatches = matches.map((m) => {
						const otherPerson =
							m.requester_id === profile.id
								? m.target
								: m.requester;
						return {
							id: m.id,
							person_id: otherPerson.id,
							nama: otherPerson.nama,
							usia:
								new Date().getFullYear() -
								new Date(
									otherPerson.tanggal_lahir,
								).getFullYear(),
							foto: Array.isArray(otherPerson.foto)
								? otherPerson.foto[0]
								: otherPerson.foto?.split(",")[0] || "",
							desa: otherPerson.desa?.nama || "-",
							created_at: m.created_at,
						};
					});
				}

				// Fetch incoming calls (panggilan dari panitia)
				const { data: calls } = await supabase
					.from("romantic_calls")
					.select("*")
					.eq("generus_id", profile.id)
					.eq("status", "pending")
					.order("created_at", { ascending: false });

				if (calls) {
					incomingCalls = calls;
				}
			}
		}

		checkingStatus = false;
	}

	const maxSlots = 3;
	const emptySlots = $derived(maxSlots - mySelections.length);

	async function handleRemove(selectionId: string) {
		const { error } = await supabase
			.from("romantic_queue")
			.delete()
			.eq("id", selectionId);

		if (error) {
			toast.error("Gagal membatalkan pilihan: " + error.message);
		} else {
			mySelections = mySelections.filter((s) => s.id !== selectionId);
			toast.success("Pilihan dibatalkan.");
			await loadData(); // Refresh to update matches
		}
	}

	async function handleAcceptCall(callId: string) {
		const { error } = await supabase
			.from("romantic_calls")
			.update({
				status: "accepted",
				accepted_at: new Date().toISOString(),
			})
			.eq("id", callId);

		if (error) {
			toast.error("Gagal menerima panggilan: " + error.message);
		} else {
			toast.success(
				"Panggilan diterima! Silakan menuju ke bilik Romantic Room.",
			);
			incomingCalls = incomingCalls.filter((c) => c.id !== callId);
			// Redirect or show room info
			goto("/romantic-room/bilik");
		}
	}

	function goToCatalog() {
		goto("/catalog");
	}

	// Subscribe to real-time updates for matches and calls
	onMount(() => {
		const channel = supabase
			.channel("romantic_updates")
			.on(
				"postgres_changes",
				{
					event: "INSERT",
					schema: "public",
					table: "romantic_matches",
					filter: `target_id=eq.${currentUserProfile?.id}`,
				},
				() => {
					loadData();
					toast.success("Ada match baru! Cek tab Panggilan.");
				},
			)
			.on(
				"postgres_changes",
				{
					event: "INSERT",
					schema: "public",
					table: "romantic_calls",
					filter: `generus_id=eq.${currentUserProfile?.id}`,
				},
				(payload) => {
					incomingCalls = [payload.new, ...incomingCalls];
					toast.success("Anda dipanggil ke Romantic Room!");
				},
			)
			.subscribe();

		return () => {
			supabase.removeChannel(channel);
		};
	});
</script>

<div
	class="rr-page pb-24 flex flex-col h-full bg-ghost-white max-w-[400px] mx-auto min-h-[100dvh] border-x-2 border-black"
>
	{#if checkingStatus}
		<div class="flex-1 flex flex-col items-center justify-center p-8">
			<div
				class="w-12 h-12 border-4 border-plum border-t-transparent rounded-full animate-spin"
			></div>
			<p
				class="mt-4 text-[0.6rem] font-black uppercase tracking-widest text-gray-400"
			>
				Menyiapkan Ruangan...
			</p>
		</div>
	{:else if !isRROpen}
		<div
			class="flex-1 flex flex-col items-center justify-center text-center p-8 animate-in fade-in zoom-in duration-300"
		>
			<div
				class="w-24 h-24 bg-plum/10 border-4 border-black rounded-3xl flex items-center justify-center mb-8 shadow-[8px_8px_0px_#000]"
			>
				<i
					class="ph-bold ph-hourglass-medium text-5xl text-plum animate-pulse"
				></i>
			</div>
			<h1
				class="text-3xl font-black uppercase tracking-tighter leading-none mb-4 text-black"
			>
				Fitur Masih<br />Nonaktif.
			</h1>
			<p
				class="text-xs font-bold text-gray-500 uppercase tracking-widest mb-10 leading-relaxed px-4"
			>
				Mohon bersabar, sesi Romantic Room akan segera hadir. Stay
				tuned!
			</p>

			<button
				onclick={() => goto("/catalog")}
				class="btn w-full justify-center !bg-black !text-white border-2 border-black !shadow-[4px_4px_0px_#333] active:!shadow-none active:translate-x-1 active:translate-y-1 transition-all"
				type="button"
			>
				<i class="ph-bold ph-magnifying-glass mr-2"></i> LIHAT KATALOG LAGI
			</button>
		</div>
	{:else}
		<!-- Header -->
		<div class="px-6 pt-12 pb-6">
			<div class="flex justify-between items-center mb-8">
				<h1 class="text-3xl font-black tracking-tighter uppercase">
					Romantic Room
				</h1>
				<span
					class="px-4 py-1 bg-black text-white text-[0.6rem] font-bold rounded-full border-2 border-black uppercase shadow-[2px_2px_0px_#FFF]"
				>
					{mySelections.length} Terpilih
				</span>
			</div>

			<!-- Tab Switcher (Flat Style) -->
			<div class="px-6 mb-8 -mx-6">
				<div
					class="flex p-1 bg-gray-50 border-2 border-black rounded-2xl"
				>
					<button
						onclick={() => (activeTab = "pilihan")}
						class="flex-1 py-3 text-[0.65rem] font-black uppercase tracking-widest rounded-xl transition-all {activeTab ===
						'pilihan'
							? 'bg-primary text-white border-2 border-black'
							: 'text-gray-400'}"
						type="button"
					>
						Memanggil
					</button>
					<button
						onclick={() => (activeTab = "panggilan")}
						class="flex-1 py-3 text-[0.65rem] font-black uppercase tracking-widest rounded-xl transition-all {activeTab ===
						'panggilan'
							? 'bg-plum text-white border-2 border-black'
							: 'text-gray-400'}"
						type="button"
					>
						Panggilan {incomingCalls.length > 0
							? `(${incomingCalls.length})`
							: ""}
					</button>
				</div>
			</div>

			<div class="px-6 -mx-6">
				{#if activeTab === "pilihan"}
					<!-- Warning Banner -->
					<div
						class="bg-accent p-4 rounded-xl flex items-center gap-4 mb-8 border-2 border-black shadow-[4px_4px_0px_#000]"
					>
						<div
							class="w-10 h-10 shrink-0 bg-white border-2 border-black rounded-lg flex items-center justify-center"
						>
							<i class="ph-bold ph-heart-break text-black text-xl"
							></i>
						</div>
						<span
							class="text-[0.65rem] font-black text-black leading-tight uppercase tracking-widest"
							>Daftar peserta yang Anda pilih untuk sesi bilik.</span
						>
					</div>

					<!-- Selection Grid -->
					<div class="grid grid-cols-2 gap-4 mb-10">
						<!-- Selected Items -->
						{#each mySelections as p}
							<div
								class="relative bg-white border-2 border-black rounded-xl overflow-hidden shadow-[2px_2px_0px_#000]"
							>
								<div
									class="h-[150px] bg-gray-50 flex items-center justify-center overflow-hidden border-b-2 border-black relative"
								>
									{#if p.foto}
										<img
											src={p.foto}
											alt={p.nama}
											class="w-full h-full object-cover"
										/>
									{:else}
										<i
											class="ph ph-user text-4xl text-gray-300"
										></i>
									{/if}

									{#if p.isMatched}
										<div
											class="absolute inset-0 bg-primary/20 flex items-center justify-center"
										>
											<div
												class="bg-primary text-white text-[0.5rem] font-black px-2 py-1 border-2 border-black rotate-[-12deg] shadow-[2px_2px_0px_#000] uppercase"
											>
												Mutual Match!
											</div>
										</div>
									{/if}

									<!-- Remove Button -->
									<button
										class="absolute top-2 right-2 w-8 h-8 bg-white border-2 border-black rounded-full flex items-center justify-center text-rose-500 active:bg-gray-100 transition-colors shadow-[2px_2px_0px_#000] active:shadow-none active:translate-x-0.5 active:translate-y-0.5"
										onclick={() => handleRemove(p.id)}
										type="button"
									>
										<i class="ph-fill ph-heart text-base"
										></i>
									</button>
								</div>
								<div class="p-3 bg-white">
									<h4
										class="font-black text-[0.7rem] truncate leading-none mb-1"
									>
										{p.nama}, {p.usia}
									</h4>
									<p
										class="text-[0.6rem] font-bold text-gray-500 uppercase tracking-widest leading-none"
									>
										{p.desa}
									</p>
								</div>
							</div>
						{/each}

						<!-- Empty Slots / Add Choice -->
						{#if emptySlots > 0}
							{#each Array(emptySlots) as _}
								<button
									class="h-[210px] bg-gray-50 border-2 border-dashed border-gray-300 rounded-xl flex flex-col items-center justify-center gap-3 transition-all hover:border-black hover:border-solid hover:shadow-[4px_4px_0px_#000] hover:bg-white group"
									onclick={goToCatalog}
									type="button"
								>
									<div
										class="w-10 h-10 rounded-full bg-white border border-dashed border-gray-300 flex items-center justify-center group-hover:border-solid group-hover:border-black group-hover:bg-gray-100 transition-colors"
									>
										<i
											class="ph-bold ph-plus text-gray-400 group-hover:text-black"
										></i>
									</div>
									<span
										class="text-[0.55rem] font-black text-gray-400 group-hover:text-black uppercase tracking-widest"
										>Tambah Pilihan</span
									>
								</button>
							{/each}
						{/if}
					</div>

					<!-- Info Box -->
					<div
						class="bg-blue-50 p-4 rounded-xl border-2 border-black mb-6"
					>
						<p
							class="text-[0.6rem] font-bold text-blue-800 uppercase tracking-widest text-center"
						>
							💡 Pilih maksimal 3 orang. Jika mutual match, Anda
							akan dipanggil panitia.
						</p>
					</div>
				{:else}
					<!-- Tab: Status Panggilan -->
					<div
						class="space-y-6 animate-in fade-in slide-in-from-bottom-4 duration-300"
					>
						{#if mutualMatches.length > 0}
							<div class="space-y-4">
								<h3
									class="text-sm font-black uppercase tracking-widest text-gray-500"
								>
									Mutual Match
								</h3>
								{#each mutualMatches as match}
									<div
										class="p-4 bg-white border-2 border-black rounded-xl shadow-[4px_4px_0px_#000]"
									>
										<div class="flex items-center gap-4">
											<div
												class="w-16 h-16 bg-gray-100 border-2 border-black rounded-lg overflow-hidden"
											>
												{#if match.foto}
													<img
														src={match.foto}
														alt={match.nama}
														class="w-full h-full object-cover"
													/>
												{:else}
													<div
														class="w-full h-full flex items-center justify-center"
													>
														<i
															class="ph-bold ph-user text-2xl text-gray-400"
														></i>
													</div>
												{/if}
											</div>
											<div class="flex-1">
												<h4
													class="font-black text-base"
												>
													{match.nama}, {match.usia}
												</h4>
												<p
													class="text-[0.6rem] font-bold text-gray-500 uppercase"
												>
													{match.desa}
												</p>
												<div
													class="mt-2 inline-flex items-center gap-1 bg-green-100 px-2 py-0.5 rounded-full"
												>
													<i
														class="ph-fill ph-heart text-green-600 text-xs"
													></i>
													<span
														class="text-[0.6rem] font-black text-green-800 uppercase"
														>Mutual Match!</span
													>
												</div>
											</div>
										</div>
									</div>
								{/each}
							</div>
						{/if}

						{#if incomingCalls.length > 0}
							<div class="space-y-4">
								<h3
									class="text-sm font-black uppercase tracking-widest text-gray-500 mt-6"
								>
									Panggilan Aktif
								</h3>
								{#each incomingCalls as call}
									<div
										class="p-6 bg-gradient-to-r from-primary/20 to-plum/20 border-4 border-black rounded-2xl shadow-[8px_8px_0px_#000] text-center animate-pulse"
									>
										<div
											class="w-20 h-20 bg-white border-4 border-black rounded-full flex items-center justify-center mb-6 mx-auto"
										>
											<i
												class="ph-bold ph-megaphone text-4xl text-primary animate-bounce"
											></i>
										</div>
										<h3
											class="text-xl font-black uppercase mb-2"
										>
											Anda Dipanggil!
										</h3>
										<p
											class="text-[0.65rem] font-bold text-gray-700 uppercase leading-relaxed px-4 mb-6"
										>
											Silakan segera menuju ke bilik
											Romantic Room.
										</p>
										<button
											onclick={() =>
												handleAcceptCall(call.id)}
											class="w-full bg-black text-white py-3 rounded-xl font-black uppercase text-sm tracking-widest hover:bg-gray-800 transition-all border-2 border-black shadow-[4px_4px_0px_#000] active:shadow-none active:translate-x-0.5 active:translate-y-0.5"
											type="button"
										>
											Konfirmasi Kedatangan
										</button>
									</div>
								{/each}
							</div>
						{/if}

						{#if mutualMatches.length === 0 && incomingCalls.length === 0}
							<div
								class="p-6 bg-white border-4 border-black rounded-3xl shadow-[8px_8px_0px_#000] text-center"
							>
								<div
									class="w-20 h-20 bg-soft-periwinkle/20 border-4 border-black rounded-full flex items-center justify-center mb-6 mx-auto"
								>
									<i
										class="ph-bold ph-megaphone text-4xl text-soft-periwinkle animate-bounce"
									></i>
								</div>
								<h3 class="text-xl font-black uppercase mb-2">
									Belum Ada Panggilan
								</h3>
								<p
									class="text-[0.65rem] font-bold text-gray-500 uppercase leading-relaxed px-4"
								>
									Nama Anda akan muncul di sini saat dipanggil
									oleh Panitia ke Bilik Romantic Room.
								</p>
							</div>
						{/if}
					</div>
				{/if}
			</div>
		</div>
	{/if}

	<!-- Standardized Bottom Nav -->
	<PBottomNav selectedMatchCount={mySelections.length} />
</div>

<style>
	.no-scrollbar::-webkit-scrollbar {
		display: none;
	}
	.no-scrollbar {
		-ms-overflow-style: none;
		scrollbar-width: none;
	}
</style>
