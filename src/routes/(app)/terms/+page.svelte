<script lang="ts">
	import { goto } from "$app/navigation";
	import PButton from "$lib/components/P-Button.svelte";

	function handleBack() {
		history.back();
	}
</script>

<div class="terms-page min-h-[100dvh] flex flex-col bg-ghost-white p-8 max-w-[400px] mx-auto border-x-2 border-black">
	<!-- Header -->
	<div class="pt-8 pb-10">
		<button 
			onclick={handleBack}
			class="w-12 h-12 rounded-xl border-2 border-black flex items-center justify-center bg-white shadow-[2px_2px_0px_#1E293B] active:shadow-none active:translate-x-0.5 active:translate-y-0.5 transition-all mb-8"
		>
			<i class="ph ph-arrow-left text-xl"></i>
		</button>
		<h1 class="text-4xl font-black uppercase tracking-tighter leading-none mb-4 italic">Terms &<br/>Policy.</h1>
		<p class="text-xs font-bold text-gray-500 uppercase tracking-[0.2em]">PDKT 2.0 User Agreement</p>
	</div>

	<!-- Content -->
	<div class="flex-1 space-y-10 pb-20">
		<!-- Terms section -->
		<section class="space-y-4">
			<h2 class="text-lg font-black uppercase flex items-center gap-3">
				<span class="w-8 h-8 bg-soft-periwinkle border-2 border-black rounded-lg flex items-center justify-center text-white text-xs">01</span>
				Terms of Service
			</h2>
			<div class="p-card bg-white border-4 border-black p-6 rounded-[2rem] shadow-[6px_6px_0px_#1E293B]">
				<p class="text-[0.7rem] font-bold text-gray-600 leading-relaxed uppercase">
					Aplikasi PDKT 2.0 dirancang untuk memfasilitasi silaturahim antar generus. Dengan menggunakan platform ini, Anda setuju untuk:
				</p>
				<ul class="mt-4 space-y-3">
					<li class="flex items-start gap-2">
						<i class="ph-bold ph-check-circle text-primary mt-0.5"></i>
						<span class="text-[0.65rem] font-black text-black">Bersedia dipilih untuk melakukan komunikasi singkat dengan peserta lainnya yang memanggil Anda.</span>
					</li>
					<li class="flex items-start gap-2">
						<i class="ph-bold ph-check-circle text-primary mt-0.5"></i>
						<span class="text-[0.65rem] font-black text-black">Memberikan informasi yang jujur dan akurat.</span>
					</li>
					<li class="flex items-start gap-2">
						<i class="ph-bold ph-check-circle text-primary mt-0.5"></i>
						<span class="text-[0.65rem] font-black text-black">Menghormati privasi sesama peserta.</span>
					</li>
					<li class="flex items-start gap-2">
						<i class="ph-bold ph-check-circle text-primary mt-0.5"></i>
						<span class="text-[0.65rem] font-black text-black">Tidak menyalahgunakan platform untuk tujuan ilegal.</span>
					</li>
				</ul>
			</div>
		</section>

		<!-- Privacy section -->
		<section class="space-y-4">
			<h2 class="text-lg font-black uppercase flex items-center gap-3">
				<span class="w-8 h-8 bg-plum border-2 border-black rounded-lg flex items-center justify-center text-white text-xs">02</span>
				Privacy Policy
			</h2>
			<div class="p-card bg-amber-50 border-4 border-black p-6 rounded-[2rem] shadow-[6px_6px_0px_#1E293B]">
				<p class="text-[0.7rem] font-bold text-gray-600 leading-relaxed uppercase">
					Keamanan data Anda adalah prioritas kami. Data yang Anda kumpulkan akan digunakan untuk:
				</p>
				<ul class="mt-4 space-y-3">
					<li class="flex items-start gap-2">
						<i class="ph-bold ph-eye text-black mt-0.5"></i>
						<span class="text-[0.65rem] font-black text-black text-left">Pencocokan profil di Romantic Room.</span>
					</li>
					<li class="flex items-start gap-2">
						<i class="ph-bold ph-shield-check text-black mt-0.5"></i>
						<span class="text-[0.65rem] font-black text-black text-left">Verifikasi identitas oleh tim admin.</span>
					</li>
					<li class="flex items-start gap-2">
						<i class="ph-bold ph-lock text-black mt-0.5"></i>
						<span class="text-[0.65rem] font-black text-black text-left">Kami tidak akan menjual data Anda ke pihak ketiga.</span>
					</li>
				</ul>
			</div>
		</section>
	</div>

	<!-- Footer -->
	<div class="sticky bottom-0 bg-ghost-white pt-4 pb-8 -mx-8 px-8 border-t-2 border-black/5">
		<PButton variant="primary" fullWidth onclick={handleBack}>
			SAYA MENGERTI
		</PButton>
	</div>
</div>

<style>
	h2 {
		letter-spacing: -0.02em;
	}
</style>
