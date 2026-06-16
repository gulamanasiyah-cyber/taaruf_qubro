<script lang="ts">
	import PDrawer from "$lib/components/PDrawer.svelte";
	import PButton from "$lib/components/P-Button.svelte";
	import { supabase } from "$lib/supabase";
	import { onMount } from "svelte";
	import { toast } from "$lib/toast";

	let isAssignModalOpen = $state(false);
	let selectedPair = $state<any>(null);
	let queue = $state<any[]>([]);
	let availableRooms = $state<any[]>([]);
	let loading = $state(true);

	onMount(() => {
		loadData();
		const channel = supabase
			.channel("queue-updates")
			.on(
				"postgres_changes",
				{ event: "*", schema: "public", table: "romantic_queue" },
				() => loadData(),
			)
			.on(
				"postgres_changes",
				{ event: "*", schema: "public", table: "romantic_rooms" },
				() => loadData(),
			)
			.subscribe();

		return () => {
			supabase.removeChannel(channel);
		};
	});

	async function loadData() {
		loading = true;
		const [{ data: qData, error: qError }, { data: rData }] =
			await Promise.all([
				supabase
					.from("romantic_queue")
					.select(
						`
				*,
				requester:generus!romantic_queue_requester_id_fkey(id, nama, jenis_kelamin, nomor_unik),
				target:generus!romantic_queue_target_id_fkey(id, nama, jenis_kelamin, nomor_unik)
			`,
					)
					.eq("status_requester", "Waiting")
					.order("created_at", { ascending: true }),
				supabase
					.from("romantic_rooms")
					.select("*")
					.eq("status", "Kosong"),
			]);

		if (qError) {
			console.error("Queue Load Error:", qError);
			// Fallback to simpler join if constraint name is different
			const { data: retryData } = await supabase
				.from("romantic_queue")
				.select(
					`
				*,
				requester:requester_id(id, nama, jenis_kelamin, nomor_unik),
				target:target_id(id, nama, jenis_kelamin, nomor_unik)
			`,
				)
				.eq("status_requester", "Waiting")
				.order("created_at", { ascending: true });
			queue = retryData || [];
		} else {
			queue = qData || [];
		}

		availableRooms = rData || [];
		loading = false;
	}

	function openAssignModal(pair: any) {
		selectedPair = pair;
		isAssignModalOpen = true;
	}

	// Di dalam script Antrian
	async function handleAssign(roomId: string) {
		if (!selectedPair) return;

		// 1. Update Bilik: Masukkan data pasangan langsung ke baris bilik tersebut
		const { error: roomError } = await supabase
			.from("romantic_rooms")
			.update({
				status: "Terisi",
				requester_id: selectedPair.requester_id,
				target_id: selectedPair.target_id,
				started_at: new Date().toISOString(),
			})
			.eq("id", roomId);

		if (roomError) {
			alert("Gagal update bilik: " + roomError.message);
			return;
		}

		// 2. Update Antrian: Tandai sudah diproses & sedang sesi
		await supabase
			.from("romantic_queue")
			.update({ 
				status_requester: "Assigned",
				status_direquest: "Assigned",
				session_status: "in-session"
			})
			.eq("id", selectedPair.id);

		isAssignModalOpen = false;
		loadData();
	}

	function getGenderStyles(gender: string) {
		return gender === "L" ? "bg-soft-periwinkle" : "bg-plum";
	}

	function calculateWaitTime(createdAt: string) {
		const mins = Math.floor(
			(new Date().getTime() - new Date(createdAt).getTime()) / 60000,
		);
		return `Wait ${mins}m`;
	}
</script>

<div class="space-y-6">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-4 px-2 md:px-0 mb-6">
		<div>
			<h2 class="text-2xl font-black tracking-tight text-black uppercase">Antrian Romantic Room</h2>
			<p class="text-xs text-gray-500 font-bold tracking-wider uppercase mt-1">Manage waiting list and room assignments</p>
		</div>
		<div class="flex flex-col sm:flex-row gap-3 w-full sm:w-auto">
			<a
				href="/admin/romantic-room"
				class="btn border-2 border-black shadow-[2px_2px_0px_#000] hover:bg-gray-100 text-xs font-black uppercase py-2 px-4 flex items-center justify-center gap-1.5 h-9"
			>
				<i class="ph-bold ph-arrow-left text-sm"></i> Back to Rooms
			</a>
		</div>
	</header>

	<!-- Queue Table -->
	<div class="bg-white border-4 border-black rounded-2xl shadow-[6px_6px_0px_#1E293B] overflow-hidden">
		<div class="p-5 border-b-4 border-black bg-gray-50 flex items-center justify-between">
			<h4 class="text-sm font-black text-black uppercase tracking-tight">Daftar Tunggu Pasangan</h4>
			<div class="flex items-center gap-2.5">
				<div class="w-2.5 h-2.5 border border-black rounded-full bg-emerald-500 animate-pulse"></div>
				<span class="text-[0.55rem] font-black text-black uppercase tracking-wider">Live Updates</span>
			</div>
		</div>

		<!-- Desktop Table View -->
		<div class="hidden lg:block overflow-x-auto">
			<table class="w-full text-left border-collapse">
				<thead>
					<tr class="border-b-2 border-black bg-gray-100 text-black">
						<th class="px-6 py-4 text-[0.6rem] font-black uppercase tracking-wider">Pemanggil</th>
						<th class="px-6 py-4 text-[0.6rem] font-black uppercase tracking-wider">Dipanggil</th>
						<th class="px-6 py-4 text-[0.6rem] font-black uppercase tracking-wider">Wait Time</th>
						<th class="px-6 py-4 text-[0.6rem] font-black uppercase tracking-wider text-right">Action</th>
					</tr>
				</thead>
				<tbody class="divide-y-2 divide-black">
					{#each queue as item}
						<tr class="hover:bg-gray-50 transition-colors">
							<td class="px-6 py-4">
								<div class="flex items-center gap-3">
									<div class="w-8 h-8 rounded-full border-2 border-black flex items-center justify-center text-white text-xs font-black shrink-0 shadow-[1px_1px_0px_#000] {item.requester.jenis_kelamin === 'L' ? 'bg-soft-periwinkle' : 'bg-plum'}">
										{item.requester.jenis_kelamin}
									</div>
									<p class="font-black text-black uppercase text-xs">{item.requester.nama}</p>
								</div>
							</td>
							<td class="px-6 py-4">
								<div class="flex items-center gap-3">
									<div class="w-8 h-8 rounded-full border-2 border-black flex items-center justify-center text-white text-xs font-black shrink-0 shadow-[1px_1px_0px_#000] {item.target.jenis_kelamin === 'L' ? 'bg-soft-periwinkle' : 'bg-plum'}">
										{item.target.jenis_kelamin}
									</div>
									<p class="font-black text-black uppercase text-xs">{item.target.nama}</p>
								</div>
							</td>
							<td class="px-6 py-4">
								<span class="text-xs font-black text-gray-500 uppercase">{calculateWaitTime(item.created_at)}</span>
							</td>
							<td class="px-6 py-4 text-right">
								<button class="btn px-3.5 py-1.5 bg-primary text-white border-2 border-black rounded-lg font-black text-[0.65rem] uppercase tracking-wider shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5" onclick={() => openAssignModal(item)}>
									Assign Room
								</button>
							</td>
						</tr>
					{:else}
						<tr>
							<td colspan="4" class="px-6 py-16 text-center opacity-30">
								<p class="text-sm font-black uppercase tracking-wider text-black">Tidak ada antrian</p>
							</td>
						</tr>
					{/each}
				</tbody>
			</table>
		</div>

		<!-- Mobile Card View -->
		<div class="lg:hidden divide-y-2 divide-black">
			{#each queue as item}
				<div class="p-5 space-y-4 bg-white">
					<div class="flex items-center justify-between">
						<span class="text-[0.55rem] font-black text-black uppercase tracking-wider px-2.5 py-0.5 bg-white border-2 border-black rounded-full shadow-[1px_1px_0px_#000]">
							{calculateWaitTime(item.created_at)}
						</span>
						<button 
							class="btn px-3.5 py-1.5 bg-primary text-white border-2 border-black rounded-lg text-[0.6rem] font-black uppercase tracking-wider shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5"
							onclick={() => openAssignModal(item)}
						>
							Assign Room
						</button>
					</div>
					
					<div class="flex items-center gap-4 justify-center py-2 bg-ghost-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
						<div class="flex flex-col items-center gap-1.5 text-center w-1/2">
							<div class="w-10 h-10 border-2 border-black rounded-full flex items-center justify-center text-white text-xs font-black shadow-[1px_1px_0px_#000] {item.requester.jenis_kelamin === 'L' ? 'bg-soft-periwinkle' : 'bg-plum'}">
								{item.requester.jenis_kelamin}
							</div>
							<p class="font-black text-black uppercase text-xs truncate max-w-[90px]">{item.requester.nama}</p>
							<p class="text-[0.5rem] font-bold text-gray-400 uppercase tracking-wider">Pemanggil</p>
						</div>

						<i class="ph-fill ph-heart text-red-500 text-sm shrink-0 opacity-40 animate-pulse"></i>

						<div class="flex flex-col items-center gap-1.5 text-center w-1/2">
							<div class="w-10 h-10 border-2 border-black rounded-full flex items-center justify-center text-white text-xs font-black shadow-[1px_1px_0px_#000] {item.target.jenis_kelamin === 'L' ? 'bg-soft-periwinkle' : 'bg-plum'}">
								{item.target.jenis_kelamin}
							</div>
							<p class="font-black text-black uppercase text-xs truncate max-w-[90px]">{item.target.nama}</p>
							<p class="text-[0.5rem] font-bold text-gray-400 uppercase tracking-wider">Target</p>
						</div>
					</div>
				</div>
			{:else}
				<div class="px-6 py-16 text-center opacity-30">
					<p class="text-xs font-black uppercase tracking-wider text-black">Tidak ada antrian</p>
				</div>
			{/each}
		</div>
	</div>
</div>

<!-- Modal: Assign Pair to Room -->
<PDrawer
	isOpen={isAssignModalOpen}
	onClose={() => (isAssignModalOpen = false)}
	title="Assign to Room"
>
	{#if selectedPair}
		<div class="p-6 space-y-8 pb-12">
			<!-- Pair Preview -->
			<div class="bg-ghost-white border-2 border-black p-5 rounded-xl shadow-[2px_2px_0px_#000]">
				<p class="text-[0.55rem] font-black text-black uppercase tracking-wider mb-4 text-center">Selected Pairing</p>
				<div class="flex items-center justify-center gap-6">
					<div class="text-center">
						<div class="w-10 h-10 border-2 border-black rounded-full flex items-center justify-center text-white font-black mx-auto mb-2 shadow-[1px_1px_0px_#000] {getGenderStyles(selectedPair.requester.jenis_kelamin)}">
							{selectedPair.requester.jenis_kelamin}
						</div>
						<p class="text-[0.65rem] font-black text-black uppercase max-w-[70px] truncate">{selectedPair.requester.nama}</p>
					</div>
					<i class="ph-fill ph-heart text-red-500 text-xl animate-pulse"></i>
					<div class="text-center">
						<div class="w-10 h-10 border-2 border-black rounded-full flex items-center justify-center text-white font-black mx-auto mb-2 shadow-[1px_1px_0px_#000] {getGenderStyles(selectedPair.target.jenis_kelamin)}">
							{selectedPair.target.jenis_kelamin}
						</div>
						<p class="text-[0.65rem] font-black text-black uppercase max-w-[70px] truncate">{selectedPair.target.nama}</p>
					</div>
				</div>
			</div>

			<!-- Room Selection -->
			<div class="space-y-4">
				<h5 class="text-[0.6rem] font-black uppercase tracking-wider text-gray-400">Available Rooms</h5>
				<div class="grid grid-cols-1 gap-3">
					{#each availableRooms as room}
						<button
							class="w-full p-4 border-2 border-black rounded-xl bg-white flex items-center justify-between group hover:bg-gray-50 shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 transition-all cursor-pointer"
							onclick={() => handleAssign(room.id)}
						>
							<div class="text-left">
								<p class="text-[0.55rem] font-black text-gray-400 uppercase tracking-wider">{room.id}</p>
								<p class="text-sm font-black text-black uppercase mt-0.5">{room.nama}</p>
							</div>
							<div class="w-8 h-8 bg-white border-2 border-black rounded-lg flex items-center justify-center text-black group-hover:bg-primary group-hover:text-white transition-all">
								<i class="ph-bold ph-arrow-right text-base"></i>
							</div>
						</button>
					{/each}
				</div>
			</div>

			{#if availableRooms.length === 0}
				<div class="text-center py-8 bg-ghost-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
					<i class="ph-bold ph-ghost text-2xl text-black mb-2"></i>
					<p class="text-[0.65rem] font-black uppercase tracking-wider text-black">No rooms available right now</p>
				</div>
			{/if}
		</div>
	{/if}
</PDrawer>
