<script lang="ts">
	import { rrStore } from "$lib/features/matching/rr_store.svelte";
	import PButton from "$lib/components/P-Button.svelte";
	import PBottomNav from "$lib/components/PBottomNav.svelte";
	import { goto } from "$app/navigation";
	import { onMount } from "svelte";
	import { supabase } from "$lib/supabase";
	import { toast } from "$lib/toast";
	import PDrawer from "$lib/components/PDrawer.svelte";

	let isRROpen = $derived(rrStore.isRROpen);
	let checkingStatus = $derived(rrStore.loading);
	let mySelections = $derived(rrStore.mySelections); // Yang saya pilih
	let incomingRequests = $derived(rrStore.incomingRequests); // Yang memilih saya
	let currentUserProfile = $state<any>(null);
	let activeTab = $state("pilihan"); // 'pilihan' or 'panggilan'

	// Rating State
	let isRatingDrawerOpen = $state(false);
	let selectedForRating = $state<any>(null);
	let isSubmitting = $state(false);
	let isConfirming = $state(false);
	let pendingDecision = $state("");

	onMount(() => {
		loadData();
	});

	async function loadData() {
		const { data: { session } } = await supabase.auth.getSession();
		if (session) {
			const { data: profile } = await supabase
				.from("generus")
				.select("id, nama, user_id")
				.eq("user_id", session.user.id)
				.single();
			currentUserProfile = profile;
			
			if (profile) {
				// Pastikan data terbaru ditarik saat masuk ke halaman ini
				await rrStore.refreshData(profile.id);
			}
		}
	}

	const maxSlots = 3;
	const emptySlots = $derived(maxSlots - mySelections.length);

	// Max 5 slots for incoming requests
	const maxIncomingSlots = 5;
	const emptyIncomingSlots = $derived(
		maxIncomingSlots - incomingRequests.length,
	);

	async function handleRemove(selectionId: string) {
		const { error } = await supabase
			.from("romantic_queue")
			.delete()
			.eq("id", selectionId);

		if (error) {
			toast.error("Gagal membatalkan pilihan: " + error.message);
		} else {
			toast.success("Pilihan dibatalkan.");
		}
	}

	function openRatingDrawer(match: any) {
		if (match.session_status !== 'end') {
			toast.info("Tunggu sampai sesi mengobrol selesai untuk memberi penilaian.");
			return;
		}
		selectedForRating = match;
		isConfirming = false;
		pendingDecision = "";
		isRatingDrawerOpen = true;
	}

	function goToCatalog() {
		goto("/catalog");
	}

	async function submitRating() {
		if (!selectedForRating || !pendingDecision || isSubmitting) return;
		isSubmitting = true;

		// Tentukan kolom mana yang diupdate berdasarkan peran saya
		const updatePayload: any = {};
		if (selectedForRating.is_requester) {
			updatePayload.status_requester = pendingDecision;
		} else {
			updatePayload.status_direquest = pendingDecision;
		}

		const { error } = await supabase
			.from("romantic_queue")
			.update(updatePayload)
			.eq("id", selectedForRating.id);

		if (error) {
			console.error("DATABASE ERROR:", error);
			toast.error("Gagal mengirim keputusan: " + error.message);
		} else {
			toast.success(`Keputusan '${pendingDecision}' tersimpan.`);
			isRatingDrawerOpen = false;
			isConfirming = false;
			pendingDecision = "";
			await loadData();
		}
		isSubmitting = false;
	}

	// Real-time updates handled by rrStore globally
</script>

<div
	class="rr-page pb-24 flex flex-col h-full bg-ghost-white max-w-[400px] mx-auto min-h-[100dvh] border-x-2 border-black w-full"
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
					{rrStore.totalCount} Sesi Total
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
						Memanggil ({mySelections.length})
					</button>
					<button
						onclick={() => (activeTab = "panggilan")}
						class="flex-1 py-3 text-[0.65rem] font-black uppercase tracking-widest rounded-xl transition-all {activeTab ===
						'panggilan'
							? 'bg-plum text-white border-2 border-black'
							: 'text-gray-400'}"
						type="button"
					>
						Dipanggil ({incomingRequests.length})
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
								class="relative bg-white border-2 border-black rounded-xl overflow-hidden shadow-[2px_2px_0px_#000] text-left hover:scale-[1.02] transition-transform cursor-pointer"
								onclick={() => openRatingDrawer(p)}
								role="button"
								tabindex="0"
								onkeydown={(e) => e.key === 'Enter' && openRatingDrawer(p)}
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

									<!-- Status Badge -->
									{#if p.session_status === 'wait'}
										<div class="absolute bottom-2 left-2 px-2 py-0.5 bg-gray-400 text-white text-[0.5rem] font-black uppercase rounded border border-white">Antrean</div>
									{:else if p.session_status === 'in-session'}
										<div class="absolute bottom-2 left-2 px-2 py-0.5 bg-primary text-white text-[0.5rem] font-black uppercase rounded border border-white animate-pulse">In Session</div>
									{:else}
										{@const myDecision = p.is_requester ? p.status_requester : p.status_direquest}
										{@const isMatch = p.status_requester === 'Lanjut' && p.status_direquest === 'Lanjut'}
										
										{#if isMatch}
											<div class="absolute bottom-2 left-2 px-3 py-1 bg-green-500 text-white text-[0.6rem] font-black uppercase rounded shadow-[4px_4px_0px_#000] border-2 border-black flex items-center gap-1.5 animate-bounce">
												<i class="ph-fill ph-heart"></i> MATCH!
											</div>
										{:else if myDecision && myDecision !== 'Waiting' && myDecision !== 'Assigned'}
											<div class="absolute bottom-2 left-2 px-2 py-0.5 bg-black text-white text-[0.5rem] font-black uppercase rounded shadow-[2px_2px_0px_#FFF] border border-white">
												{myDecision}
											</div>
										{:else}
											<div class="absolute bottom-2 left-2 px-2 py-0.5 bg-plum text-white text-[0.5rem] font-black uppercase rounded border border-white">Beri Nilai</div>
										{/if}
									{/if}

									<!-- Remove Button -->
									<button
										class="absolute top-2 right-2 w-8 h-8 bg-white border-2 border-black rounded-full flex items-center justify-center text-rose-500 active:bg-gray-100 transition-colors shadow-[2px_2px_0px_#000] active:shadow-none active:translate-x-0.5 active:translate-y-0.5"
										onclick={(e) => { e.stopPropagation(); handleRemove(p.id); }}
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
							💡 Pilih maksimal 3 orang. Yang memilih Anda akan
							muncul di tab "Dipanggil".
						</p>
					</div>
				{:else}
					<!-- Tab: Incoming Requests (Yang Memanggil Saya) - SAME STYLE -->
					<div
						class="bg-accent p-4 rounded-xl flex items-center gap-4 mb-8 border-2 border-black shadow-[4px_4px_0px_#000]"
					>
						<div
							class="w-10 h-10 shrink-0 bg-white border-2 border-black rounded-lg flex items-center justify-center"
						>
							<i class="ph-bold ph-phone-call text-black text-xl"
							></i>
						</div>
						<span
							class="text-[0.65rem] font-black text-black leading-tight uppercase tracking-widest"
							>Daftar peserta yang memilih Anda untuk sesi bilik.</span
						>
					</div>

					<!-- Incoming Requests Grid (5 slots) -->
					<div class="grid grid-cols-2 gap-4 mb-10">
						<!-- Incoming Request Items -->
						{#each incomingRequests as req}
							<div
								class="relative bg-white border-2 border-black rounded-xl overflow-hidden shadow-[2px_2px_0px_#000] text-left hover:scale-[1.02] transition-transform cursor-pointer"
								onclick={() => openRatingDrawer(req)}
								role="button"
								tabindex="0"
								onkeydown={(e) => e.key === 'Enter' && openRatingDrawer(req)}
							>
								<div
									class="h-[150px] bg-gray-50 flex items-center justify-center overflow-hidden border-b-2 border-black relative"
								>
									{#if req.foto}
										<img
											src={req.foto}
											alt={req.nama}
											class="w-full h-full object-cover"
										/>
									{:else}
										<i
											class="ph ph-user text-4xl text-gray-300"
										></i>
									{/if}

									<!-- Status Badge -->
									{#if req.session_status === 'wait'}
										<div class="absolute bottom-2 left-2 px-2 py-0.5 bg-gray-400 text-white text-[0.5rem] font-black uppercase rounded border border-white">Antrean</div>
									{:else if req.session_status === 'in-session'}
										<div class="absolute bottom-2 left-2 px-2 py-0.5 bg-primary text-white text-[0.5rem] font-black uppercase rounded border border-white animate-pulse">In Session</div>
									{:else}
										{@const myDecision = req.is_requester ? req.status_requester : req.status_direquest}
										{#if myDecision && myDecision !== 'Waiting' && myDecision !== 'Assigned'}
											<div class="absolute bottom-2 left-2 px-2 py-0.5 bg-black text-white text-[0.5rem] font-black uppercase rounded shadow-[2px_2px_0px_#FFF] border border-white">
												{myDecision}
											</div>
										{:else}
											<div class="absolute bottom-2 left-2 px-2 py-0.5 bg-plum text-white text-[0.5rem] font-black uppercase rounded border border-white">Beri Nilai</div>
										{/if}
									{/if}
								</div>
								<div class="p-3 bg-white">
									<h4
										class="font-black text-[0.7rem] truncate leading-none mb-1"
									>
										{req.nama}, {req.usia}
									</h4>
									<p
										class="text-[0.6rem] font-bold text-gray-500 uppercase tracking-widest leading-none"
									>
										{req.desa}
									</p>

								</div>
							</div>
						{/each}

						<!-- Empty Slots for Incoming (max 5) -->
						{#if emptyIncomingSlots > 0}
							{#each Array(emptyIncomingSlots) as _}
								<div
									class="h-[210px] bg-gray-50 border-2 border-dashed border-gray-300 rounded-xl flex flex-col items-center justify-center gap-3"
								>
									<div
										class="w-10 h-10 rounded-full bg-white border border-dashed border-gray-300 flex items-center justify-center"
									>
										<i
											class="ph-bold ph-clock text-gray-400"
										></i>
									</div>
									<span
										class="text-[0.55rem] font-black text-gray-400 uppercase tracking-widest text-center px-2"
										>Belum Ada Panggilan</span
									>
								</div>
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
							📞 Ini adalah daftar peserta yang memilih Anda.
							Menunggu instruksi panitia jika terjadi kesesuaian
							(match).
						</p>
					</div>
				{/if}
			</div>
		</div>
	{/if}

	<!-- Standardized Bottom Nav -->
	<PBottomNav />
</div>

<!-- Drawer Penilaian / Keputusan Sesi -->
<PDrawer
	isOpen={isRatingDrawerOpen}
	onClose={() => (isRatingDrawerOpen = false)}
	title="Tentukan Keputusan"
>
	<div class="p-8 pb-16 space-y-8">
		<div class="text-center space-y-4">
			<div class="w-20 h-20 mx-auto bg-gray-50 border-4 border-black rounded-2xl overflow-hidden shadow-[4px_4px_0px_#000]">
				{#if selectedForRating?.foto}
					<img src={selectedForRating.foto} alt="" class="w-full h-full object-cover" />
				{:else}
					<div class="w-full h-full flex items-center justify-center text-3xl text-gray-300">
						<i class="ph ph-user"></i>
					</div>
				{/if}
			</div>
			<div>
				<h3 class="text-xl font-black uppercase text-black">{selectedForRating?.nama}</h3>
				<p class="text-[0.65rem] font-bold text-gray-400 uppercase tracking-widest">
					Bagaimana kelanjutan dengan peserta ini?
				</p>
			</div>
		</div>

		<div class="grid grid-cols-1 gap-4">
			{#if !isConfirming}
				<button 
					class="btn !bg-green-400 !text-black border-2 border-black font-black uppercase tracking-widest text-[0.75rem] py-5 shadow-[4px_4px_0px_#000] active:translate-y-1 active:shadow-none transition-all flex items-center justify-center gap-3"
					onclick={() => { pendingDecision = 'Lanjut'; isConfirming = true; }}
				>
					<i class="ph-bold ph-heart text-xl"></i> LANJUT <i class="ph-bold ph-arrow-right"></i>
				</button>

				<button 
					class="btn !bg-orange-300 !text-black border-2 border-black font-black uppercase tracking-widest text-[0.75rem] py-5 shadow-[4px_4px_0px_#000] active:translate-y-1 active:shadow-none transition-all flex items-center justify-center gap-3"
					onclick={() => { pendingDecision = 'Ragu-ragu'; isConfirming = true; }}
				>
					<i class="ph-bold ph-mask-sad text-xl"></i> RAGU-RAGU
				</button>

				<button 
					class="btn !bg-red-500 !text-white border-2 border-black font-black uppercase tracking-widest text-[0.75rem] py-5 shadow-[4px_4px_0px_#000] active:translate-y-1 active:shadow-none transition-all flex items-center justify-center gap-3"
					onclick={() => { pendingDecision = 'Tidak Lanjut'; isConfirming = true; }}
				>
					<i class="ph-bold ph-x-circle text-xl"></i> TIDAK LANJUT
				</button>
			{:else}
				<div class="space-y-4 animate-in fade-in zoom-in duration-300">
					<div class="bg-black text-white p-6 border-2 border-black rounded-2xl text-center shadow-[4px_4px_0px_#333]">
						<p class="text-[0.6rem] font-black uppercase tracking-widest mb-1 opacity-50">Konfirmasi Akhir</p>
						<p class="text-xl font-black uppercase">YAKIN PILIH {pendingDecision}?</p>
					</div>
					<div class="grid grid-cols-2 gap-4">
						<button 
							class="btn !bg-primary !text-white border-2 border-black font-black uppercase tracking-widest text-[0.75rem] py-5 shadow-[4px_4px_0px_#000] active:translate-y-1 active:shadow-none"
							onclick={submitRating}
							disabled={isSubmitting}
						>
							{#if isSubmitting}
								PROSES...
							{:else}
								YA, KIRIM!
							{/if}
						</button>
						<button 
							class="btn !bg-white !text-black border-2 border-black font-black uppercase tracking-widest text-[0.75rem] py-5 shadow-[4px_4px_0px_#000] active:translate-y-1 active:shadow-none"
							onclick={() => (isConfirming = false)}
							disabled={isSubmitting}
						>
							BATAL
						</button>
					</div>
				</div>
			{/if}
		</div>

		<div class="bg-gray-50 border-2 border-black border-dashed p-4 rounded-xl">
			<p class="text-[0.6rem] font-bold text-gray-400 uppercase text-center leading-relaxed">
				💡 Keputusan Anda bersifat final dan akan diolah oleh panitia untuk menentukan hasil akhir sesudah sesi.
			</p>
		</div>
	</div>
</PDrawer>

<style>
	.no-scrollbar::-webkit-scrollbar {
		display: none;
	}
	.no-scrollbar {
		-ms-overflow-style: none;
		scrollbar-width: none;
	}
</style>
