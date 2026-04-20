<script lang="ts">
	import PButton from "$lib/components/P-Button.svelte";
	import { goto } from "$app/navigation";
	import { supabase } from "$lib/supabase";
	import { onMount } from "svelte";
	import { toast } from "$lib/toast";
	import {
		PUBLIC_CLOUDINARY_CLOUD_NAME,
		PUBLIC_CLOUDINARY_UPLOAD_PRESET,
	} from "$env/static/public";

	// static constants
	const hobbiesList = ["Futsal", "Membaca", "Design", "Hiking", "Catur", "Gaming", "Cooking"];
	const foodsList = ["Nasi Goreng", "Sate", "Rendang", "Sushi", "Pizza", "Bakso", "Mie Ayam"];

	// Basic State
	let loading = $state(true);
	let saving = $state(false);
	let daerahs = $state<any[]>([]);
	let desas = $state<any[]>([]);

	// Form State
	let formData = $state<any>({
		nama: "",
		tanggal_lahir: "",
		jenis_kelamin: "",
		daerah_id: null,
		desa_id: null,
		alamat: "",
		pendidikan: "",
		pekerjaan: "",
		suku: "",
		instagram: "",
		no_telp: "",
		status: "",
		hobi: [],
		makanan_minuman_favorit: [],
		foto: []
	});

	const availableDesas = $derived(
		formData.daerah_id
			? desas.filter((v) => v.daerah_id === formData.daerah_id)
			: [],
	);

	// Photo Management State
	let existingPhotos = $state<string[]>([]);
	let newPhotoFiles = $state<(File | null)[]>(Array(6).fill(null));
	let photoPreviews = $state<string[]>(Array(6).fill(""));

	onMount(async () => {
		const [{ data: dData }, { data: vData }] = await Promise.all([
			supabase.from("daerah").select("*"),
			supabase.from("desa").select("*"),
		]);
		daerahs = dData || [];
		desas = vData || [];

		const { data: { session } } = await supabase.auth.getSession();
		if (!session) {
			goto("/login");
			return;
		}

		const { data, error } = await supabase
			.from("generus")
			.select("*")
			.eq("user_id", session.user.id)
			.single();

		if (data) {
			formData = { ...data };
			existingPhotos = data.foto || [];
			// Pre-fill previews with existing photos
			photoPreviews = [...existingPhotos];
			// Ensure it has 6 slots
			while (photoPreviews.length < 6) photoPreviews.push("");
		}
		
		loading = false;
	});

	async function uploadPhotosToCloudinary() {
		const finalPhotos: string[] = [];
		
		for (let i = 0; i < 6; i++) {
			const file = newPhotoFiles[i];
			const existing = existingPhotos[i] || "";

			if (file) {
				// Upload new file
				const fData = new FormData();
				fData.append("file", file);
				fData.append("upload_preset", PUBLIC_CLOUDINARY_UPLOAD_PRESET);

				try {
					const res = await fetch(
						`https://api.cloudinary.com/v1_1/${PUBLIC_CLOUDINARY_CLOUD_NAME}/image/upload`,
						{ method: "POST", body: fData },
					);
					const result = await res.json();
					finalPhotos.push(result.secure_url);
				} catch (err) {
					console.error("Cloudinary Error:", err);
					finalPhotos.push(existing); // Fallback to existing if upload fails
				}
			} else {
				// Keep existing or empty
				if (photoPreviews[i]) {
					finalPhotos.push(photoPreviews[i]);
				}
			}
		}
		return finalPhotos.filter(p => p !== "");
	}

	async function handleSave() {
		if (!formData.nama || !formData.tanggal_lahir) {
			toast.error("Nama dan Tanggal Lahir wajib diisi.");
			return;
		}

		saving = true;
		try {
			const { data: { session } } = await supabase.auth.getSession();
			if (!session) throw new Error("Sesi berakhir.");

			const updatedPhotos = await uploadPhotosToCloudinary();

			const { error } = await supabase
				.from("generus")
				.update({
					nama: formData.nama,
					tanggal_lahir: formData.tanggal_lahir,
					jenis_kelamin: formData.jenis_kelamin,
					daerah_id: formData.daerah_id,
					desa_id: formData.desa_id,
					alamat: formData.alamat,
					pendidikan: formData.pendidikan,
					pekerjaan: formData.pekerjaan,
					status: formData.status,
					suku: formData.suku,
					instagram: formData.instagram,
					no_telp: formData.no_telp,
					hobi: formData.hobi,
					makanan_minuman_favorit: formData.makanan_minuman_favorit,
					foto: updatedPhotos,
					updated_at: new Date().toISOString()
				})
				.eq("user_id", session.user.id);

			if (error) throw error;

			toast.success("Profil berhasil diperbarui!");
			goto("/profile");
		} catch (err: any) {
			toast.error("Gagal menyimpan: " + err.message);
		} finally {
			saving = false;
		}
	}

	function handleFileSelected(e: Event, index: number) {
		const target = e.target as HTMLInputElement;
		const file = target.files?.[0];
		if (!file) return;

		newPhotoFiles[index] = file;
		photoPreviews[index] = URL.createObjectURL(file);
	}

	function removePhoto(index: number) {
		photoPreviews[index] = "";
		newPhotoFiles[index] = null;
		if (existingPhotos[index]) {
			existingPhotos[index] = "";
		}
	}

	const toggleHobby = (hobby: string) => {
		if (formData.hobi.includes(hobby)) {
			formData.hobi = formData.hobi.filter((h: string) => h !== hobby);
		} else {
			formData.hobi = [...formData.hobi, hobby];
		}
	};

	const toggleFood = (food: string) => {
		if (formData.makanan_minuman_favorit.includes(food)) {
			formData.makanan_minuman_favorit = formData.makanan_minuman_favorit.filter((f: string) => f !== food);
		} else {
			formData.makanan_minuman_favorit = [...formData.makanan_minuman_favorit, food];
		}
	};

	const addCustomHobby = () => {
		const custom = prompt("Masukkan hobi Anda:");
		if (custom && custom.trim()) {
			const trimmed = custom.trim();
			if (!formData.hobi.includes(trimmed)) {
				formData.hobi = [...formData.hobi, trimmed];
			}
		}
	};

	const addCustomFood = () => {
		const custom = prompt("Masukkan makanan kesukaan Anda:");
		if (custom && custom.trim()) {
			const trimmed = custom.trim();
			if (!formData.makanan_minuman_favorit.includes(trimmed)) {
				formData.makanan_minuman_favorit = [...formData.makanan_minuman_favorit, trimmed];
			}
		}
	};

	const removeCustomHobby = (hobby: string) => {
		formData.hobi = formData.hobi.filter((h: string) => h !== hobby);
	};

	const removeCustomFood = (food: string) => {
		formData.makanan_minuman_favorit = formData.makanan_minuman_favorit.filter((f: string) => f !== food);
	};
</script>

<div class="edit-profile-page min-h-[100dvh] flex flex-col w-full max-w-[400px] mx-auto bg-ghost-white border-x-2 border-black">
	<!-- Header -->
	<div class="px-8 pt-12 pb-6 flex items-center justify-between sticky top-0 bg-ghost-white/80 backdrop-blur-md z-20 border-b-2 border-black/5">
		<div>
			<h1 class="text-2xl font-black uppercase tracking-tighter italic">Edit Profil</h1>
			<p class="text-[0.65rem] font-bold text-gray-400 uppercase tracking-widest">Perbarui informasi Anda</p>
		</div>
		<button onclick={() => goto('/profile')} class="w-10 h-10 border-2 border-black rounded-xl flex items-center justify-center bg-white shadow-[2px_2px_0px_#1E293B] active:shadow-none active:translate-x-0.5 active:translate-y-0.5 transition-all">
			<i class="ph-bold ph-x"></i>
		</button>
	</div>

	{#if loading}
		<div class="flex-1 flex flex-col items-center justify-center p-12 space-y-4">
			<div class="w-12 h-12 border-4 border-black border-t-primary rounded-full animate-spin"></div>
			<p class="text-[0.6rem] font-black uppercase tracking-widest text-gray-400">Memuat Data...</p>
		</div>
	{:else}
		<div class="flex-1 overflow-y-auto no-scrollbar px-8 pb-32 pt-4">
			<div class="space-y-8">
				<!-- Photos Section -->
				<section>
					<label class="p-label text-black flex items-center gap-2 mb-4">
						<i class="ph-fill ph-camera text-xl"></i> Foto Profil (Maks 6)
					</label>
					<div class="grid grid-cols-3 gap-3">
						{#each Array(6) as _, i}
							<div class="relative group">
								<label
									class="aspect-square bg-gray-50 border-2 border-dashed border-gray-200 rounded-xl flex items-center justify-center text-gray-400 hover:border-black hover:text-black cursor-pointer overflow-hidden transition-all"
								>
									{#if photoPreviews[i]}
										<img src={photoPreviews[i]} alt="Preview {i+1}" class="w-full h-full object-cover" />
									{:else}
										<i class="ph ph-plus text-xl"></i>
									{/if}
									<input type="file" class="hidden" accept="image/*" onchange={(e) => handleFileSelected(e, i)} />
								</label>
								{#if photoPreviews[i]}
									<button 
										onclick={() => removePhoto(i)}
										class="absolute -top-1 -right-1 w-6 h-6 bg-rose-500 border-2 border-black text-white rounded-lg flex items-center justify-center shadow-[2px_2px_0px_#1E293B] active:shadow-none transition-all scale-90 group-hover:scale-100"
									>
										<i class="ph-bold ph-trash text-xs"></i>
									</button>
								{/if}
							</div>
						{/each}
					</div>
				</section>

				<!-- Basic Info -->
				<section class="space-y-5">
					<label class="p-label text-black flex items-center gap-2 mb-2">
						<i class="ph-fill ph-identification-card text-xl"></i> Informasi Dasar
					</label>
					
					<div class="p-form-group">
						<label class="p-label-sm" for="nama">Nama Lengkap</label>
						<input type="text" id="nama" class="p-input" bind:value={formData.nama} />
					</div>

					<div class="p-form-group">
						<label class="p-label-sm" for="tgl">Tanggal Lahir</label>
						<input type="date" id="tgl" class="p-input" bind:value={formData.tanggal_lahir} />
					</div>

					<div class="p-form-group">
						<label class="p-label-sm">Jenis Kelamin</label>
						<div class="flex gap-3 opacity-60">
							<button
								type="button"
								class="btn flex-1 justify-center gap-2 {formData.jenis_kelamin === 'L' ? 'bg-soft-periwinkle text-white border-black shadow-none translate-x-0.5 translate-y-0.5' : 'bg-white border-black shadow-[2px_2px_0px_#1E293B]'} cursor-not-allowed"
								disabled
							>
								<i class="ph ph-gender-male"></i> Laki-laki
							</button>
							<button
								type="button"
								class="btn flex-1 justify-center gap-2 {formData.jenis_kelamin === 'P' ? 'bg-plum text-white border-black shadow-none translate-x-0.5 translate-y-0.5' : 'bg-white border-black shadow-[2px_2px_0px_#1E293B]'} cursor-not-allowed"
								disabled
							>
								<i class="ph ph-gender-female"></i> Perempuan
							</button>
						</div>
						<p class="text-[0.6rem] font-bold text-gray-400 mt-2 italic">* Jenis kelamin tidak dapat diubah setelah pendaftaran.</p>
					</div>
				</section>

				<!-- Contact Info -->
				<section class="space-y-5">
					<label class="p-label text-black flex items-center gap-2 mb-2">
						<i class="ph-fill ph-chat-circle text-xl"></i> Kontak & Sosial
					</label>
					
					<div class="p-form-group">
						<label class="p-label-sm">Username Instagram</label>
						<input type="text" class="p-input" placeholder="@username" bind:value={formData.instagram} />
					</div>

					<div class="p-form-group">
						<label class="p-label-sm">Nomor WhatsApp</label>
						<input type="text" class="p-input" placeholder="08xxxxxxxxx" bind:value={formData.no_telp} />
					</div>
				</section>

				<!-- Education & Work -->
				<section class="space-y-5">
					<label class="p-label text-black flex items-center gap-2 mb-2">
						<i class="ph-fill ph-graduation-cap text-xl"></i> Karir & Akademik
					</label>

					<div class="p-form-group">
						<label class="p-label-sm">Pendidikan Terakhir</label>
						<div class="relative">
							<select class="p-input appearance-none bg-white" bind:value={formData.pendidikan}>
								<option value="SMA/SMK">SMA/SMK</option>
								<option value="D3">Diploma (D3)</option>
								<option value="S1">Sarjana (S1)</option>
								<option value="S2">Magister (S2)</option>
								<option value="S3">Doktor (S3)</option>
							</select>
							<i class="ph ph-caret-down absolute right-4 top-1/2 -translate-y-1/2 pointer-events-none"></i>
						</div>
					</div>

					<div class="p-form-group">
						<label class="p-label-sm">Status Saat Ini</label>
						<div class="relative">
							<select class="p-input appearance-none bg-white" bind:value={formData.status}>
								<option value="Pekerja">Pekerja</option>
								<option value="Kuliah">Kuliah</option>
								<option value="Mubaligh/Mubalighot">Mubaligh/Mubalighot</option>
								<option value="Pelajar">Pelajar</option>
							</select>
							<i class="ph ph-caret-down absolute right-4 top-1/2 -translate-y-1/2 pointer-events-none"></i>
						</div>
					</div>

					{#if formData.status === 'Pekerja'}
						<div class="p-form-group transition-all">
							<label class="p-label-sm">Pekerjaan / Instansi</label>
							<input type="text" class="p-input" bind:value={formData.pekerjaan} />
						</div>
					{/if}
				</section>

				<!-- Location -->
				<section class="space-y-5">
					<label class="p-label text-black flex items-center gap-2 mb-2">
						<i class="ph-fill ph-map-pin text-xl"></i> Domisili & Asal
					</label>

					<div class="grid grid-cols-2 gap-4">
						<div class="p-form-group">
							<label class="p-label-sm">Asal Daerah</label>
							<select 
								class="p-input appearance-none bg-white font-bold" 
								bind:value={formData.daerah_id}
								onchange={() => formData.desa_id = null}
							>
								<option value={null} disabled>Pilih Daerah</option>
								{#each daerahs as d}
									<option value={d.id}>{d.nama}</option>
								{/each}
							</select>
						</div>
						<div class="p-form-group">
							<label class="p-label-sm">Asal Desa</label>
							<select 
								class="p-input appearance-none bg-white font-bold" 
								bind:value={formData.desa_id}
								disabled={!formData.daerah_id}
							>
								<option value={null} disabled>
									{!formData.daerah_id ? 'Pilih Daerah Dulu' : 'Pilih Desa'}
								</option>
								{#each availableDesas as d}
									<option value={d.id}>{d.nama}</option>
								{/each}
							</select>
						</div>
					</div>

					<div class="p-form-group">
						<label class="p-label-sm">Alamat Lengkap</label>
						<textarea class="p-input h-24 resize-none" bind:value={formData.alamat}></textarea>
					</div>
				</section>

				<!-- Personalization -->
				<section class="space-y-5">
					<label class="p-label text-black flex items-center gap-2 mb-2">
						<i class="ph-fill ph-palette text-xl"></i> Personalisasi
					</label>

					<div class="p-form-group">
						<label class="p-label-sm">Hobi & Minat</label>
						<div class="p-chip-grid mb-2">
							{#each hobbiesList as hobby}
								<button
									class="p-chip {formData.hobi.includes(hobby) ? 'active' : ''}"
									onclick={() => toggleHobby(hobby)}
								>
									{hobby}
								</button>
							{/each}
							{#each formData.hobi.filter((h: string) => !hobbiesList.includes(h)) as customHobby}
								<button
									class="p-chip active group relative"
									onclick={() => removeCustomHobby(customHobby)}
								>
									{customHobby}
									<span class="ml-1 opacity-60 group-hover:opacity-100">×</span>
								</button>
							{/each}
						</div>
						<button 
							class="text-[0.65rem] font-black uppercase text-gray-400 hover:text-black flex items-center gap-1 transition-colors"
							onclick={addCustomHobby}
						>
							<i class="ph ph-plus-circle"></i> Tambah Hobi Lainnya
						</button>
					</div>

					<div class="p-form-group">
						<label class="p-label-sm">Makanan Kesukaan</label>
						<div class="p-chip-grid mb-2">
							{#each foodsList as food}
								<button
									class="p-chip {formData.makanan_minuman_favorit.includes(food) ? 'active' : ''}"
									onclick={() => toggleFood(food)}
								>
									{food}
								</button>
							{/each}
							{#each formData.makanan_minuman_favorit.filter((f: string) => !foodsList.includes(f)) as customFood}
								<button
									class="p-chip active group relative"
									onclick={() => removeCustomFood(customFood)}
								>
									{customFood}
									<span class="ml-1 opacity-60 group-hover:opacity-100">×</span>
								</button>
							{/each}
						</div>
						<button 
							class="text-[0.65rem] font-black uppercase text-gray-400 hover:text-black flex items-center gap-1 transition-colors"
							onclick={addCustomFood}
						>
							<i class="ph ph-plus-circle"></i> Tambah Makanan Lainnya
						</button>
					</div>
				</section>
			</div>
		</div>

		<!-- Action Footer -->
		<div class="fixed-footer">
			<PButton variant="primary" fullWidth onclick={handleSave} disabled={saving}>
				{#if saving}
					<div class="flex items-center gap-2">
						<div class="w-4 h-4 border-2 border-white border-t-transparent rounded-full animate-spin"></div>
						Menyimpan...
					</div>
				{:else}
					SIMPAN PERUBAHAN <i class="ph-bold ph-floppy-disk ml-2"></i>
				{/if}
			</PButton>
		</div>
	{/if}
</div>

<style>
	.no-scrollbar::-webkit-scrollbar { display: none; }
	.no-scrollbar { -ms-overflow-style: none; scrollbar-width: none; }
	
	.p-label-sm {
		display: block;
		font-size: 0.65rem;
		font-weight: 800;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		color: #94A3B8;
		margin-bottom: 0.5rem;
	}

	.p-chip-grid {
		display: flex;
		flex-wrap: wrap;
		gap: 0.5rem;
	}

	.p-chip {
		padding: 0.25rem 0.75rem;
		border-radius: 9999px;
		font-size: 0.7rem;
		font-weight: 700;
		background-color: #F8FAFC;
		border: 2px solid #E2E8F0;
		color: #64748B;
		transition: all 0.2s;
	}

	.p-chip.active {
		background-color: var(--color-primary);
		color: white;
		border-color: black;
		box-shadow: 2px 2px 0px #000;
	}

	.p-label-sm { color: #64748B; }

	.fixed-footer {
		position: fixed;
		bottom: 0;
		left: 50%;
		transform: translateX(-50%);
		width: 100%;
		max-width: 400px;
		padding: 1.5rem 2rem;
		background-color: white;
		border-top: 2px solid black;
		z-index: 30;
	}
</style>
