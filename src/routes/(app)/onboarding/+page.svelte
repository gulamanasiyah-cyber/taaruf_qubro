<script lang="ts">
	import PButton from "$lib/components/P-Button.svelte";
	import { onboarding } from "$lib/features/auth/onboarding_store.svelte";
	import { goto } from "$app/navigation";
	import { supabase } from "$lib/supabase";
	import { onMount, tick } from "svelte";
	import { toast } from "$lib/toast";
	import {
		PUBLIC_CLOUDINARY_CLOUD_NAME,
		PUBLIC_CLOUDINARY_UPLOAD_PRESET,
	} from "$env/static/public";

	// static constants
	const hobbies = ["Futsal", "Membaca", "Design", "Hiking", "Catur", "Gaming", "Cooking"];
	const favoriteFoods = ["Nasi Goreng", "Sate", "Rendang", "Sushi", "Pizza", "Bakso", "Mie Ayam"];

	let loading = $state(false);
	let daerahs = $state<any[]>([]);
	let desas = $state<any[]>([]);

	const availableDesas = $derived(
		onboarding.data.asalDaerah
			? desas.filter(
					(v) =>
						v.daerah_id ===
						daerahs.find((d) => d.nama === onboarding.data.asalDaerah)
							?.id,
				)
			: [],
	);

	// Temp states for files
	let photoFiles = $state<(File | null)[]>(Array(6).fill(null));
	let photoPreviews = $state<string[]>(Array(6).fill(""));

	onMount(async () => {
		// 1. Check System Settings (Registration Gate)
		const { data: systemSettings } = await supabase.from("system_settings").select("*").single();
		if (systemSettings) {
			const isPastOpening = systemSettings.registration_open_at && new Date() >= new Date(systemSettings.registration_open_at);
			const isRegistrationOpen = systemSettings.registration_enabled || isPastOpening;
			
			if (!isRegistrationOpen) {
				toast.error("Registrasi peserta saat ini sedang ditutup.");
				goto("/");
				return;
			}
		}

		const [{ data: dData }, { data: vData }] = await Promise.all([
			supabase.from("daerah").select("*"),
			supabase.from("desa").select("*"),
		]);
		daerahs = dData || [];
		desas = vData || [];

		// Check if session exists
		const { data: sess } = await supabase.auth.getSession();
		if (!sess.session) {
			goto("/login");
		} else {
			// Pre-fill data from metadata
			if (!onboarding.data.nama) {
				onboarding.updateData({ nama: sess.session.user.user_metadata.full_name });
			}
			
			// Sync is_panitia from metadata (essential for OAuth flow)
			if (sess.session.user.user_metadata.is_panitia) {
				onboarding.updateData({ isPanitia: true });
			}
		}
	});

	async function uploadPhotosToCloudinary() {
		const uploadedUrls: string[] = [];
		const validFiles = photoFiles.map((f, i) => ({ file: f, index: i })).filter(x => x.file !== null);
		
		if (validFiles.length < 1) {
			toast.error("Mohon upload minimal 1 foto.");
			return null;
		}

		for (const item of photoFiles) {
			if (!item) {
				uploadedUrls.push("");
				continue;
			}
			const formData = new FormData();
			formData.append("file", item);
			formData.append("upload_preset", PUBLIC_CLOUDINARY_UPLOAD_PRESET);

			try {
				const res = await fetch(
					`https://api.cloudinary.com/v1_1/${PUBLIC_CLOUDINARY_CLOUD_NAME}/image/upload`,
					{ method: "POST", body: formData },
				);
				const result = await res.json();
				uploadedUrls.push(result.secure_url);
			} catch (err) {
				console.error("Cloudinary Error:", err);
				uploadedUrls.push("");
			}
		}
		return uploadedUrls;
	}

	function generateRandomLetters() {
		const letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
		let result = "";
		for (let i = 0; i < 3; i++) {
			result += letters.charAt(Math.floor(Math.random() * letters.length));
		}
		return result;
	}

	async function generatePdktIds(targetGender: "L" | "P") {
		// 1. Generate Nomor Peserta (Sequential by Gender)
		let nextNum = 1;
		if (targetGender === "L") {
			const { data } = await supabase
				.from("generus")
				.select("nomor_peserta")
				.eq("jenis_kelamin", "L")
				.lt("nomor_peserta", 200)
				.order("nomor_peserta", { ascending: false })
				.limit(1);
			if (data && data.length > 0) nextNum = parseInt(data[0].nomor_peserta) + 1;
		} else {
			nextNum = 200;
			const { data } = await supabase
				.from("generus")
				.select("nomor_peserta")
				.eq("jenis_kelamin", "P")
				.gte("nomor_peserta", 200)
				.lt("nomor_peserta", 400)
				.order("nomor_peserta", { ascending: false })
				.limit(1);
			if (data && data.length > 0) nextNum = parseInt(data[0].nomor_peserta) + 1;
		}

		// 2. Generate Nomor Unik (Random 3 Letters)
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

		return { nomorPeserta: nextNum.toString(), nomorUnik: randomId };
	}

	async function finalizeOnboarding() {
		loading = true;
		try {
			const { data: sess } = await supabase.auth.getSession();
			if (!sess.session) throw new Error("Sesi berakhir.");

			// 1. Upload Photos
			const photos = await uploadPhotosToCloudinary();
			if (!photos) {
				loading = false;
				return;
			}

			// 2. Check for existing record
			const { data: existingGen } = await supabase
				.from("generus")
				.select("id, nomor_peserta, nomor_unik, is_panitia")
				.eq("user_id", sess.session.user.id)
				.maybeSingle();

			let nomorPeserta = existingGen?.nomor_peserta;
			let nomorUnik = existingGen?.nomor_unik;
			let isPanitia = onboarding.data.isPanitia || existingGen?.is_panitia || false;

			// 3. Generate IDs if new record
			if (!nomorPeserta || !nomorUnik) {
				const ids = await generatePdktIds(onboarding.data.gender as "L" | "P");
				nomorPeserta = ids.nomorPeserta;
				nomorUnik = ids.nomorUnik;
			}

			// 4. Update Database (Conditional Action)
			const payload = {
				user_id: sess.session.user.id,
				nama: onboarding.data.nama,
				tanggal_lahir: onboarding.data.tanggalLahir,
				jenis_kelamin: onboarding.data.gender,
				desa_id: desas.find((d) => d.nama === onboarding.data.desa)?.id,
				daerah_id: daerahs.find((d) => d.nama === onboarding.data.asalDaerah)?.id,
				alamat: onboarding.data.alamat,
				pendidikan: onboarding.data.pendidikan,
				pekerjaan: onboarding.data.pekerjaan,
				status: onboarding.data.status,
				suku: onboarding.data.suku,
				instagram: onboarding.data.instagram,
				no_telp: onboarding.data.noTelp,
				hobi: onboarding.data.hobi,
				makanan_minuman_favorit: onboarding.data.makananKesukaan,
				foto: photos.filter((p) => p !== ""),
				is_generus: true,
				is_panitia: isPanitia,
				nomor_peserta: nomorPeserta,
				nomor_unik: nomorUnik,
			};

			let result;
			if (existingGen) {
				result = await supabase
					.from("generus")
					.update(payload)
					.eq("user_id", sess.session.user.id);
			} else {
				result = await supabase.from("generus").insert(payload);
			}

			if (result.error) throw result.error;

			toast.success("Profil Anda telah diperbarui!");
			goto("/catalog");
		} catch (err: any) {
			toast.error("Gagal melengkapi profil: " + err.message);
		} finally {
			loading = false;
		}
	}

	async function handleNext() {
		if (onboarding.step < onboarding.totalSteps) {
			// Basic Validation for each step
			if (onboarding.step === 1 && (!onboarding.data.nama || !onboarding.data.tanggalLahir || !onboarding.data.gender)) {
				toast.error("Mohon lengkapi identitas dasar.");
				return;
			}
			if (onboarding.step === 2 && (!onboarding.data.desa || !onboarding.data.asalDaerah || !onboarding.data.alamat)) {
				toast.error("Mohon lengkapi data domisili.");
				return;
			}
			if (onboarding.step === 3 && (!onboarding.data.pendidikan || !onboarding.data.pekerjaan)) {
				toast.error("Mohon lengkapi data pendidikan & pekerjaan.");
				return;
			}
			onboarding.next();
		} else {
			await finalizeOnboarding();
		}
	}

	function handlePrev() {
		onboarding.prev();
	}

	function handleFileSelected(e: Event, index: number) {
		const target = e.target as HTMLInputElement;
		const file = target.files?.[0];
		if (!file) return;

		photoFiles[index] = file;
		photoPreviews[index] = URL.createObjectURL(file);
	}

	function removePhoto(index: number) {
		photoFiles[index] = null;
		photoPreviews[index] = "";
	}

	const toggleHobby = (hobby: string) => {
		const current = onboarding.data.hobi;
		if (current.includes(hobby)) {
			onboarding.updateData({ hobi: current.filter((h: string) => h !== hobby) });
		} else {
			onboarding.updateData({ hobi: [...current, hobby] });
		}
	};

	const toggleFavoriteFood = (food: string) => {
		const current = onboarding.data.makananKesukaan || [];
		if (current.includes(food)) {
			onboarding.updateData({
				makananKesukaan: current.filter((f: string) => f !== food),
			});
		} else {
			onboarding.updateData({ makananKesukaan: [...current, food] });
		}
	};
	
	const addCustomHobby = () => {
		const customHobby = prompt("Masukkan hobi Anda:");
		if (customHobby && customHobby.trim()) {
			const trimmed = customHobby.trim();
			if (!onboarding.data.hobi.includes(trimmed)) {
				onboarding.updateData({ hobi: [...onboarding.data.hobi, trimmed] });
			}
		}
	};

	const addCustomFood = () => {
		const customFood = prompt("Masukkan makanan kesukaan Anda:");
		if (customFood && customFood.trim()) {
			const trimmed = customFood.trim();
			const currentFoods = onboarding.data.makananKesukaan || [];
			if (!currentFoods.includes(trimmed)) {
				onboarding.updateData({ makananKesukaan: [...currentFoods, trimmed] });
			}
		}
	};

	const removeCustomHobby = (hobby: string) => {
		onboarding.updateData({
			hobi: onboarding.data.hobi.filter((h: string) => h !== hobby),
		});
	};

	const removeCustomFood = (food: string) => {
		const currentFoods = onboarding.data.makananKesukaan || [];
		onboarding.updateData({
			makananKesukaan: currentFoods.filter((f: string) => f !== food),
		});
	};
</script>

<div
	class="onboarding-page min-h-[100dvh] flex flex-col w-full max-w-[400px] mx-auto bg-ghost-white"
>
	<div class="flex-1 flex flex-col">
		<!-- Scrollable Content -->
		<div class="flex-1 overflow-y-auto no-scrollbar px-8 pt-12">
			<!-- Prototype Step Indicator -->
			<div class="p-step-indicator mb-8">
				{#each Array(onboarding.totalSteps) as _, i}
					<div
						class="p-step-dot {onboarding.step === i + 1 ? '!bg-primary' : ''}"
					></div>
				{/each}
			</div>

			<!-- Step Content -->
			<div class="step-content pb-4">
				{#if onboarding.step === 1}
					<div class="fade-in">
						<h3 class="font-black text-xl mb-2">Halo! 👋</h3>
						<p class="text-[0.8rem] text-gray-500 mb-8">
							Mari lengkapi profil dasar Anda dulu.
						</p>

						<div class="p-form-group">
							<label class="p-label" for="nama"
								>Nama Lengkap</label
							>
							<input
								type="text"
								id="nama"
								class="p-input"
								placeholder="Contoh: Fadhil Arrazi"
								bind:value={onboarding.data.nama}
							/>
						</div>

						<div class="p-form-group">
							<label class="p-label" for="tgl"
								>Tanggal Lahir</label
							>
							<div class="relative">
								<input
									type="date"
									id="tgl"
									class="p-input appearance-none"
									bind:value={onboarding.data.tanggalLahir}
								/>
								<i
									class="ph ph-calendar absolute right-4 top-1/2 -translate-y-1/2 text-gray-400 pointer-events-none"
								></i>
							</div>
						</div>

						<div class="p-form-group">
							<label class="p-label">Jenis Kelamin</label>
							<div class="flex gap-3">
								<button
									class="btn flex-1 justify-center gap-2 {onboarding.data.gender ===
									'L'
										? 'bg-soft-periwinkle border-soft-periwinkle text-white shadow-none'
										: ''}"
									onclick={() =>
										onboarding.updateData({ gender: "L" })}
								>
									<i class="ph ph-gender-male text-lg"></i>
									Laki-laki
								</button>
								<button
									class="btn flex-1 justify-center gap-2 {onboarding.data.gender ===
									'P'
										? 'bg-plum border-plum text-white shadow-none'
										: ''}"
									onclick={() =>
										onboarding.updateData({ gender: "P" })}
								>
									<i class="ph ph-gender-female text-lg"></i>
									Perempuan
								</button>
							</div>
						</div>
					</div>
				{:else if onboarding.step === 2}
					<div class="fade-in">
						<h3 class="font-black text-xl mb-2">Domisili 🏠</h3>
						<p class="text-[0.8rem] text-gray-500 mb-8">
							Tentukan area asal pembinaan Anda.
						</p>

						<div class="p-form-group">
							<label class="p-label">Asal Daerah (KTP)</label>
							<div class="relative">
								<select 
									class="p-input appearance-none bg-white font-bold" 
									bind:value={onboarding.data.asalDaerah}
									onchange={() => onboarding.updateData({ desa: "" })}
								>
									<option value="" disabled selected>Pilih Daerah</option>
									{#each daerahs as d}
										<option value={d.nama}>{d.nama}</option>
									{/each}
								</select>
								<i class="ph ph-caret-down absolute right-4 top-1/2 -translate-y-1/2 text-gray-400 pointer-events-none"></i>
							</div>
						</div>
						<div class="p-form-group">
							<label class="p-label">Asal Desa</label>
							<div class="relative">
								<select 
									class="p-input appearance-none bg-white font-bold" 
									bind:value={onboarding.data.desa}
									disabled={!onboarding.data.asalDaerah}
								>
									<option value="" disabled selected>
										{!onboarding.data.asalDaerah ? 'Pilih Daerah Dulu' : 'Pilih Desa'}
									</option>
									{#each availableDesas as d}
										<option value={d.nama}>{d.nama}</option>
									{/each}
								</select>
								<i class="ph ph-caret-down absolute right-4 top-1/2 -translate-y-1/2 text-gray-400 pointer-events-none"></i>
							</div>
						</div>
						<div class="p-form-group">
							<label class="p-label">Alamat Lengkap</label>
							<textarea
								class="p-input h-24 resize-none"
								placeholder="Tulis alamat rumah..."
								bind:value={onboarding.data.alamat}
							></textarea>
						</div>
					</div>
				{:else if onboarding.step === 3}
					<div class="fade-in">
						<h3 class="font-black text-xl mb-2">Pendidikan 🎓</h3>
						<p class="text-[0.8rem] text-gray-500 mb-8">
							Informasi akademik dan pekerjaan Anda.
						</p>

						<div class="p-form-group">
							<label class="p-label">Pendidikan Terakhir</label>
							<div class="relative">
								<select 
									class="p-input appearance-none bg-white font-bold" 
									bind:value={onboarding.data.pendidikan}
								>
									<option value="" disabled selected>Pilih Pendidikan</option>
									<option value="SMA/SMK">SMA/SMK</option>
									<option value="D3">D3</option>
									<option value="S1">S1</option>
									<option value="S2">S2</option>
									<option value="S3">S3</option>
								</select>
								<i class="ph ph-caret-down absolute right-4 top-1/2 -translate-y-1/2 text-gray-400 pointer-events-none"></i>
							</div>
						</div>
						<div class="p-form-group">
							<label class="p-label">Status Saat Ini</label>
							<div class="relative">
								<select 
									class="p-input appearance-none bg-white font-bold" 
									bind:value={onboarding.data.status}
								>
									<option value="" disabled selected>Pilih Status</option>
									<option value="Pekerja">Pekerja</option>
									<option value="Kuliah">Kuliah</option>
									<option value="Mubaligh/Mubalighot">Mubaligh/Mubalighot</option>
									<option value="Pelajar">Pelajar</option>
								</select>
								<i class="ph ph-caret-down absolute right-4 top-1/2 -translate-y-1/2 text-gray-400 pointer-events-none"></i>
							</div>
						</div>
						{#if onboarding.data.status === 'Pekerja'}
							<div class="p-form-group fade-in">
								<label class="p-label">Pekerjaan / Instansi</label>
								<input
									type="text"
									class="p-input"
									placeholder="Contoh: Software Engineer"
									bind:value={onboarding.data.pekerjaan}
								/>
							</div>
						{/if}
					</div>
				{:else if onboarding.step === 4}
					<div class="fade-in">
						<h3 class="font-black text-xl mb-2">Foto 📸</h3>
						<p class="text-[0.8rem] text-gray-500 mb-6">
							Bantulah orang lain mengenal Anda.
						</p>

						<div class="grid grid-cols-3 gap-3 mb-4">
							<div class="col-span-2 row-span-2 relative group">
								<label
									class="w-full h-[210px] bg-gray-50 border-2 border-dashed border-gray-200 rounded-xl flex flex-col items-center justify-center text-gray-400 transition-colors hover:border-black hover:text-black cursor-pointer overflow-hidden block"
								>
									{#if photoPreviews[0]}
										<img src={photoPreviews[0]} alt="Preview 1" class="w-full h-full object-cover" />
									{:else}
										<i class="ph ph-camera text-3xl mb-2"></i>
										<span class="text-[0.6rem] font-extrabold uppercase tracking-widest">FOTO UTAMA</span>
									{/if}
									<input type="file" class="hidden" accept="image/*" onchange={(e) => handleFileSelected(e, 0)} />
								</label>
								{#if photoPreviews[0]}
									<button 
										onclick={() => removePhoto(0)}
										class="absolute top-2 right-2 w-8 h-8 bg-rose-500 border-2 border-black text-white rounded-lg flex items-center justify-center shadow-[2px_2px_0px_#000] active:shadow-none active:translate-x-0.5 active:translate-y-0.5 transition-all"
									>
										<i class="ph-bold ph-trash"></i>
									</button>
								{/if}
							</div>

							{#each [1, 2] as i}
								<div class="relative group">
									<label
										class="w-full h-[100px] bg-gray-50 border-2 border-dashed border-gray-200 rounded-xl flex items-center justify-center text-gray-400 hover:border-black hover:text-black cursor-pointer overflow-hidden block"
									>
										{#if photoPreviews[i]}
											<img src={photoPreviews[i]} alt="Preview {i+1}" class="w-full h-full object-cover" />
										{:else}
											<i class="ph ph-plus"></i>
										{/if}
										<input type="file" class="hidden" accept="image/*" onchange={(e) => handleFileSelected(e, i)} />
									</label>
									{#if photoPreviews[i]}
										<button 
											onclick={() => removePhoto(i)}
											class="absolute top-1 right-1 w-6 h-6 bg-rose-500 border-2 border-black text-white rounded-lg flex items-center justify-center shadow-[2px_2px_0px_#000] active:shadow-none active:translate-x-0.5 active:translate-y-0.5 transition-all"
										>
											<i class="ph-bold ph-trash text-[10px]"></i>
										</button>
									{/if}
								</div>
							{/each}
						</div>
						<div class="grid grid-cols-3 gap-3 mb-6">
							{#each [3, 4, 5] as i}
								<div class="relative group">
									<label
										class="w-full h-[100px] bg-gray-50 border-2 border-dashed border-gray-200 rounded-xl flex items-center justify-center text-gray-400 hover:border-black hover:text-black cursor-pointer overflow-hidden block"
									>
										{#if photoPreviews[i]}
											<img src={photoPreviews[i]} alt="Preview {i+1}" class="w-full h-full object-cover" />
										{:else}
											<i class="ph ph-plus"></i>
										{/if}
										<input type="file" class="hidden" accept="image/*" onchange={(e) => handleFileSelected(e, i)} />
									</label>
									{#if photoPreviews[i]}
										<button 
											onclick={() => removePhoto(i)}
											class="absolute top-1 right-1 w-6 h-6 bg-rose-500 border-2 border-black text-white rounded-lg flex items-center justify-center shadow-[2px_2px_0px_#000] active:shadow-none active:translate-x-0.5 active:translate-y-0.5 transition-all"
										>
											<i class="ph-bold ph-trash text-[10px]"></i>
										</button>
									{/if}
								</div>
							{/each}
						</div>
						<p class="text-[0.7rem] text-gray-400 font-bold">
							* Minimal upload 3 foto terbaik Anda.
						</p>
					</div>
				{:else if onboarding.step === 5}
					<div class="fade-in">
						<h3 class="font-black text-xl mb-2">Personal 🎨</h3>
						<p class="text-[0.8rem] text-gray-500 mb-8">
							Bantu kami mengenal Anda lebih dekat.
						</p>

						<!-- Hobi Section -->
						<div class="p-form-group">
							<label class="p-label">Hobi</label>
							<div class="p-chip-grid mb-2">
								{#each hobbies as hobby}
									<button
										class="p-chip {onboarding.data.hobi && onboarding.data.hobi.includes(hobby)
											? 'active'
											: ''}"
										onclick={() => toggleHobby(hobby)}
									>
										{hobby}
									</button>
								{/each}
								{#each onboarding.data.hobi.filter(h => !hobbies.includes(h)) as customHobby}
									<button
										class="p-chip active group"
										onclick={() => removeCustomHobby(customHobby)}
									>
										{customHobby}
										<span class="ml-1 opacity-60 group-hover:opacity-100 flex items-center">
											<i class="ph ph-x-circle text-[10px]"></i>
										</span>
									</button>
								{/each}
							</div>
							<button
								class="text-xs text-gray-500 hover:text-black flex items-center gap-1 mt-1"
								onclick={addCustomHobby}
							>
								<i class="ph ph-plus-circle"></i>
								Tambah Hobi Lainnya
							</button>
						</div>

						<!-- Makanan Kesukaan Section -->
						<div class="p-form-group">
							<label class="p-label">Makanan Kesukaan</label>
							<div class="p-chip-grid mb-2">
								{#each favoriteFoods as food}
									<button
										class="p-chip {onboarding.data.makananKesukaan && onboarding.data.makananKesukaan.includes(food)
											? 'active'
											: ''}"
										onclick={() => toggleFavoriteFood(food)}
									>
										{food}
									</button>
								{/each}
								{#each (onboarding.data.makananKesukaan || []).filter(f => !favoriteFoods.includes(f)) as customFood}
									<button
										class="p-chip active group"
										onclick={() => removeCustomFood(customFood)}
									>
										{customFood}
										<span class="ml-1 opacity-60 group-hover:opacity-100 flex items-center">
											<i class="ph ph-x-circle text-[10px]"></i>
										</span>
									</button>
								{/each}
							</div>
							<button
								class="text-xs text-gray-500 hover:text-black flex items-center gap-1 mt-1"
								onclick={addCustomFood}
							>
								<i class="ph ph-plus-circle"></i>
								Tambah Makanan Lainnya
							</button>
						</div>

						<div class="p-form-group">
							<label class="p-label">Suku</label>
							<div class="relative">
								<select 
									class="p-input appearance-none bg-white font-bold" 
									bind:value={onboarding.data.suku}
								>
									<option value="" disabled selected>Pilih Suku</option>
									<option value="Jawa">Jawa</option>
									<option value="Sunda">Sunda</option>
									<option value="Betawi">Betawi</option>
									<option value="Minang">Minang</option>
									<option value="Batak">Batak</option>
									<option value="Bugis">Bugis</option>
									<option value="Madura">Madura</option>
									<option value="Lainnya">Lainnya</option>
								</select>
								<i class="ph ph-caret-down absolute right-4 top-1/2 -translate-y-1/2 text-gray-400 pointer-events-none"></i>
							</div>
						</div>
						<div class="p-form-group">
							<label class="p-label"
								>Nomor WhatsApp</label
							>
							<input
								type="text"
								class="p-input"
								placeholder="08xxxxxxxx"
								bind:value={onboarding.data.noTelp}
							/>
						</div>
						<div class="p-form-group">
							<label class="p-label"
								>Media Sosial (Instagram)</label
							>
							<input
								type="text"
								class="p-input"
								placeholder="@username"
								bind:value={onboarding.data.instagram}
							/>
						</div>
					</div>
				{/if}
			</div>
		</div>

		<!-- Fixed Bottom Actions -->
		<div
			class="screen-actions px-8 pt-4 pb-8 bg-white border-t border-gray-100 mt-auto"
		>
			<PButton variant="primary" fullWidth onclick={handleNext} disabled={loading}>
				{#if loading}
					Memproses...
				{:else}
					{onboarding.step === onboarding.totalSteps ? "Selesai" : "Lanjut"}
					<i
						class="ph-bold {onboarding.step === onboarding.totalSteps
							? 'ph-check'
							: 'ph-arrow-right'} ml-1"
					></i>
				{/if}
			</PButton>

			{#if onboarding.step > 1}
				<button
					class="text-[0.7rem] font-black uppercase tracking-widest text-gray-400 hover:text-black transition-colors py-3 active:scale-95 w-full text-center"
					onclick={handlePrev}
				>
					Kembali
				</button>
			{:else}
				<div
					class="py-3 opacity-0 select-none pointer-events-none text-[0.7rem] uppercase text-center"
				>
					Spacer
				</div>
			{/if}
		</div>
	</div>
</div>

<style>
	.fade-in {
		animation: fadeIn 0.3s ease-out;
	}

	@keyframes fadeIn {
		from {
			opacity: 0;
			transform: translateY(8px);
		}
		to {
			opacity: 1;
			transform: translateY(0);
		}
	}

	/* Hide default date icon */
	input[type="date"]::-webkit-calendar-picker-indicator {
		background: transparent;
		bottom: 0;
		color: transparent;
		cursor: pointer;
		height: auto;
		left: 0;
		position: absolute;
		right: 0;
		top: 0;
		width: auto;
	}

	.no-scrollbar::-webkit-scrollbar {
		display: none;
	}
	.no-scrollbar {
		-ms-overflow-style: none;
		scrollbar-width: none;
	}

	/* Chip styling */
	.p-chip-grid {
		display: flex;
		flex-wrap: wrap;
		gap: 0.5rem;
	}

	.p-chip {
		padding: 0.15rem 0.6rem;
		border-radius: 9999px;
		font-size: 0.65rem;
		font-weight: 600;
		background-color: #f3f4f6;
		color: #4b5563;
		transition: all 0.2s;
		position: relative;
		display: inline-flex;
		align-items: center;
		gap: 0.25rem;
		white-space: nowrap;
	}

	.p-chip.active {
		background-color: var(--color-primary);
		color: white;
		border-color: var(--color-primary);
	}

	.p-chip:hover:not(.active) {
		background-color: #e5e7eb;
	}
</style>
