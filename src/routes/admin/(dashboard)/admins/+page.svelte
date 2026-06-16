<script lang="ts">
	import PButton from "$lib/components/P-Button.svelte";
	import PDrawer from "$lib/components/PDrawer.svelte";
	import { supabase } from "$lib/supabase";
	import { useAuth } from "$lib/auth.svelte";
	import { onMount } from "svelte";

	import { createClient } from "@supabase/supabase-js";
	import {
		PUBLIC_SUPABASE_URL,
		PUBLIC_SUPABASE_ANON_KEY,
	} from "$env/static/public";

	const auth = useAuth();
	let searchQuery = $state("");
	let admins = $state<any[]>([]);
	let loading = $state(true);
	let isCreateModalOpen = $state(false);
	let isEditModalOpen = $state(false);
	let editingAdmin = $state<any>(null);
	let editPassword = $state("");
	let editConfirmPassword = $state("");

	let newAdminName = $state("");
	let newAdminEmail = $state("");
	let newAdminPassword = $state("");
	let newAdminConfirmPassword = $state("");
	let newAdminRole = $state("Absensi");

	onMount(() => {
		loadData();
		const channel = supabase
			.channel("profiles-updates")
			.on(
				"postgres_changes",
				{ event: "*", schema: "public", table: "profiles" },
				() => loadData(),
			)
			.subscribe();
		return () => supabase.removeChannel(channel);
	});

	async function loadData() {
		loading = true;
		const { data } = await supabase
			.from("profiles")
			.select("*")
			.order("name");
		admins = data || [];
		loading = false;
	}

	async function handleCreateAdmin() {
		if (!newAdminName || !newAdminEmail || !newAdminPassword) {
			alert("Mohon isi semua field.");
			return;
		}

		if (newAdminPassword !== newAdminConfirmPassword) {
			alert("Konfirmasi password tidak cocok!");
			return;
		}

		const tempSupabase = createClient(
			PUBLIC_SUPABASE_URL,
			PUBLIC_SUPABASE_ANON_KEY,
			{
				auth: { persistSession: false },
			},
		);

		const { data: authData, error: authError } =
			await tempSupabase.auth.signUp({
				email: newAdminEmail,
				password: newAdminPassword,
			});

		if (authError) {
			alert("Pendaftaran gagal: " + authError.message);
			return;
		}

		if (authData.user) {
			const { error: profileError } = await supabase
				.from("profiles")
				.insert({
					id: authData.user.id,
					name: newAdminName,
					email: newAdminEmail,
					role: newAdminRole,
					created_by: auth.user?.id,
				});

			if (profileError) {
				alert("Gagal membuat profil manual: " + profileError.message);
				return;
			}
		}

		alert(
			`Sukses! Akun admin dan profil untuk ${newAdminName} telah dibuat.`,
		);
		isCreateModalOpen = false;
		newAdminName = "";
		newAdminEmail = "";
		newAdminPassword = "";
		newAdminConfirmPassword = "";
		loadData();
	}

	function openEditModal(admin: any) {
		editingAdmin = { ...admin };
		editPassword = "";
		editConfirmPassword = "";
		isEditModalOpen = true;
	}

	async function handleUpdateAdmin() {
		if (!editingAdmin.name) return;

		if (editPassword && editPassword !== editConfirmPassword) {
			alert("Konfirmasi password baru tidak cocok!");
			return;
		}

		// 1. Update Password jika sedang mengedit diri sendiri
		if (editingAdmin.id === auth.user?.id && editPassword) {
			const { error: pwdError } = await supabase.auth.updateUser({
				password: editPassword,
			});
			if (pwdError) {
				alert("Gagal update password: " + pwdError.message);
				return;
			}
		}

		// 2. Update Profile data
		const { error } = await supabase
			.from("profiles")
			.update({
				name: editingAdmin.name,
				role: editingAdmin.role, // Hanya akan berubah jika UI mengizinkan edit
			})
			.eq("id", editingAdmin.id);

		if (error) {
			alert("Gagal update profile: " + error.message);
			return;
		}

		isEditModalOpen = false;
		editPassword = "";
		loadData();
	}

	async function handleDelete(id: string) {
		if (!confirm("Hapus admin ini?")) return;
		await supabase.from("profiles").delete().eq("id", id);
		loadData();
	}

	function getRoleColor(role: string) {
		switch (role) {
			case "Super Admin":
				return "bg-black text-white border-black";
			case "Romance":
			case "RR":
				return "bg-plum text-white border-black";
			case "Absensi":
				return "bg-soft-periwinkle text-black border-black";
			case "Admin":
				return "bg-white text-black border-black";
			default:
				return "bg-white text-black border-black";
		}
	}

	const isSuperAdmin = $derived(auth.profile?.role === "Super Admin");
	const canEditRole = $derived(
		isSuperAdmin && editingAdmin?.id !== auth.user?.id,
	);

	const filteredAdmins = $derived(
		admins.filter(
			(a) =>
				a.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
				a.email.toLowerCase().includes(searchQuery.toLowerCase()),
		),
	);
</script>

<div class="space-y-6 pb-20">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-4 px-2 md:px-0">
		<div>
			<h1 class="text-2xl font-black tracking-tight text-black leading-tight uppercase">
				Kelola Admin
			</h1>
			<p class="text-xs text-gray-500 font-bold tracking-wider uppercase mt-1">
				Manage system administrators and permissions
			</p>
		</div>
		<div class="flex flex-col sm:flex-row items-center gap-3 w-full lg:max-w-xl">
			<div class="flex-1 flex items-center gap-2.5 py-2 px-3.5 bg-white border-2 border-black rounded-xl w-full shadow-[2px_2px_0px_#000]">
				<i class="ph-bold ph-magnifying-glass text-black text-lg"></i>
				<input
					type="text"
					placeholder="Cari Admin..."
					class="bg-transparent border-none outline-none font-bold text-xs w-full placeholder:text-gray-400 text-black uppercase"
					bind:value={searchQuery}
				/>
			</div>
			{#if isSuperAdmin}
				<button
					class="w-full sm:w-auto px-4 bg-primary text-white border-2 border-black rounded-lg text-xs font-black uppercase tracking-wider transition-all shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 flex items-center justify-center gap-2 cursor-pointer h-9 shrink-0"
					onclick={() => (isCreateModalOpen = true)}
				>
					<i class="ph-bold ph-plus-circle text-lg"></i> Tambah Admin
				</button>
			{/if}
		</div>
	</header>

	<!-- Admin List Container -->
	<div class="bg-white border-4 border-black rounded-2xl shadow-[6px_6px_0px_#1E293B] overflow-hidden mb-6">
		<!-- Desktop View -->
		<div class="hidden lg:block overflow-x-auto">
			<table class="w-full text-left border-collapse">
				<thead>
					<tr class="bg-gray-100 border-b-2 border-black text-black">
						<th class="px-6 py-4 text-[0.6rem] font-black uppercase tracking-wider">Administrator</th>
						<th class="px-6 py-4 text-[0.6rem] font-black uppercase tracking-wider">Role</th>
						<th class="px-6 py-4 text-[0.6rem] font-black uppercase tracking-wider">Status</th>
						<th class="px-6 py-4 text-[0.6rem] font-black uppercase tracking-wider">Created At</th>
						<th class="px-6 py-4 text-[0.6rem] font-black uppercase tracking-wider text-right">Actions</th>
					</tr>
				</thead>
				<tbody class="divide-y-2 divide-black">
					{#each filteredAdmins as admin}
						<tr class="hover:bg-gray-50 transition-colors">
							<td class="px-6 py-4">
								<div class="flex items-center gap-3">
									<div class="w-10 h-10 bg-white border-2 border-black flex items-center justify-center rounded-xl font-black text-black text-base shadow-[1px_1px_0px_#000]">
										{admin.name.charAt(0)}
									</div>
									<div>
										<p class="font-black text-black text-xs uppercase">
											{admin.name}
											{#if admin.id === auth.user?.id}
												<span class="ml-1.5 text-[0.55rem] bg-primary text-white border border-black px-1.5 py-0.5 rounded font-black uppercase">YOU</span>
											{/if}
										</p>
										<p class="text-[0.6rem] font-bold text-gray-500 tracking-wider uppercase mt-0.5">
											{admin.email}
										</p>
									</div>
								</div>
							</td>
							<td class="px-6 py-4">
								<span class="px-2.5 py-1 border-2 border-black rounded-lg text-[0.6rem] font-black uppercase tracking-wider shadow-[1px_1px_0px_#000] {getRoleColor(admin.role)}">
									{admin.role}
								</span>
							</td>
							<td class="px-6 py-4">
								<div class="inline-flex items-center gap-1.5 px-2 py-0.5 border-2 border-black bg-emerald-100 rounded-lg text-emerald-800 shadow-[1px_1px_0px_#000]">
									<div class="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse"></div>
									<span class="text-[0.6rem] font-black uppercase tracking-wider">Active</span>
								</div>
							</td>
							<td class="px-6 py-4">
								<p class="text-xs font-bold text-gray-500 uppercase">
									{new Date(admin.created_at).toLocaleDateString()}
								</p>
							</td>
							<td class="px-6 py-4 text-right">
								<div class="flex justify-end gap-1.5">
									{#if isSuperAdmin || admin.id === auth.user?.id}
										<button
											class="w-8 h-8 border-2 border-black rounded-lg flex items-center justify-center bg-white hover:bg-gray-100 text-black transition-all cursor-pointer shadow-[1px_1px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5"
											onclick={() => openEditModal(admin)}
										>
											<i class="ph-bold ph-pencil-simple text-sm"></i>
										</button>
									{/if}
									{#if isSuperAdmin && admin.id !== auth.user?.id}
										<button
											class="w-8 h-8 border-2 border-black rounded-lg flex items-center justify-center bg-red-100 hover:bg-red-200 text-red-700 transition-all cursor-pointer shadow-[1px_1px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5"
											onclick={() => handleDelete(admin.id)}
										>
											<i class="ph-bold ph-trash-simple text-sm"></i>
										</button>
									{/if}
								</div>
							</td>
						</tr>
					{:else}
						<tr>
							<td colspan="5" class="px-6 py-16 text-center opacity-30">
								<p class="text-xs font-black uppercase tracking-wider text-black">Tidak ada admin ditemukan</p>
							</td>
						</tr>
					{/each}
				</tbody>
			</table>
		</div>

		<!-- Mobile Card View -->
		<div class="lg:hidden divide-y-2 divide-black">
			{#each filteredAdmins as admin}
				<div class="p-5 space-y-4 bg-white">
					<div class="flex items-center gap-3">
						<div class="w-10 h-10 bg-white border-2 border-black flex items-center justify-center rounded-xl font-black text-black text-lg shadow-[1px_1px_0px_#000]">
							{admin.name.charAt(0)}
						</div>
						<div class="flex-1 min-w-0">
							<div class="flex items-center gap-1.5">
								<h3 class="font-black text-black text-xs uppercase truncate">{admin.name}</h3>
								{#if admin.id === auth.user?.id}
									<span class="text-[0.55rem] bg-primary text-white border border-black px-1.5 py-0.5 rounded font-black uppercase">YOU</span>
								{/if}
							</div>
							<p class="text-[0.6rem] font-bold text-gray-500 tracking-wider uppercase mt-0.5 truncate">{admin.email}</p>
						</div>
					</div>

					<div class="flex items-center justify-between pt-2">
						<div class="space-y-1">
							<p class="text-[0.5rem] font-bold text-gray-400 uppercase tracking-wider">Akses Kontrol</p>
							<span class="px-2.5 py-1 border-2 border-black rounded-lg text-[0.6rem] font-black uppercase tracking-wider inline-block shadow-[1px_1px_0px_#000] {getRoleColor(admin.role)}">
								{admin.role}
							</span>
						</div>
						<div class="text-right space-y-1">
							<p class="text-[0.5rem] font-bold text-gray-400 uppercase tracking-wider">Status Akun</p>
							<div class="inline-flex items-center gap-1.5 px-2 py-0.5 border-2 border-black bg-emerald-100 rounded-lg text-emerald-800 shadow-[1px_1px_0px_#000]">
								<div class="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse"></div>
								<span class="text-[0.6rem] font-black uppercase tracking-wider">Active</span>
							</div>
						</div>
					</div>

					<div class="pt-4 border-t-2 border-black border-dashed flex items-center justify-between">
						<div class="text-[0.6rem] font-bold text-gray-500 uppercase tracking-wider">
							BERGABUNG: {new Date(admin.created_at).toLocaleDateString()}
						</div>
						<div class="flex gap-1.5">
							{#if isSuperAdmin || admin.id === auth.user?.id}
								<button class="w-8 h-8 border-2 border-black rounded-lg flex items-center justify-center bg-white hover:bg-gray-100 text-black transition-all cursor-pointer shadow-[1px_1px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5" onclick={() => openEditModal(admin)}>
									<i class="ph-bold ph-pencil-simple text-sm"></i>
								</button>
							{/if}
							{#if isSuperAdmin && admin.id !== auth.user?.id}
								<button class="w-8 h-8 border-2 border-black rounded-lg flex items-center justify-center bg-red-100 hover:bg-red-200 text-red-700 transition-all cursor-pointer shadow-[1px_1px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5" onclick={() => handleDelete(admin.id)}>
									<i class="ph-bold ph-trash-simple text-sm"></i>
								</button>
							{/if}
						</div>
					</div>
				</div>
			{:else}
				<div class="px-6 py-16 text-center opacity-30">
					<p class="text-xs font-black uppercase tracking-wider text-black">Tidak ada admin ditemukan</p>
				</div>
			{/each}
		</div>
	</div>

	<div class="p-4 bg-white border-2 border-black border-dashed rounded-2xl flex flex-col sm:flex-row sm:items-center justify-between gap-2 text-[0.65rem] font-bold text-gray-500 uppercase tracking-wider">
		<p><i class="ph-bold ph-info mr-1 text-black"></i> Only Super Admins can manage other administrator permissions and roles.</p>
		<p class="text-primary font-black">Total {admins.length} Administrators</p>
	</div>
</div>

<!-- Modal: Create Admin -->
<PDrawer
	isOpen={isCreateModalOpen}
	onClose={() => (isCreateModalOpen = false)}
	title="Daftarkan Admin Baru"
>
	<div class="p-6 space-y-6 pb-12">
		<div class="space-y-1.5">
			<label class="block text-xs font-black text-black uppercase tracking-wider">Nama Lengkap</label>
			<div class="flex items-center px-3.5 py-2 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
				<input
					type="text"
					class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400"
					placeholder="Contoh: Zahra Staff"
					bind:value={newAdminName}
				/>
			</div>
		</div>
		<div class="space-y-1.5">
			<label class="block text-xs font-black text-black uppercase tracking-wider">Email Address</label>
			<div class="flex items-center px-3.5 py-2 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
				<input
					type="email"
					class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400 animate-none"
					placeholder="admin@pdkt.id"
					bind:value={newAdminEmail}
				/>
			</div>
		</div>
		<div class="space-y-1.5">
			<label class="block text-xs font-black text-black uppercase tracking-wider">Password Bawaan (Default)</label>
			<div class="flex items-center px-3.5 py-2 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000] relative">
				<input
					type="password"
					class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400 pr-10"
					placeholder="••••••••"
					bind:value={newAdminPassword}
				/>
				<i class="ph-bold ph-lock text-black absolute right-3.5 top-1/2 -translate-y-1/2"></i>
			</div>
		</div>
		<div class="space-y-1.5">
			<label class="block text-xs font-black text-black uppercase tracking-wider">Konfirmasi Password</label>
			<div class="flex items-center px-3.5 py-2 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000] relative">
				<input
					type="password"
					class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400 pr-10"
					placeholder="••••••••"
					bind:value={newAdminConfirmPassword}
				/>
				<i class="ph-bold ph-check-square text-black absolute right-3.5 top-1/2 -translate-y-1/2"></i>
			</div>
			<p class="text-[0.55rem] font-bold text-gray-400 uppercase tracking-wider mt-1">Pastikan password sama dengan di atas.</p>
		</div>
		<div class="space-y-1.5">
			<label class="block text-xs font-black text-black uppercase tracking-wider">Akses Role</label>
			<div class="flex items-center px-3.5 py-2 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000] relative">
				<select
					class="w-full bg-transparent border-none outline-none text-sm font-bold text-black cursor-pointer pr-10 appearance-none"
					bind:value={newAdminRole}
				>
					<option value="Absensi" class="font-bold text-black">Staff Absensi</option>
					<option value="Romance" class="font-bold text-black">Staff Romantic Room</option>
					<option value="Admin" class="font-bold text-black">Admin (Full Access)</option>
					<option value="Super Admin" class="font-bold text-black">Super Admin</option>
				</select>
				<i class="ph-bold ph-caret-down text-black absolute right-3.5 top-1/2 -translate-y-1/2 pointer-events-none"></i>
			</div>
		</div>

		<div class="bg-white border-2 border-black border-dashed p-4 rounded-xl flex items-start gap-3">
			<i class="ph-bold ph-warning-circle text-xl text-amber-500 shrink-0"></i>
			<div>
				<p class="text-[0.65rem] font-black text-black uppercase tracking-wider mb-0.5">Penting!</p>
				<p class="text-[0.55rem] font-bold text-gray-500 leading-relaxed uppercase tracking-wider">
					Admin yang ditambahkan di sini harus juga didaftarkan melalui menu Authentication Supabase agar bisa login.
				</p>
			</div>
		</div>

		<div class="pt-4">
			<button 
				onclick={handleCreateAdmin}
				class="w-full bg-primary text-white border-2 border-black rounded-xl p-3 text-center font-black text-xs uppercase tracking-wider transition-all shadow-[4px_4px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 flex items-center justify-center gap-2 cursor-pointer"
			>
				SIMPAN ADMIN DATA <i class="ph-bold ph-check-circle text-base"></i>
			</button>
		</div>
	</div>
</PDrawer>

<!-- Modal: Edit Admin -->
<PDrawer
	isOpen={isEditModalOpen}
	onClose={() => (isEditModalOpen = false)}
	title="Edit Admin Profil"
>
	{#if editingAdmin}
		<div class="p-6 space-y-6 pb-12">
			<div class="space-y-1.5">
				<label class="block text-xs font-black text-black uppercase tracking-wider">Nama Lengkap</label>
				<div class="flex items-center px-3.5 py-2 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
					<input
						type="text"
						class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400"
						bind:value={editingAdmin.name}
					/>
				</div>
			</div>
			<div class="space-y-1.5">
				<label class="block text-xs font-black text-black uppercase tracking-wider">Email Address</label>
				<div class="flex items-center px-3.5 py-2 bg-gray-100 border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
					<input
						type="email"
						class="bg-transparent border-none outline-none text-sm w-full font-bold text-gray-450 cursor-not-allowed"
						value={editingAdmin.email}
						disabled
					/>
				</div>
			</div>

			<!-- Update Password (Hanya untuk diri sendiri) -->
			{#if editingAdmin.id === auth.user?.id}
				<div class="space-y-1.5">
					<label class="block text-xs font-black text-black uppercase tracking-wider">Ganti Password (Opsional)</label>
					<div class="flex items-center px-3.5 py-2 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000] relative">
						<input
							type="password"
							class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400 pr-10"
							placeholder="Isi jika ingin ganti password"
							bind:value={editPassword}
						/>
						<i class="ph-bold ph-key text-black absolute right-3.5 top-1/2 -translate-y-1/2"></i>
					</div>
				</div>
				<div class="space-y-1.5">
					<label class="block text-xs font-black text-black uppercase tracking-wider">Konfirmasi Password Baru</label>
					<div class="flex items-center px-3.5 py-2 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000] relative">
						<input
							type="password"
							class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400 pr-10"
							placeholder="Ketik ulang password baru"
							bind:value={editConfirmPassword}
						/>
						<i class="ph-bold ph-check-square text-black absolute right-3.5 top-1/2 -translate-y-1/2"></i>
					</div>
					<p class="text-[0.55rem] font-bold text-gray-400 uppercase tracking-wider mt-1">Kosongkan keduanya jika tidak ingin mengubah password.</p>
				</div>
			{/if}

			<div class="space-y-1.5">
				<label class="block text-xs font-black text-black uppercase tracking-wider">Akses Role</label>
				<div class="flex items-center px-3.5 py-2 border-2 border-black rounded-xl shadow-[2px_2px_0px_#000] relative {canEditRole ? 'bg-white' : 'bg-gray-100 cursor-not-allowed'}">
					<select
						class="w-full bg-transparent border-none outline-none text-sm font-bold text-black cursor-pointer pr-10 appearance-none {canEditRole ? '' : 'text-gray-400 cursor-not-allowed'}"
						bind:value={editingAdmin.role}
						disabled={!canEditRole}
					>
						<option value="Absensi" class="font-bold text-black">Staff Absensi</option>
						<option value="Romance" class="font-bold text-black">Staff Romantic Room</option>
						<option value="Admin" class="font-bold text-black">Admin (Full Access)</option>
						<option value="Super Admin" class="font-bold text-black">Super Admin</option>
					</select>
					<i class="ph-bold ph-caret-down text-black absolute right-3.5 top-1/2 -translate-y-1/2 pointer-events-none"></i>
				</div>
				{#if !canEditRole}
					<p class="text-[0.55rem] font-bold text-amber-500 uppercase tracking-wider mt-1.5 leading-normal">
						{editingAdmin.id === auth.user?.id
							? "Super Admin dilarang mengubah akses role-nya sendiri demi keamanan."
							: "Hanya Super Admin yang dapat mengubah level akses admin lain."}
					</p>
				{/if}
			</div>

			<div class="pt-4">
				<button 
					onclick={handleUpdateAdmin}
					class="w-full bg-primary text-white border-2 border-black rounded-xl p-3 text-center font-black text-xs uppercase tracking-wider transition-all shadow-[4px_4px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 flex items-center justify-center gap-2 cursor-pointer"
				>
					SIMPAN PERUBAHAN <i class="ph-bold ph-check-circle text-base"></i>
				</button>
			</div>
		</div>
	{/if}
</PDrawer>
