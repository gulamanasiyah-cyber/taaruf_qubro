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

<div class="admin-login-page min-h-[100dvh] flex flex-col items-center justify-center bg-ghost-white p-6">
	<div class="w-full max-w-[420px] bg-white p-8 rounded-2xl border-4 border-black shadow-[8px_8px_0px_#000] relative overflow-hidden">
		<!-- Neobrutalist Header -->
		<div class="mb-8 text-left">
			<span class="px-2.5 py-1 bg-primary text-white border-2 border-black rounded-lg text-[0.6rem] font-black uppercase tracking-wider mb-4 inline-block shadow-[1px_1px_0px_#000]">
				ADMIN AREA
			</span>
			<h1 class="text-2xl font-black tracking-tight text-black leading-tight uppercase">Admin Access</h1>
			<p class="text-xs text-gray-500 font-bold tracking-wider uppercase mt-1">Enter your credentials to manage PDKT 2.0</p>
		</div>

		<div class="space-y-5">
			<div class="space-y-1.5">
				<label class="block text-[0.65rem] font-black text-black uppercase tracking-wider" for="email">Admin Email</label>
				<div class="flex items-center px-3.5 py-2.5 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
					<input 
						type="email" 
						id="email"
						class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400"
						placeholder="admin@example.com"
						bind:value={email}
					/>
				</div>
			</div>

			<div class="space-y-1.5">
				<label class="block text-[0.65rem] font-black text-black uppercase tracking-wider" for="password">Security Password</label>
				<div class="flex items-center px-3.5 py-2.5 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
					<input 
						type="password" 
						id="password"
						class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400"
						placeholder="••••••••"
						bind:value={password}
					/>
				</div>
			</div>

			{#if errorMessage}
				<div class="p-3 bg-red-100 border-2 border-black text-red-800 rounded-xl text-xs font-black uppercase tracking-wider shadow-[2px_2px_0px_#000]">
					{errorMessage}
				</div>
			{/if}

			<div class="pt-4">
				<button 
					disabled={loading}
					class="w-full py-3 bg-primary text-white border-2 border-black rounded-xl font-black text-xs uppercase tracking-wider transition-all shadow-[4px_4px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 cursor-pointer flex items-center justify-center gap-1.5 disabled:opacity-50 h-11"
					onclick={handleAdminLogin}
				>
					{#if loading}
						<div class="w-4 h-4 border-2 border-white border-t-transparent rounded-full animate-spin"></div>
						AUTHENTICATING...
					{:else}
						VERIFY & ACCESS <i class="ph-bold ph-lock-key-open text-sm"></i>
					{/if}
				</button>
			</div>
		</div>

		<p class="mt-8 text-center text-[0.65rem] font-bold text-gray-450 uppercase tracking-wider">
			PDKT 2.0 Administration System
		</p>
	</div>
</div>
