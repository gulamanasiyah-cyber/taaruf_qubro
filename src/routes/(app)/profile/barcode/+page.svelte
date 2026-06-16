<script lang="ts">
	import { goto } from "$app/navigation";
	import { supabase } from "$lib/supabase";
	import { onMount, onDestroy } from "svelte";
	import { fade, fly } from "svelte/transition";
	import { toast } from "$lib/toast";
	import { Html5QrcodeScanner, Html5QrcodeSupportedFormats } from "html5-qrcode";

	let profileData = $state<any>(null);
	let loading = $state(true);
	let scanner: any = null;
	let isScanning = $state(false);
	let isAlreadyCheckedIn = $state(false);

	onMount(async () => {
		const { data: { session } } = await supabase.auth.getSession();
		if (session) {
			// 1. Fetch generus profile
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

				// 2. Check if already present in absensi table
				const { data: attendance } = await supabase
					.from("absensi")
					.select("id")
					.eq("generus_id", data.id)
					.eq("status", "Hadir")
					.maybeSingle();

				if (attendance) {
					isAlreadyCheckedIn = true;
				}
			}
		}
		loading = false;
	});

	onDestroy(() => {
		if (scanner) {
			scanner.clear();
		}
	});

	function handleBack() {
		goto('/profile');
	}

	function startScanner() {
		isScanning = true;
		
		setTimeout(() => {
			scanner = new Html5QrcodeScanner(
				"reader",
				{ 
					fps: 10, 
					qrbox: { width: 250, height: 250 },
					formatsToSupport: [ Html5QrcodeSupportedFormats.QR_CODE ]
				},
				/* verbose= */ false
			);
			
			scanner.render(onScanSuccess, onScanFailure);
		}, 100);
	}

	function stopScanner() {
		if (scanner) {
			scanner.clear().then(() => {
				isScanning = false;
				scanner = null;
			});
		} else {
			isScanning = false;
		}
	}

	async function onScanSuccess(decodedText: string) {
		stopScanner();
		toast.info(`Mengecek kode scan...`);
		await recordSelfAttendance(decodedText);
	}

	function onScanFailure(error: any) {
		// silent
	}

	async function recordSelfAttendance(code: string) {
		if (!profileData) return;

		// Record attendance in Supabase
		const { error } = await supabase
			.from("absensi")
			.insert({
				generus_id: profileData.id,
				status: 'Hadir',
				method: 'Scanning'
			});

		if (error) {
			toast.error("Gagal mencatat absensi: " + error.message);
			// Resume scanner on failure
			startScanner();
		} else {
			toast.success("Absensi Berhasil! Anda terverifikasi Hadir.");
			isAlreadyCheckedIn = true;
		}
	}
</script>

<div class="barcode-page min-h-[100dvh] flex flex-col items-center justify-center p-6 max-w-[400px] mx-auto border-x-2 border-black bg-ghost-white relative overflow-hidden">
	
	<!-- Blur Background Decorative Elements -->
	<div class="absolute top-[-10%] left-[-10%] w-64 h-64 bg-primary/10 rounded-full blur-3xl -z-10"></div>
	<div class="absolute bottom-[-10%] right-[-10%] w-64 h-64 bg-plum/10 rounded-full blur-3xl -z-10"></div>

	{#if loading}
		<div class="flex flex-col items-center gap-4" transition:fade>
			<div class="w-10 h-10 border-4 border-black border-t-primary rounded-full animate-spin"></div>
			<p class="text-[0.6rem] font-black uppercase tracking-widest text-gray-400">Menghubungkan...</p>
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
				<h2 class="text-white font-black text-xl uppercase tracking-[0.2em] relative z-10 italic">SCAN ABSENSI</h2>
				<p class="text-white/60 text-[0.55rem] font-black uppercase tracking-[0.3em] mt-1 relative z-10">Scan QR Code Kehadiran</p>
			</div>

			<!-- Body -->
			<div class="p-6 flex flex-col items-center text-center grainy-bg">
				{#if isAlreadyCheckedIn}
					<!-- Success check-in view -->
					<div class="w-20 h-20 bg-emerald-100 border-4 border-black rounded-3xl flex items-center justify-center mb-6 shadow-[4px_4px_0px_#000] text-emerald-800">
						<i class="ph-bold ph-check-circle text-4xl"></i>
					</div>
					<h3 class="text-xl font-black uppercase tracking-tight text-black mb-2">Sudah Hadir</h3>
					<p class="text-xs text-gray-500 font-bold uppercase tracking-wider leading-relaxed mb-6 px-4">
						Anda telah terverifikasi hadir di sistem absensi PDKT 2.0.
					</p>
					
					<div class="w-full py-3 bg-black text-white border-2 border-black rounded-xl mb-4 shadow-[4px_4px_0px_#1E293B]">
						<span class="text-base font-black tracking-widest font-mono">
							STATUS: HADIR
						</span>
					</div>
				{:else if isScanning}
					<!-- Scanner active -->
					<div class="w-full bg-slate-900 border-4 border-black rounded-2xl overflow-hidden shadow-[4px_4px_0px_#000] relative aspect-square max-w-xs mx-auto mb-6">
						<div id="reader" class="w-full h-full"></div>
						<div class="absolute inset-0 pointer-events-none border-[24px] border-slate-950/40">
							<div class="w-full h-full border-2 border-indigo-500 rounded-xl animate-pulse"></div>
						</div>
					</div>
					
					<button 
						onclick={stopScanner}
						class="btn w-full justify-center !bg-red-500 !text-white border-2 border-black shadow-[4px_4px_0px_#333] active:shadow-none active:translate-x-1 active:translate-y-1 transition-all uppercase font-black text-xs h-11 mb-2"
					>
						Hentikan Scan
					</button>
				{:else}
					<!-- Scan trigger -->
					<div class="w-20 h-20 bg-yellow-100 border-4 border-black rounded-3xl flex items-center justify-center mb-6 shadow-[4px_4px_0px_#000]">
						<i class="ph-bold ph-qr-code text-4xl text-black"></i>
					</div>
					<h3 class="text-lg font-black uppercase tracking-tight text-black mb-2">Scan Absen Anda</h3>
					<p class="text-xs text-gray-500 font-bold uppercase tracking-wider leading-relaxed mb-6 px-4">
						Klik tombol di bawah dan arahkan kamera HP ke QR Code yang disediakan di lokasi acara.
					</p>
					
					<button 
						onclick={startScanner}
						class="btn w-full justify-center !bg-primary !text-white border-2 border-black shadow-[4px_4px_0px_#1E293B] active:shadow-none active:translate-x-1 active:translate-y-1 transition-all uppercase font-black text-xs h-11 mb-2 cursor-pointer"
					>
						Mulai Scan Kehadiran <i class="ph-bold ph-camera ml-2 text-base"></i>
					</button>
				{/if}
			</div>

			<!-- Footer Status -->
			<div class="bg-black p-4 text-center border-t-4 border-black">
				<span class="text-[0.65rem] font-black text-white uppercase tracking-[0.2em] flex items-center justify-center gap-2">
					<span class="w-2 h-2 bg-emerald-500 rounded-full {isAlreadyCheckedIn ? 'animate-pulse' : ''}"></span>
					{isAlreadyCheckedIn ? 'Verified Generus Session 2024' : 'Absensi Belum Terisi'}
				</span>
			</div>
		</div>
	{:else}
		<div class="text-center space-y-4">
			<p class="text-sm font-bold text-gray-500">Gagal memuat profil peserta.</p>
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
