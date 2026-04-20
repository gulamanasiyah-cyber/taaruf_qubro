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
	let newRoomLocation = $state("");
	
	// Konfirmasi Selesai State
	let isFinishModalOpen = $state(false);
	let selectedRoom = $state<any>(null);
	let isSubmitting = $state(false);

	onMount(() => {
		loadData();
		const channel = supabase
			.channel("room-monitor")
			.on(
				"postgres_changes",
				{ event: "*", schema: "public", table: "romantic_rooms" },
				() => loadData(),
			)
			.on(
				"postgres_changes",
				{ event: "*", schema: "public", table: "romantic_matches" },
				() => loadData(),
			)
			.subscribe();

		return () => {
			supabase.removeChannel(channel);
		};
	});

	async function loadData() {
		loading = true;

		// Ambil data bilik sekaligus join ke tabel generus
		const { data, error } = await supabase
			.from("romantic_rooms")
			.select(
				`
            *,
            requester_id,
            target_id,
            requester:generus!romantic_rooms_requester_id_fkey(nama, jenis_kelamin),
            target:generus!romantic_rooms_target_id_fkey(nama, jenis_kelamin)
        `,
			)
			.order("id");

		let rawData = data;
		if (error) {
			console.error("Room Load Error:", error);
			// Fallback: Try simple select without explicit join names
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

		// Ambil preferensi dari queue untuk memantau status 'vibe' mereka
		const { data: queueData } = await supabase.from("romantic_queue").select("*");
		
		if (rawData) {
			rooms = rawData.map((r) => {
				// Cari data status dari queue
				const qMatch = queueData?.find(q => 
					(q.requester_id === r.requester_id && q.target_id === r.target_id) ||
					(q.requester_id === r.target_id && q.target_id === r.requester_id)
				);

				return {
					...r,
					status_pemanggil: qMatch?.status_requester || 'Waiting',
					status_dipanggil: qMatch?.status_direquest || 'Waiting',
					// Urutan: Slot 0 = Pemanggil, Slot 1 = Target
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
							: "Waiting",
					displayStatus: r.status,
				};
			});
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
			// 1. Simpan hasil ke romantic_results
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

			// 2. Kosongkan Bilik
			const { error: roomError } = await supabase
				.from("romantic_rooms")
				.update({
					status: "Kosong",
					requester_id: null,
					target_id: null,
					started_at: null,
				})
				.eq("id", selectedRoom.id);

			if (roomError) {
				toast.error("Gagal mengosongkan bilik: " + roomError.message);
			} else {
				// 3. Update Status di Queue menjadi 'end' agar peserta bisa menilai
				// Pastikan mencari yang statusnya memang sedang 'in-session' agar akurat
				await supabase
					.from("romantic_queue")
					.update({ session_status: "end" })
					.match({ 
						requester_id: selectedRoom.requester_id, 
						target_id: selectedRoom.target_id,
						session_status: 'in-session'
					});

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
		const diff = Math.floor(
			(new Date().getTime() - new Date(startedAt).getTime()) / 60000,
		);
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

		isCreateModalOpen = false;
		newRoomName = "";
		newRoomId = "";
		newRoomLocation = "";
		loadData();
	}

	// Update Elapsed Time secara Real-time tiap menit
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
		await supabase
			.from("romantic_rooms")
			.update({ status: nextStatus })
			.eq("id", room.id);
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

<div class="space-y-10">
	<header
		class="flex flex-col lg:flex-row lg:items-center justify-between gap-6 pb-4 border-b-2 border-black/5"
	>
		<div class="text-center lg:text-left">
			<h2 class="text-2xl md:text-3xl font-black uppercase tracking-tight">
				Room Monitor
			</h2>
			<p
				class="text-[0.65rem] md:text-[0.75rem] font-bold text-gray-500 uppercase tracking-widest mt-1"
			>
				Live Monitoring for Matchmaking Sessions
			</p>
		</div>
		<div class="flex flex-col sm:flex-row items-center gap-3 w-full lg:max-w-2xl px-4 md:px-0">
			<div
				class="p-input !py-3 !px-5 flex items-center gap-4 !w-full lg:!w-72"
			>
				<i class="ph-bold ph-magnifying-glass text-gray-400 text-lg"></i>
				<input
					type="text"
					placeholder="Cari Bilik..."
					class="bg-transparent border-none outline-none font-bold text-[0.85rem] w-full placeholder:text-gray-300"
					bind:value={searchQuery}
				/>
			</div>
			<button
				class="w-full sm:w-auto btn !bg-primary !text-white border-2 border-black font-black uppercase tracking-widest text-[0.7rem] px-6 h-14 transition-all active:translate-y-1"
				onclick={() => (isCreateModalOpen = true)}
			>
				<i class="ph-bold ph-plus-circle mr-2 text-xl"></i> Create Room
			</button>
		</div>
	</header>

	<div class="grid grid-cols-1 md:grid-cols-2 gap-6 px-4 md:px-0">
		{#each filteredRooms as s}
			<div
				class="bg-white border-4 border-black p-5 md:p-6 shadow-[6px_6px_0px_#1E293B] md:shadow-[8px_8px_0px_#1E293B] flex flex-col justify-between group {s.status ===
				'Nonaktif'
					? 'opacity-50'
					: ''}"
			>
				<!-- Header Bilik -->
				<div class="flex justify-between items-start mb-8">
					<div>
						<h4 class="text-xl font-black uppercase">{s.nama}</h4>
						<p class="text-[0.7rem] font-bold text-gray-400 uppercase tracking-widest mt-1">ID: {s.id}</p>
					</div>
					<span
						class="px-2 py-1 text-[0.6rem] font-black uppercase border-2 border-black {s.status ===
						'Terisi'
							? 'bg-green-400'
							: 'bg-gray-100'}"
					>
						{s.status}
					</span>
				</div>

				<!-- Detail Pasangan (Bentuk Awal) -->
				<div class="space-y-4 mb-8">
					<!-- Slot 1: Pemanggil (Atas) -->
					<div class="flex items-center gap-3">
						<div class="w-10 h-10 rounded-full border-2 border-black flex items-center justify-center text-white text-[0.7rem] font-black 
							{s.participants?.[0]?.jenis_kelamin === 'L' ? 'bg-soft-periwinkle' : 'bg-plum'}">
							{s.participants?.[0]?.jenis_kelamin || '?'}
						</div>
						<div>
							<div class="flex items-center gap-2">
								<p class="text-[0.55rem] font-black text-gray-400 uppercase tracking-widest mb-0.5">Pemanggil</p>
								{#if s.status_pemanggil && s.status_pemanggil !== 'Waiting' && s.status_pemanggil !== 'Assigned'}
									<span class="px-1.5 py-0.5 bg-black text-white text-[0.45rem] font-black uppercase rounded">{s.status_pemanggil}</span>
								{/if}
							</div>
							<span class="text-[0.85rem] font-black uppercase">{s.participants?.[0]?.nama || '-'}</span>
						</div>
					</div>
					
					{#if s.status === "Terisi"}
						<div class="flex items-center gap-6 px-2">
							<div class="w-0.5 h-4 bg-gray-200"></div>
							<i class="ph-fill ph-heart text-plum text-xl animate-pulse"></i>
						</div>
					{:else}
						<div class="flex items-center gap-6 px-2 opacity-20">
							<div class="w-0.5 h-4 bg-gray-200"></div>
							<i class="ph ph-heart text-gray-300 text-xl"></i>
						</div>
					{/if}

					<!-- Slot 2: Dipanggil (Bawah) -->
					<div class="flex items-center gap-3">
						<div class="w-10 h-10 rounded-full border-2 border-black flex items-center justify-center text-white text-[0.7rem] font-black 
							{s.participants?.[1]?.jenis_kelamin === 'L' ? 'bg-soft-periwinkle' : 'bg-plum'}">
							{s.participants?.[1]?.jenis_kelamin || '?'}
						</div>
						<div>
							<div class="flex items-center gap-2">
								<p class="text-[0.55rem] font-black text-gray-400 uppercase tracking-widest mb-0.5">Dipanggil</p>
								{#if s.status_dipanggil && s.status_dipanggil !== 'Waiting' && s.status_dipanggil !== 'Assigned'}
									<span class="px-1.5 py-0.5 bg-black text-white text-[0.45rem] font-black uppercase rounded">{s.status_dipanggil}</span>
								{/if}
							</div>
							<span class="text-[0.85rem] font-black uppercase">{s.participants?.[1]?.nama || '-'}</span>
						</div>
					</div>
				</div>

				<!-- Footer Bilik & Control -->
				<div class="pt-6 border-t-2 border-black border-dashed flex items-center justify-between">
					<div>
						<p class="text-[0.6rem] font-black text-gray-400 uppercase tracking-widest">Time Elapsed</p>
						<p class="text-lg font-black {s.status === 'Terisi' ? 'text-primary' : 'text-gray-300'}">
							{s.timeRemaining}
						</p>
					</div>
					
					<div class="flex gap-2">
						{#if s.status === "Terisi"}
							<button 
								onclick={() => handleFinishSession(s)}
								class="px-4 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-green-400 hover:bg-green-500 font-black text-[0.65rem] uppercase tracking-widest shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 transition-all"
							>
								Selesaikan
							</button>
						{/if}
						<button
							onclick={() => toggleRoomStatus(s)}
							class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-white hover:bg-gray-100 transition-all shadow-[2px_2px_0px_#000] active:shadow-none"
						>
							<i class="ph-bold {s.status === 'Nonaktif' ? 'ph-eye' : 'ph-eye-slash'}"></i>
						</button>
						<button
							onclick={() => handleDeleteRoom(s)}
							class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-white hover:bg-red-100 text-red-500 shadow-[2px_2px_0px_#000] active:shadow-none"
						>
							<i class="ph-bold ph-trash"></i>
						</button>
					</div>
				</div>
			</div>
		{/each}
	</div>
</div>

<!-- Modal: Create Room -->
<PDrawer
	isOpen={isCreateModalOpen}
	onClose={() => (isCreateModalOpen = false)}
	title="Add New Bilik"
>
	<div class="p-10 space-y-8 pb-16">
		<div class="p-form-group">
			<label class="p-label uppercase text-xs"
				>Nama Bilik / Room Name</label
			>
			<input
				type="text"
				class="p-input !bg-gray-50 focus:!bg-white"
				placeholder="Contoh: Bilik Al-Jannah"
				bind:value={newRoomName}
			/>
		</div>
		<div class="p-form-group">
			<label class="p-label uppercase text-xs">Room ID (Unique)</label>
			<input
				type="text"
				class="p-input !bg-gray-50 focus:!bg-white"
				placeholder="Contoh: RM-05"
				bind:value={newRoomId}
			/>
		</div>
		<div class="p-form-group">
			<label class="p-label uppercase text-xs"
				>Lokasi / Detail Tempat</label
			>
			<input
				type="text"
				class="p-input !bg-gray-50 focus:!bg-white"
				placeholder="Contoh: Gedung A Lt. 2"
				bind:value={newRoomLocation}
			/>
		</div>

		<div
			class="bg-gray-50 border-2 border-dashed border-black/10 p-6 rounded-2xl flex items-center gap-4"
		>
			<i class="ph-bold ph-info text-2xl text-gray-400"></i>
			<p
				class="text-[0.7rem] font-bold text-gray-400 leading-relaxed uppercase tracking-wider"
			>
				Bilik baru akan otomatis tersedia untuk matchmaking setelah
				dibuat.
			</p>
		</div>

		<div class="pt-6">
			<PButton variant="primary" fullWidth onclick={handleCreateRoom}>
				SIMPAN & CREATE ROOM <i class="ph-bold ph-check-circle ml-2"
				></i>
			</PButton>
		</div>
	</div>
</PDrawer>

<!-- Modal Konfirmasi Selesai Sesi -->
<PDrawer
	isOpen={isFinishModalOpen}
	onClose={() => (isFinishModalOpen = false)}
	title="Akhiri Sesi Bilik"
>
	<div class="p-8 pb-16 space-y-8">
		<div class="text-center space-y-4">
			<div class="w-20 h-20 mx-auto bg-primary/10 border-4 border-black rounded-3xl flex items-center justify-center shadow-[4px_4px_0px_#000]">
				<i class="ph-bold ph-hourglass-high text-4xl text-primary animate-pulse"></i>
			</div>
			<div>
				<h3 class="text-xl font-black uppercase text-black">Akhiri Sesi {selectedRoom?.nama}?</h3>
				<p class="text-[0.65rem] font-bold text-gray-400 uppercase tracking-widest leading-relaxed">
					Bilik akan dikosongkan dan hasil sesi akan dicatat <br/> ke dalam laporan kecocokan.
				</p>
			</div>
		</div>

		<div class="grid grid-cols-1 gap-4">
			<button 
				class="btn !bg-primary !text-white border-2 border-black font-black uppercase tracking-widest text-[0.75rem] py-5 shadow-[4px_4px_0px_#000] active:translate-y-1 active:shadow-none transition-all flex items-center justify-center gap-3"
				onclick={confirmFinishSession}
				disabled={isSubmitting}
			>
				{#if isSubmitting}
					<div class="w-5 h-5 border-2 border-white border-t-transparent rounded-full animate-spin"></div>
					PROSES...
				{:else}
					<i class="ph-bold ph-check-circle text-xl"></i> YA, SELESAIKAN SESI
				{/if}
			</button>

			<button 
				class="btn !bg-white !text-black border-2 border-black font-black uppercase tracking-widest text-[0.75rem] py-5 shadow-[4px_4px_0px_#000] active:translate-y-1 active:shadow-none transition-all"
				onclick={() => (isFinishModalOpen = false)}
				disabled={isSubmitting}
			>
				BATALKAN
			</button>
		</div>

		<div class="bg-gray-50 border-2 border-black border-dashed p-4 rounded-xl">
			<p class="text-[0.6rem] font-bold text-gray-400 uppercase text-center leading-relaxed">
				💡 Pastikan kedua peserta sudah menyelesaikan pembicaraan sebelum bilik dikosongkan.
			</p>
		</div>
	</div>
</PDrawer>
