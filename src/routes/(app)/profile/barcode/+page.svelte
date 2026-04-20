<script lang="ts">
	import { goto } from "$app/navigation";
	import { supabase } from "$lib/supabase";
	import { onMount } from "svelte";
	import { fade, fly } from "svelte/transition";

	let profileData = $state<any>(null);
	let loading = $state(true);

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
					desaNama: data.desa?.nama || "CENGKARENG",
				};
			}
		}
		loading = false;
	});

	function handleBack() {
		goto('/profile');
	}

	const qrUrl = $derived(
		profileData?.nomor_unik 
			? `https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=${profileData.nomor_unik}&bgcolor=ffffff&color=000000&margin=10`
			: null
	);
</script>

<div class="barcode-page min-h-[100dvh] flex flex-col items-center justify-center p-6 max-w-[400px] mx-auto border-x-2 border-black bg-ghost-white relative overflow-hidden">
	
	<!-- Blur Background Decorative Elements -->
	<div class="absolute top-[-10%] left-[-10%] w-64 h-64 bg-primary/10 rounded-full blur-3xl -z-10"></div>
	<div class="absolute bottom-[-10%] right-[-10%] w-64 h-64 bg-plum/10 rounded-full blur-3xl -z-10"></div>

	{#if loading}
		<div class="flex flex-col items-center gap-4" transition:fade>
			<div class="w-10 h-10 border-4 border-black border-t-primary rounded-full animate-spin"></div>
			<p class="text-[0.6rem] font-black uppercase tracking-widest text-gray-400">Menyiapkan Pass...</p>
		</div>
	{:else if profileData}
		<!-- Pass Card (Flat Neobrutalist) -->
		<div 
			class="w-full bg-white border-4 border-black rounded-[2rem] overflow-hidden shadow-[12px_12px_0px_#1E293B]"
			in:fly={{ y: 40, duration: 600 }}
		>
			<!-- Header -->
			<div class="bg-primary p-6 text-center border-b-4 border-black relative overflow-hidden">
				<div class="absolute inset-0 opacity-10 grainy-bg"></div>
				<h2 class="text-white font-black text-xl uppercase tracking-[0.2em] relative z-10 italic">PDKT PASS</h2>
				<p class="text-white/60 text-[0.55rem] font-black uppercase tracking-[0.3em] mt-1 relative z-10">Official Member ID</p>
			</div>

			<!-- Body -->
			<div class="p-8 flex flex-col items-center text-center grainy-bg">
				<!-- User Photo -->
				<div class="w-28 h-28 rounded-2xl bg-gray-50 border-4 border-black overflow-hidden mb-6 shadow-[4px_4px_0px_#000]">
					{#if profileData.photos && profileData.photos[0]}
						<img src={profileData.photos[0]} alt={profileData.nama} class="w-full h-full object-cover" />
					{:else}
						<div class="w-full h-full flex items-center justify-center bg-gray-50 text-gray-200">
							<i class="ph-fill ph-user text-5xl"></i>
						</div>
					{/if}
				</div>

				<!-- User Info -->
				<div class="mb-2">
					<h3 class="text-2xl font-black uppercase tracking-tight leading-none mb-2">{profileData.nama || 'Peserta'}</h3>
					<p class="text-[0.65rem] font-bold text-gray-500 uppercase tracking-[0.15em] flex items-center justify-center gap-2">
						<i class="ph-fill ph-map-pin text-primary"></i>
						{profileData.desaNama}
						<span class="w-1.5 h-1.5 bg-gray-300 rounded-full"></span>
						{profileData.jenis_kelamin === 'L' ? 'LAKI-LAKI' : 'PEREMPUAN'}
					</p>
				</div>

				<!-- Divider -->
				<div class="w-full border-t-4 border-black border-dashed my-8 relative">
					<div class="absolute -left-12 -top-3 w-6 h-6 bg-ghost-white border-4 border-black rounded-full"></div>
					<div class="absolute -right-12 -top-3 w-6 h-6 bg-ghost-white border-4 border-black rounded-full"></div>
				</div>

				<!-- QR Code -->
				<div class="bg-white border-4 border-black p-4 inline-block mb-6 shadow-[6px_6px_0px_#A086D9] relative group">
					{#if qrUrl}
						<img 
							src={qrUrl} 
							alt="QR Code" 
							class="w-40 h-40 rendering-pixelated"
						/>
					{:else}
						<div class="w-40 h-40 bg-gray-50 flex items-center justify-center border-2 border-black border-dashed">
							<p class="text-[0.6rem] font-bold text-gray-400 uppercase">QR Not Available</p>
						</div>
					{/if}
					
					<!-- Scan Corner Decorations -->
					<div class="absolute -top-1 -left-1 w-4 h-4 border-t-4 border-l-4 border-primary"></div>
					<div class="absolute -top-1 -right-1 w-4 h-4 border-t-4 border-r-4 border-primary"></div>
					<div class="absolute -bottom-1 -left-1 w-4 h-4 border-b-4 border-l-4 border-primary"></div>
					<div class="absolute -bottom-1 -right-1 w-4 h-4 border-b-4 border-r-4 border-primary"></div>
				</div>

				<!-- Unique Code -->
				<div class="text-center w-full">
					<div class="w-full py-3 bg-black text-white border-2 border-black rounded-xl mb-3 shadow-[4px_4px_0px_#1E293B]">
						<span class="text-lg font-black tracking-[0.3em] font-mono">
							{profileData.nomor_unik || profileData.nomor_peserta || 'PDKT-ID-NULL'}
						</span>
					</div>
					<p class="text-[0.6rem] font-black text-gray-400 uppercase tracking-[0.25em]">Digital Passport ID</p>
				</div>
			</div>

			<!-- Footer Status -->
			<div class="bg-black p-4 text-center border-t-4 border-black">
				<span class="text-[0.65rem] font-black text-white uppercase tracking-[0.2em] flex items-center justify-center gap-2">
					<span class="w-2 h-2 bg-emerald-500 rounded-full animate-pulse"></span>
					Verified Generus Session 2024
				</span>
			</div>
		</div>
	{:else}
		<div class="text-center space-y-4">
			<p class="text-sm font-bold text-gray-500">Gagal memuat pass digital.</p>
			<button class="btn !bg-white border-2 border-black px-6" onclick={handleBack}>KEMBALI</button>
		</div>
	{/if}

	<!-- Back Button -->
	<button 
		class="mt-12 btn !bg-white !text-black w-full border-4 border-black shadow-[6px_6px_0px_#1E293B] active:shadow-none active:translate-x-1 active:translate-y-1 transition-all uppercase font-black tracking-widest text-[0.8rem] flex items-center justify-center gap-3 py-4"
		onclick={handleBack}
	>
		<i class="ph-bold ph-arrow-left text-xl"></i> Kembali ke Profil
	</button>
</div>

<style>
	.barcode-page {
		background-color: #F8F9FA;
		font-family: 'Outfit', sans-serif;
	}
	:global(.rendering-pixelated) {
		image-rendering: pixelated;
	}
</style>
