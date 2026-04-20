<script lang="ts">
	import { supabase } from "$lib/supabase";
	import { onMount } from "svelte";
	import { toast } from "$lib/toast";
	import PButton from "$lib/components/P-Button.svelte";
    import { fade, fly } from "svelte/transition";

	let settings = $state<any>({
		registration_enabled: true,
		login_enabled: true,
		rr_enabled: true,
		registration_open_at: null,
		login_open_at: null,
		rr_open_at: null
	});

	let daerahs = $state<any[]>([]);
	let desas = $state<any[]>([]);
	let loading = $state(true);
	let isSaving = $state(false);

    // Form states
    let newDaerahNama = $state("");
    let isAddingDaerah = $state(false);
    let newDesaNama = $state<Record<number, string>>({});
	
	// Edit states
	let editingDaerahId = $state<number | null>(null);
	let editingDaerahNama = $state("");

	onMount(async () => {
		await loadData();
	});

	async function loadData() {
		loading = true;
		const [sRes, dRes, vRes] = await Promise.all([
			supabase.from("system_settings").select("*").single(),
			supabase.from("daerah").select("*").order("nama"),
			supabase.from("desa").select("*").order("nama")
		]);

		if (sRes.data) settings = sRes.data;
		daerahs = dRes.data || [];
		desas = vRes.data || [];
		loading = false;
	}

	async function updateSettings() {
		isSaving = true;

		// Sanitize payload: Exclude 'id' and 'updated_at' to prevent conflicts
		const { id, updated_at, ...payload } = settings;

		const { error } = await supabase
			.from("system_settings")
			.update(payload)
			.eq("id", "main");

		if (error) {
			console.error("Save Settings Error:", error);
			toast.error("Gagal memperbarui pengaturan: " + (error.details || error.message));
		} else {
			toast.success("Pengaturan berhasil disimpan!");
			// Refresh local state to confirm what's in DB
			await loadData();
		}
		isSaving = false;
	}

	async function addDaerah() {
		if (!newDaerahNama.trim()) return;
		const { data, error } = await supabase
			.from("daerah")
			.insert([{ nama: newDaerahNama.trim() }])
			.select();

		if (error) {
			toast.error("Gagal menambah daerah: " + error.message);
		} else {
			daerahs = [...daerahs, data[0]];
			newDaerahNama = "";
			isAddingDaerah = false;
			toast.success("Daerah berhasil ditambahkan!");
		}
	}

	async function updateDaerah(id: number) {
		if (!editingDaerahNama.trim()) return;
		
		const { error } = await supabase
			.from("daerah")
			.update({ nama: editingDaerahNama.trim() })
			.eq("id", id);
		
		if (error) {
			toast.error("Gagal memperbarui nama daerah: " + error.message);
		} else {
			daerahs = daerahs.map(d => d.id === id ? { ...d, nama: editingDaerahNama.trim() } : d);
			editingDaerahId = null;
			toast.success("Nama daerah berhasil diperbarui!");
		}
	}

	function startEditing(daerah: any) {
		editingDaerahId = daerah.id;
		editingDaerahNama = daerah.nama;
	}

	async function deleteDaerah(id: number) {
		console.log("DEBUG: deleteDaerah dipanggil untuk ID:", id);
		if (!confirm("Hapus daerah ini? Semua desa di dalamnya juga akan terhapus.")) return;
		const { data, error } = await supabase
			.from("daerah")
			.delete()
			.eq("id", id)
			.select();

		if (error) {
			console.error("Delete Daerah Error:", error);
			const detail = error.details || error.message || "";
			const hint = error.hint ? ` (${error.hint})` : "";
			toast.error("Gagal menghapus daerah: " + detail + hint);
		} else {
			console.log("Deleted daerah:", data);
			daerahs = daerahs.filter(d => d.id !== id);
			desas = desas.filter(v => v.daerah_id !== id);
			toast.success("Daerah berhasil dihapus.");
		}
	}

	async function addDesa(daerahId: number) {
		const nama = newDesaNama[daerahId];
		if (!nama?.trim()) return;

		const { data, error } = await supabase
			.from("desa")
			.insert([{ nama: nama.trim(), daerah_id: daerahId }])
			.select();

		if (error) {
			toast.error("Gagal menambah desa: " + error.message);
		} else {
			desas = [...desas, data[0]];
			newDesaNama[daerahId] = "";
			toast.success("Desa berhasil ditambahkan!");
		}
	}

	async function deleteDesa(id: number) {
		console.log("DEBUG: deleteDesa dipanggil untuk ID:", id);
		if (!confirm("Hapus desa ini?")) return;
		const { data, error } = await supabase
			.from("desa")
			.delete()
			.eq("id", id)
			.select();

		if (error) {
			console.error("Delete Desa Error:", error);
			const detail = error.details || error.message || "";
			const hint = error.hint ? ` (${error.hint})` : "";
			toast.error("Gagal menghapus desa: " + detail + hint);
		} else {
			console.log("Deleted desa:", data);
			desas = desas.filter(v => v.id !== id);
			toast.success("Desa berhasil dihapus.");
		}
	}

    function formatDateTime(iso: string | null) {
        if (!iso) return "";
        return iso.slice(0, 16); // Format to YYYY-MM-DDTHH:mm for datetime-local
    }
</script>

<div class="space-y-12 pb-24">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-6 px-4 md:px-0">
		<div class="text-center lg:text-left">
			<h1 class="text-3xl md:text-4xl font-black uppercase tracking-tighter text-black">Pengaturan <span class="text-dusty-grape">Sistem</span></h1>
			<p class="text-[0.75rem] md:text-[0.8rem] font-bold text-gray-400 uppercase tracking-widest mt-2 px-1">Konfigurasi Akses & Manajemen Wilayah</p>
		</div>
		<PButton variant="primary" onclick={updateSettings} disabled={isSaving} fullWidth={true} class="lg:w-auto">
			{#if isSaving}
				MENYIMPAN... <i class="ph-bold ph-circle-notch animate-spin text-xl ml-2"></i>
			{:else}
				SIMPAN SEMUA PERUBAHAN <i class="ph-bold ph-floppy-disk text-xl ml-2"></i>
			{/if}
		</PButton>
	</header>

	<div class="grid grid-cols-1 lg:grid-cols-3 gap-8 px-4 md:px-0">
		<!-- System Controls -->
		{#each [
			{ key: 'registration', label: 'Registrasi Peserta', icon: 'ph-user-plus', color: 'bg-soft-periwinkle' },
			{ key: 'login', label: 'Akses Login', icon: 'ph-sign-in', color: 'bg-dusty-grape' },
			{ key: 'rr', label: 'Romantic Room', icon: 'ph-heart', color: 'bg-primary' }
		] as feature}
			<div class="p-card-mobile md:p-card bg-white flex flex-col gap-6 group hover:-translate-y-1 transition-transform">
				<div class="flex items-center justify-between">
					<div class="flex items-center gap-4">
						<div class="w-10 h-10 md:w-12 md:h-12 {feature.color} text-white rounded-xl flex items-center justify-center border-2 border-black shadow-[3px_3px_0px_#000]">
							<i class="ph-bold {feature.icon} text-xl md:text-2xl"></i>
						</div>
						<h3 class="font-black uppercase text-xs md:text-sm tracking-tight">{feature.label}</h3>
					</div>
					<label class="relative inline-flex items-center cursor-pointer">
						<input type="checkbox" bind:checked={settings[`${feature.key}_enabled`]} class="sr-only peer">
						<div class="w-12 h-7 md:w-14 md:h-8 bg-gray-200 peer-focus:outline-none rounded-full peer peer-checked:after:translate-x-full peer-checked:after:border-black after:content-[''] after:absolute after:top-[4px] after:left-[4px] after:bg-white after:border-2 after:border-black after:rounded-full after:h-5 after:w-5 md:after:h-6 md:after:w-6 after:transition-all peer-checked:bg-green-400 border-2 border-black"></div>
					</label>
				</div>

				<div class="space-y-3 pt-6 border-t-2 border-black border-dashed">
					<label class="text-[0.6rem] md:text-[0.65rem] font-black uppercase text-gray-400 tracking-widest flex items-center gap-2">
                        <i class="ph-bold ph-calendar"></i> Jadwal Buka Otomatis
                    </label>
					<input
						type="datetime-local"
						class="p-input !h-12 !text-[0.75rem] md:!text-[0.8rem] !bg-gray-50 focus:!bg-white"
						value={formatDateTime(settings[`${feature.key}_open_at`])}
                        oninput={(e) => settings[`${feature.key}_open_at`] = e.currentTarget.value ? new Date(e.currentTarget.value).toISOString() : null}
					>
					<p class="text-[0.55rem] md:text-[0.6rem] font-bold text-gray-400 italic">Kosongkan jika ingin dibuka secara manual.</p>
				</div>
			</div>
		{/each}
	</div>

	<hr class="border-4 border-black"/>

	<!-- Regional Management -->
	<section class="space-y-8 px-4 md:px-0">
		<div class="flex flex-col md:flex-row md:items-center justify-between gap-4">
			<div class="text-center md:text-left">
				<h2 class="text-xl md:text-2xl font-black uppercase tracking-tight">Daftar Wilayah (Daerah & Desa)</h2>
				<p class="text-[0.6rem] md:text-xs font-bold text-gray-400 uppercase tracking-widest mt-1">Hierarki pembagian wilayah generus</p>
			</div>

			{#if !isAddingDaerah}
				<button
					onclick={() => isAddingDaerah = true}
					class="w-full md:w-auto px-6 py-3 bg-black text-white rounded-xl border-4 border-black font-black uppercase text-[0.7rem] tracking-widest hover:bg-gray-800 transition-all flex items-center justify-center gap-2"
				>
					<i class="ph-bold ph-plus"></i> Tambah Daerah
				</button>
			{:else}
				<div class="flex flex-col sm:flex-row gap-2 w-full md:w-auto" in:fly={{ x: 20 }}>
					<input
						type="text"
						bind:value={newDaerahNama}
						placeholder="Nama Daerah..."
						class="p-input !h-12 w-full md:w-64 !text-xs !rounded-xl"
					>
					<div class="flex gap-2">
						<button onclick={addDaerah} class="flex-1 md:px-4 py-2 md:py-0 bg-green-400 border-4 border-black rounded-xl font-black text-xs uppercase shadow-[3px_3px_0px_#000] active:shadow-none active:translate-y-0.5">Simpan</button>
						<button onclick={() => isAddingDaerah = false} class="flex-1 md:px-4 py-2 md:py-0 bg-white border-4 border-black rounded-xl font-black text-xs uppercase">Batal</button>
					</div>
				</div>
			{/if}
		</div>

		{#if loading}
			<div class="grid grid-cols-1 md:grid-cols-2 gap-8 animate-pulse">
				{#each Array(4) as _}
					<div class="h-48 bg-gray-100 rounded-3xl border-4 border-black"></div>
				{/each}
			</div>
		{:else}
			<div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8">
				{#each daerahs as daerah}
					<div class="p-card bg-white border-4 border-black relative group overflow-hidden">
						<div class="flex items-center justify-between mb-8">
							{#if editingDaerahId === daerah.id}
								<div class="flex items-center gap-2 flex-1 mr-4">
									<input 
										type="text" 
										bind:value={editingDaerahNama}
										class="flex-1 h-10 px-3 bg-white border-2 border-black rounded-lg font-black text-xs uppercase outline-none focus:ring-2 focus:ring-dusty-grape"
										onkeydown={(e) => e.key === 'Enter' && updateDaerah(daerah.id)}
									>
									<button 
										onclick={() => updateDaerah(daerah.id)}
										class="p-2 bg-green-400 border-2 border-black rounded-lg hover:bg-green-500 transition-colors"
										title="Simpan"
									>
										<i class="ph-bold ph-check text-white"></i>
									</button>
									<button 
										onclick={() => editingDaerahId = null}
										class="p-2 bg-white border-2 border-black rounded-lg hover:bg-gray-100 transition-colors"
										title="Batal"
									>
										<i class="ph-bold ph-x text-black"></i>
									</button>
								</div>
							{:else}
								<h3 class="text-lg font-black uppercase tracking-tight flex items-center gap-2">
									<i class="ph-fill ph-map-pin text-dusty-grape text-xl"></i> {daerah.nama}
									<button 
										onclick={() => startEditing(daerah)}
										class="text-gray-300 hover:text-black transition-colors ml-1"
										title="Ubah Nama"
									>
										<i class="ph-bold ph-pencil-simple text-sm"></i>
									</button>
								</h3>
								<button
									onclick={(e) => { e.stopPropagation(); deleteDaerah(daerah.id); }}
									class="relative z-10 text-gray-400 hover:text-red-500 hover:bg-red-50 transition-all p-2 rounded-lg"
									title="Hapus Daerah"
									type="button"
								>
									<i class="ph-bold ph-trash text-xl"></i>
								</button>
							{/if}
						</div>

						<div class="space-y-4">
							<div class="flex flex-wrap gap-2">
								{#each desas.filter(v => v.daerah_id === daerah.id) as desa}
									<div class="p-chip !bg-gray-50 !text-black !border-black min-h-[40px] flex items-center justify-between px-4 group/chip hover:bg-red-50 transition-colors">
										<span>{desa.nama}</span>
										<button
											onclick={(e) => { e.stopPropagation(); deleteDesa(desa.id); }}
											class="relative z-10 ml-3 text-gray-400 hover:text-red-500 hover:bg-red-100 transition-all p-1.5 rounded-md"
											title="Hapus Desa"
											type="button"
										>
											<i class="ph ph-x-circle text-lg"></i>
										</button>
									</div>
								{/each}
                                {#if desas.filter(v => v.daerah_id === daerah.id).length === 0}
                                    <p class="text-[0.65rem] font-bold text-gray-300 uppercase tracking-widest italic pt-2">Belum ada desa terdaftar</p>
                                {/if}
							</div>

							<div class="flex items-center gap-2 mt-6 pt-6 border-t-2 border-black border-dotted">
								<input
									type="text"
									bind:value={newDesaNama[daerah.id]}
									placeholder="Tambah Desa..."
									class="flex-1 h-10 px-4 bg-gray-50 border-2 border-black rounded-lg font-black text-xs uppercase outline-none focus:bg-white"
                                    onkeydown={(e) => e.key === 'Enter' && addDesa(daerah.id)}
								>
								<button
									onclick={() => addDesa(daerah.id)}
									class="w-10 h-10 bg-black text-white rounded-lg flex items-center justify-center hover:bg-dusty-grape transition-colors"
								>
									<i class="ph ph-plus font-bold"></i>
								</button>
							</div>
						</div>
					</div>
				{/each}
			</div>
		{/if}
	</section>
</div>

<style>
    .p-card {
        padding: 2rem;
        border-radius: 1.5rem;
        border: 4px solid black;
        box-shadow: 8px 8px 0px #000;
        transition: all 0.2s;
    }
	.p-card-mobile {
		padding: 1.25rem;
		border-radius: 1.25rem;
		border: 4px solid black;
		box-shadow: 6px 6px 0px #000;
	}
    .p-card:hover {
        box-shadow: 12px 12px 0px #000;
        transform: translateY(-2px);
    }
    .p-input {
        background: white;
        border: 3px solid black;
        border-radius: 0.75rem;
        padding: 0 1rem;
        font-weight: 800;
        text-transform: uppercase;
        transition: all 0.2s;
        box-shadow: 3px 3px 0px #000;
    }
    .p-input:focus {
        box-shadow: 5px 5px 0px #000;
        transform: translate(-1px, -1px);
    }
    .p-chip {
        padding: 0.25rem 0.75rem;
        border-radius: 0.75rem;
        border: 2px solid black;
        font-size: 0.65rem;
        font-weight: 900;
        text-transform: uppercase;
        letter-spacing: 0.05em;
    }
    .no-scrollbar::-webkit-scrollbar {
		display: none;
	}
	.no-scrollbar {
		-ms-overflow-style: none;
		scrollbar-width: none;
	}
    input[type="datetime-local"] {
        cursor: pointer;
    }
    .grainy-bg {
        background-color: #ffffff;
        background-image: url("data:image/svg+xml,%3Csvg viewBox='0 0 200 200' xmlns='http://www.w3.org/2000/svg'%3E%3Cfilter id='noiseFilter'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.65' numOctaves='3' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23noiseFilter)'/%3E%3C/svg%3E");
        background-size: 200px;
        opacity: 0.05;
        position: fixed;
        inset: 0;
        pointer-events: none;
        z-index: 0;
    }
</style>
