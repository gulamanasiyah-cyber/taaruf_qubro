<script lang="ts">
	import PParticipantCard from "$lib/components/PParticipantCard.svelte";
	import PDrawer from "$lib/components/PDrawer.svelte";
	import PButton from "$lib/components/P-Button.svelte";
	import { supabase } from "$lib/supabase";
	import { onMount } from "svelte";
	import { createClient } from "@supabase/supabase-js";
	import {
		PUBLIC_SUPABASE_URL,
		PUBLIC_SUPABASE_ANON_KEY,
		PUBLIC_CLOUDINARY_CLOUD_NAME,
		PUBLIC_CLOUDINARY_UPLOAD_PRESET,
	} from "$env/static/public";
	import { toast } from "$lib/toast";

	let searchQuery = $state("");
	let isFilterOpen = $state(false);
	let selectedParticipant = $state<any>(null);
	let participants = $state<any[]>([]);
	let loading = $state(true);
	let daerahs = $state<any[]>([]);
	let desas = $state<any[]>([]);

	// Create Participant Form State
	let isCreateModalOpen = $state(false);
	let newGenNama = $state("");
	let newGenEmail = $state("");
	let newGenPassword = $state("");
	let newGenId = $state(""); // Private: PDKT-AAA
	let newGenNoPeserta = $state(""); // Public: 001
	let newGenGender = $state("L");
	let activeTab = $state("Semua");
	let minAge = $state(18);
	let maxAge = $state(45);
	let selectedSuku = $state("");
	let selectedStatus = $state("");
	let selectedDaerah = $state(""); // For Filter Drawer (Text name)
	let selectedDesa = $state("");   // For Filter Drawer (Text name)
	const statusList = ["Pekerja", "Kuliah", "Mubaligh/Mubalighot", "Pelajar"];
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
	const tabs = $derived([
		"Semua",
		...statusList,
		...daerahs.map((d) => d.nama),
	]);
	let newGenDaerah = $state<number | null>(null);
	let newGenDesa = $state<number | null>(null);
	let newGenPekerjaan = $state("");
	let newGenPendidikan = $state("");
	let newGenSuku = $state("");
	let newGenTempatLahir = $state("");
	let newGenTanggalLahir = $state("");
	let newGenAlamat = $state("");
	let newGenStatus = $state("Pekerja");
	let newGenNoTelp = $state("");
	let newGenInstagram = $state("");

	// Detail View State
	let activePhotoIndex = $state(0);

	// Multi-value fields (Arrays)
	let newGenHobbies = $state<string[]>([]);
	let newGenFoods = $state<string[]>([]);
	let newGenPhotos = $state<string[]>(Array(6).fill("")); // URLs or ObjectURLs
	let newGenFiles = $state<(File | null)[]>(Array(6).fill(null));

	// Temp input states
	let hobbyInput = $state("");
	let foodInput = $state("");
	let isUploading = $state(false);

	function generateRandomLetters() {
		const letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
		let result = "";
		for (let i = 0; i < 3; i++) {
			result += letters.charAt(Math.floor(Math.random() * letters.length));
		}
		return result;
	}

	async function generateIds() {
		// 1. Generate Nomor Peserta (Public Numeric - Sequential by Gender)
		let nextNum = 1;
		if (newGenGender === "L") {
			const { data } = await supabase
				.from("generus")
				.select("nomor_peserta")
				.eq("jenis_kelamin", "L")
				.lt("nomor_peserta", "200")
				.order("nomor_peserta", { ascending: false })
				.limit(1);

			if (data && data.length > 0) {
				const lastNum = parseInt(data[0].nomor_peserta);
				if (!isNaN(lastNum)) nextNum = lastNum + 1;
			}
		} else {
			nextNum = 200;
			const { data } = await supabase
				.from("generus")
				.select("nomor_peserta")
				.eq("jenis_kelamin", "P")
				.gte("nomor_peserta", "200")
				.lt("nomor_peserta", "400")
				.order("nomor_peserta", { ascending: false })
				.limit(1);

			if (data && data.length > 0) {
				const lastNum = parseInt(data[0].nomor_peserta);
				if (!isNaN(lastNum)) nextNum = lastNum + 1;
			}
		}
		newGenNoPeserta = nextNum.toString();

		// 2. Generate Nomor Unik (Hidden - Random 3 Letters)
		let isUnique = false;
		let randomId = "";
		while (!isUnique) {
			randomId = generateRandomLetters();
			const { data } = await supabase
				.from("generus")
				.select("nomor_unik")
				.eq("nomor_unik", randomId);
			if (!data || data.length === 0) isUnique = true;
		}
		newGenId = randomId;
	}

	$effect(() => {
		if (isCreateModalOpen) {
			generateIds();
		}
	});

	// Re-generate ID when gender changes while modal is open
	$effect(() => {
		if (isCreateModalOpen && newGenGender) {
			generateIds();
		}
	});

	function handleFileSelected(e: Event, index: number) {
		const target = e.target as HTMLInputElement;
		const file = target.files?.[0];
		if (!file) return;

		// Explicitly update both arrays to trigger reactivity
		newGenFiles[index] = file;
		newGenPhotos[index] = URL.createObjectURL(file);
		newGenFiles = [...newGenFiles];
		newGenPhotos = [...newGenPhotos];
	}

	async function uploadAllPhotos() {
		const uploadPromises = newGenFiles.map(async (file, i) => {
			if (!file) return newGenPhotos[i] || ""; // Return existing URL or empty

			const formData = new FormData();
			formData.append("file", file);
			formData.append("upload_preset", PUBLIC_CLOUDINARY_UPLOAD_PRESET);

			try {
				const res = await fetch(
					`https://api.cloudinary.com/v1_1/${PUBLIC_CLOUDINARY_CLOUD_NAME}/image/upload`,
					{
						method: "POST",
						body: formData,
					},
				);
				
				const data = await res.json();

				if (!res.ok) {
					console.error("Cloudinary Error Log:", data);
					const msg = data.error?.message || "Gagal upload";
					toast.error(`Foto ${i + 1}: ${msg}`);
					throw new Error(msg);
				}

				return data.secure_url;
			} catch (err: any) {
				console.error("Upload process failed:", err);
				if (!err.message.includes("Gagal upload")) {
					toast.error(`Sistem: ${err.message}`);
				}
				return "";
			}
		});

		return Promise.all(uploadPromises);
	}

	async function uploadPhoto(e: Event, index: number) {
		// DEPRECATED: replaced by handleFileSelected + uploadAllPhotos
	}

	const defaultHobbies = [
		"Futsal",
		"Membaca",
		"Design",
		"Hiking",
		"Catur",
		"Gaming",
		"Cooking",
	];
	const defaultFoods = [
		"Nasi Goreng",
		"Sate",
		"Rendang",
		"Sushi",
		"Pizza",
		"Bakso",
		"Mie Ayam",
	];

	function toggleItem(type: "hobby" | "food", val: string) {
		if (type === "hobby") {
			if (newGenHobbies.includes(val)) {
				newGenHobbies = newGenHobbies.filter((h) => h !== val);
			} else {
				newGenHobbies = [...newGenHobbies, val];
			}
		} else {
			if (newGenFoods.includes(val)) {
				newGenFoods = newGenFoods.filter((f) => f !== val);
			} else {
				newGenFoods = [...newGenFoods, val];
			}
		}
	}

	function addItem(type: "hobby" | "food", val: string) {
		const clean = val.trim().replace(/,$/, "");
		if (!clean) return;

		if (type === "hobby" && !newGenHobbies.includes(clean))
			newGenHobbies = [...newGenHobbies, clean];
		if (type === "food" && !newGenFoods.includes(clean))
			newGenFoods = [...newGenFoods, clean];

		if (type === "hobby") hobbyInput = "";
		if (type === "food") foodInput = "";
	}

	function removeItem(type: "hobby" | "food" | "photo", index: number) {
		if (type === "hobby")
			newGenHobbies = newGenHobbies.filter((_, i) => i !== index);
		if (type === "food")
			newGenFoods = newGenFoods.filter((_, i) => i !== index);
		if (type === "photo") {
			newGenPhotos[index] = "";
			newGenFiles[index] = null;
			newGenPhotos = [...newGenPhotos];
			newGenFiles = [...newGenFiles];
		}
	}

	function handleKeydown(e: KeyboardEvent, type: "hobby" | "food") {
		if (e.key === "Enter" || e.key === ",") {
			e.preventDefault();
			const target = e.target as HTMLInputElement;
			addItem(type, target.value);
		}
	}

	onMount(async () => {
		await loadFilters();
		await loadParticipants();
	});

	async function loadFilters() {
		const [{ data: dData }, { data: vData }] = await Promise.all([
			supabase.from("daerah").select("*"),
			supabase.from("desa").select("*"),
		]);
		daerahs = dData || [];
		desas = vData || [];
	}

	async function handleCreateGenerus() {
		if (!newGenNama || !newGenEmail || !newGenPassword) {
			toast.error("Mohon isi Nama, Email, dan Password.");
			return;
		}

		isUploading = true;

		try {
			// 1. Upload all selected files to Cloudinary first
			const uploadedUrls = await uploadAllPhotos();
			const validPhotos = uploadedUrls.filter((u) => u !== "");

			const tempSupabase = createClient(
				PUBLIC_SUPABASE_URL,
				PUBLIC_SUPABASE_ANON_KEY,
				{
					auth: { persistSession: false },
				},
			);

			// 2. Register to Auth
			const { data: authData, error: authError } =
				await tempSupabase.auth.signUp({
					email: newGenEmail,
					password: newGenPassword,
					options: {
						data: {
							full_name: newGenNama,
							role: "Generus",
						},
					},
				});

			if (authError) {
				toast.error("Gagal daftar: " + authError.message);
				return;
			}

			// 3. Insert to Profile
			if (authData.user) {
				const { error: genError } = await supabase
					.from("generus")
					.insert({
						id: authData.user.id,
						user_id: authData.user.id,
						nama: newGenNama,
						nomor_unik: newGenId,
						nomor_peserta: newGenNoPeserta,
						jenis_kelamin: newGenGender,
						daerah_id: newGenDaerah
							? parseInt(newGenDaerah.toString())
							: null,
						desa_id: newGenDesa
							? parseInt(newGenDesa.toString())
							: null,
						pekerjaan: newGenPekerjaan,
						pendidikan: newGenPendidikan,
						suku: newGenSuku,
						tempat_lahir: newGenTempatLahir,
						tanggal_lahir: newGenTanggalLahir || null,
						alamat: newGenAlamat,
						hobi: newGenHobbies,
						makanan_minuman_favorit: newGenFoods,
						foto: validPhotos,
						is_generus: true,
						status: newGenStatus,
						no_telp: newGenNoTelp,
						instagram: newGenInstagram,
					});

				if (genError) {
					console.error(genError);
					toast.error("Gagal simpan data: " + genError.message);
					return;
				}
			}

			toast.success(`Berhasil mendaftarkan ${newGenNama}!`);
			isCreateModalOpen = false;

			// Reset Form
			newGenNama = "";
			newGenEmail = "";
			newGenPassword = "";
			newGenId = "";
			newGenNoPeserta = "";
			newGenGender = "L";
			newGenDaerah = null;
			newGenDesa = null;
			newGenPekerjaan = "";
			newGenPendidikan = "";
			newGenSuku = "";
			newGenTempatLahir = "";
			newGenTanggalLahir = "";
			newGenAlamat = "";
			newGenHobbies = [];
			newGenFoods = [];
			newGenPhotos = Array(6).fill("");
			newGenFiles = Array(6).fill(null);
			newGenStatus = "Pekerja";
			newGenNoTelp = "";
			newGenInstagram = "";
			hobbyInput = "";
			foodInput = "";

			await loadParticipants();
			toast.success("Peserta berhasil ditambahkan!");
		} catch (err) {
			console.error(err);
			toast.error("Terjadi kesalahan saat pendaftaran.");
		} finally {
			isUploading = false;
		}
	}

	async function loadParticipants() {
		loading = true;
		const { data, error } = await supabase
			.from("generus")
			.select("*, daerah(nama), desa(nama)")
			.order("nama");

		if (data) {
			participants = data.map((p) => ({
				...p,
				id: p.nomor_peserta || "---", // Public ID
				db_id: p.id,
				usia: p.tanggal_lahir
					? new Date().getFullYear() -
						new Date(p.tanggal_lahir).getFullYear()
					: "?",
				desa: p.desa?.nama || "-",
				daerah: p.daerah?.nama || "-",
				gender: p.jenis_kelamin,
				nomor_peserta: p.nomor_peserta,
				alamat: p.alamat || "",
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
				p.id.toLowerCase().includes(searchQuery.toLowerCase()) ||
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

			// Region Filter
			const matchesDaerah = !selectedDaerah || p.daerah === selectedDaerah;
			const matchesDesa = !selectedDesa || p.desa === selectedDesa;

			return (
				matchesSearch &&
				matchesTab &&
				matchesAge &&
				matchesSuku &&
				matchesStatus &&
				matchesDaerah &&
				matchesDesa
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

	async function toggleVisibility() {
		if (!selectedParticipant) return;
		
		const newStatus = !selectedParticipant.is_hidden;
		const { error } = await supabase
			.from("generus")
			.update({ is_hidden: newStatus })
			.eq("id", selectedParticipant.db_id);

		if (error) {
			toast.error("Gagal mengubah visibilitas: " + error.message);
		} else {
			selectedParticipant.is_hidden = newStatus;
			// Update local participants state
			participants = participants.map(p => 
				p.db_id === selectedParticipant.db_id 
					? { ...p, is_hidden: newStatus } 
					: p
			);
			toast.success(newStatus ? "Peserta disembunyikan" : "Peserta ditampilkan kembali");
		}
	}
</script>

<div class="space-y-6">
	<header class="space-y-4">
		<div class="flex flex-col lg:flex-row lg:items-center justify-between gap-4 px-2 md:px-0">
			<div>
				<h1 class="text-2xl font-black tracking-tight text-black leading-tight uppercase">
					Database Generus
				</h1>
				<p class="text-xs text-gray-500 font-bold tracking-wider uppercase mt-1">
					Manajemen & Katalog Peserta PDKT 2.0
				</p>
			</div>

			<div class="flex flex-col sm:flex-row items-center gap-3 w-full lg:max-w-xl">
				<div
					class="p-input flex-1 flex items-center gap-2.5 py-2 px-3.5 shadow-[2px_2px_0px_#1E293B] w-full"
				>
					<i class="ph-bold ph-magnifying-glass text-black text-lg"></i>
					<input
						type="text"
						placeholder="Cari nama atau No. Peserta..."
						class="bg-transparent border-none outline-none font-bold text-xs w-full placeholder:text-gray-400 text-black uppercase"
						bind:value={searchQuery}
					/>
				</div>
				<div class="flex gap-2 w-full sm:w-auto">
					<button
						class="flex-1 px-4 py-2 bg-primary text-white border-2 border-black rounded-lg text-xs font-black uppercase tracking-wider transition-all shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 flex items-center justify-center gap-1.5 h-9 cursor-pointer"
						onclick={() => (isCreateModalOpen = true)}
					>
						<i class="ph-bold ph-plus-circle text-lg"></i> Tambah
					</button>
					<button
						class="w-9 h-9 border-2 border-black rounded-lg flex items-center justify-center bg-white hover:bg-gray-55 text-black transition-all cursor-pointer shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5"
						onclick={() => (isFilterOpen = true)}
					>
						<i class="ph-bold ph-sliders-horizontal text-lg"></i>
					</button>
				</div>
			</div>
		</div>

		<!-- Quick Filter Tabs -->
		<div class="px-2 md:px-0">
			<div class="flex gap-2 overflow-x-auto no-scrollbar pb-3 border-b-2 border-black -mx-4 px-4 md:mx-0 md:px-0">
				{#each tabs as tab}
					<button
						class="whitespace-nowrap px-3.5 py-1.5 rounded-full text-xs font-black uppercase tracking-wider transition-all flex-shrink-0 {activeTab === tab
							? 'bg-primary text-white border-2 border-black shadow-[2px_2px_0px_#000]'
							: 'bg-white text-black hover:bg-gray-50 border-2 border-black shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5'}"
						onclick={() => (activeTab = tab)}
					>
						{tab}
					</button>
				{/each}
			</div>
		</div>
	</header>

	<!-- Grid Content -->
	<div class="px-2 md:px-0 flex-1 mb-20 overflow-y-auto">
		{#if loading}
			<div
				class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4 pb-8"
			>
				{#each Array(8) as _}
					<div
						class="h-64 bg-gray-150 border-4 border-black rounded-2xl animate-pulse"
					></div>
				{/each}
			</div>
		{:else if filteredParticipants.length === 0}
			<div
				class="flex flex-col items-center justify-center py-20 bg-white border-4 border-black rounded-2xl shadow-[6px_6px_0px_#000]"
			>
				<i class="ph-bold ph-users-three text-5xl text-black mb-4"
				></i>
				<p class="text-sm font-black uppercase tracking-wide text-black">
					Tidak ada peserta ditemukan
				</p>
			</div>
		{:else}
			<div
				class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4 pb-8"
			>
				{#each filteredParticipants as p}
					<PParticipantCard
						participant={p}
						onclick={() => openDetail(p)}
					/>
				{/each}
			</div>
		{/if}
	</div>
</div>

<!-- Drawer: Filters -->
<PDrawer
	isOpen={isFilterOpen}
	onClose={() => (isFilterOpen = false)}
	title="Filter Katalog"
>
	<div class="p-6 md:p-12 space-y-8 md:space-y-10 pb-20">
		<!-- Range Umur -->
		<div class="p-form-group">
			<div class="flex justify-between items-center mb-6">
				<label class="p-label !mb-0 font-black text-[0.7rem] uppercase tracking-[0.2em] text-gray-400">Filter Jangkauan Umur</label>
				<span
					class="text-[0.72rem] font-bold bg-slate-900 text-white px-3.5 py-1.5 rounded-xl"
				>
					{minAge} - {maxAge} TAHUN
				</span>
			</div>
			<div class="range-slider-container">
				<div class="range-track"></div>
				<div
					class="range-progress"
					style="left: {((minAge - 18) / (45 - 18)) * 100}%; right: {100 - ((maxAge - 18) / (45 - 18)) * 100}%"
				></div>
				<input
					type="range"
					min="18"
					max="45"
					bind:value={minAge}
					oninput={() => { if (minAge > maxAge) minAge = maxAge; }}
					class="range-input"
				/>
				<input
					type="range"
					min="18"
					max="45"
					bind:value={maxAge}
					oninput={() => { if (maxAge < minAge) maxAge = minAge; }}
					class="range-input"
				/>
			</div>
			<div class="flex justify-between mt-4 text-[0.6rem] font-black text-gray-400 uppercase tracking-widest">
				<span>Mulai 18 THN</span>
				<span>Hingga 45+ THN</span>
			</div>
		</div>

		<!-- Pendidikan -->
		<div class="p-form-group">
			<label class="p-label !mb-3 font-black text-[0.7rem] uppercase tracking-[0.2em] text-gray-500">Pendidikan Terakhir</label>
			<div class="relative">
				<select
					class="p-input !h-14 appearance-none cursor-pointer pr-12 bg-white font-black text-xs uppercase"
				>
					<option value="">Semua Pendidikan</option>
					<option value="SMA">SMA / SMK</option>
					<option value="D3">Diploma (D3)</option>
					<option value="S1">Sarjana (S1)</option>
					<option value="S2">Pascasarjana (S2/S3)</option>
				</select>
				<i
					class="ph-bold ph-caret-down text-black absolute right-5 top-1/2 -translate-y-1/2 pointer-events-none text-xl"
				></i>
			</div>
		</div>

		<!-- Desa, Daerah & Status -->
		<div class="grid grid-cols-1 md:grid-cols-2 gap-4 md:gap-6">
			<div class="p-form-group">
				<label class="p-label !mb-3 font-black text-[0.7rem] uppercase tracking-[0.2em] text-gray-500">Daerah</label>
				<div class="relative">
					<select
						class="p-input !h-14 appearance-none cursor-pointer pr-12 bg-white font-black text-[0.75rem] uppercase"
						bind:value={selectedDaerah}
						onchange={() => selectedDesa = ""}
					>
						<option value="">Semua Daerah</option>
						{#each daerahs as d}
							<option value={d.nama}>{d.nama}</option>
						{/each}
					</select>
					<i
						class="ph-bold ph-caret-down text-black absolute right-4 top-1/2 -translate-y-1/2 pointer-events-none text-lg"
					></i>
				</div>
			</div>
			<div class="p-form-group">
				<label class="p-label !mb-3 font-black text-[0.7rem] uppercase tracking-[0.2em] text-gray-500">Asal Desa</label>
				<div class="relative">
					<select
						class="p-input !h-14 appearance-none cursor-pointer pr-12 bg-white font-black text-[0.75rem] uppercase"
						bind:value={selectedDesa}
						disabled={!selectedDaerah}
					>
						<option value="">
							{!selectedDaerah ? 'Pilih Daerah Dulu' : 'Semua Desa'}
						</option>
						{#each desas.filter(v => v.daerah_id === daerahs.find(d => d.nama === selectedDaerah)?.id) as d}
							<option value={d.nama}>{d.nama}</option>
						{/each}
					</select>
					<i
						class="ph-bold ph-caret-down text-black absolute right-4 top-1/2 -translate-y-1/2 pointer-events-none text-lg"
					></i>
				</div>
			</div>
			<div class="p-form-group">
				<label class="p-label !mb-3 font-black text-[0.7rem] uppercase tracking-[0.2em] text-gray-500">Status</label>
				<div class="relative">
					<select
						class="p-input !h-14 appearance-none cursor-pointer pr-12 bg-white font-black text-[0.75rem] uppercase"
						bind:value={selectedStatus}
					>
						<option value="">Semua Status</option>
						{#each statusList as s}
							<option value={s}>{s}</option>
						{/each}
					</select>
					<i
						class="ph-bold ph-caret-down text-black absolute right-4 top-1/2 -translate-y-1/2 pointer-events-none text-lg"
					></i>
				</div>
			</div>
		</div>

			<!-- Right Column: Personalization -->
			<div class="space-y-10">
		<!-- Suku -->
		<div class="p-form-group">
			<label class="p-label !mb-3 font-black text-[0.7rem] uppercase tracking-[0.2em] text-gray-500">Suku / Etnis</label>
			<div class="relative">
				<select
					class="p-input !h-14 appearance-none cursor-pointer pr-12 bg-white font-black text-[0.75rem] uppercase"
					bind:value={selectedSuku}
				>
					<option value="">Semua Suku</option>
					{#each sukuList as suku}
						<option value={suku}>{suku}</option>
					{/each}
				</select>
				<i
					class="ph-bold ph-caret-down text-black absolute right-5 top-1/2 -translate-y-1/2 pointer-events-none text-xl"
				></i>
			</div>
		</div>

		<!-- Hobi -->
		<div class="p-form-group">
			<label class="p-label !mb-3 font-black text-[0.7rem] uppercase tracking-[0.2em] text-gray-500">Hobi / Minat</label>
			<div class="p-chip-grid">
				{#each hobbies as hobby}
					<button class="p-chip hover:shadow-none hover:bg-gray-100">
						{hobby}
					</button>
				{/each}
			</div>
		</div>

		<div class="pt-8 border-t-4 border-black border-dashed flex flex-col gap-4">
			<PButton variant="primary" fullWidth onclick={() => (isFilterOpen = false)}>
				TERAPKAN FILTER <i class="ph-bold ph-funnel ml-2"></i>
			</PButton>
			<button 
				class="w-full py-2 text-[0.7rem] font-black uppercase text-gray-400 hover:text-red-500 transition-colors flex items-center justify-center gap-2"
				onclick={() => {
					minAge = 18; maxAge = 45; selectedSuku = ""; selectedStatus = ""; activeTab = "Semua"; searchQuery = "";
					selectedDaerah = ""; selectedDesa = "";
				}}
			>
				<i class="ph ph-arrow-counter-clockwise"></i> Reset Semua Filter
			</button>
		</div>
	</div>
</PDrawer>

<!-- Modal: Tambah Peserta -->
<PDrawer
	isOpen={isCreateModalOpen}
	onClose={() => (isCreateModalOpen = false)}
	title="Daftarkan Peserta Baru"
	maxWidth="max-w-7xl"
>
	<div class="p-6 md:p-10 space-y-6 pb-16">
		<div class="grid grid-cols-1 md:grid-cols-2 gap-4">
			<div class="p-form-group col-span-2">
				<label class="p-label uppercase text-xs">Nama Lengkap</label>
				<input
					type="text"
					class="p-input !bg-gray-50 focus:!bg-white"
					bind:value={newGenNama}
				/>
			</div>
			<div class="p-form-group">
				<label class="p-label uppercase text-xs">Email Login</label>
				<input
					type="email"
					class="p-input !bg-gray-50 focus:!bg-white"
					bind:value={newGenEmail}
				/>
			</div>
			<div class="p-form-group">
				<label class="p-label uppercase text-xs">Password</label>
				<input
					type="password"
					class="p-input !bg-gray-50 focus:!bg-white"
					placeholder="Min. 6 Karakter"
					bind:value={newGenPassword}
				/>
			</div>
			<div class="p-form-group">
				<label class="p-label uppercase text-xs">Jenis Kelamin</label>
				<select class="p-input !bg-gray-50" bind:value={newGenGender}>
					<option value="L">LAKI-LAKI</option>
					<option value="P">PEREMPUAN</option>
				</select>
			</div>
			
			<!-- Kontak & Social -->
			<div class="p-form-group">
				<label class="p-label uppercase text-xs">WhatsApp</label>
				<input type="text" class="p-input !bg-gray-50 focus:!bg-white" placeholder="0812..." bind:value={newGenNoTelp} />
			</div>
			<div class="p-form-group">
				<label class="p-label uppercase text-xs">Instagram</label>
				<input type="text" class="p-input !bg-gray-50 focus:!bg-white" placeholder="@username" bind:value={newGenInstagram} />
			</div>

			<div class="p-form-group">
				<label class="p-label uppercase text-xs text-primary font-black">Nomor Peserta (Auto)</label>
				<div class="p-input !bg-primary/10 border-primary/20 font-black text-primary">
					#{newGenNoPeserta}
				</div>
			</div>

			<div class="p-form-group">
				<label class="p-label uppercase text-xs">Asal Daerah</label>
				<select 
					class="p-input !bg-gray-50" 
					bind:value={newGenDaerah}
					onchange={() => newGenDesa = null}
				>
					<option value={null}>Pilih Daerah</option>
					{#each daerahs as d}
						<option value={d.id}>{d.nama}</option>
					{/each}
				</select>
			</div>
			<div class="p-form-group">
				<label class="p-label uppercase text-xs">Asal Desa</label>
				<select 
					class="p-input !bg-gray-50" 
					bind:value={newGenDesa}
					disabled={!newGenDaerah}
				>
					<option value={null}>
						{!newGenDaerah ? 'Pilih Daerah Dulu' : 'Pilih Desa'}
					</option>
					{#each desas.filter((d) => d.daerah_id === newGenDaerah) as d}
						<option value={d.id}>{d.nama}</option>
					{/each}
				</select>
			</div>

			<div class="p-form-group">
				<label class="p-label uppercase text-xs">Tempat Lahir</label>
				<input
					type="text"
					class="p-input !bg-gray-50 focus:!bg-white"
					placeholder="Contoh: Jakarta"
					bind:value={newGenTempatLahir}
				/>
			</div>
			<div class="p-form-group">
				<label class="p-label uppercase text-xs">Tanggal Lahir</label>
				<input
					type="date"
					class="p-input !bg-gray-50 focus:!bg-white"
					bind:value={newGenTanggalLahir}
				/>
			</div>

			<div class="p-form-group col-span-2">
				<label class="p-label uppercase text-xs">Alamat Lengkap</label>
				<textarea
					class="p-input !bg-gray-50 focus:!bg-white min-h-[80px]"
					placeholder="Jl. Merdeka No. 123..."
					bind:value={newGenAlamat}
				></textarea>
			</div>

			<div class="p-form-group col-span-2">
				<div class="grid grid-cols-1 md:grid-cols-3 gap-4">
					<div>
						<label class="p-label uppercase text-xs"
							>Pendidikan</label
						>
						<select
							class="p-input !bg-gray-50 focus:!bg-white"
							bind:value={newGenPendidikan}
						>
							<option value="">Pilih</option>
							<option value="SMP">SMP</option>
							<option value="SMA/SMK">SMA/SMK</option>
							<option value="D3">D3</option>
							<option value="S1">S1</option>
							<option value="S2">S2</option>
							<option value="S3">S3</option>
						</select>
					</div>
					<div>
						<label class="p-label uppercase text-xs">Status Saat Ini</label>
						<select class="p-input !bg-gray-50 focus:!bg-white" bind:value={newGenStatus}>
							<option value="Pekerja">Pekerja</option>
							<option value="Kuliah">Kuliah</option>
							<option value="Mubaligh/Mubalighot">Mubaligh/Mubalighot</option>
							<option value="Pelajar">Pelajar</option>
						</select>
					</div>
					{#if newGenStatus === 'Pekerja'}
						<div class="fade-in">
							<label class="p-label uppercase text-xs">Pekerjaan</label>
							<input
								type="text"
								class="p-input !bg-gray-50 focus:!bg-white"
								placeholder="Contoh: Guru"
								bind:value={newGenPekerjaan}
							/>
						</div>
					{/if}
					<div>
						<label class="p-label uppercase text-xs">Suku</label>
						<select 
                            class="p-input !bg-gray-50 focus:!bg-white" 
                            bind:value={newGenSuku}
                        >
                            <option value="">Pilih Suku</option>
                            {#each sukuList as suku}
                                <option value={suku}>{suku}</option>
                            {/each}
                        </select>
					</div>
				</div>
			</div>
			<div class="p-form-group col-span-2">
				<label class="p-label uppercase text-xs mb-4 block"
					>Hobi & Spesialisasi</label
				>
				<div class="p-chip-grid mb-4">
					{#each defaultHobbies as h}
						<button
							type="button"
							class="p-chip {newGenHobbies.includes(h)
								? 'active !bg-soft-periwinkle !border-soft-periwinkle'
								: ''}"
							onclick={() => toggleItem("hobby", h)}
						>
							{h}
						</button>
					{/each}
					{#each newGenHobbies.filter((h) => !defaultHobbies.includes(h)) as h, i}
						<button
							type="button"
							class="p-chip active !bg-soft-periwinkle !border-soft-periwinkle"
							onclick={() =>
								removeItem("hobby", newGenHobbies.indexOf(h))}
						>
							{h} <i class="ph ph-x ml-1"></i>
						</button>
					{/each}
				</div>
				<div class="flex gap-2">
					<input
						type="text"
						class="p-input !bg-gray-50 focus:!bg-white flex-1 !h-12 !text-[0.8rem]"
						placeholder="Hobi lainnya... (Enter untuk tambah)"
						bind:value={hobbyInput}
						onkeydown={(e) => handleKeydown(e, "hobby")}
					/>
					<button
						type="button"
						class="w-12 h-12 bg-black text-white rounded-xl flex items-center justify-center hover:bg-primary transition-colors"
						onclick={() => addItem("hobby", hobbyInput)}
					>
						<i class="ph ph-plus"></i>
					</button>
				</div>
			</div>

			<div class="p-form-group col-span-2">
				<label class="p-label uppercase text-xs mb-4 block"
					>Makanan/Minuman Favorit</label
				>
				<div class="p-chip-grid mb-4">
					{#each defaultFoods as f}
						<button
							type="button"
							class="p-chip {newGenFoods.includes(f)
								? 'active !bg-plum !border-plum'
								: ''}"
							onclick={() => toggleItem("food", f)}
						>
							{f}
						</button>
					{/each}
					{#each newGenFoods.filter((f) => !defaultFoods.includes(f)) as f, i}
						<button
							type="button"
							class="p-chip active !bg-plum !border-plum"
							onclick={() =>
								removeItem("food", newGenFoods.indexOf(f))}
						>
							{f} <i class="ph ph-x ml-1"></i>
						</button>
					{/each}
				</div>
				<div class="flex gap-2">
					<input
						type="text"
						class="p-input !bg-gray-50 focus:!bg-white flex-1 !h-12 !text-[0.8rem]"
						placeholder="Makanan lainnya... (Enter untuk tambah)"
						bind:value={foodInput}
						onkeydown={(e) => handleKeydown(e, "food")}
					/>
					<button
						type="button"
						class="w-12 h-12 bg-black text-white rounded-xl flex items-center justify-center hover:bg-primary transition-colors"
						onclick={() => addItem("food", foodInput)}
					>
						<i class="ph ph-plus"></i>
					</button>
				</div>
			</div>

			<div class="p-form-group col-span-2">
				<label
					class="p-label uppercase text-xs mb-4 block text-black font-black tracking-widest"
					>Foto Gallery (Draft Mode)</label
				>
				<div class="grid grid-cols-3 gap-3 mb-2">
					<!-- Main Photo Slot -->
					<div
						class="col-span-2 row-span-2 aspect-square relative border-4 border-dashed border-gray-200 rounded-[2rem] overflow-hidden group hover:border-black transition-all"
					>
						{#if newGenPhotos[0]}
							<img
								src={newGenPhotos[0]}
								alt="Main"
								class="w-full h-full object-cover"
							/>
							<button
								onclick={() => removeItem("photo", 0)}
								class="absolute top-4 right-4 w-10 h-10 bg-black text-white rounded-full opacity-0 group-hover:opacity-100 transition-opacity"
							>
								<i class="ph ph-trash"></i>
							</button>
						{:else}
							<label
								class="absolute inset-0 flex flex-col items-center justify-center cursor-pointer"
							>
								<i
									class="ph ph-camera text-4xl text-gray-300 group-hover:text-black"
								></i>
								<span
									class="text-[0.6rem] font-black uppercase tracking-widest mt-2 text-gray-400 group-hover:text-black"
									>FOTO UTAMA</span
								>
								<input
									type="file"
									class="hidden"
									accept="image/*"
									onchange={(e) => handleFileSelected(e, 0)}
									disabled={isUploading}
								/>
							</label>
						{/if}
						{#if isUploading}
							<div
								class="absolute inset-0 bg-white/80 flex items-center justify-center z-10 transition-all"
							>
								<div class="flex flex-col items-center">
									<div
										class="w-8 h-8 border-4 border-primary border-t-transparent rounded-full animate-spin mb-2"
									></div>
									<span
										class="text-[0.6rem] font-bold uppercase tracking-widest"
										>Saving & Uploading...</span
									>
								</div>
							</div>
						{/if}
					</div>

					<!-- Other Slots -->
					{#each Array(5) as _, i}
						{@const idx = i + 1}
						<div
							class="aspect-square relative border-2 border-dashed border-gray-200 rounded-2xl overflow-hidden group hover:border-black transition-all"
						>
							{#if newGenPhotos[idx]}
								<img
									src={newGenPhotos[idx]}
									alt="Sub"
									class="w-full h-full object-cover"
								/>
								<button
									onclick={() => removeItem("photo", idx)}
									class="absolute top-2 right-2 w-6 h-6 bg-black text-white rounded-full opacity-0 group-hover:opacity-100 transition-opacity text-xs"
								>
									<i class="ph ph-x"></i>
								</button>
							{:else}
								<label
									class="absolute inset-0 flex items-center justify-center cursor-pointer"
								>
									<i
										class="ph ph-plus text-gray-300 group-hover:text-black text-xl"
									></i>
									<input
										type="file"
										class="hidden"
										accept="image/*"
										onchange={(e) =>
											handleFileSelected(e, idx)}
										disabled={isUploading}
									/>
								</label>
							{/if}
						</div>
					{/each}
				</div>
				<p
					class="text-[0.6rem] font-bold text-gray-400 uppercase tracking-widest italic"
				>
					* Foto akan diunggah ke cloud saat menekan tombol Simpan.
				</p>
			</div>
		</div>

		<div class="pt-6">
			<PButton variant="primary" fullWidth onclick={handleCreateGenerus}>
				SIMPAN PESERTA BARU <i class="ph-bold ph-check-circle ml-2"></i>
			</PButton>
		</div>
	</div>
</PDrawer>

<!-- Drawer: Profile Detail -->
<PDrawer
	isOpen={!!selectedParticipant}
	onClose={closeDetail}
	title="Detail Peserta"
	maxWidth="max-w-7xl"
>
	{#if selectedParticipant}
		{@const photos = Array.isArray(selectedParticipant.foto) 
			? selectedParticipant.foto 
			: (selectedParticipant.foto ? selectedParticipant.foto.split(",") : [])}
		
		<div class="flex flex-col lg:flex-row pb-32 w-full">
			<!-- Left: Photos (Fixed width on desktop, full on mobile) -->
			<div class="w-full lg:w-[400px] lg:min-h-screen lg:sticky lg:top-0 lg:border-r-4 lg:border-black shrink-0 bg-gray-50 flex flex-col">
				<!-- Hero Section (Portrait/Photo) -->
				<div class="w-full h-[320px] lg:h-[500px] border-b-2 border-black relative flex items-center justify-center overflow-hidden shrink-0">
					{#if photos.length > 0}
						<img src={photos[activePhotoIndex]} alt={selectedParticipant.nama} class="w-full h-full object-cover" />
					{:else}
						<i class="ph ph-user text-6xl text-gray-300"></i>
					{/if}
					
					<!-- Badges -->
					<div class="absolute bottom-6 right-6 flex gap-2">
						<span class="px-3 py-1 bg-dusty-mauve text-white text-[0.65rem] font-black rounded-lg border-2 border-black shadow-[2px_2px_0px_#1E293B] uppercase tracking-widest">
							{selectedParticipant.usia || '??'} THN
						</span>
					</div>
				</div>

				<!-- Thumbnail Row for Multiple Photos -->
				{#if photos.length > 1}
					<div class="px-8 mt-6">
						<div class="flex gap-3 overflow-x-auto pb-4 no-scrollbar">
							{#each photos as photo, i}
								<button 
									onclick={() => (activePhotoIndex = i)}
									class="w-16 h-16 shrink-0 border-2 border-black rounded-xl overflow-hidden transition-all {activePhotoIndex === i ? 'ring-4 ring-primary shadow-none translate-y-1 translate-x-1' : 'shadow-[3px_3px_0px_#1E293B] hover:translate-y-0.5'}"
								>
									<img src={photo} alt="" class="w-full h-full object-cover" />
								</button>
							{/each}
						</div>
					</div>
				{/if}
			</div>

			<!-- Right: Profile Info Content (Fills the rest) -->
			<div class="flex-1 px-8 lg:px-12 pt-8 lg:pt-12 text-left bg-white overflow-y-auto">
				<div class="mb-10 text-center lg:text-left">
					<h3 class="text-4xl lg:text-5xl font-black uppercase tracking-tight leading-tight">{selectedParticipant.nama || 'Nama Belum Diisi'}</h3>
					<p class="text-[0.75rem] lg:text-[0.85rem] font-bold text-gray-500 mt-3 uppercase tracking-widest flex items-center justify-center lg:justify-start gap-2">
						<i class="ph {selectedParticipant.gender === 'L' ? 'ph-gender-male text-soft-periwinkle' : 'ph-gender-female text-plum'} text-2xl"></i>
						Berasal dari {selectedParticipant.daerah || 'Daerah'}
					</p>
				</div>

				<div class="space-y-8">
					<!-- Identitas & Kontak Group -->
					<div class="p-form-group">
						<label class="p-label text-black flex items-center gap-2 mb-3 font-black uppercase text-xs">
							<i class="ph-fill ph-identification-badge text-xl"></i> Identitas & Kontak
						</label>
						<div class="space-y-4">
							<div class="grid grid-cols-2 gap-4">
								<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B] border-2 border-black rounded-xl">
									<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">NO. PESERTA</span>
									<span class="text-[0.8rem] font-black uppercase leading-tight text-primary">
										#{selectedParticipant.nomor_peserta || '---'}
									</span>
								</div>
								<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B] border-2 border-black rounded-xl">
									<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">GENDER</span>
									<span class="text-[0.8rem] font-black uppercase leading-tight {selectedParticipant.gender === 'L' ? 'text-soft-periwinkle' : 'text-plum'}">
										{selectedParticipant.gender === 'L' ? 'Laki-laki' : 'Perempuan'}
									</span>
								</div>
							</div>
							
							<div class="grid grid-cols-2 gap-4">
								<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B] border-2 border-black rounded-xl">
									<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">INSTAGRAM</span>
									<a 
										href="https://instagram.com/{selectedParticipant.instagram?.replace('@', '')}" 
										target="_blank"
										class="text-[0.8rem] font-black uppercase leading-tight text-plum hover:underline"
									>
										{selectedParticipant.instagram || '-'}
									</a>
								</div>
								<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B] border-2 border-black rounded-xl">
									<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">WHATSAPP</span>
									<a 
										href="https://wa.me/{selectedParticipant.no_telp?.replace(/[^0-9]/g, '')}" 
										target="_blank"
										class="text-[0.8rem] font-black uppercase leading-tight text-green-600 hover:underline"
									>
										{selectedParticipant.no_telp || '-'}
									</a>
								</div>
							</div>
						</div>
					</div>

					<!-- Karir Group -->
					<div class="p-form-group">
						<label class="p-label text-black flex items-center gap-2 mb-3 font-black uppercase text-xs">
							<i class="ph-fill ph-graduation-cap text-xl"></i> Karir & Akademik
						</label>
						<div class="grid grid-cols-2 gap-4">
							<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B] border-2 border-black rounded-xl">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">PENDIDIKAN</span>
								<span class="text-[0.8rem] font-black uppercase leading-tight line-clamp-2">{selectedParticipant.pendidikan || '-'}</span>
							</div>
							<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B] border-2 border-black rounded-xl">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">STATUS & JABATAN</span>
								<span class="text-[0.8rem] font-black uppercase leading-tight line-clamp-2">
									{#if selectedParticipant.status === 'Pekerja'}
										{selectedParticipant.pekerjaan || '-'}
									{:else if selectedParticipant.status === 'Mubaligh/Mubalighot'}
										{selectedParticipant.gender === 'L' ? 'Mubaligh' : 'Mubalighot'}
									{:else if selectedParticipant.status === 'Pelajar'}
										Pelajar
									{:else if selectedParticipant.status === 'Kuliah'}
										{selectedParticipant.gender === 'L' ? 'Mahasiswa' : 'Mahasiswi'}
									{:else}
										{selectedParticipant.pekerjaan || '-'}
									{/if}
								</span>
							</div>
						</div>
					</div>

					<!-- Lokasi Group -->
					<div class="p-form-group">
						<label class="p-label text-black flex items-center gap-2 mb-3 font-black uppercase text-xs">
							<i class="ph-fill ph-map-pin text-xl"></i> Lokasi & Domisili
						</label>
						<div class="space-y-4">
							<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B] border-2 border-black rounded-xl">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">DESA & KELOMPOK</span>
								<span class="text-[0.8rem] font-black uppercase leading-tight">{selectedParticipant.desa || '-'}</span>
							</div>
							<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 shadow-[2px_2px_0px_#1E293B] border-2 border-black rounded-xl">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">ALAMAT LENGKAP</span>
								<span class="text-[0.75rem] font-bold leading-normal italic text-gray-500">"{selectedParticipant.alamat || '-'}"</span>
							</div>
						</div>
					</div>

					<!-- Personalisasi Group -->
					<div class="p-form-group">
						<label class="p-label text-black flex items-center gap-2 mb-3 font-black uppercase text-xs">
							<i class="ph-fill ph-palette text-xl"></i> Personalisasi
						</label>
						<div class="space-y-4">
							<div class="p-input bg-white/50 px-4 py-5 min-h-[80px] shadow-[2px_2px_0px_#1E293B] border-2 border-black rounded-xl">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-3 uppercase tracking-widest leading-none">Hobi & Minat</span>
								<div class="p-chip-grid mb-0">
									{#if selectedParticipant.hobi}
										{@const hobbies = Array.isArray(selectedParticipant.hobi) ? selectedParticipant.hobi : (selectedParticipant.hobi?.split(",") || [])}
										{#if hobbies.length > 0}
											{#each hobbies as h}
												<div class="p-chip bg-plum text-white border-black hover:bg-plum shadow-none active:translate-y-0 cursor-default">{h.trim()}</div>
											{/each}
										{:else}
											<span class="text-[0.7rem] font-bold text-gray-300 italic">Belum ada hobi terpilih</span>
										{/if}
									{:else}
										<span class="text-[0.7rem] font-bold text-gray-300 italic">Belum ada hobi terpilih</span>
									{/if}
								</div>
							</div>
							<div class="p-input bg-white/50 px-4 py-5 min-h-[80px] shadow-[2px_2px_0px_#1E293B] border-2 border-black rounded-xl">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-3 uppercase tracking-widest leading-none">Makanan Kesukaan</span>
								<div class="p-chip-grid mb-0">
									{#if selectedParticipant.makanan_minuman_favorit}
										{@const foods = Array.isArray(selectedParticipant.makanan_minuman_favorit) ? selectedParticipant.makanan_minuman_favorit : (selectedParticipant.makanan_minuman_favorit?.split(",") || [])}
										{#if foods.length > 0}
											{#each foods as f}
												<div class="p-chip bg-soft-periwinkle text-white border-black hover:bg-soft-periwinkle shadow-none active:translate-y-0 cursor-default">{f.trim()}</div>
											{/each}
										{:else}
											<span class="text-[0.7rem] font-bold text-gray-300 italic">Belum ada makanan terpilih</span>
										{/if}
									{:else}
										<span class="text-[0.7rem] font-bold text-gray-300 italic">Belum ada makanan terpilih</span>
									{/if}
								</div>
							</div>
						</div>
					</div>

					<!-- Visibility Section -->
					<div class="space-y-2.5">
						<label class="block text-xs font-black uppercase text-black flex items-center gap-2">
							<i class="ph-fill ph-eye{selectedParticipant.is_hidden ? '-slash text-red-500' : ' text-emerald-500'} text-lg"></i> Status Visibilitas
						</label>
						<div class="bg-white border-2 border-black rounded-xl p-5 flex items-center justify-between shadow-[2px_2px_0px_#000]">
							<div class="flex-1 pr-3">
								<p class="text-[0.65rem] font-black uppercase tracking-wider {selectedParticipant.is_hidden ? 'text-red-500' : 'text-emerald-600'}">
									{selectedParticipant.is_hidden ? 'PESERTA DISEMBUNYIKAN' : 'PESERTA AKTIF & PUBLIK'}
								</p>
								<p class="text-[0.55rem] font-bold text-gray-400 uppercase tracking-wider mt-1 leading-normal">
									{selectedParticipant.is_hidden ? 'Tidak akan muncul di katalog publik' : 'Dapat dilihat oleh semua pengguna'}
								</p>
							</div>
							<button 
								onclick={toggleVisibility}
								class="btn px-4 py-1.5 border-2 border-black rounded-lg text-xs font-black uppercase transition-all shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 bg-white cursor-pointer"
							>
								{selectedParticipant.is_hidden ? 'Tampilkan' : 'Sembunyikan'}
							</button>
						</div>
					</div>

					<!-- Admin Actions -->
					<div class="flex gap-2.5 pt-4">
						<button class="flex-1 py-2.5 bg-white border-2 border-black text-black hover:bg-gray-50 active:scale-[0.98] rounded-xl text-xs font-black uppercase tracking-wider transition-all shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 flex items-center justify-center gap-1.5 cursor-pointer" onclick={() => toast.info('Fitur Edit sedang disiapkan')}>
							<i class="ph-bold ph-pencil-simple text-sm"></i> Edit Member
						</button>
						<button class="w-10 h-10 bg-red-100 hover:bg-red-200 active:scale-[0.98] text-black rounded-xl border-2 border-black flex items-center justify-center transition-all shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 cursor-pointer" onclick={() => toast.error('Fitur Hapus sedang disiapkan')}>
							<i class="ph-bold ph-trash-simple text-lg"></i>
						</button>
					</div>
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
		height: 4px;
		background-color: #e2e8f0;
		border: none;
		border-radius: 9999px;
	}

	.range-progress {
		position: absolute;
		height: 4px;
		background-color: #4f46e5;
		border: none;
		z-index: 1;
	}

	.range-input {
		position: absolute;
		width: 100%;
		height: 4px;
		background: none;
		pointer-events: none;
		appearance: none;
		-webkit-appearance: none;
		z-index: 2;
	}

	.range-input::-webkit-slider-thumb {
		height: 18px;
		width: 18px;
		border-radius: 9999px;
		background: white;
		border: 2px solid #4f46e5;
		box-shadow: 0 1px 3px 0 rgba(0, 0, 0, 0.1);
		cursor: pointer;
		pointer-events: auto;
		appearance: none;
		-webkit-appearance: none;
	}

	.range-input::-moz-range-thumb {
		height: 18px;
		width: 18px;
		border-radius: 9999px;
		background: white;
		border: 2px solid #4f46e5;
		box-shadow: 0 1px 3px 0 rgba(0, 0, 0, 0.1);
		cursor: pointer;
		pointer-events: auto;
	}

	/* Chip styling - Onboarding Style */
	.p-chip-grid {
		display: flex;
		flex-wrap: wrap;
		gap: 0.5rem;
	}

	.p-chip {
		padding: 0.15rem 0.8rem;
		border-radius: 9999px;
		font-size: 0.65rem;
		font-weight: 800;
		background-color: #f3f4f6;
		color: #4b5563;
		border: 1px solid #e5e7eb;
		transition: all 0.2s;
		position: relative;
		display: inline-flex;
		align-items: center;
		gap: 0.25rem;
		white-space: nowrap;
		text-transform: uppercase;
		letter-spacing: 0.05em;
	}

	.p-chip.active {
		color: white;
		border-width: 1px;
	}

	.p-chip:hover:not(.active) {
		background-color: #e5e7eb;
	}
</style>
