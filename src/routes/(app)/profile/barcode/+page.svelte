<script lang="ts">
	import { onboarding } from "$lib/features/auth/onboarding_store.svelte";
	import { goto } from "$app/navigation";

	const { data } = onboarding;
	const uniqueCode = "PDKT-2201-9080";

	function handleBack() {
		goto('/profile');
	}
</script>

<div class="barcode-page min-h-[100dvh] flex flex-col items-center justify-center p-8 max-w-[400px] mx-auto border-x-2 border-black bg-ghost-white">
	
	<!-- Pass Card (Flat Neobrutalist) -->
	<div class="w-full bg-white border-2 border-black rounded-xl overflow-hidden shadow-[8px_8px_0px_#1E293B]">
		<!-- Header -->
		<div class="bg-primary p-6 text-center border-b-2 border-black">
			<h2 class="text-white font-black text-xl uppercase tracking-widest italic">PDKT PASS</h2>
		</div>

		<!-- Body -->
		<div class="p-8 flex flex-col items-center text-center">
			<!-- User Photo -->
			<div class="w-28 h-28 rounded-xl bg-gray-50 border-2 border-black overflow-hidden mb-6">
				{#if data.photos && data.photos[0]}
					<img src={data.photos[0]} alt={data.nama} class="w-full h-full object-cover" />
				{:else}
					<div class="w-full h-full flex items-center justify-center bg-gray-50">
						<i class="ph ph-user text-5xl text-gray-200"></i>
					</div>
				{/if}
			</div>

			<!-- User Info -->
			<div class="mb-4">
				<h3 class="text-2xl font-black uppercase tracking-tight leading-none mb-2">{data.nama || 'Peserta'}</h3>
				<p class="text-[0.65rem] font-bold text-gray-500 uppercase tracking-[0.2em]">{data.desa || 'CENGKARENG'} • {data.gender === 'L' ? 'LAKI-LAKI' : 'PEREMPUAN'}</p>
			</div>

			<!-- Divider -->
			<div class="w-full border-t-2 border-black border-dashed my-6"></div>

			<!-- QR Code -->
			<div class="bg-white border-2 border-black p-4 inline-block mb-6 shadow-[4px_4px_0px_#A086D9]">
				<div class="w-40 h-40 grid grid-cols-10 grid-rows-10 gap-0.5">
					{#each Array(100) as _, i}
						<div class="w-full h-full {Math.random() > 0.45 ? 'bg-black' : 'bg-white'}"></div>
					{/each}
				</div>
			</div>

			<!-- Unique Code -->
			<div class="text-center">
				<div class="text-lg font-black tracking-[0.25em] text-black border-2 border-black px-4 py-1.5 bg-gray-50 inline-block">
					{uniqueCode}
				</div>
				<p class="text-[0.6rem] font-black text-gray-400 uppercase mt-3 tracking-widest">Digital ID Passport</p>
			</div>
		</div>

		<!-- Footer Status -->
		<div class="bg-black p-3 text-center">
			<span class="text-[0.6rem] font-black text-white uppercase tracking-[0.25em] flex items-center justify-center gap-2">
				<span class="w-1.5 h-1.5 bg-emerald-500 rounded-full"></span>
				Verified Session 2024
			</span>
		</div>
	</div>

	<!-- Back Button -->
	<button 
		class="mt-12 btn !bg-black !text-white w-full border-2 border-black shadow-[4px_4px_0px_#1E293B] active:shadow-none active:translate-x-1 active:translate-y-1 transition-all uppercase font-black tracking-widest text-[0.8rem]"
		onclick={handleBack}
	>
		<i class="ph-bold ph-arrow-left mr-2"></i> Back to Profile
	</button>
</div>

<style>
	.barcode-page {
		background-color: var(--color-ghost-white);
	}
</style>
