<script lang="ts">
	/* SVELTE_REBUILD_TRIGGER: Centralized RR Store Sync */
	import PParticipantCard from "$lib/components/PParticipantCard.svelte";
	import PDrawer from "$lib/components/PDrawer.svelte";
	import PButton from "$lib/components/P-Button.svelte";
	import PBottomNav from "$lib/components/PBottomNav.svelte";
	import PBrandHeader from "$lib/components/PBrandHeader.svelte";
	import { rrStore } from "$lib/features/matching/rr_store.svelte";
	import { goto } from "$app/navigation";
	import { supabase } from "$lib/supabase";
	import { calculateAge } from "$lib/utils";
	import { onMount } from "svelte";
	import { toast } from "$lib/toast";

	// State
	let participants = $state<any[]>([]);
	let loading = $state(true);
	let daerahs = $state<any[]>([]);
	let desas = $state<any[]>([]);

	let isSubmitting = $state(false);
	let isConfirming = $state(false);
	let selectedUser = $state<any>(null);
	let isFilterOpen = $state(false);
	let selectedParticipant = $state<any>(null);
	let searchQuery = $state("");
	let activeTab = $state("Semua");
	let activePhotoIndex = $state(0);
	let targetIncomingCount = $state(0); // Jumlah orang yang sudah memanggil target ini

	let currentUserId = $state<string | null>(null);
	let currentUserProfile = $state<any>(null);
	let userGender = $state<"L" | "P" | null>(null);
	let isCurrentUserPresent = $state(false);
	let isRROpen = $derived(rrStore.isRROpen);

	let minAge = $state(18);
	let maxAge = $state(45);
	let selectedSuku = $state("");
	let selectedStatus = $state("");

	// State for Confirmation
	let isChecking = $state(false);
	let showConfirmModal = $state(false);
	let pendingSelection = $state<any>(null);

	const statusList = ["Pekerja", "Kuliah", "Mubaligh/Mubalighot", "Pelajar"];
	const tabs = $derived([
		"Semua",
		...statusList,
		...daerahs.map((d) => d.nama),
	]);
	const sukuList = [
		"Jawa",
		"Sunda",
		"Betawi",
		"Minang",
		"Batak",
		"Bugis",
		"Madura",
		"Lainnya",
	];

	const hobbies = [
		"Futsal",
		"Membaca",
		"Design",
		"Hiking",
		"Catur",
		"Gaming",
		"Cooking",
	];
	const favoriteFoods = [
		"Nasi Goreng",
		"Sate",
		"Rendang",
		"Bakso",
		"Mie Ayam",
	];

	onMount(async () => {
		const {
			data: { session },
		} = await supabase.auth.getSession();
		currentUserId = session?.user?.id || null;

		if (currentUserId) {
			const { data: profile } = await supabase
				.from("generus")
				.select("*")
				.eq("user_id", currentUserId)
				.single();
			currentUserProfile = profile;
			userGender = profile?.jenis_kelamin || null;
		}

		await Promise.all([loadFilters(), loadParticipants()]);
	});

	async function loadFilters() {
		const [{ data: dData }, { data: vData }] = await Promise.all([
			supabase.from("daerah").select("*"),
			supabase.from("desa").select("*"),
		]);
		daerahs = dData || [];
		desas = vData || [];
	}

	async function loadParticipants() {
		loading = true;

		// 1. Get present participants IDs
		const { data: presentList } = await supabase
			.from("absensi")
			.select("generus_id")
			.eq("status", "Hadir");
		
		const presentIds = presentList?.map(a => a.generus_id) || [];
		
		// Check if I am present OR Panitia
		if (currentUserProfile?.id) {
			isCurrentUserPresent = presentIds.includes(currentUserProfile.id) || currentUserProfile.is_panitia;
		}

		// 2. Fetch generus that are present OR Panitia, and not me
		const presentIdsStr = presentIds.length ? presentIds.join(',') : '00000000-0000-0000-0000-000000000000';
		let query = supabase
			.from("generus")
			.select("*, daerah(nama), desa(nama)")
			.eq("is_hidden", false)
			.or(`id.in.(${presentIdsStr}),is_panitia.eq.true`);

		// Filter by gender: show opposite gender only
		if (userGender) {
			const targetGender = userGender === "L" ? "P" : "L";
			query = query.eq("jenis_kelamin", targetGender);
		}

		const { data, error } = await query.order("nomor_peserta");

		if (data) {
			participants = data
				.filter((p) => p.user_id !== currentUserId)
				.map((p) => ({
					...p,
					id: p.nomor_peserta || "---",
					db_id: p.id,
					usia: calculateAge(p.tanggal_lahir),
					desa: p.desa?.nama || "-",
					daerah: p.daerah?.nama || "-",
					gender: p.jenis_kelamin,
				}));
		}
		loading = false;
	}

	const filteredParticipants = $derived(
		participants.filter((p) => {
			// Search Query Filter
			const matchesSearch =
				!searchQuery ||
				p.nama.toLowerCase().includes(searchQuery.toLowerCase()) ||
				p.id.toString().includes(searchQuery.toLowerCase()) ||
				p.desa.toLowerCase().includes(searchQuery.toLowerCase());

			// Tab Filter (Matches Status OR Daerah)
			let matchesTab = true;
			if (activeTab !== "Semua") {
				matchesTab = p.status === activeTab || p.daerah === activeTab;
			}

			// Age Filter
			const matchesAge = p.usia >= minAge && p.usia <= maxAge;

			// Suku Filter
			const matchesSuku = !selectedSuku || p.suku === selectedSuku;

			// Status Filter
			const matchesStatus =
				!selectedStatus || p.status === selectedStatus;

			return (
				matchesSearch &&
				matchesTab &&
				matchesAge &&
				matchesSuku &&
				matchesStatus
			);
		}),
	);

	async function openDetail(participant: any) {
		selectedParticipant = participant;
		activePhotoIndex = 0;
		targetIncomingCount = 0; // Reset count

		// Ambil jumlah panggilan masuk untuk peserta ini
		const { count } = await supabase
			.from("romantic_queue")
			.select("*", { count: "exact", head: true })
			.eq("target_id", participant.db_id);

		targetIncomingCount = count || 0;
	}

	function closeDetail() {
		selectedParticipant = null;
	}

	async function handleSelectParticipant() {
		console.log("handleSelectParticipant triggered");
		if (!isRROpen) {
			toast.error("Fitur Romantic Room sedang ditutup.");
			return;
		}

		toast.info("Memproses permintaan...");
		isChecking = true;

		// 0. Re-fetch profile if null (untuk keamanan)
		if (!currentUserProfile) {
			const { data: { session } } = await supabase.auth.getSession();
			if (session) {
				const { data: profile } = await supabase
					.from("generus")
					.select("id")
					.eq("user_id", session.user.id)
					.single();
				currentUserProfile = profile;
			}
		}

		if (!currentUserProfile) {
			toast.error("Profil Anda tidak ditemukan. Harap selesaikan pendaftaran.");
			isChecking = false;
			return;
		}

		if (selectedParticipant) {
			// 1. Check jika slot saya penuh (Maks 3)
			if (rrStore.mySelections.length >= 3) {
				toast.error("Maksimal 3 pilihan saja.");
				isChecking = false;
				return;
			}

			// 2. Check jika peserta sudah pernah kita pilih
			if (
				rrStore.mySelections.some(
					(s: any) => s.db_id === selectedParticipant.db_id,
				)
			) {
				toast.info("Peserta ini sudah ada di daftar panggilan Anda.");
				isChecking = false;
				return;
			}

			// 3. Check apakah peserta ini SUDAH memanggil kita duluan
			try {
				const { data: incoming } = await supabase
					.from("romantic_queue")
					.select("id")
					.eq("requester_id", selectedParticipant.db_id)
					.eq("target_id", currentUserProfile.id);

				if (incoming && incoming.length > 0) {
					toast.error(
						`Tidak bisa memanggil. ${selectedParticipant.nama} sudah memanggil Anda lebih dulu! Cek tab 'Dipanggil' di menu Matches.`,
					);
					isChecking = false;
					return;
				}

				// 4. Check apakah slot dipanggil milik target sudah penuh (Maks 5)
				const { count, error: countError } = await supabase
					.from("romantic_queue")
					.select("*", { count: "exact", head: true })
					.eq("target_id", selectedParticipant.db_id);

				if (count !== null && count >= 5) {
					toast.error(
						"Maaf, slot panggilan untuk peserta ini sudah penuh.",
					);
					isChecking = false;
					return;
				}

				isChecking = false;

				// Lolos semua pengecekan, tampilkan modal konfirmasi
				pendingSelection = selectedParticipant;
				showConfirmModal = true;
			} catch (err: any) {
				console.error("Selection Check Error:", err);
				toast.error("Terjadi kesalahan saat memeriksa data.");
				isChecking = false;
			}
		}
	}

	async function executeSelectParticipant() {
		console.log("executeSelectParticipant triggered");
		if (!pendingSelection || isSubmitting) return;
		
		if (!currentUserProfile?.id) {
			toast.error("ID Profil Anda tidak ditemukan. Silakan refresh halaman.");
			return;
		}

		console.log("DEBUG - Executing Insert:", {
			requester: currentUserProfile.id,
			target: pendingSelection.db_id
		});
		
		isSubmitting = true;
		const { error: insError } = await supabase
			.from("romantic_queue")
			.insert({
				requester_id: currentUserProfile.id,
				target_id: pendingSelection.db_id,
				session_status: 'wait',
				status_requester: 'Waiting',
				status_direquest: 'Waiting'
			});

		if (insError) {
			console.error("SUPABASE ERROR:", insError);
			toast.error(`Gagal memanggil: [${insError.code}] ${insError.message}`);
		} else {
			toast.success(
				`${pendingSelection.nama} berhasil ditambahkan ke daftar panggilan!`,
			);
			showConfirmModal = false;
			selectedParticipant = null;
			pendingSelection = null;
			
			// Refresh store manually so results are immediate
			if (currentUserProfile) {
				await rrStore.refreshData(currentUserProfile.id);
			}
			
			goto("/matches");
		}

		isSubmitting = false;
	}
</script>

<div
	class="catalog-page pb-24 flex flex-col h-full bg-ghost-white max-w-[400px] mx-auto min-h-[100dvh] border-x-2 border-black"
>
	<!-- Brand Header -->
	<PBrandHeader 
		title="Discovery" 
		showBanner={true} 
	/>

	<div class="px-6 mb-6 mt-4">
		<div class="flex gap-3 mb-6">
			<div
				class="p-input flex-1 flex items-center gap-3 py-3 px-4 shadow-[2px_2px_0px_#1E293B]"
			>
				<i
					class="ph ph-magnifying-glass text-gray-500 font-bold text-lg"
				></i>
				<input
					type="text"
					placeholder="Cari nama peserta..."
					class="bg-transparent border-none outline-none font-bold text-[0.8rem] w-full placeholder:text-gray-400"
					bind:value={searchQuery}
				/>
			</div>
			<button
				class="w-12 h-12 shrink-0 btn btn-black p-0 flex items-center justify-center border-2 border-black rounded-xl shadow-[2px_2px_0px_#1E293B] active:shadow-none transition-all active:translate-y-0.5 active:translate-x-0.5"
				onclick={() => (isFilterOpen = true)}
			>
				<i class="ph ph-sliders-horizontal text-xl"></i>
			</button>
		</div>

		<!-- Quick Filter Tabs -->
		<div class="flex gap-2 overflow-x-auto no-scrollbar pb-3">
			{#each tabs as tab}
				<button
					class="p-chip whitespace-nowrap {activeTab === tab
						? 'active'
						: ''}"
					onclick={() => (activeTab = tab)}
				>
					{tab}
				</button>
			{/each}
		</div>
	</div>

	<!-- Grid Content -->
	<div class="px-6 flex-1 mb-20 overflow-y-auto">
		{#if loading}
			<div class="flex flex-col items-center justify-center py-20 gap-4">
				<div
					class="w-12 h-12 border-4 border-black border-t-primary rounded-full animate-spin"
				></div>
				<p
					class="text-[0.6rem] font-black uppercase tracking-widest text-gray-400"
				>
					Loading Members...
				</p>
			</div>
		{:else if !isCurrentUserPresent}
			<div class="flex flex-col items-center justify-center py-20 text-center px-10 bg-white border-4 border-black rounded-[2rem] shadow-[8px_8px_0px_#A086D9]">
				<div class="w-20 h-20 bg-soft-periwinkle/10 rounded-full flex items-center justify-center mb-6 border-4 border-black">
					<i class="ph-bold ph-calendar-check text-4xl text-soft-periwinkle"></i>
				</div>
				<h3 class="text-xl font-black uppercase tracking-tight mb-2">Absensi Diperlukan</h3>
				<p class="text-[0.7rem] font-bold text-gray-500 uppercase tracking-widest leading-relaxed mb-8">
					Profil Anda dan peserta lainnya akan muncul di sini setelah Anda melakukan absensi dengan men-scan barcode.
				</p>
				<PButton variant="primary" onclick={() => goto('/profile/barcode')}>
					SCAN ABSENSI SEKARANG <i class="ph-bold ph-scan ml-2 text-xl"></i>
				</PButton>
			</div>
		{:else if filteredParticipants.length === 0}
			<div
				class="flex flex-col items-center justify-center py-20 text-center px-10"
			>
				<i class="ph ph-user-focus text-5xl text-gray-200 mb-4"></i>
				<p
					class="text-[0.7rem] font-black uppercase tracking-widest text-gray-500"
				>
					Belum ada peserta yang sesuai kriteria pencarian.
				</p>
			</div>
		{:else}
			<div class="grid grid-cols-2 gap-4 pb-8">
				{#each filteredParticipants as p}
					<PParticipantCard
						participant={p}
						onclick={() => openDetail(p)}
					/>
				{/each}
			</div>
		{/if}
	</div>

	<!-- Standardized Bottom Nav -->
	<PBottomNav />
</div>

<!-- Drawer: Filters -->
<PDrawer
	isOpen={isFilterOpen}
	onClose={() => (isFilterOpen = false)}
	title="Filter Discovery"
>
	<div class="p-8 space-y-8 pb-8">
		<!-- Range Umur -->
		<div class="p-form-group">
			<div class="flex justify-between items-center mb-4">
				<label class="p-label !mb-0">Filter Umur</label>
				<span
					class="text-[0.7rem] font-black bg-primary text-white px-3 py-1 rounded-lg border-2 border-black shadow-[2px_2px_0px_#000]"
				>
					{minAge} - {maxAge} TAHUN
				</span>
			</div>
			<div class="range-slider-container">
				<div class="range-track"></div>
				<div
					class="range-progress"
					style="left: {((minAge - 18) / (45 - 18)) *
						100}%; right: {100 -
						((maxAge - 18) / (45 - 18)) * 100}%"
				></div>
				<input
					type="range"
					min="18"
					max="45"
					bind:value={minAge}
					oninput={() => {
						if (minAge > maxAge) minAge = maxAge;
					}}
					class="range-input"
				/>
				<input
					type="range"
					min="18"
					max="45"
					bind:value={maxAge}
					oninput={() => {
						if (maxAge < minAge) maxAge = minAge;
					}}
					class="range-input"
				/>
			</div>
			<div class="flex justify-between mt-2">
				<span class="text-[0.6rem] font-bold text-gray-400">18 THN</span
				>
				<span class="text-[0.6rem] font-bold text-gray-400"
					>45+ THN</span
				>
			</div>
		</div>

		<!-- Pendidikan -->
		<div class="p-form-group">
			<label class="p-label">Pendidikan Terakhir</label>
			<div class="relative">
				<select
					class="p-input appearance-none cursor-pointer pr-10 bg-white"
				>
					<option value="">Semua Pendidikan</option>
					<option value="SMA">SMA / SMK</option>
					<option value="D3">Diploma (D3)</option>
					<option value="S1">Sarjana (S1)</option>
					<option value="S2">Pascasarjana (S2/S3)</option>
				</select>
				<i
					class="ph ph-caret-down font-bold text-black absolute right-4 top-1/2 -translate-y-1/2 pointer-events-none"
				></i>
			</div>
		</div>

		<!-- Desa & Daerah -->
		<div class="grid grid-cols-2 gap-4">
			<div class="p-form-group">
				<label class="p-label">Asal Desa</label>
				<div class="relative">
					<select
						class="p-input appearance-none cursor-pointer pr-10 bg-white text-[0.8rem]"
					>
						<option value="">Semua Desa</option>
						{#each desas as d}
							<option value={d.nama}>{d.nama}</option>
						{/each}
					</select>
					<i
						class="ph ph-caret-down font-bold text-black absolute right-3 top-1/2 -translate-y-1/2 pointer-events-none"
					></i>
				</div>
			</div>
			<div class="p-form-group">
				<label class="p-label">Daerah</label>
				<div class="relative">
					<select
						class="p-input appearance-none cursor-pointer pr-10 bg-white text-[0.8rem]"
					>
						<option value="">Semua Daerah</option>
						{#each daerahs as d}
							<option value={d.nama}>{d.nama}</option>
						{/each}
					</select>
					<i
						class="ph ph-caret-down font-bold text-black absolute right-3 top-1/2 -translate-y-1/2 pointer-events-none"
					></i>
				</div>
			</div>
			<div class="p-form-group">
				<label class="p-label">Status Saat Ini</label>
				<div class="relative">
					<select
						class="p-input appearance-none cursor-pointer pr-10 bg-white text-[0.8rem]"
						bind:value={selectedStatus}
					>
						<option value="">Semua Status</option>
						{#each statusList as s}
							<option value={s}>{s}</option>
						{/each}
					</select>
					<i
						class="ph ph-caret-down font-bold text-black absolute right-3 top-1/2 -translate-y-1/2 pointer-events-none"
					></i>
				</div>
			</div>
		</div>

		<!-- Suku -->
		<div class="p-form-group">
			<label class="p-label">Suku / Etnis</label>
			<div class="relative">
				<select
					class="p-input appearance-none cursor-pointer pr-10 bg-white text-[0.8rem]"
					bind:value={selectedSuku}
				>
					<option value="">Semua Suku</option>
					{#each sukuList as s}
						<option value={s}>{s}</option>
					{/each}
				</select>
				<i
					class="ph ph-caret-down font-bold text-black absolute right-3 top-1/2 -translate-y-1/2 pointer-events-none"
				></i>
			</div>
		</div>

		<!-- Hobi -->
		<div class="p-form-group">
			<label class="p-label">Hobi / Minat</label>
			<div class="p-chip-grid">
				{#each hobbies as hobby}
					<!-- Standardized Neobrutal Filter Chip -->
					<button class="p-chip hover:shadow-none hover:bg-gray-100">
						{hobby}
					</button>
				{/each}
			</div>
		</div>

		<div
			class="sticky bottom-0 mt-8 pt-4 pb-6 px-8 -mx-8 bg-white border-t-2 border-black z-10"
		>
			<PButton
				variant="primary"
				fullWidth
				onclick={() => (isFilterOpen = false)}>Terapkan Filter</PButton
			>
		</div>
	</div>
</PDrawer>

<!-- Drawer: Profile Detail -->
<PDrawer
	isOpen={!!selectedParticipant}
	onClose={closeDetail}
	title="Detail Peserta"
>
	{#if selectedParticipant}
		{@const photos = Array.isArray(selectedParticipant.foto)
			? selectedParticipant.foto
			: selectedParticipant.foto
				? selectedParticipant.foto.split(",")
				: []}

		<div class="flex flex-col pb-32">
			<!-- Hero Section (Portrait/Photo) -->
			<div
				class="w-full h-[320px] bg-gray-50 border-b-2 border-black relative flex items-center justify-center overflow-hidden shrink-0"
			>
				{#if photos.length > 0}
					<img
						src={photos[activePhotoIndex]}
						alt={selectedParticipant.nama}
						class="w-full h-full object-cover"
					/>
				{:else}
					<i class="ph ph-user text-6xl text-gray-300"></i>
				{/if}

				<!-- Badges -->
				<div class="absolute bottom-6 right-6 flex gap-2">
					<span
						class="px-3 py-1 bg-dusty-mauve text-white text-[0.65rem] font-black rounded-lg border-2 border-black shadow-[2px_2px_0px_#1E293B] uppercase tracking-widest"
					>
						{selectedParticipant.usia || "??"} THN
					</span>
				</div>
			</div>

			<!-- Thumbnail Row for Multiple Photos -->
			{#if photos.length > 1}
				<div class="px-8 mt-6">
					<div class="flex gap-3 overflow-x-auto pb-2 no-scrollbar">
						{#each photos as photo, i}
							<button
								onclick={() => (activePhotoIndex = i)}
								class="w-16 h-16 shrink-0 border-2 border-black rounded-xl overflow-hidden transition-all {activePhotoIndex ===
								i
									? 'ring-4 ring-primary shadow-none translate-y-1 translate-x-1'
									: 'shadow-[3px_3px_0px_#1E293B] hover:translate-y-0.5'}"
							>
								<img
									src={photo}
									alt=""
									class="w-full h-full object-cover"
								/>
							</button>
						{/each}
					</div>
				</div>
			{/if}

			<!-- Profile Info Content -->
			<div class="px-8 pt-8">
				<div class="mb-10">
					<h3 class="text-3xl font-black uppercase tracking-tight">
						{selectedParticipant.nama || "Nama Belum Diisi"}
					</h3>
					<p
						class="text-[0.75rem] font-bold text-gray-500 mt-2 uppercase tracking-widest flex items-center gap-2"
					>
						<i
							class="ph {selectedParticipant.gender === 'L'
								? 'ph-gender-male text-soft-periwinkle'
								: 'ph-gender-female text-plum'} text-xl align-bottom font-black"
						></i>
						Berasal dari {selectedParticipant.daerah || "Daerah"}
					</p>
				</div>

				<div class="space-y-8">
					<!-- Identitas & Kontak Group -->
					<div class="p-form-group">
						<label
							class="p-label text-black flex items-center gap-2 mb-3"
						>
							<i class="ph-fill ph-identification-badge text-xl"
							></i> Identitas & Kontak
						</label>
						<div class="space-y-4">
							<div class="grid grid-cols-2 gap-4">
								<div
									class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]"
								>
									<span
										class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none"
										>ID PESERTA</span
									>
									<span
										class="text-[0.8rem] font-black uppercase leading-tight text-primary"
									>
										#{selectedParticipant.nomor_peserta ||
											"---"}
									</span>
								</div>
								<div
									class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]"
								>
									<span
										class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none"
										>GENDER</span
									>
									<span
										class="text-[0.8rem] font-black uppercase leading-tight {selectedParticipant.gender ===
										'L'
											? 'text-soft-periwinkle'
											: 'text-plum'}"
									>
										{selectedParticipant.gender === "L"
											? "Laki-laki"
											: "Perempuan"}
									</span>
								</div>
							</div>

							<div class="grid grid-cols-2 gap-4">
								<div
									class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]"
								>
									<span
										class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none"
										>INSTAGRAM</span
									>
									<a
										href="https://instagram.com/{selectedParticipant.instagram?.replace(
											'@',
											'',
										)}"
										target="_blank"
										class="text-[0.8rem] font-black uppercase leading-tight text-plum hover:underline"
									>
										{selectedParticipant.instagram || "-"}
									</a>
								</div>
								<div
									class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]"
								>
									<span
										class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none"
										>WHATSAPP</span
									>
									<a
										href="https://wa.me/{selectedParticipant.no_telp?.replace(
											/[^0-9]/g,
											'',
										)}"
										target="_blank"
										class="text-[0.8rem] font-black uppercase leading-tight text-green-600 hover:underline"
									>
										{selectedParticipant.no_telp || "-"}
									</a>
								</div>
							</div>
						</div>
					</div>

					<!-- Karir Group -->
					<div class="p-form-group">
						<label
							class="p-label text-black flex items-center gap-2 mb-3"
						>
							<i class="ph-fill ph-graduation-cap text-xl"></i> Karir
							& Akademik
						</label>
						<div class="grid grid-cols-2 gap-4">
							<div
								class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]"
							>
								<span
									class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none"
									>PENDIDIKAN</span
								>
								<span
									class="text-[0.8rem] font-black uppercase leading-tight line-clamp-2"
									>{selectedParticipant.pendidikan ||
										"-"}</span
								>
							</div>
							<div
								class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]"
							>
								<span
									class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none"
									>PEKERJAAN / STATUS</span
								>
								<span
									class="text-[0.8rem] font-black uppercase leading-tight line-clamp-2"
								>
									{#if selectedParticipant.status === "Pekerja"}
										{selectedParticipant.pekerjaan || "-"}
									{:else if selectedParticipant.status === "Mubaligh/Mubalighot"}
										{selectedParticipant.gender === "L"
											? "Mubaligh"
											: "Mubalighot"}
									{:else if selectedParticipant.status === "Pelajar"}
										Pelajar
									{:else if selectedParticipant.status === "Kuliah"}
										{selectedParticipant.gender === "L"
											? "Mahasiswa"
											: "Mahasiswi"}
									{:else}
										{selectedParticipant.pekerjaan || "-"}
									{/if}
								</span>
							</div>
						</div>
					</div>

					<!-- Lokasi Group -->
					<div class="p-form-group">
						<label
							class="p-label text-black flex items-center gap-2 mb-3"
						>
							<i class="ph-fill ph-map-pin text-xl"></i> Lokasi & Domisili
						</label>
						<div class="space-y-4">
							<div
								class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]"
							>
								<span
									class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none"
									>DESA & KELOMPOK</span
								>
								<span
									class="text-[0.8rem] font-black uppercase leading-tight"
									>{selectedParticipant.desa || "-"}</span
								>
							</div>
							<div
								class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 shadow-[2px_2px_0px_#1E293B]"
							>
								<span
									class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none"
									>ALAMAT LENGKAP</span
								>
								<span
									class="text-[0.75rem] font-bold leading-normal italic text-gray-500"
									>"{selectedParticipant.alamat || "-"}"</span
								>
							</div>
						</div>
					</div>

					<!-- Personalisasi Group -->
					<div class="p-form-group">
						<label
							class="p-label text-black flex items-center gap-2 mb-3"
						>
							<i class="ph-fill ph-palette text-xl"></i> Personalisasi
						</label>
						<div class="space-y-4">
							<div
								class="p-input bg-white/50 px-4 py-5 min-h-[80px] shadow-[2px_2px_0px_#1E293B]"
							>
								<span
									class="text-[0.6rem] font-extrabold text-gray-400 block mb-3 uppercase tracking-widest leading-none"
									>Hobi & Minat</span
								>
								<div class="p-chip-grid mb-0">
									{#if selectedParticipant.hobi}
										{@const hobbies = Array.isArray(
											selectedParticipant.hobi,
										)
											? selectedParticipant.hobi
											: selectedParticipant.hobi?.split(
													",",
												) || []}
										{#if hobbies.length > 0}
											{#each hobbies as h}
												<div
													class="p-chip bg-plum text-white border-black hover:bg-plum shadow-none active:translate-y-0 cursor-default"
												>
													{h.trim()}
												</div>
											{/each}
										{:else}
											<span
												class="text-[0.7rem] font-bold text-gray-300 italic"
												>Belum ada hobi terpilih</span
											>
										{/if}
									{:else}
										<span
											class="text-[0.7rem] font-bold text-gray-300 italic"
											>Belum ada hobi terpilih</span
										>
									{/if}
								</div>
							</div>
							<div
								class="p-input bg-white/50 px-4 py-5 min-h-[80px] shadow-[2px_2px_0px_#1E293B]"
							>
								<span
									class="text-[0.6rem] font-extrabold text-gray-400 block mb-3 uppercase tracking-widest leading-none"
									>Makanan Kesukaan</span
								>
								<div class="p-chip-grid mb-0">
									{#if selectedParticipant.makanan_minuman_favorit}
										{@const foods = Array.isArray(
											selectedParticipant.makanan_minuman_favorit,
										)
											? selectedParticipant.makanan_minuman_favorit
											: selectedParticipant.makanan_minuman_favorit?.split(
													",",
												) || []}
										{#if foods.length > 0}
											{#each foods as f}
												<div
													class="p-chip bg-soft-periwinkle text-white border-black hover:bg-soft-periwinkle shadow-none active:translate-y-0 cursor-default"
												>
													{f.trim()}
												</div>
											{/each}
										{:else}
											<span
												class="text-[0.7rem] font-bold text-gray-300 italic"
												>Belum ada makanan terpilih</span
											>
										{/if}
									{:else}
										<span
											class="text-[0.7rem] font-bold text-gray-300 italic"
											>Belum ada makanan terpilih</span
										>
									{/if}
								</div>
							</div>
						</div>
					</div>
				</div>

				<!-- Select Button -->
				<div class="mt-12 flex items-stretch gap-3">
					<div class="flex-1">
						<PButton
							variant="primary"
							fullWidth
							onclick={handleSelectParticipant}
							disabled={!isRROpen ||
								isChecking ||
								targetIncomingCount >= 5}
						>
							{#if isChecking}
								MEMERIKSA...
							{:else if targetIncomingCount >= 5}
								ANTREAN PENUH
							{:else}
								{isRROpen ? "PANGGIL PESERTA" : "ROOM TUTUP"}
								<i class="ph-bold ph-heart ml-2"></i>
							{/if}
						</PButton>
					</div>

					<!-- Indikator Slot Antrean Target -->
					<div
						class="w-20 {targetIncomingCount >= 5
							? 'bg-rose-50 border-rose-500'
							: 'bg-white border-black'} border-2 rounded-xl shadow-[4px_4px_0px_#000] flex flex-col items-center justify-center px-2 py-1"
						title="Sisa kuota panggilan untuk peserta ini"
					>
						<span
							class="text-[0.5rem] font-black {targetIncomingCount >=
							5
								? 'text-rose-500'
								: 'text-gray-400'} uppercase leading-none mb-1"
							>SLOT</span
						>
						<div class="flex items-baseline gap-0.5">
							<span
								class="text-xl font-black leading-none {targetIncomingCount >=
								5
									? 'text-rose-500'
									: ''}"
							>
								{5 - targetIncomingCount}
							</span>
							<span class="text-[0.6rem] font-black text-gray-400"
								>/5</span
							>
						</div>
					</div>
				</div>
			</div>
		</div>
	{/if}
</PDrawer>

<!-- Confirmation Modal (Absolute Centered) - Z-INDEX MAX 99999 -->
{#if showConfirmModal}
	<div
		class="fixed inset-0 z-[99999] flex items-center justify-center p-6 bg-black/60 backdrop-blur-md"
	>
		<div
			class="bg-white border-4 border-black rounded-3xl p-8 w-full max-w-[340px] shadow-[12px_12px_0px_#000] animate-in zoom-in duration-200 relative"
		>
			<!-- Close Button for Modal -->
			<button 
				onclick={() => showConfirmModal = false}
				class="absolute -top-4 -right-4 w-10 h-10 bg-white border-4 border-black rounded-xl flex items-center justify-center shadow-[4px_4px_0px_#000] hover:bg-gray-100 active:translate-y-1 active:shadow-none transition-all"
			>
				<i class="ph-bold ph-x text-xl"></i>
			</button>

			<div
				class="w-20 h-20 bg-primary/10 rounded-2xl border-4 border-black flex items-center justify-center mx-auto mb-6 shadow-[4px_4px_0px_#000]"
			>
				<i class="ph-fill ph-heart text-4xl text-primary animate-pulse"></i>
			</div>
			
			<h3
				class="text-2xl font-black text-center uppercase tracking-tighter mb-3 leading-none"
			>
				Konfirmasi<br/>Pilihan
			</h3>
			
			<p
				class="text-[0.8rem] font-bold text-gray-500 text-center mb-8 leading-relaxed"
			>
				Apakah Anda yakin ingin memanggil <span class="text-black font-black uppercase"
					>{pendingSelection?.nama}</span
				> ke dalam bilik?
			</p>

			<div class="flex flex-col gap-3">
				<button
					class="w-full py-4 bg-primary text-white border-4 border-black rounded-2xl text-[0.8rem] font-black uppercase active:translate-y-1 active:shadow-none shadow-[6px_6px_0px_#000] transition-all flex items-center justify-center gap-2"
					onclick={executeSelectParticipant}
					disabled={isSubmitting}
				>
					{#if isSubmitting}
						<div class="w-4 h-4 border-2 border-white border-t-transparent rounded-full animate-spin"></div>
						MEMPROSES...
					{:else}
						<i class="ph-bold ph-check-circle text-xl"></i> YA, SAYA YAKIN!
					{/if}
				</button>
				<button
					class="w-full py-3 bg-white text-black border-2 border-black rounded-xl text-[0.7rem] font-black uppercase hover:bg-gray-50 transition-all opacity-60"
					onclick={() => (showConfirmModal = false)}
					disabled={isSubmitting}
				>
					GAK JADI, BATAL
				</button>
			</div>
		</div>
	</div>
{/if}

<style>
	.no-scrollbar::-webkit-scrollbar {
		display: none;
	}
	.no-scrollbar {
		-ms-overflow-style: none;
		scrollbar-width: none;
	}

	/* Dual Range Slider Styles */
	.range-slider-container {
		position: relative;
		width: 100%;
		height: 40px;
		display: flex;
		align-items: center;
	}

	.range-track {
		position: absolute;
		width: 100%;
		height: 8px;
		background-color: #e2e8f0;
		border: 2px solid black;
		border-radius: 4px;
	}

	.range-progress {
		position: absolute;
		height: 8px;
		background-color: var(--color-primary);
		border-top: 2px solid black;
		border-bottom: 2px solid black;
		z-index: 1;
	}

	.range-input {
		position: absolute;
		width: 100%;
		height: 8px;
		background: none;
		pointer-events: none;
		appearance: none;
		-webkit-appearance: none;
		z-index: 2;
	}

	.range-input::-webkit-slider-thumb {
		height: 24px;
		width: 24px;
		border-radius: 8px;
		background: white;
		border: 2px solid black;
		box-shadow: 3px 3px 0px #000;
		cursor: pointer;
		pointer-events: auto;
		appearance: none;
		-webkit-appearance: none;
	}

	.range-input::-moz-range-thumb {
		height: 24px;
		width: 24px;
		border-radius: 8px;
		background: white;
		border: 2px solid black;
		box-shadow: 3px 3px 0px #000;
		cursor: pointer;
		pointer-events: auto;
	}
</style>
