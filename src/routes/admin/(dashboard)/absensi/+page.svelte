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

<div class="space-y-6 pb-20">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-4 px-2 md:px-0">
		<div>
			<h1 class="text-2xl font-black tracking-tight text-black leading-tight uppercase">
				Sistem Absensi
			</h1>
			<p class="text-xs text-gray-500 font-bold tracking-wider uppercase mt-1">
				Verifikasi Kehadiran & Aktivasi Katalog
			</p>
		</div>

		<div class="flex flex-col sm:flex-row gap-3 items-center">
			<div class="bg-white flex items-center gap-4 px-4 py-2 border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
				<div class="flex flex-col items-center">
					<span class="text-[0.55rem] font-black text-gray-400 uppercase tracking-wider">Hadir</span>
					<span class="text-lg font-black text-primary mt-0.5">{presentCount}</span>
				</div>
				<div class="w-[2px] h-6 bg-black"></div>
				<div class="flex flex-col items-center">
					<span class="text-[0.55rem] font-black text-gray-400 uppercase tracking-wider">Total</span>
					<span class="text-lg font-black text-black mt-0.5">{totalCount}</span>
				</div>
			</div>
			
			<button 
				onclick={isScanning ? stopScanner : startScanner}
				class="btn w-full sm:w-auto px-4 h-9 bg-primary text-white border-2 border-black rounded-lg text-xs font-black uppercase tracking-wider transition-all shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 flex items-center justify-center gap-2 cursor-pointer"
			>
				<i class="ph-bold {isScanning ? 'ph-stop-circle' : 'ph-scan'} text-lg"></i>
				{isScanning ? 'Hentikan Scan' : 'Mulai Scanning'}
			</button>
		</div>
	</header>

	<div class="grid grid-cols-1 lg:grid-cols-12 gap-5 px-2 md:px-0">
		<!-- Main Content -->
		<div class="lg:col-span-8 space-y-6">
			{#if isScanning}
				<div 
					class="w-full bg-slate-900 border-4 border-black rounded-2xl overflow-hidden shadow-[4px_4px_0px_#000] relative aspect-square max-w-md mx-auto"
					in:fade
				>
					<div id="reader" class="w-full h-full"></div>
					<div class="absolute inset-0 pointer-events-none border-[30px] border-slate-950/40">
						<div class="w-full h-full border-2 border-indigo-500 rounded-xl animate-pulse"></div>
					</div>
					<div class="absolute bottom-6 left-0 right-0 text-center">
						<p class="text-white font-black uppercase text-[0.6rem] tracking-widest bg-slate-955/80 border-2 border-white inline-block px-3.5 py-1.5 rounded-xl">Arahkan Kamera ke QR Pass</p>
					</div>
				</div>
			{:else}
				<!-- Search and List -->
				<div class="bg-white border-4 border-black rounded-2xl overflow-hidden shadow-[6px_6px_0px_#1E293B]">
					<!-- Manual Code Entry -->
					<div class="p-5 border-b-2 border-black bg-gray-50/50 flex flex-col gap-3">
						<label class="text-[0.6rem] font-black uppercase tracking-wider text-gray-500 flex items-center gap-2">
							<i class="ph-bold ph-keyboard text-sm"></i> Input Kode Unik Manual
						</label>
						<div class="flex gap-2">
							<div class="flex-1 flex items-center px-3 py-1.5 bg-white border-2 border-black rounded-lg shadow-[2px_2px_0px_#000]">
								<input 
									type="text" 
									placeholder="Ketik Kode Unik Peserta..." 
									class="bg-transparent border-none outline-none font-bold text-sm w-full placeholder:text-gray-400 text-black uppercase"
									bind:value={manualCode}
									onkeydown={(e) => e.key === 'Enter' && (markAttendanceByUnik(manualCode), manualCode = "")}
								/>
							</div>
							<button 
								onclick={() => (markAttendanceByUnik(manualCode), manualCode = "")}
								class="btn px-4 py-2 bg-primary text-white border-2 border-black rounded-lg text-xs font-black uppercase tracking-wider transition-all shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 cursor-pointer h-9"
							>
								CEK IN
							</button>
						</div>
					</div>

					<div class="p-4 border-b-2 border-black bg-gray-50/20 flex items-center gap-3">
						<i class="ph-bold ph-magnifying-glass text-black text-base"></i>
						<input 
							type="text" 
							placeholder="Cari Peserta untuk verifikasi manual..." 
							class="bg-transparent border-none outline-none font-bold text-xs w-full placeholder:text-gray-400 text-black uppercase"
							bind:value={searchQuery}
						/>
					</div>

					<div class="divide-y-2 divide-black max-h-[500px] overflow-y-auto">
						{#each filteredParticipants as p}
							<div class="p-4 flex items-center justify-between group hover:bg-gray-50 transition-colors">
								<div class="flex items-center gap-3">
									<div class="w-10 h-10 rounded-lg border-2 border-black bg-gray-55 overflow-hidden shrink-0 shadow-[1px_1px_0px_#000]">
										{#if p.foto}
											<img src={Array.isArray(p.foto) ? p.foto[0] : p.foto.split(',')[0]} alt="" class="w-full h-full object-cover"/>
										{:else}
											<div class="w-full h-full flex items-center justify-center text-gray-300">
												<i class="ph-fill ph-user text-xl"></i>
											</div>
										{/if}
									</div>
									<div>
										<h4 class="font-black text-black uppercase text-xs">{p.nama}</h4>
										<p class="text-[0.6rem] font-bold text-gray-500 uppercase tracking-wider mt-0.5">
											{p.daerah} • {p.nomor_peserta}
										</p>
									</div>
								</div>

								{#if p.isPresent}
									<div class="flex items-center gap-1.5 px-3 py-1.5 bg-emerald-100 border-2 border-black rounded-lg text-emerald-800 shadow-[1px_1px_0px_#000]">
										<i class="ph-bold ph-check-circle text-base"></i>
										<span class="text-[0.6rem] font-black uppercase tracking-wider">HADIR</span>
									</div>
								{:else}
									<button 
										onclick={() => executeAttendance(p)}
										class="btn px-3.5 py-1.5 bg-white border-2 border-black text-black rounded-lg font-black text-[0.65rem] uppercase tracking-wider transition-all shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 cursor-pointer"
									>
										TANDAI HADIR
									</button>
								{/if}
							</div>
						{:else}
							<div class="py-16 text-center opacity-30">
								<i class="ph-bold ph-users-three text-4xl text-black mb-2"></i>
								<p class="text-xs font-black uppercase tracking-wider text-black">Tidak ada peserta ditemukan</p>
							</div>
						{/each}
					</div>
				</div>
			{/if}
		</div>

		<!-- Stats Sidebar -->
		<div class="lg:col-span-4 space-y-6">
			<div class="bg-white border-4 border-black rounded-2xl p-6 shadow-[6px_6px_0px_#1E293B]">
				<h3 class="font-black uppercase tracking-wider text-[0.65rem] text-gray-400 mb-6 border-b-2 border-black pb-3">Distribusi Gender</h3>
				
				<div class="space-y-5">
					<!-- Laki-laki -->
					<div class="space-y-2">
						<div class="flex justify-between items-end">
							<span class="text-[0.65rem] font-black uppercase tracking-wider text-black flex items-center gap-1.5">
								<i class="ph-bold ph-gender-male text-soft-periwinkle text-base"></i> Laki-laki
							</span>
							<span class="text-xs font-black text-black">{genderStats.L} / {genderStats.totalL}</span>
						</div>
						<div class="w-full h-3.5 bg-gray-100 border-2 border-black rounded-full overflow-hidden">
							<div 
								class="h-full bg-soft-periwinkle rounded-full transition-all duration-1000 border-r-2 border-black"
								style="width: {genderStats.totalL ? (genderStats.L / genderStats.totalL) * 100 : 0}%"
							></div>
						</div>
					</div>

					<!-- Perempuan -->
					<div class="space-y-2">
						<div class="flex justify-between items-end">
							<span class="text-[0.65rem] font-black uppercase tracking-wider text-black flex items-center gap-1.5">
								<i class="ph-bold ph-gender-female text-plum text-base"></i> Perempuan
							</span>
							<span class="text-xs font-black text-black">{genderStats.P} / {genderStats.totalP}</span>
						</div>
						<div class="w-full h-3.5 bg-gray-100 border-2 border-black rounded-full overflow-hidden">
							<div 
								class="h-full bg-plum rounded-full transition-all duration-1000 border-r-2 border-black"
								style="width: {genderStats.totalP ? (genderStats.P / genderStats.totalP) * 100 : 0}%"
							></div>
						</div>
					</div>
				</div>

				<div class="mt-8 p-4 bg-white border-2 border-black border-dashed rounded-xl">
					<p class="text-[0.55rem] font-bold leading-relaxed text-gray-500 uppercase tracking-wider">
						* Peserta yang belum melakukan absensi tidak akan muncul di halaman Discovery peserta lain.
					</p>
				</div>
			</div>

			<!-- Quick Instructions -->
			<div class="p-6 bg-black border-4 border-black text-white rounded-2xl shadow-[6px_6px_0px_#1E293B]">
				<h3 class="font-black text-xs uppercase tracking-wider mb-4">Instruksi Scan</h3>
				<ul class="space-y-3.5 text-[0.6rem] font-bold text-gray-400 uppercase tracking-wider leading-relaxed">
					<li class="flex gap-2.5"><span class="text-primary font-black">01</span> Gunakan kamera belakang untuk hasil terbaik.</li>
					<li class="flex gap-2.5"><span class="text-primary font-black">02</span> Pastikan pencahayaan cukup terang.</li>
					<li class="flex gap-2.5"><span class="text-primary font-black">03</span> Posisikan QR Pass di tengah kotak hijau.</li>
					<li class="flex gap-2.5"><span class="text-primary font-black">04</span> Tunggu bunyi bip/notifikasi konfirmasi.</li>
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
		border-radius: 1rem;
	}
	:global(#reader __dashboard) {
		display: none !important;
	}
</style>
