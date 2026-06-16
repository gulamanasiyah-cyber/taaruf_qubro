<script lang="ts">
	import { goto } from "$app/navigation";
	import { supabase } from "$lib/supabase";
	import { toast } from "$lib/toast";
	import { onboarding } from "$lib/features/auth/onboarding_store.svelte";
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
		// Set Panitia Flag immediately
		onboarding.updateData({ isPanitia: true });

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
					data: { role: "Generus", is_panitia: true },
				},
			});

			if (authError) throw authError;

			if (authData.user) {
				toast.success("Akun Panitia berhasil dibuat! Silakan lengkapi profil.");
				goto("/onboarding");
			}
		} catch (error: any) {
			console.error("Registration Overall Error:", error);
			toast.error("Gagal mendaftar: " + error.message);
		} finally {
			loading = false;
		}
	}

	async function handleGoogleRegister() {
		loading = true;
		if (typeof window !== "undefined") {
			localStorage.setItem("is_panitia_registration", "true");
		}
		const { error } = await supabase.auth.signInWithOAuth({
			provider: 'google',
			options: {
				redirectTo: window.location.origin + '/auth/callback'
			}
		});

		if (error) {
			toast.error("Gagal Daftar Google: " + error.message);
			loading = false;
		}
	}
</script>

<div class="register-page min-h-[100dvh] flex flex-col bg-ghost-white p-8 max-w-[400px] mx-auto border-x-2 border-black pt-16 w-full relative overflow-hidden">
    <!-- Decorative Panitia Badge -->
    <div class="absolute -top-10 -right-10 w-40 h-40 bg-primary/5 rounded-full border-2 border-primary/20 rotate-12 flex items-end justify-center pb-8">
        <span class="text-[0.6rem] font-black uppercase tracking-[0.3em] text-primary/40">STAFF ONLY</span>
    </div>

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
				Mohon maaf, pendaftaran panitia baru saat ini sedang ditutup sementara.
			</p>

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
				<div class="w-12 h-12 bg-black border-2 border-black rounded-xl flex items-center justify-center mb-6 shadow-[3px_3px_0px_#1E293B]">
					<i class="ph-bold ph-shield-check text-primary text-2xl"></i>
				</div>
				<h1 class="text-4xl font-black uppercase tracking-tighter leading-none mb-3 text-black">Halo<br/>Panitia.</h1>
				<p class="text-xs font-bold text-gray-500 uppercase tracking-widest">Registrasi khusus petugas PDKT 2.0</p>
			</div>

			<div class="space-y-5">
				<div class="p-form-group">
					<label class="p-label" for="email">Email Panitia</label>
					<input
						type="email"
						id="email"
						class="p-input placeholder:text-gray-300"
						placeholder="staff@domain.com"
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
						Saya mengonfirmasi bahwa saya adalah panitia resmi PDKT 2.0 dan menyetujui <a href="/terms" class="text-black underline">Ketentuan Privasi</a>.
					</p>
				</div>

				<div class="pt-2 space-y-4">
					<button
						class="wire-btn w-full !bg-primary !text-white shadow-[4px_4px_0px_#000] active:translate-y-1 active:translate-x-1 active:shadow-none disabled:opacity-50 disabled:grayscale transition-all"
						onclick={handleRegister}
						disabled={!agreeToTerms || loading}
					>
						{loading ? 'Memproses...' : 'Daftar Panitia'} <i class="ph-bold ph-user-circle-plus ml-2"></i>
					</button>

					<div class="flex items-center gap-4 py-2">
						<div class="flex-1 h-0.5 bg-gray-200"></div>
						<span class="text-[0.6rem] font-black text-gray-400 uppercase tracking-widest">ATAU</span>
						<div class="flex-1 h-0.5 bg-gray-200"></div>
					</div>

					<button 
						class="btn w-full justify-center !bg-white !text-black border-2 border-black !shadow-[4px_4px_0px_#1E293B] active:!shadow-none active:translate-x-1 active:translate-y-1 transition-all"
						onclick={handleGoogleRegister}
					>
						<i class="ph-bold ph-google-logo text-xl mr-2"></i> Panitia Daftar Google
					</button>
				</div>
			</div>

			<p class="mt-12 text-center text-[0.8rem] font-bold">
				Sudah punya akun panitia?
				<a href="/login" class="text-primary font-black uppercase tracking-widest hover:underline ml-1">Masuk</a>
			</p>
		</div>
	{/if}
</div>

<style>
</style>
