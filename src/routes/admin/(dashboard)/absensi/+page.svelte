<script lang="ts">
	import { onMount, onDestroy } from "svelte";
	import { fade } from "svelte/transition";
	import { supabase } from "$lib/supabase";
	import { toast } from "$lib/toast";
	import { Html5QrcodeScanner, Html5QrcodeSupportedFormats } from "html5-qrcode";
	import PButton from "$lib/components/P-Button.svelte";
	import PParticipantCard from "$lib/components/PParticipantCard.svelte";

	let scanner: any = null;
	let participants = $state<any[]>([]);
	let presentCount = $state(0);
	let totalCount = $state(0);
	let loading = $state(true);
	let searchQuery = $state("");
	let manualCode = $state("");
	let isScanning = $state(false);

	onMount(async () => {
		await loadData();
	});

	onDestroy(() => {
		if (scanner) {
			scanner.clear();
		}
	});

	async function loadData() {
		loading = true;
		// 1. Fetch all participants
		const { data: gens, error: genErr } = await supabase
			.from("generus")
			.select("*, daerah(nama), desa(nama)")
			.order("nama");

		// 2. Fetch all present participants (one-time only)
		const { data: absens, error: absErr } = await supabase
			.from("absensi")
			.select("generus_id")
			.eq("status", "Hadir");

		if (gens) {
			const presentIds = new Set(absens?.map(a => a.generus_id) || []);
			participants = gens.map(g => ({
				...g,
				db_id: g.id,
				isPresent: presentIds.has(g.id),
				usia: g.tanggal_lahir ? new Date().getFullYear() - new Date(g.tanggal_lahir).getFullYear() : "?",
				daerah: g.daerah?.nama || "-",
				desa: g.desa?.nama || "-"
			}));
			presentCount = presentIds.size;
			totalCount = gens.length;
		}
		loading = false;
	}

	function startScanner() {
		isScanning = true;
		
		// Use a small delay to ensure DOM is ready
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
		// Stop scanner temporarily to avoid multiple scans
		stopScanner();
		
		toast.info(`Scanning: ${decodedText}`);
		await markAttendanceByUnik(decodedText);
		
		// Optional: Resume after delay
		setTimeout(startScanner, 2000);
	}

	function onScanFailure(error: any) {
		// Silent failure
	}

	async function markAttendanceByUnik(nomorUnik: string) {
		// Find participant by nomor_unik or PUBLIC code
		const participant = participants.find(p => p.nomor_unik === nomorUnik || p.nomor_peserta === nomorUnik);
		
		if (!participant) {
			toast.error(`Peserta dengan kode "${nomorUnik}" tidak ditemukan!`);
			return;
		}

		if (participant.isPresent) {
			toast.info(`${participant.nama} sudah melakukan absensi.`);
			return;
		}

		await executeAttendance(participant);
	}

	async function executeAttendance(participant: any) {
		const { error } = await supabase
			.from("absensi")
			.insert({
				generus_id: participant.db_id,
				status: 'Hadir',
				method: 'Scanning'
			});

		if (error) {
			toast.error("Gagal mencatat absensi: " + error.message);
		} else {
			toast.success(`Absensi Berhasil: ${participant.nama}`);
			participant.isPresent = true;
			presentCount++;
		}
	}

	const filteredParticipants = $derived(
		participants.filter(p => 
			p.nama.toLowerCase().includes(searchQuery.toLowerCase()) ||
			p.nomor_peserta?.includes(searchQuery) ||
			p.nomor_unik?.includes(searchQuery)
		)
	);

	const genderStats = $derived({
		L: participants.filter(p => p.jenis_kelamin === 'L' && p.isPresent).length,
		P: participants.filter(p => p.jenis_kelamin === 'P' && p.isPresent).length,
		totalL: participants.filter(p => p.jenis_kelamin === 'L').length,
		totalP: participants.filter(p => p.jenis_kelamin === 'P').length,
	});
</script>

<div class="space-y-8 pb-20">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-6 px-4 md:px-0">
		<div class="text-center lg:text-left">
			<h1 class="text-3xl md:text-4xl font-black uppercase tracking-tighter text-black">
				Sistem <span class="text-primary">Absensi</span>
			</h1>
			<p class="text-[0.7rem] md:text-[0.8rem] font-bold text-gray-400 uppercase tracking-widest mt-2">
				Verifikasi Kehadiran & Aktivasi Katalog
			</p>
		</div>

		<div class="flex flex-col sm:flex-row gap-4">
			<div class="p-card-mini bg-white flex items-center gap-6 px-8 py-4 border-4 border-black shadow-[4px_4px_0px_#000]">
				<div class="flex flex-col items-center">
					<span class="text-[0.6rem] font-black text-gray-400 uppercase">Hadir</span>
					<span class="text-2xl font-black text-primary">{presentCount}</span>
				</div>
				<div class="w-0.5 h-8 bg-gray-100"></div>
				<div class="flex flex-col items-center">
					<span class="text-[0.6rem] font-black text-gray-400 uppercase">Total</span>
					<span class="text-2xl font-black">{totalCount}</span>
				</div>
			</div>
			
			<button 
				onclick={isScanning ? stopScanner : startScanner}
				class="btn !bg-black !text-white px-8 h-16 flex items-center justify-center gap-3 border-4 border-black shadow-[6px_6px_0px_#333] active:shadow-none active:translate-y-1 transition-all font-black uppercase tracking-widest text-sm"
			>
				<i class="ph-bold {isScanning ? 'ph-stop-circle' : 'ph-scan'} text-2xl"></i>
				{isScanning ? 'Hentikan Scan' : 'Mulai Scanning'}
			</button>
		</div>
	</header>

	<div class="grid grid-cols-1 lg:grid-cols-12 gap-8">
		<!-- Main Content -->
		<div class="lg:col-span-8 space-y-8">
			{#if isScanning}
				<div 
					class="w-full bg-black border-4 border-black rounded-[2rem] overflow-hidden shadow-[12px_12px_0px_#000] relative aspect-square max-w-md mx-auto"
					in:fade
				>
					<div id="reader" class="w-full h-full"></div>
					<div class="absolute inset-0 pointer-events-none border-[40px] border-black/40">
						<div class="w-full h-full border-4 border-primary rounded-xl animate-pulse"></div>
					</div>
					<div class="absolute bottom-10 left-0 right-0 text-center">
						<p class="text-white font-black uppercase text-[0.65rem] tracking-[0.3em] bg-black/60 inline-block px-4 py-2 rounded-full">Arahkan Kamera ke QR Pass</p>
					</div>
				</div>
			{:else}
				<!-- Search and List -->
				<div class="bg-white border-4 border-black rounded-[2rem] overflow-hidden shadow-[8px_8px_0px_#000]">
					<!-- Manual Code Entry (for Scanners/Manual Typing) -->
					<div class="p-8 border-b-4 border-black bg-primary/5 flex flex-col gap-4">
						<label class="text-[0.7rem] font-black uppercase tracking-[0.2em] text-gray-500 flex items-center gap-2">
							<i class="ph-bold ph-keyboard"></i> Input Kode Unik Manual
						</label>
						<div class="flex gap-4">
							<div class="p-input !bg-white flex-1 flex items-center px-6 py-4 shadow-[4px_4px_0px_#000]">
								<input 
									type="text" 
									placeholder="Ketik Kode Unik Peserta..." 
									class="bg-transparent border-none outline-none font-black text-lg w-full placeholder:text-gray-200"
									bind:value={manualCode}
									onkeydown={(e) => e.key === 'Enter' && (markAttendanceByUnik(manualCode), manualCode = "")}
								/>
							</div>
							<PButton 
								variant="primary" 
								onclick={() => (markAttendanceByUnik(manualCode), manualCode = "")}
							>
								CEK IN
							</PButton>
						</div>
					</div>

					<div class="p-6 border-b-4 border-black bg-gray-50 flex items-center gap-4">
						<i class="ph-bold ph-magnifying-glass text-xl text-gray-400"></i>
						<input 
							type="text" 
							placeholder="Cari Peserta untuk verifikasi manual..." 
							class="bg-transparent border-none outline-none font-black text-sm w-full placeholder:text-gray-300"
							bind:value={searchQuery}
						/>
					</div>

					<div class="divide-y-4 divide-black max-h-[600px] overflow-y-auto">
						{#each filteredParticipants as p}
							<div class="p-6 flex items-center justify-between group hover:bg-gray-50 transition-colors">
								<div class="flex items-center gap-4">
									<div class="w-12 h-12 rounded-xl border-2 border-black bg-gray-50 overflow-hidden shrink-0">
										{#if p.foto}
											<img src={Array.isArray(p.foto) ? p.foto[0] : p.foto.split(',')[0]} alt="" class="w-full h-full object-cover"/>
										{:else}
											<div class="w-full h-full flex items-center justify-center text-gray-200">
												<i class="ph-fill ph-user text-2xl"></i>
											</div>
										{/if}
									</div>
									<div>
										<h4 class="font-black uppercase text-sm">{p.nama}</h4>
										<p class="text-[0.6rem] font-bold text-gray-400 uppercase tracking-widest">
											{p.daerah} • {p.nomor_peserta}
										</p>
									</div>
								</div>

								{#if p.isPresent}
									<div class="flex items-center gap-2 px-4 py-2 bg-green-100 border-2 border-black rounded-xl">
										<i class="ph-bold ph-check-circle text-green-600 text-xl"></i>
										<span class="text-[0.65rem] font-black uppercase text-green-600">HADIR</span>
									</div>
								{:else}
									<button 
										onclick={() => executeAttendance(p)}
										class="px-6 py-2 bg-white border-2 border-black rounded-xl font-black text-[0.65rem] uppercase tracking-widest shadow-[3px_3px_0px_#000] active:shadow-none active:translate-y-0.5 hover:bg-primary hover:text-white transition-all"
									>
										TANDAI HADIR
									</button>
								{/if}
							</div>
						{:else}
							<div class="py-20 text-center opacity-30">
								<i class="ph-bold ph-users-three text-5xl mb-4"></i>
								<p class="font-black uppercase tracking-widest">Tidak ada peserta ditemukan</p>
							</div>
						{/each}
					</div>
				</div>
			{/if}
		</div>

		<!-- Stats Sidebar -->
		<div class="lg:col-span-4 space-y-8">
			<div class="p-card bg-white border-4 border-black p-8 rounded-[2rem] shadow-[8px_8px_0px_#000]">
				<h3 class="font-black uppercase tracking-[0.2em] text-[0.7rem] text-gray-400 mb-8 border-b-2 border-black/5 pb-4">Distribusi Gender</h3>
				
				<div class="space-y-6">
					<!-- Laki-laki -->
					<div class="space-y-3">
						<div class="flex justify-between items-end">
							<span class="text-xs font-black uppercase flex items-center gap-2">
								<i class="ph-bold ph-gender-male text-soft-periwinkle-strong text-xl"></i> Laki-laki
							</span>
							<span class="text-sm font-black">{genderStats.L} / {genderStats.totalL}</span>
						</div>
						<div class="w-full h-4 bg-gray-100 border-2 border-black rounded-full overflow-hidden">
							<div 
								class="h-full bg-soft-periwinkle border-r-2 border-black transition-all duration-1000"
								style="width: {(genderStats.L / genderStats.totalL) * 100}%"
							></div>
						</div>
					</div>

					<!-- Perempuan -->
					<div class="space-y-3">
						<div class="flex justify-between items-end">
							<span class="text-xs font-black uppercase flex items-center gap-2">
								<i class="ph-bold ph-gender-female text-plum text-xl"></i> Perempuan
							</span>
							<span class="text-sm font-black">{genderStats.P} / {genderStats.totalP}</span>
						</div>
						<div class="w-full h-4 bg-gray-100 border-2 border-black rounded-full overflow-hidden">
							<div 
								class="h-full bg-plum border-r-2 border-black transition-all duration-1000"
								style="width: {(genderStats.P / genderStats.totalP) * 100}%"
							></div>
						</div>
					</div>
				</div>

				<div class="mt-10 p-6 bg-primary/5 border-2 border-black border-dashed rounded-2xl">
					<p class="text-[0.6rem] font-bold leading-relaxed text-gray-500 uppercase italic">
						* Peserta yang belum melakukan absensi tidak akan muncul di halaman Discovery peserta lain.
					</p>
				</div>
			</div>

			<!-- Quick Instructions -->
			<div class="p-8 bg-black text-white rounded-[2rem] shadow-[8px_8px_0px_#1E293B]">
				<h3 class="font-black text-sm uppercase tracking-widest mb-6">Instruksi Scan</h3>
				<ul class="space-y-4 text-[0.65rem] font-bold text-white/70 uppercase tracking-wide">
					<li class="flex gap-3"><span class="text-primary">01</span> Gunakan kamera belakang untuk hasil terbaik.</li>
					<li class="flex gap-3"><span class="text-primary">02</span> Pastikan pencahayaan cukup terang.</li>
					<li class="flex gap-3"><span class="text-primary">03</span> Posisikan QR Pass di tengah kotak hijau.</li>
					<li class="flex gap-3"><span class="text-primary">04</span> Tunggu bunyi bip/notifikasi konfirmasi.</li>
				</ul>
			</div>
		</div>
	</div>
</div>

<style>
	#reader {
		border: none !important;
	}
	:global(#reader video) {
		object-fit: cover !important;
		border-radius: 1.5rem;
	}
	:global(#reader __dashboard) {
		display: none !important;
	}
</style>
