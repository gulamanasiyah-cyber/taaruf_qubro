<script lang="ts">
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

	// State
	// State
	let participants = $state<any[]>([]);
	let loading = $state(true);
	let daerahs = $state<any[]>([]);
	let desas = $state<any[]>([]);

	let isFilterOpen = $state(false);
	let selectedParticipant = $state<any>(null);
	let searchQuery = $state("");
	let activeTab = $state("Semua");
	let activePhotoIndex = $state(0);

	let currentUserId = $state<string | null>(null);
	let currentUserProfile = $state<any>(null);
	let userGender = $state<"L" | "P" | null>(null);
	let isRROpen = $state(true);
	let mySelections = $state<any[]>([]);

	let minAge = $state(18);
	let maxAge = $state(45);
	let selectedSuku = $state("");
	let selectedStatus = $state("");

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

		// 1. Get user profile
		if (currentUserId) {
			const { data: profile } = await supabase
				.from("generus")
				.select("*")
				.eq("user_id", currentUserId)
				.single();
			currentUserProfile = profile;
			userGender = profile?.jenis_kelamin || null;
			
			if (profile) {
				// Fetch existing selections
				const { data: sels } = await supabase
					.from("romantic_queue")
					.select("target_id")
					.eq("requester_id", profile.id);
				mySelections = sels || [];
			}
		}

		// 2. Get system settings for RR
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
		let query = supabase
			.from("generus")
			.select("*, daerah(nama), desa(nama)")
			.eq("is_hidden", false);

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

	function openDetail(participant: any) {
		selectedParticipant = participant;
		activePhotoIndex = 0;
	}

	function closeDetail() {
		selectedParticipant = null;
	}

	import { toast } from "$lib/toast";

	async function handleSelectParticipant() {
		if (!isRROpen) {
			toast.error("Fitur Romantic Room sedang ditutup.");
			return;
		}

		if (!currentUserProfile) {
			toast.error("Profil peserta tidak ditemukan.");
			return;
		}

		if (selectedParticipant) {
			// Check if already selected (max 3)
			if (mySelections.length >= 3) {
				toast.error("Maksimal 3 pilihan saja.");
				return;
			}
			
			if (mySelections.some(s => s.target_id === selectedParticipant.db_id)) {
				toast.info("Peserta ini sudah Anda pilih.");
				return;
			}

			const { error: insError } = await supabase
				.from("romantic_queue")
				.insert({
					requester_id: currentUserProfile.id,
					target_id: selectedParticipant.db_id
				});

			if (insError) {
				toast.error("Gagal memilih: " + insError.message);
				return;
			}

			// Check for mutual match
			const { data: mutual } = await supabase
				.from("romantic_queue")
				.select("*")
				.eq("requester_id", selectedParticipant.db_id)
				.eq("target_id", currentUserProfile.id)
				.single();

			if (mutual) {
				toast.success("BOOM! Kalian saling memilih! Cek halaman Match.");
				// In a real app, you might want to create a romantic_match record here or via DB Trigger
				await supabase.from("romantic_matches").insert({
					requester_id: currentUserProfile.id,
					target_id: selectedParticipant.db_id,
					status: 'Menunggu'
				});
			} else {
				toast.success(`${selectedParticipant.nama} berhasil dipilih!`);
			}

			mySelections = [...mySelections, { target_id: selectedParticipant.db_id }];
			selectedParticipant = null;
			goto("/matches");
		}
	}
</script>

<div
	class="catalog-page pb-24 flex flex-col h-full bg-ghost-white max-w-[400px] mx-auto min-h-[100dvh] border-x-2 border-black"
>
	<!-- Brand Header -->
	<PBrandHeader title="Discovery" showBanner={true} />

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
	<PBottomNav selectedMatchCount={mySelections.length} />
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
				<div class="mt-12">
					<PButton
						variant="primary"
						fullWidth
						onclick={handleSelectParticipant}
						disabled={!isRROpen}
					>
						{isRROpen ? 'PILIH PESERTA' : 'ROOM BELUM DIBUKA'} <i class="ph-bold ph-heart ml-2"></i>
					</PButton>
				</div>
			</div>
		</div>
	{/if}
</PDrawer>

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
