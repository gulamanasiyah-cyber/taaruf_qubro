<script lang="ts">
	import { supabase } from "$lib/supabase";
	import { onMount } from "svelte";
	import { toast } from "$lib/toast";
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

	let newDaerahNama = $state("");
	let isAddingDaerah = $state(false);
	let newDesaNama = $state<Record<number, string>>({});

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
		const { id, updated_at, ...payload } = settings;
		const { error } = await supabase.from("system_settings").update(payload).eq("id", "main");

		if (error) {
			toast.error("Gagal memperbarui pengaturan: " + (error.details || error.message));
		} else {
			toast.success("Pengaturan berhasil disimpan!");
			await loadData();
		}
		isSaving = false;
	}

	async function addDaerah() {
		if (!newDaerahNama.trim()) return;
		const { data, error } = await supabase.from("daerah").insert([{ nama: newDaerahNama.trim() }]).select();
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
		const { error } = await supabase.from("daerah").update({ nama: editingDaerahNama.trim() }).eq("id", id);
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
		if (!confirm("Hapus daerah ini? Semua desa di dalamnya juga akan terhapus.")) return;
		const { data, error } = await supabase.from("daerah").delete().eq("id", id).select();
		if (error) {
			const detail = error.details || error.message || "";
			const hint = error.hint ? ` (${error.hint})` : "";
			toast.error("Gagal menghapus daerah: " + detail + hint);
		} else {
			daerahs = daerahs.filter(d => d.id !== id);
			desas = desas.filter(v => v.daerah_id !== id);
			toast.success("Daerah berhasil dihapus.");
		}
	}

	async function addDesa(daerahId: number) {
		const nama = newDesaNama[daerahId];
		if (!nama?.trim()) return;
		const { data, error } = await supabase.from("desa").insert([{ nama: nama.trim(), daerah_id: daerahId }]).select();
		if (error) {
			toast.error("Gagal menambah desa: " + error.message);
		} else {
			desas = [...desas, data[0]];
			newDesaNama[daerahId] = "";
			toast.success("Desa berhasil ditambahkan!");
		}
	}

	async function deleteDesa(id: number) {
		if (!confirm("Hapus desa ini?")) return;
		const { data, error } = await supabase.from("desa").delete().eq("id", id).select();
		if (error) {
			const detail = error.details || error.message || "";
			const hint = error.hint ? ` (${error.hint})` : "";
			toast.error("Gagal menghapus desa: " + detail + hint);
		} else {
			desas = desas.filter(v => v.id !== id);
			toast.success("Desa berhasil dihapus.");
		}
	}

	function formatDateTime(iso: string | null) {
		if (!iso) return "";
		return iso.slice(0, 16);
	}

	const featureConfig = [
		{ key: 'registration', label: 'Registrasi Peserta', icon: 'ph-user-plus', bg: '#f5f3ff', desc: 'Buka/tutup pendaftaran peserta baru.' },
		{ key: 'login', label: 'Akses Login', icon: 'ph-sign-in', bg: '#eff6ff', desc: 'Kontrol apakah peserta bisa login ke aplikasi.' },
		{ key: 'rr', label: 'Romantic Room', icon: 'ph-heart', bg: '#fff1f2', desc: 'Aktifkan atau nonaktifkan fitur romantic room.' },
	];
</script>

<div class="space-y-8 pb-24">
	<!-- Header -->
	<header class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
		<div>
			<h2 class="text-2xl font-black tracking-tight text-black uppercase">Pengaturan Sistem</h2>
			<p class="text-[0.7rem] font-bold text-gray-500 uppercase tracking-wider mt-0.5">Konfigurasi Akses &amp; Manajemen Wilayah</p>
		</div>
		<button
			onclick={updateSettings}
			disabled={isSaving}
			class="flex items-center gap-2 px-5 py-2.5 bg-primary text-white border-2 border-black rounded-xl text-sm font-black uppercase tracking-wider transition-all shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 disabled:opacity-50 cursor-pointer disabled:cursor-not-allowed"
		>
			{#if isSaving}
				<i class="ph-bold ph-circle-notch animate-spin text-base"></i> Menyimpan...
			{:else}
				<i class="ph-bold ph-floppy-disk text-base"></i> Simpan Perubahan
			{/if}
		</button>
	</header>

	<!-- Feature Toggles -->
	<div class="grid grid-cols-1 md:grid-cols-3 gap-4">
		{#each featureConfig as feature}
			<div
				class="p-5 bg-white border-4 border-black rounded-2xl shadow-[4px_4px_0px_#1E293B]"
			>
				<div class="flex items-start justify-between mb-4">
					<div class="flex items-center gap-3">
						<div
							class="w-10 h-10 border-2 border-black rounded-xl flex items-center justify-center font-black"
							style="background: {feature.bg}; color: #1E293B;"
						>
							<i class="ph-bold {feature.icon} text-lg"></i>
						</div>
						<div>
							<h3 class="text-sm font-black text-black uppercase tracking-tight">{feature.label}</h3>
							<p class="text-[0.6rem] text-gray-500 font-bold uppercase mt-0.5">{feature.desc}</p>
						</div>
					</div>

					<!-- Modern toggle -->
					<label class="relative inline-flex items-center cursor-pointer flex-shrink-0 ml-2">
						<input type="checkbox" bind:checked={settings[`${feature.key}_enabled`]} class="sr-only peer">
						<div
							class="w-11 h-6 bg-white border-2 border-black rounded-full peer peer-checked:after:translate-x-5 after:content-[''] after:absolute after:top-[2px] after:left-[2px] after:bg-black after:rounded-full after:h-4 after:w-4 after:transition-all transition-colors"
							class:toggle-on={settings[`${feature.key}_enabled`]}
						></div>
					</label>
				</div>

				<div class="pt-4 border-t-2 border-black space-y-1.5">
					<label class="p-label flex items-center gap-1.5">
						<i class="ph-bold ph-calendar text-gray-500"></i> Jadwal Buka Otomatis
					</label>
					<input
						type="datetime-local"
						class="p-input"
						value={formatDateTime(settings[`${feature.key}_open_at`])}
						oninput={(e) => settings[`${feature.key}_open_at`] = e.currentTarget.value ? new Date(e.currentTarget.value).toISOString() : null}
					>
					<p class="text-[0.55rem] font-bold text-gray-400 uppercase tracking-wide">Kosongkan jika ingin dibuka secara manual.</p>
				</div>
			</div>
		{/each}
	</div>

	<!-- Divider -->
	<div class="flex items-center gap-4">
		<div class="flex-1 h-1 bg-black"></div>
		<span class="text-[0.7rem] font-black uppercase tracking-widest text-black">Manajemen Wilayah</span>
		<div class="flex-1 h-1 bg-black"></div>
	</div>

	<!-- Regional Management -->
	<section class="space-y-5">
		<div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
			<div>
				<h3 class="text-base font-black text-black uppercase tracking-tight">Daftar Wilayah (Daerah &amp; Desa)</h3>
				<p class="text-[0.65rem] font-bold text-gray-500 uppercase tracking-wider mt-0.5">Hierarki pembagian wilayah generus</p>
			</div>
			{#if !isAddingDaerah}
				<button
					onclick={() => isAddingDaerah = true}
					class="btn border-2 border-black shadow-[2px_2px_0px_#000] hover:bg-gray-100 text-xs font-black uppercase py-2 px-4"
				>
					<i class="ph-bold ph-plus text-sm"></i> Tambah Daerah
				</button>
			{:else}
				<div class="flex items-center gap-2" in:fly={{ x: 20, duration: 200 }}>
					<input
						type="text"
						bind:value={newDaerahNama}
						placeholder="Nama Daerah..."
						class="p-input !w-56 font-bold"
					>
					<button onclick={addDaerah} class="btn !bg-emerald-500 !text-white border-2 border-black shadow-[2px_2px_0px_#000] text-xs font-black uppercase py-2 px-4">Simpan</button>
					<button onclick={() => isAddingDaerah = false} class="btn border-2 border-black shadow-[2px_2px_0px_#000] text-xs font-black uppercase py-2 px-4">Batal</button>
				</div>
			{/if}
		</div>

		{#if loading}
			<div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4 animate-pulse">
				{#each Array(4) as _}
					<div class="h-48 bg-gray-150 border-4 border-black rounded-2xl shadow-[4px_4px_0px_#000]"></div>
				{/each}
			</div>
		{:else}
			<div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
				{#each daerahs as daerah}
					<div class="bg-white p-5 border-4 border-black rounded-2xl shadow-[4px_4px_0px_#1E293B] hover:-translate-x-0.5 hover:-translate-y-0.5 transition-all">
						<div class="flex items-center justify-between mb-5">
							{#if editingDaerahId === daerah.id}
								<div class="flex items-center gap-2 flex-1 mr-2">
									<input
										type="text"
										bind:value={editingDaerahNama}
										class="p-input !py-1 flex-1 !text-xs font-bold"
										onkeydown={(e) => e.key === 'Enter' && updateDaerah(daerah.id)}
									>
									<button onclick={() => updateDaerah(daerah.id)} class="w-8 h-8 bg-emerald-500 hover:bg-emerald-600 rounded-lg flex items-center justify-center text-white border-2 border-black transition-colors cursor-pointer">
										<i class="ph-bold ph-check text-sm"></i>
									</button>
									<button onclick={() => editingDaerahId = null} class="w-8 h-8 bg-white hover:bg-gray-150 rounded-lg flex items-center justify-center text-black border-2 border-black transition-colors cursor-pointer">
										<i class="ph-bold ph-x text-sm"></i>
									</button>
								</div>
							{:else}
								<h4 class="text-sm font-black text-black uppercase tracking-tight flex items-center gap-2">
									<i class="ph-fill ph-map-pin text-primary text-base"></i>
									{daerah.nama}
									<button onclick={() => startEditing(daerah)} class="text-gray-400 hover:text-black transition-colors ml-0.5 cursor-pointer">
										<i class="ph-bold ph-pencil-simple text-xs"></i>
									</button>
								</h4>
								<button
									onclick={(e) => { e.stopPropagation(); deleteDaerah(daerah.id); }}
									class="w-8 h-8 hover:bg-red-100 border-2 border-transparent hover:border-black rounded-lg flex items-center justify-center text-black transition-all cursor-pointer"
									type="button"
								>
									<i class="ph-bold ph-trash text-sm"></i>
								</button>
							{/if}
						</div>

						<div class="space-y-3">
							<div class="flex flex-wrap gap-2">
								{#each desas.filter(v => v.daerah_id === daerah.id) as desa}
									<div class="flex items-center gap-1.5 px-2.5 py-1 bg-white border-2 border-black rounded-full shadow-[1px_1px_0px_#000] group/chip hover:bg-red-50 transition-colors">
										<span class="text-[0.65rem] font-black text-black uppercase">{desa.nama}</span>
										<button
											onclick={(e) => { e.stopPropagation(); deleteDesa(desa.id); }}
											class="text-gray-400 hover:text-red-500 transition-colors cursor-pointer"
											type="button"
										>
											<i class="ph ph-x text-xs"></i>
										</button>
									</div>
								{/each}
								{#if desas.filter(v => v.daerah_id === daerah.id).length === 0}
									<p class="text-[0.6rem] font-black text-gray-450 uppercase tracking-widest italic py-1">Belum ada desa</p>
								{/if}
							</div>

							<div class="flex items-center gap-2 pt-3 border-t-2 border-black">
								<input
									type="text"
									bind:value={newDesaNama[daerah.id]}
									placeholder="Tambah desa..."
									class="p-input !py-1 !text-xs font-bold"
									onkeydown={(e) => e.key === 'Enter' && addDesa(daerah.id)}
								>
								<button
									onclick={() => addDesa(daerah.id)}
									class="w-9 h-9 bg-primary text-white border-2 border-black rounded-xl flex items-center justify-center hover:bg-accent hover:text-black shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 transition-all cursor-pointer"
								>
									<i class="ph ph-plus text-sm"></i>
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
	.toggle-on {
		background-color: #22c55e;
	}
</style>
