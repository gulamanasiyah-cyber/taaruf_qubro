<script lang="ts">
	import { goto } from "$app/navigation";
	import { supabase } from "$lib/supabase";
	import { toast } from "$lib/toast";
	import { onMount } from "svelte";

	let email = $state("");
	let password = $state("");
	let confirmPassword = $state("");
	let agreeToTerms = $state(false);
	let loading = $state(false);

	let isRegOpen = $state(true);
	let regOpenAt = $state<string | null>(null);
	let checkingStatus = $state(true);

	onMount(async () => {
		const { data: systemSettings } = await supabase.from("system_settings").select("*").single();
		if (systemSettings) {
			const isPastOpening = systemSettings.registration_open_at && new Date() >= new Date(systemSettings.registration_open_at);
			isRegOpen = systemSettings.registration_enabled || isPastOpening;
			regOpenAt = systemSettings.registration_open_at;
		}
		checkingStatus = false;
	});

	async function handleRegister() {
		if (!email || !password || !confirmPassword) {
			toast.error("Mohon lengkapi semua data.");
			return;
		}

		if (password !== confirmPassword) {
			toast.error("Password konfirmasi tidak cocok.");
			return;
		}

		loading = true;

		try {
			// 1. Register Auth
			const { data: authData, error: authError } = await supabase.auth.signUp({
				email,
				password,
				options: {
					data: { role: "Generus" },
				},
			});

			if (authError) throw authError;

			if (authData.user) {
				toast.success("Berhasil mendaftar! Silakan lengkapi profil Anda.");
				goto("/onboarding");
			}
		} catch (error: any) {
			console.error("Registration Overall Error:", error);
			toast.error("Gagal mendaftar: " + error.message);
		} finally {
			loading = false;
		}
	}
</script>

<div class="register-page min-h-[100dvh] flex flex-col bg-ghost-white p-8 max-w-[400px] mx-auto border-x-2 border-black pt-16">
	{#if checkingStatus}
		<div class="flex-1 flex flex-col items-center justify-center">
			<div class="w-12 h-12 border-4 border-plum border-t-transparent rounded-full animate-spin"></div>
			<p class="mt-4 text-[0.6rem] font-black uppercase tracking-widest text-gray-400">Memeriksa Status Sistem...</p>
		</div>
	{:else if !isRegOpen}
		<div class="flex-1 flex flex-col items-center justify-center text-center animate-in fade-in zoom-in duration-300">
			<div class="w-24 h-24 bg-plum/10 border-4 border-black rounded-3xl flex items-center justify-center mb-8 shadow-[8px_8px_0px_#000]">
				<i class="ph-bold ph-calendar-x text-5xl text-plum"></i>
			</div>
			<h1 class="text-3xl font-black uppercase tracking-tighter leading-tight mb-4 text-black">
				Pendaftaran<br/>Ditutup.
			</h1>
			<p class="text-sm font-bold text-gray-500 uppercase tracking-tight mb-10 leading-relaxed px-4">
				Mohon maaf, pendaftaran peserta baru saat ini sedang ditutup sementara oleh administrator.
			</p>

			{#if regOpenAt}
				<div class="w-full p-6 bg-white border-4 border-black rounded-2xl shadow-[4px_4px_0px_#000] mb-10">
					<p class="text-[0.6rem] font-black text-gray-400 uppercase tracking-[0.2em] mb-2">Pendaftaran Dibuka Pada</p>
					<p class="text-xs font-black text-plum uppercase">
						{new Date(regOpenAt).toLocaleString('id-ID', { 
							dateStyle: 'full', 
							timeStyle: 'short' 
						})}
					</p>
				</div>
			{/if}

			<button 
				onclick={() => goto('/')}
				class="btn w-full justify-center !bg-black !text-white border-2 border-black !shadow-[4px_4px_0px_#333] active:!shadow-none active:translate-x-1 active:translate-y-1 transition-all"
			>
				<i class="ph-bold ph-arrow-left mr-2"></i> KEMBALI KE BERANDA
			</button>
		</div>
	{:else}
		<div class="w-full">
			<div class="mb-10 text-left">
				<div class="w-12 h-12 bg-plum border-2 border-black rounded-xl flex items-center justify-center mb-6 shadow-[3px_3px_0px_#1E293B]">
					<i class="ph-bold ph-plus-circle text-white text-2xl"></i>
				</div>
				<h1 class="text-4xl font-black uppercase tracking-tighter leading-none mb-3">Buat<br/>Akun.</h1>
				<p class="text-sm font-bold text-gray-500 uppercase tracking-widest">Mulai perjalanan silaturahim Anda</p>
			</div>

			<div class="space-y-5">
				<div class="p-form-group">
					<label class="p-label" for="email">Email</label>
					<input 
						type="email" 
						id="email"
						class="p-input placeholder:text-gray-300"
						placeholder="name@domain.com"
						bind:value={email}
					/>
				</div>

				<div class="p-form-group">
					<label class="p-label" for="password">Password</label>
					<input 
						type="password" 
						id="password"
						class="p-input placeholder:text-gray-300"
						placeholder="••••••••"
						bind:value={password}
					/>
				</div>

				<div class="p-form-group">
					<label class="p-label" for="confirmPassword">Konfirmasi Password</label>
					<input 
						type="password" 
						id="confirmPassword"
						class="p-input placeholder:text-gray-300"
						placeholder="••••••••"
						bind:value={confirmPassword}
					/>
				</div>

				<div class="flex gap-3 items-start my-6">
					<button 
						type="button"
						class="w-6 h-6 border-2 border-black rounded flex items-center justify-center transition-all shrink-0 {agreeToTerms ? 'bg-primary' : 'bg-white'}"
						onclick={() => agreeToTerms = !agreeToTerms}
					>
						{#if agreeToTerms}
							<i class="ph-bold ph-check text-white text-[10px]"></i>
						{/if}
					</button>
					<p class="text-[0.7rem] font-bold text-gray-500 leading-tight">
						Saya menyetujui <a href="/terms" class="text-black underline">Syarat & Ketentuan</a> yang berlaku pada platform PDKT 2.0.
					</p>
				</div>

				<div class="pt-2 space-y-4">
					<button 
						class="wire-btn w-full shadow-[4px_4px_0px_#1E293B] active:translate-y-1 active:translate-x-1 active:shadow-none disabled:opacity-50 disabled:grayscale transition-all" 
						onclick={handleRegister}
						disabled={!agreeToTerms || loading}
					>
						{loading ? 'Mendaftarkan...' : 'Daftar Akun'} <i class="ph-bold ph-plus ml-2"></i>
					</button>

					<div class="flex items-center gap-4 py-2">
						<div class="flex-1 h-0.5 bg-gray-200"></div>
						<span class="text-[0.6rem] font-black text-gray-400 uppercase tracking-widest">ATAU</span>
						<div class="flex-1 h-0.5 bg-gray-200"></div>
					</div>

					<button class="btn w-full justify-center !bg-white !text-black border-2 border-black !shadow-[4px_4px_0px_#1E293B] active:!shadow-none active:translate-x-1 active:translate-y-1 transition-all">
						<i class="ph-bold ph-google-logo text-xl"></i> Daftar dengan Google
					</button>
				</div>
			</div>

			<p class="mt-12 text-center text-[0.8rem] font-bold">
				Sudah punya akun? 
				<a href="/login" class="text-plum font-black uppercase tracking-widest hover:underline ml-1">Masuk</a>
			</p>
		</div>
	{/if}
</div>

<style>
</style>
