<script lang="ts">
	import PDrawer from "$lib/components/PDrawer.svelte";
	import PButton from "$lib/components/P-Button.svelte";
	import { supabase } from "$lib/supabase";
	import { toast } from "$lib/toast";
	import { onMount } from "svelte";

	let searchQuery = $state("");
	let isCreateModalOpen = $state(false);
	let loading = $state(true);
	let rooms = $state<any[]>([]);

	let newRoomName = $state("");
	let newRoomId = $state("");
	let lastRoomLocation = $state("");
	let newRoomLocation = $state("");

	// Suggestions for room names from beautiful Arabic words
	const nameSuggestions = [
		"Mawaddah", "Wisal", "Sakeenah", "Noor", "Yasmin", "Warda", "Hilal", 
		"Jamal", "Jannah", "Rayhan", "Salsabil", "Najm", "Fu'ad", "Hanan", 
		"Liqa'", "Amal", "Baha", "Qamar", "Anisa", "Sababah", "Uns", "Sila",
		"Hubb", "Wadd", "Hameem", "Ulfa", "Ittihad", "Anis", "Maleeh"
	];
	let quickSuggestions = $state<string[]>([]);

	function shuffleSuggestions() {
		const shuffled = [...nameSuggestions].sort(() => 0.5 - Math.random());
		quickSuggestions = shuffled.slice(0, 5);
	}

	function getSmallestAvailableRoomId() {
		const takenNumbers = new Set<number>();
		for (const r of rooms) {
			const match = r.id.match(/^RM-(\d+)$/i);
			if (match) {
				takenNumbers.add(parseInt(match[1], 10));
			}
		}
		let idNum = 1;
		while (takenNumbers.has(idNum)) {
			idNum++;
		}
		const padded = idNum.toString().padStart(2, '0');
		return `RM-${padded}`;
	}

	function selectQuickName(name: string) {
		newRoomName = `Bilik ${name}`;
		if (!newRoomId) {
			newRoomId = getSmallestAvailableRoomId();
		}
	}

	// Konfirmasi Selesai State
	let isFinishModalOpen = $state(false);
	let selectedRoom = $state<any>(null);
	let isSubmitting = $state(false);

	onMount(() => {
		loadData();
		shuffleSuggestions();
		const channel = supabase
			.channel("room-monitor")
			.on("postgres_changes", { event: "*", schema: "public", table: "romantic_rooms" }, () => loadData())
			.on("postgres_changes", { event: "*", schema: "public", table: "romantic_matches" }, () => loadData())
			.subscribe();

		return () => { supabase.removeChannel(channel); };
	});

	async function loadData() {
		loading = true;

		const { data, error } = await supabase
			.from("romantic_rooms")
			.select(`
            *,
            requester_id,
            target_id,
            requester:generus!romantic_rooms_requester_id_fkey(nama, jenis_kelamin),
            target:generus!romantic_rooms_target_id_fkey(nama, jenis_kelamin)
        `)
			.order("id");

		let rawData = data;
		if (error) {
			console.error("Room Load Error:", error);
			const { data: retryData } = await supabase
				.from("romantic_rooms")
				.select(`
				*,
				requester_id,
				target_id,
				requester:requester_id(nama, jenis_kelamin),
				target:target_id(nama, jenis_kelamin)
			`)
				.order("id");
			rawData = retryData;
		}

		const { data: queueData } = await supabase.from("romantic_queue").select("*");

		if (rawData) {
			rooms = rawData.map((r) => {
				const qMatch = queueData?.find(q =>
					(q.requester_id === r.requester_id && q.target_id === r.target_id) ||
					(q.requester_id === r.target_id && q.target_id === r.requester_id)
				);

				return {
					...r,
					status_pemanggil: qMatch?.status_requester || 'Waiting',
					status_dipanggil: qMatch?.status_direquest || 'Waiting',
					participants:
						r.status === "Terisi"
							? [
									r.requester || { nama: "Anonim", jenis_kelamin: "?" },
									r.target || { nama: "Anonim", jenis_kelamin: "?" },
								]
							: null,
					timeRemaining:
						r.status === "Terisi" && r.started_at
							? calculateElapsed(r.started_at)
							: "—",
					displayStatus: r.status,
				};
			});
		}
		
		// Set default lastRoomLocation based on last room's location
		if (!lastRoomLocation && rooms.length > 0) {
			const lastRoom = rooms[rooms.length - 1];
			if (lastRoom && lastRoom.lokasi) {
				lastRoomLocation = lastRoom.lokasi;
				newRoomLocation = lastRoomLocation;
			}
		}

		loading = false;
	}

	function handleFinishSession(room: any) {
		selectedRoom = room;
		isFinishModalOpen = true;
	}

	async function confirmFinishSession() {
		if (!selectedRoom || isSubmitting) return;
		isSubmitting = true;

		try {
			const { error: resultError } = await supabase.from("romantic_results").insert({
				requester_id: selectedRoom.requester_id,
				target_id: selectedRoom.target_id,
				room_id: selectedRoom.nama,
				outcome: "Selesai Sesi",
				session_duration_minutes: selectedRoom.started_at ? Math.floor((new Date().getTime() - new Date(selectedRoom.started_at).getTime()) / 60000) : 0
			});

			if (resultError) {
				toast.error("Gagal simpan laporan: " + resultError.message);
				isSubmitting = false;
				return;
			}

			const { error: roomError } = await supabase
				.from("romantic_rooms")
				.update({ status: "Kosong", requester_id: null, target_id: null, started_at: null })
				.eq("id", selectedRoom.id);

			if (roomError) {
				toast.error("Gagal mengosongkan bilik: " + roomError.message);
			} else {
				await supabase
					.from("romantic_queue")
					.update({ session_status: "end" })
					.match({ requester_id: selectedRoom.requester_id, target_id: selectedRoom.target_id, session_status: 'in-session' });

				toast.success(`Sesi di ${selectedRoom.nama} telah selesai.`);
				isFinishModalOpen = false;
				loadData();
			}
		} catch (err: any) {
			toast.error("Kesalahan sistem: " + err.message);
		} finally {
			isSubmitting = false;
		}
	}

	function calculateElapsed(startedAt: string) {
		const diff = Math.floor((new Date().getTime() - new Date(startedAt).getTime()) / 60000);
		return `${diff}m elapsed`;
	}

	async function handleCreateRoom() {
		if (!newRoomId || !newRoomName) return;

		const { error } = await supabase.from("romantic_rooms").insert({
			id: newRoomId,
			nama: newRoomName,
			lokasi: newRoomLocation,
			status: "Kosong",
		});

		if (error) {
			alert("Gagal membuat bilik: " + error.message);
			return;
		}

		lastRoomLocation = newRoomLocation;
		isCreateModalOpen = false;
		newRoomName = "";
		newRoomId = "";
		newRoomLocation = lastRoomLocation;
		loadData();
	}

	let now = $state(new Date());
	$effect(() => {
		const interval = setInterval(() => (now = new Date()), 60000);
		return () => clearInterval(interval);
	});

	async function handleDeleteRoom(room: any) {
		if (room.status === "Terisi") {
			toast.error("Tidak bisa menghapus bilik yang sedang digunakan!");
			return;
		}
		if (!confirm(`Hapus bilik ${room.nama}?`)) return;
		await supabase.from("romantic_rooms").delete().eq("id", room.id);
		loadData();
	}

	async function toggleRoomStatus(room: any) {
		if (room.status === "Terisi") {
			toast.error("Selesaikan sesi terlebih dahulu sebelum menonaktifkan bilik!");
			return;
		}
		const nextStatus = room.status === "Nonaktif" ? "Kosong" : "Nonaktif";
		await supabase.from("romantic_rooms").update({ status: nextStatus }).eq("id", room.id);
		loadData();
	}

	const filteredRooms = $derived(
		rooms.filter(
			(r) =>
				r.nama.toLowerCase().includes(searchQuery.toLowerCase()) ||
				r.id.toLowerCase().includes(searchQuery.toLowerCase()),
		),
	);

	const stats = $derived({
		active: rooms.filter((r) => r.status === "Terisi").length,
		available: rooms.filter((r) => r.status === "Kosong").length,
	});
</script>

<div class="space-y-6">
	<!-- Page Header -->
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-4">
		<div>
			<h2 class="text-2xl font-black tracking-tight text-black uppercase">Room Monitor</h2>
			<p class="text-[0.7rem] font-bold text-gray-500 uppercase tracking-wider mt-0.5">Live Monitoring for Matchmaking Sessions</p>
		</div>
		<div class="flex flex-wrap items-center gap-3">
			<!-- Quick stats pills -->
			<div class="flex items-center gap-1.5 px-3 py-1.5 bg-white border-2 border-black rounded-full shadow-[2px_2px_0px_#000]">
				<span class="w-2.5 h-2.5 bg-red-500 border border-black rounded-full animate-pulse"></span>
				<span class="text-[0.62rem] font-black text-black uppercase tracking-wider">{stats.active} Active</span>
			</div>
			<div class="flex items-center gap-1.5 px-3 py-1.5 bg-white border-2 border-black rounded-full shadow-[2px_2px_0px_#000]">
				<span class="w-2.5 h-2.5 bg-gray-400 border border-black rounded-full"></span>
				<span class="text-[0.62rem] font-black text-black uppercase tracking-wider">{stats.available} Available</span>
			</div>

			<!-- Search -->
			<div class="p-input flex items-center gap-2 py-1.5 px-3 shadow-[2px_2px_0px_#1E293B] w-44">
				<i class="ph-bold ph-magnifying-glass text-black text-sm"></i>
				<input
					type="text"
					placeholder="Cari bilik..."
					class="bg-transparent border-none outline-none text-xs w-full placeholder:text-gray-400 font-bold"
					bind:value={searchQuery}
				/>
			</div>

			<!-- Create button -->
			<button
				class="btn border-2 border-black bg-primary text-white shadow-[2px_2px_0px_#000] hover:bg-opacity-90 active:shadow-none active:translate-y-0.5 active:translate-x-0.5 font-black uppercase text-xs h-9 px-4 flex items-center gap-1.5 cursor-pointer"
				onclick={() => {
					isCreateModalOpen = true;
					if (!newRoomId) {
						newRoomId = getSmallestAvailableRoomId();
					}
					newRoomLocation = lastRoomLocation;
				}}
			>
				<i class="ph-bold ph-plus text-sm"></i> Tambah Bilik
			</button>
		</div>
	</header>

	<!-- Room Cards Grid -->
	<div class="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-3 gap-4">
		{#each filteredRooms as s}
			{@const isActive = s.status === 'Terisi'}
			{@const isOff = s.status === 'Nonaktif'}
			<div
				class="bg-white border-4 border-black rounded-2xl overflow-hidden flex flex-col transition-all duration-200
				{isOff ? 'opacity-50 shadow-none' : 'shadow-[6px_6px_0px_#000] hover:-translate-x-0.5 hover:-translate-y-0.5'}"
			>
				<!-- Top accent bar -->
				<div class="h-1.5 w-full {isActive ? 'bg-primary' : isOff ? 'bg-gray-300' : 'bg-black'}"></div>

				<div class="p-4 flex flex-col gap-3">
					<!-- Card Header: Room info + status badge -->
					<div class="flex items-center justify-between">
						<div class="flex items-center gap-2.5">
							<div class="w-8 h-8 border-2 border-black rounded-xl flex items-center justify-center shrink-0 {isActive ? 'bg-rose-100' : 'bg-gray-150'}">
								<i class="ph-bold {isActive ? 'ph-heart text-red-500' : 'ph-door text-black'} text-sm"></i>
							</div>
							<div>
								<h4 class="text-sm font-black text-black uppercase tracking-tight leading-tight">{s.nama}</h4>
								<p class="text-[0.55rem] font-bold text-gray-500 uppercase tracking-wider">ID: {s.id}</p>
							</div>
						</div>
						<span class="shrink-0 text-[0.55rem] font-black uppercase tracking-wider px-2 py-0.5 rounded-full border-2 border-black
							{isActive ? 'bg-red-105 text-black' :
							isOff ? 'bg-gray-100 text-gray-500' :
							'bg-emerald-100 text-black'}">
							{s.status}
						</span>
					</div>

					<!-- Participant slots — compact inner card -->
					<div class="bg-ghost-white border-2 border-black rounded-xl p-3 space-y-2">
						<!-- Slot 1: Pemanggil -->
						<div class="flex items-center gap-2">
							<div class="w-6 h-6 border-2 border-black rounded-lg flex items-center justify-center text-white text-[0.55rem] font-black shrink-0
								{s.participants?.[0]?.jenis_kelamin === 'L' ? 'bg-soft-periwinkle' : s.participants?.[0] ? 'bg-plum' : 'bg-gray-300'}">
								{s.participants?.[0]?.jenis_kelamin || '?'}
							</div>
							<div class="flex-1 min-w-0">
								<p class="text-[0.52rem] font-black text-gray-400 uppercase tracking-wider leading-none">Pemanggil</p>
								<p class="text-[0.75rem] font-black text-black uppercase truncate mt-0.5">{s.participants?.[0]?.nama || '—'}</p>
							</div>
							{#if s.status_pemanggil && s.status_pemanggil !== 'Waiting' && s.status_pemanggil !== 'Assigned'}
								<span class="text-[0.45rem] font-black uppercase px-1.5 py-0.5 border border-black bg-black text-white rounded-md shrink-0">{s.status_pemanggil}</span>
							{/if}
						</div>

						<!-- Heart divider -->
						<div class="flex items-center gap-2 px-1">
							<div class="flex-1 h-[2px] bg-black"></div>
							<i class="ph{isActive ? '-fill' : ''} ph-heart text-[0.7rem] {isActive ? 'text-red-500 animate-pulse' : 'text-black'}"></i>
							<div class="flex-1 h-[2px] bg-black"></div>
						</div>

						<!-- Slot 2: Dipanggil -->
						<div class="flex items-center gap-2">
							<div class="w-6 h-6 border-2 border-black rounded-lg flex items-center justify-center text-white text-[0.55rem] font-black shrink-0
								{s.participants?.[1]?.jenis_kelamin === 'L' ? 'bg-soft-periwinkle' : s.participants?.[1] ? 'bg-plum' : 'bg-gray-300'}">
								{s.participants?.[1]?.jenis_kelamin || '?'}
							</div>
							<div class="flex-1 min-w-0">
								<p class="text-[0.52rem] font-black text-gray-400 uppercase tracking-wider leading-none">Dipanggil</p>
								<p class="text-[0.75rem] font-black text-black uppercase truncate mt-0.5">{s.participants?.[1]?.nama || '—'}</p>
							</div>
							{#if s.status_dipanggil && s.status_dipanggil !== 'Waiting' && s.status_dipanggil !== 'Assigned'}
								<span class="text-[0.45rem] font-black uppercase px-1.5 py-0.5 border border-black bg-black text-white rounded-md shrink-0">{s.status_dipanggil}</span>
							{/if}
						</div>
					</div>

					<!-- Footer: elapsed time + action buttons -->
					<div class="flex items-center justify-between pt-1">
						<div class="flex items-center gap-1.5">
							<i class="ph-bold ph-clock text-black text-xs"></i>
							<span class="text-[0.62rem] font-black uppercase {isActive ? 'text-red-500' : 'text-black'}">{s.timeRemaining}</span>
						</div>

						<div class="flex items-center gap-1.5">
							{#if isActive}
								<button
									onclick={() => handleFinishSession(s)}
									class="px-2.5 py-1 bg-red-500 text-white border-2 border-black rounded-lg text-[0.58rem] font-black uppercase shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 transition-all cursor-pointer"
								>
									Selesaikan
								</button>
							{/if}
							<button
								onclick={() => toggleRoomStatus(s)}
								class="w-6.5 h-6.5 rounded-lg border-2 border-black bg-white hover:bg-gray-100 text-black flex items-center justify-center transition-all cursor-pointer"
								title="{isOff ? 'Aktifkan' : 'Nonaktifkan'}"
							>
								<i class="ph-bold {isOff ? 'ph-eye' : 'ph-eye-slash'} text-xs"></i>
							</button>
							<button
								onclick={() => handleDeleteRoom(s)}
								class="w-6.5 h-6.5 rounded-lg border-2 border-black bg-white hover:bg-red-105 text-black flex items-center justify-center transition-all cursor-pointer"
								title="Hapus"
							>
								<i class="ph-bold ph-trash text-xs"></i>
							</button>
						</div>
					</div>
				</div>
			</div>
		{/each}

		{#if filteredRooms.length === 0 && !loading}
			<div class="col-span-full py-16 flex flex-col items-center gap-3 text-center bg-white border-4 border-black rounded-2xl shadow-[6px_6px_0px_#000]">
				<div class="w-14 h-14 bg-gray-100 border-2 border-black rounded-2xl flex items-center justify-center">
					<i class="ph-bold ph-door text-black text-2xl"></i>
				</div>
				<p class="text-sm font-black text-black uppercase tracking-tight">Belum ada bilik ditemukan</p>
				<p class="text-xs text-gray-500 font-bold uppercase tracking-wider">Buat bilik baru dengan tombol "Tambah Bilik"</p>
			</div>
		{/if}
	</div>
</div>

<!-- Drawer: Create Room -->
<PDrawer
	isOpen={isCreateModalOpen}
	onClose={() => (isCreateModalOpen = false)}
	title="Tambah Bilik Baru"
>
	<div class="p-6 space-y-5 pb-12">
		<div class="p-form-group">
			<label class="p-label uppercase" for="roomName">Nama Bilik</label>
			<input
				type="text"
				id="roomName"
				list="arabicNames"
				class="p-input"
				placeholder="Contoh: Bilik Al-Jannah"
				bind:value={newRoomName}
			/>
			<datalist id="arabicNames">
				{#each nameSuggestions as name}
					<option value="Bilik {name}"></option>
				{/each}
			</datalist>
		</div>

		<div class="space-y-1.5">
			<span class="text-[0.55rem] font-black text-gray-400 uppercase tracking-wider block">Rekomendasi Nama (Klik untuk memilih):</span>
			<div class="flex flex-wrap gap-1.5">
				{#each quickSuggestions as name}
					<button
						type="button"
						onclick={() => selectQuickName(name)}
						class="px-2 py-1 bg-white border-2 border-black rounded-lg text-[0.55rem] font-black uppercase hover:bg-gray-100 transition-all shadow-[1px_1px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 cursor-pointer"
					>
						{name}
					</button>
				{/each}
				<button
					type="button"
					onclick={shuffleSuggestions}
					class="px-2 py-1 bg-yellow-100 border-2 border-black rounded-lg text-[0.55rem] font-black uppercase hover:bg-yellow-250 transition-all shadow-[1px_1px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 cursor-pointer flex items-center gap-1"
				>
					<i class="ph-bold ph-arrows-clockwise text-xs"></i> Acak
				</button>
			</div>
		</div>
		<div class="p-form-group">
			<label class="p-label uppercase" for="roomId">Room ID (Unique)</label>
			<input
				type="text"
				id="roomId"
				class="p-input"
				placeholder="Contoh: RM-05"
				bind:value={newRoomId}
			/>
		</div>
		<div class="p-form-group">
			<label class="p-label uppercase" for="location">Lokasi</label>
			<input
				type="text"
				id="location"
				class="p-input"
				placeholder="Contoh: Gedung A Lt. 2"
				bind:value={newRoomLocation}
			/>
		</div>

		<div class="bg-blue-50 border-2 border-black p-3.5 rounded-xl flex items-start gap-2.5 shadow-[2px_2px_0px_#000]">
			<i class="ph-bold ph-info text-black text-base mt-0.5 shrink-0"></i>
			<p class="text-[0.62rem] font-bold text-black uppercase tracking-wide leading-relaxed">Bilik baru akan otomatis tersedia untuk matchmaking setelah dibuat.</p>
		</div>

		<div class="pt-2">
			<button
				onclick={handleCreateRoom}
				class="wire-btn w-full shadow-[4px_4px_0px_#1E293B] active:translate-y-1 active:translate-x-1 active:shadow-none flex items-center justify-center gap-2 cursor-pointer"
			>
				<i class="ph-bold ph-check-circle"></i> Buat Bilik
			</button>
		</div>
	</div>
</PDrawer>

<!-- Drawer: Konfirmasi Selesai Sesi -->
<PDrawer
	isOpen={isFinishModalOpen}
	onClose={() => (isFinishModalOpen = false)}
	title="Akhiri Sesi Bilik"
>
	<div class="p-6 pb-12 space-y-6">
		<div class="text-center space-y-3">
			<div class="w-14 h-14 mx-auto bg-rose-100 border-2 border-black rounded-2xl flex items-center justify-center text-black shadow-[2px_2px_0px_#000]">
				<i class="ph-bold ph-hourglass-high text-2xl animate-pulse"></i>
			</div>
			<div>
				<h3 class="text-base font-black text-black uppercase tracking-tight">Akhiri Sesi {selectedRoom?.nama}?</h3>
				<p class="text-[0.65rem] font-bold text-gray-500 uppercase tracking-wider leading-relaxed mt-1.5">
					Bilik akan dikosongkan dan hasil sesi akan dicatat ke dalam laporan kecocokan.
				</p>
			</div>
		</div>

		<div class="grid grid-cols-1 gap-3">
			<button
				class="wire-btn w-full !bg-red-500 shadow-[4px_4px_0px_#1E293B] active:translate-y-1 active:translate-x-1 active:shadow-none flex items-center justify-center gap-2 cursor-pointer disabled:opacity-50"
				onclick={confirmFinishSession}
				disabled={isSubmitting}
			>
				{#if isSubmitting}
					<div class="w-4 h-4 border-2 border-white border-t-transparent rounded-full animate-spin"></div> Proses...
				{:else}
					<i class="ph-bold ph-check-circle text-base"></i> Ya, Selesaikan Sesi
				{/if}
			</button>

			<button
				class="btn w-full justify-center border-2 border-black shadow-[4px_4px_0px_#1E293B] active:translate-y-1 active:translate-x-1 active:shadow-none"
				onclick={() => (isFinishModalOpen = false)}
				disabled={isSubmitting}
			>
				Batalkan
			</button>
		</div>

		<div class="bg-amber-100 border-2 border-black p-3.5 rounded-xl shadow-[2px_2px_0px_#000]">
			<p class="text-[0.6rem] font-bold text-black uppercase text-center leading-relaxed">
				💡 Pastikan kedua peserta sudah menyelesaikan pembicaraan sebelum bilik dikosongkan.
			</p>
		</div>
	</div>
</PDrawer>
