<script lang="ts">
	import { goto } from "$app/navigation";
	import { supabase } from "$lib/supabase";
	
	let email = $state('');
	let password = $state('');
	let loading = $state(false);
	let errorMessage = $state('');

	async function handleAdminLogin() {
		loading = true;
		errorMessage = '';

		const { data, error } = await supabase.auth.signInWithPassword({
			email,
			password
		});

		if (error) {
			errorMessage = error.message;
			loading = false;
			return;
		}

		console.log('Admin Authenticated:', data.user?.email);
		goto('/admin');
	}
</script>

<div class="admin-login-page min-h-[100dvh] flex flex-col items-center justify-center bg-[#F8FAFC] p-8">
	<div class="w-full max-w-[440px] bg-white border-4 border-black p-10 shadow-[12px_12px_0px_#1E293B] relative overflow-hidden">
		<!-- Decorative Badge -->
		<div class="absolute -top-6 -right-10 bg-soft-periwinkle border-4 border-black px-12 py-8 rotate-12">
			<span class="text-white font-black text-xs uppercase tracking-widest">ADMIN AREA</span>
		</div>

		<div class="mb-10 text-left">
			<div class="w-14 h-14 bg-dusty-grape border-2 border-black rounded-xl flex items-center justify-center mb-6 shadow-[4px_4px_0px_#1E293B]">
				<i class="ph-bold ph-shield-check text-white text-3xl"></i>
			</div>
			<h1 class="text-3xl font-black uppercase tracking-tighter leading-none mb-3">Admin Access.</h1>
			<p class="text-[0.7rem] font-bold text-gray-500 uppercase tracking-widest">Enter your credentials to manage PDKT 2.0</p>
		</div>

		<div class="space-y-6">
			<div class="p-form-group">
				<label class="p-label" for="email">Admin Email</label>
				<input 
					type="email" 
					id="email"
					class="p-input !bg-gray-50 focus:!bg-white"
					placeholder="admin@example.com"
					bind:value={email}
				/>
			</div>

			<div class="p-form-group">
				<label class="p-label" for="password">Security Password</label>
				<input 
					type="password" 
					id="password"
					class="p-input !bg-gray-50 focus:!bg-white"
					placeholder="••••••••"
					bind:value={password}
				/>
			</div>

			{#if errorMessage}
				<div class="p-4 bg-red-100 border-2 border-red-700 text-red-700 text-[0.7rem] font-black uppercase tracking-widest text-center">
					{errorMessage}
				</div>
			{/if}

			<div class="pt-6 space-y-4">
				<button 
					disabled={loading}
					class="wire-btn w-full !bg-soft-periwinkle !border-black !text-white shadow-[6px_6px_0px_#1E293B] active:translate-y-1 active:translate-x-1 active:shadow-none transition-all uppercase font-black tracking-widest disabled:opacity-50"
					onclick={handleAdminLogin}
				>
					{#if loading}
						AUTHENTICATING...
					{:else}
						VERIFY & ACCESS <i class="ph-bold ph-lock-key-open ml-2"></i>
					{/if}
				</button>
			</div>
		</div>

		<p class="mt-12 text-center text-[0.75rem] font-bold text-gray-400">
			PDKT 2.0 Centralized Administration System
		</p>
	</div>
</div>

<style>
	.admin-login-page {
		background-image: 
			linear-gradient(var(--color-gray-200) 1px, transparent 1px),
			linear-gradient(90deg, var(--color-gray-200) 1px, transparent 1px);
		background-size: 20px 20px;
	}
</style>
