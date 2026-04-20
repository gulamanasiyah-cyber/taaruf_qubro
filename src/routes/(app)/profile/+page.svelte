<script lang="ts">
	import PButton from "$lib/components/P-Button.svelte";
	import PBottomNav from "$lib/components/PBottomNav.svelte";
	import { goto } from "$app/navigation";
	import { supabase } from "$lib/supabase";
	import { calculateAge } from "$lib/utils";
	import { onMount } from "svelte";

	let profileData = $state<any>(null);
	let loading = $state(true);
	let activePhotoIndex = $state(0);
	let selectionCount = $state(0);

	onMount(async () => {
		const { data: { session } } = await supabase.auth.getSession();
		if (session) {
			const { data, error } = await supabase
				.from("generus")
				.select("*, desa(nama), daerah(nama)")
				.eq("user_id", session.user.id)
				.single();

			if (data) {
				profileData = {
					...data,
					photos: data.foto ? (Array.isArray(data.foto) ? data.foto : data.foto.split(",")) : [],
					usia: calculateAge(data.tanggal_lahir),
					desaNama: data.desa?.nama || "-",
				};

				// Fetch selection count
				const { count } = await supabase
					.from("romantic_queue")
					.select("*", { count: "exact", head: true })
					.eq("requester_id", data.id);
				selectionCount = count || 0;
			}
		}
		loading = false;
	});

	async function handleLogout() {
		await supabase.auth.signOut();
		goto("/");
	}

	async function toggleVisibility() {
		if (!profileData) return;
		const nextState = !profileData.is_hidden;
		const { error } = await supabase
			.from("generus")
			.update({ is_hidden: nextState })
			.eq("id", profileData.id);

		if (error) {
			toast.error("Gagal memperbarui visibilitas: " + error.message);
		} else {
			profileData.is_hidden = nextState;
			toast.success(nextState ? "Profil Anda sekarang disembunyikan" : "Profil Anda sekarang terlihat di katalog");
		}
	}
</script>

<div class="profile-page min-h-[100dvh] flex flex-col w-full max-w-[400px] mx-auto bg-ghost-white border-x-2 border-black">
	<div class="flex-1 flex flex-col pb-32">
		{#if loading}
			<div class="flex-1 flex flex-col items-center justify-center p-12 space-y-4">
				<div class="w-12 h-12 border-4 border-black border-t-primary rounded-full animate-spin"></div>
				<p class="text-[0.6rem] font-black uppercase tracking-widest text-gray-400">Memuat Profil...</p>
			</div>
		{:else if !profileData}
			<div class="flex-1 flex flex-col items-center justify-center p-12 text-center space-y-6">
				<div class="w-20 h-20 bg-gray-100 border-2 border-black rounded-full flex items-center justify-center shadow-[4px_4px_0px_#1E293B]">
					<i class="ph ph-user-circle-plus text-4xl text-gray-300"></i>
				</div>
				<div>
					<h3 class="text-xl font-black uppercase mb-2">Profil Belum Lengkap</h3>
					<p class="text-sm font-bold text-gray-500 leading-relaxed">Silakan lengkapi data diri Anda melalui proses onboarding.</p>
				</div>
				<PButton variant="primary" fullWidth onclick={() => goto('/onboarding')}>Lengkapi Profil Sekarang</PButton>
				<button class="text-[0.7rem] font-black uppercase underline" onclick={handleLogout}>Keluar Saja</button>
			</div>
		{:else}
			<!-- Hero Section (Portrait/Photo) -->
			<div class="w-full h-[320px] bg-gray-50 border-b-2 border-black relative flex items-center justify-center overflow-hidden shrink-0">
				{#if profileData.photos && profileData.photos[activePhotoIndex]}
					<img src={profileData.photos[activePhotoIndex]} alt={profileData.nama} class="w-full h-full object-cover" />
				{:else}
					<i class="ph ph-user text-6xl text-gray-300"></i>
				{/if}
				
				<!-- Badges -->
				<div class="absolute bottom-6 right-6 flex gap-2">
					<span class="px-3 py-1 bg-dusty-mauve text-white text-[0.65rem] font-black rounded-lg border-2 border-black shadow-[2px_2px_0px_#1E293B] uppercase tracking-widest">
						{profileData.usia} THN
					</span>
				</div>
			</div>

			<!-- Thumbnail Row & QR Quick Link -->
			<div class="px-8 mt-6 flex gap-4 items-center overflow-hidden">
				<div class="flex-1 flex gap-3 overflow-x-auto pb-2 no-scrollbar">
					{#if profileData.photos && profileData.photos.length > 1}
						{#each profileData.photos as photo, i}
							{#if photo}
								<button 
									onclick={() => (activePhotoIndex = i)}
									class="w-16 h-16 shrink-0 border-2 border-black rounded-xl overflow-hidden transition-all {activePhotoIndex === i ? 'ring-4 ring-primary shadow-none translate-y-1 translate-x-1' : 'shadow-[3px_3px_0px_#1E293B] hover:translate-y-0.5'}"
								>
									<img src={photo} alt="" class="w-full h-full object-cover" />
								</button>
							{/if}
						{/each}
					{/if}
				</div>

				<button 
					onclick={() => goto('/profile/barcode')}
					class="w-16 h-16 shrink-0 bg-white border-2 border-black rounded-xl flex flex-col items-center justify-center shadow-[4px_4px_0px_#A086D9] active:shadow-none active:translate-y-1 transition-all group"
				>
					<img 
						src="https://api.qrserver.com/v1/create-qr-code/?size=100x100&data={profileData.nomor_unik || profileData.nomor_peserta || 'PDKT-ID'}" 
						alt="QR" 
						class="w-8 h-8 opacity-40 group-hover:opacity-100 transition-opacity"
					/>
					<span class="text-[0.45rem] font-black uppercase mt-1">ID PASS</span>
				</button>
			</div>

			<!-- Profile Info Content -->
			<div class="px-8 pt-8">
				<div class="mb-10 flex justify-between items-start">
					<div class="flex-1">
						<h3 class="text-3xl font-black uppercase tracking-tight">{profileData.nama || 'Nama Belum Diisi'}</h3>
						<p class="text-[0.75rem] font-bold text-gray-500 mt-2 uppercase tracking-widest flex items-center gap-2">
							<i class="ph {profileData.jenis_kelamin === 'L' ? 'ph-gender-male text-soft-periwinkle' : 'ph-gender-female text-plum'} text-xl align-bottom font-black"></i>
							{profileData.desaNama || 'Desa Belum Dipilih'}
						</p>
					</div>
					<button 
						onclick={() => goto('/profile/edit')}
						class="w-12 h-12 bg-white border-2 border-black rounded-xl flex items-center justify-center shadow-[3px_3px_0px_#1E293B] hover:translate-y-0.5 active:shadow-none transition-all"
					>
						<i class="ph-bold ph-note-pencil text-xl"></i>
					</button>
				</div>

				<div class="space-y-8">
					<!-- Identitas Group -->
					<div class="p-form-group">
						<label class="p-label text-black flex items-center gap-2 mb-3">
							<i class="ph-fill ph-identification-badge text-xl"></i> Identitas
						</label>
						<div class="grid grid-cols-2 gap-4">
							<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">ID PESERTA</span>
								<span class="text-[0.8rem] font-black uppercase leading-tight text-primary">
									#{profileData.nomor_peserta || '---'}
								</span>
							</div>
							<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">GENDER</span>
								<span class="text-[0.8rem] font-black uppercase leading-tight {profileData.jenis_kelamin === 'L' ? 'text-soft-periwinkle' : 'text-plum'}">
									{profileData.jenis_kelamin === 'L' ? 'Laki-laki' : profileData.jenis_kelamin === 'P' ? 'Perempuan' : '-'}
								</span>
							</div>
						</div>
					</div>

					<!-- Karir Group -->
					<div class="p-form-group">
						<label class="p-label text-black flex items-center gap-2 mb-3">
							<i class="ph-fill ph-graduation-cap text-xl"></i> Karir & Akademik
						</label>
						<div class="grid grid-cols-2 gap-4">
							<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">PENDIDIKAN</span>
								<span class="text-[0.8rem] font-black uppercase leading-tight line-clamp-2">{profileData.pendidikan || '-'}</span>
							</div>
							<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">PEKERJAAN / STATUS</span>
								<span class="text-[0.8rem] font-black uppercase leading-tight line-clamp-2">
									{#if profileData.status === 'Pekerja'}
										{profileData.pekerjaan || '-'}
									{:else if profileData.status === 'Mubaligh/Mubalighot'}
										{profileData.jenis_kelamin === 'L' ? 'Mubaligh' : 'Mubalighot'}
									{:else if profileData.status === 'Pelajar'}
										Pelajar
									{:else if profileData.status === 'Kuliah'}
										{profileData.jenis_kelamin === 'L' ? 'Mahasiswa' : 'Mahasiswi'}
									{:else}
										{profileData.pekerjaan || '-'}
									{/if}
								</span>
							</div>
						</div>
					</div>

					<!-- Lokasi Group -->
					<div class="p-form-group">
						<label class="p-label text-black flex items-center gap-2 mb-3">
							<i class="ph-fill ph-map-pin text-xl"></i> Lokasi & Domisili
						</label>
						<div class="space-y-4">
							<div class="grid grid-cols-2 gap-4">
								<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]">
									<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">DESA</span>
									<span class="text-[0.8rem] font-black uppercase leading-tight">{profileData.desaNama || '-'}</span>
								</div>
								<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 min-h-[75px] shadow-[2px_2px_0px_#1E293B]">
									<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">DAERAH</span>
									<span class="text-[0.8rem] font-black uppercase leading-tight line-clamp-1">{profileData.daerah?.nama || '-'}</span>
								</div>
							</div>
							<div class="p-input bg-white/50 flex flex-col justify-center px-4 py-4 shadow-[2px_2px_0px_#1E293B]">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-1 uppercase tracking-widest leading-none">ALAMAT LENGKAP</span>
								<span class="text-[0.75rem] font-bold leading-normal">{profileData.alamat || '-'}</span>
							</div>
						</div>
					</div>

					<!-- Personalisasi Group -->
					<div class="p-form-group">
						<label class="p-label text-black flex items-center gap-2 mb-3">
							<i class="ph-fill ph-palette text-xl"></i> Personalisasi
						</label>
						<div class="space-y-4">
							<div class="p-input bg-white/50 px-4 py-5 min-h-[80px] shadow-[2px_2px_0px_#1E293B]">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-3 uppercase tracking-widest leading-none">Hobi & Minat</span>
								<div class="p-chip-grid mb-0">
									{#if profileData.hobi && profileData.hobi.length > 0}
										{#each profileData.hobi as h}
											<div class="p-chip bg-plum text-white border-black hover:bg-plum shadow-none active:translate-y-0 cursor-default">{h}</div>
										{/each}
									{:else}
										<span class="text-[0.7rem] font-bold text-gray-300 italic">Belum ada hobi terpilih</span>
									{/if}
								</div>
							</div>
							<div class="p-input bg-white/50 px-4 py-5 min-h-[80px] shadow-[2px_2px_0px_#1E293B]">
								<span class="text-[0.6rem] font-extrabold text-gray-400 block mb-3 uppercase tracking-widest leading-none">Makanan Kesukaan</span>
								<div class="p-chip-grid mb-0">
									{#if profileData.makanan_minuman_favorit && profileData.makanan_minuman_favorit.length > 0}
										{#each profileData.makanan_minuman_favorit as f}
											<div class="p-chip bg-soft-periwinkle text-white border-black hover:bg-soft-periwinkle shadow-none active:translate-y-0 cursor-default">{f}</div>
										{/each}
									{:else}
										<span class="text-[0.7rem] font-bold text-gray-300 italic">Belum ada makanan terpilih</span>
									{/if}
								</div>
							</div>
						</div>
					</div>
				</div>

				<!-- Action Button -->
				<div class="mt-12 space-y-4">
					{#if profileData.is_panitia}
						<button 
							class="btn w-full justify-center !bg-black !text-white border-2 border-black shadow-[4px_4px_0px_#A086D9] active:shadow-none active:translate-x-1 active:translate-y-1 transition-all uppercase font-black text-[0.8rem]"
							onclick={toggleVisibility}
						>
							<i class="ph-bold {profileData.is_hidden ? 'ph-eye' : 'ph-eye-closed'} mr-2 text-xl"></i>
							{profileData.is_hidden ? 'Tampilkan Profil' : 'Sembunyikan Profil'}
						</button>
					{/if}
					<button 
						class="btn w-full justify-center !bg-white !text-black border-2 border-black shadow-[4px_4px_0px_#1E293B] active:shadow-none active:translate-x-1 active:translate-y-1 transition-all uppercase font-black text-[0.8rem]"
						onclick={() => goto('/profile/barcode')}
					>
						Lihat ID Peserta <i class="ph-bold ph-qr-code ml-2"></i>
					</button>
					<button 
						class="btn w-full justify-center !bg-rose-500 !text-white border-2 border-black shadow-[4px_4px_0px_#1E293B] active:shadow-none active:translate-x-1 active:translate-y-1 transition-all uppercase font-black text-[0.8rem]"
						onclick={handleLogout}
					>
						Keluar Aplikasi <i class="ph-bold ph-sign-out ml-2"></i>
					</button>
				</div>
			</div>
		{/if}
	</div>

	<!-- Standardized Bottom Nav -->
	<PBottomNav />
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
