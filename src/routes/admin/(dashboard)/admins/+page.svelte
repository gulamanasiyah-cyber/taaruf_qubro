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
				return "bg-black text-white";
			case "RR":
				return "bg-plum text-white";
			case "Absensi":
				return "bg-soft-periwinkle text-white";
			case "Admin":
				return "bg-blue-600 text-white";
			default:
				return "bg-gray-100 text-gray-700";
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

<div class="space-y-10">
	<header
		class="flex flex-col lg:flex-row lg:items-center justify-between gap-6 pb-6 border-b-2 border-black/5"
	>
		<div class="text-center lg:text-left">
			<h2 class="text-2xl md:text-3xl font-black uppercase tracking-tight">
				Kelola Admin
			</h2>
			<p
				class="text-[0.65rem] md:text-[0.75rem] font-bold text-gray-500 uppercase tracking-widest mt-1"
			>
				Manage system administrators and permissions
			</p>
		</div>
		<div class="flex flex-col sm:flex-row items-center gap-3 w-full lg:max-w-3xl px-4 md:px-0">
			<div
				class="p-input !py-3 !px-5 flex items-center gap-4 !w-full lg:!w-72"
			>
				<i class="ph-bold ph-magnifying-glass text-gray-400 text-lg"
				></i>
				<input
					type="text"
					placeholder="Cari Admin..."
					class="bg-transparent border-none outline-none font-bold text-[0.85rem] w-full placeholder:text-gray-300"
					bind:value={searchQuery}
				/>
			</div>
			{#if isSuperAdmin}
				<button
					class="w-full sm:w-auto btn !bg-primary !text-white border-2 border-black font-black uppercase tracking-widest text-[0.7rem] px-6 h-14 transition-all active:translate-y-1 shadow-[4px_4px_0px_#000] active:shadow-none"
					onclick={() => (isCreateModalOpen = true)}
				>
					<i class="ph-bold ph-plus-circle mr-2 text-xl"></i> Tambah Admin
				</button>
			{/if}
		</div>
	</header>

	<!-- Admin List Container -->
	<div class="bg-white border-4 border-black mb-10 overflow-hidden">
		<!-- Desktop View -->
		<div class="hidden lg:block overflow-x-auto">
			<table class="w-full text-left border-collapse">
				<thead>
					<tr class="bg-gray-50 border-b-4 border-black">
						<th class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400">Administrator</th>
						<th class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400">Role</th>
						<th class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400">Status</th>
						<th class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400">Created At</th>
						<th class="px-8 py-5 text-[0.7rem] font-black uppercase tracking-widest text-gray-400 text-right">Actions</th>
					</tr>
				</thead>
				<tbody class="divide-y-2 divide-black/5">
					{#each filteredAdmins as admin}
						<tr class="hover:bg-gray-50/50 transition-colors">
							<td class="px-8 py-6">
								<div class="flex items-center gap-4">
									<div
										class="w-12 h-12 border-2 border-black bg-dusty-mauve/10 flex items-center justify-center rounded-xl font-black text-xl"
									>
										{admin.name.charAt(0)}
									</div>
									<div>
										<p
											class="font-black text-[0.9rem] uppercase"
										>
											{admin.name}
											{#if admin.id === auth.user?.id}
												<span
													class="ml-2 text-[0.6rem] bg-gray-200 px-2 py-0.5 rounded border border-black/10 text-gray-500"
													>YOU</span
												>
											{/if}
										</p>
										<p
											class="text-[0.7rem] font-bold text-gray-400"
										>
											{admin.email}
										</p>
									</div>
								</div>
							</td>
							<td class="px-8 py-6">
								<span
									class="px-3 py-1.5 border-2 border-black rounded-lg text-[0.65rem] font-black uppercase tracking-widest {getRoleColor(
										admin.role,
									)}"
								>
									{admin.role}
								</span>
							</td>
							<td class="px-8 py-6">
								<div class="flex items-center gap-2">
									<div
										class="w-2.5 h-2.5 rounded-full border border-black bg-green-500"
									></div>
									<span
										class="text-[0.75rem] font-bold uppercase"
										>Active</span
									>
								</div>
							</td>
							<td class="px-8 py-6">
								<p
									class="text-[0.75rem] font-bold text-gray-500 uppercase"
								>
									{new Date(
										admin.created_at,
									).toLocaleDateString()}
								</p>
							</td>
							<td class="px-8 py-6 text-right">
								<div class="flex justify-end gap-2">
									{#if isSuperAdmin || admin.id === auth.user?.id}
										<button
											class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-white hover:bg-gray-50 transition-all active:translate-y-0.5"
											onclick={() => openEditModal(admin)}
										>
											<i
												class="ph-bold ph-pencil-simple text-lg"
											></i>
										</button>
									{/if}
									{#if isSuperAdmin && admin.id !== auth.user?.id}
										<button
											class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-white hover:bg-red-50 text-red-500 transition-all active:translate-y-0.5"
											onclick={() =>
												handleDelete(admin.id)}
										>
											<i
												class="ph-bold ph-trash-simple text-lg"
											></i>
										</button>
									{/if}
								</div>
							</td>
						</tr>
					{:else}
						<tr>
							<td
								colspan="5"
								class="px-8 py-20 text-center opacity-30"
							>
								<p
									class="text-xl font-black uppercase tracking-widest"
								>
									Tidak ada admin ditemukan
								</p>
							</td>
						</tr>
					{/each}
				</tbody>
			</table>
		</div>

		<!-- Mobile Card View -->
		<div class="lg:hidden divide-y-4 divide-black">
			{#each filteredAdmins as admin}
				<div class="p-6 space-y-5 bg-white">
					<div class="flex items-center gap-4">
						<div class="w-14 h-14 border-2 border-black bg-dusty-mauve/10 flex items-center justify-center rounded-2xl font-black text-2xl shadow-[3px_3px_0px_#000]">
							{admin.name.charAt(0)}
						</div>
						<div class="flex-1 min-w-0">
							<div class="flex items-center gap-2 mb-1">
								<h3 class="font-black text-[0.95rem] uppercase truncate">{admin.name}</h3>
								{#if admin.id === auth.user?.id}
									<span class="text-[0.55rem] bg-gray-100 px-2 py-0.5 rounded border border-black/10 font-black">YOU</span>
								{/if}
							</div>
							<p class="text-[0.65rem] font-bold text-gray-400 truncate tracking-wide">{admin.email}</p>
						</div>
					</div>

					<div class="flex items-center justify-between pt-2">
						<div class="space-y-2">
							<p class="text-[0.55rem] font-black text-gray-400 uppercase tracking-widest">Akses Kontrol</p>
							<span class="px-3 py-1.5 border-2 border-black rounded-lg text-[0.6rem] font-black uppercase tracking-widest inline-block {getRoleColor(admin.role)}">
								{admin.role}
							</span>
						</div>
						<div class="text-right space-y-2">
							<p class="text-[0.55rem] font-black text-gray-400 uppercase tracking-widest">Status Akun</p>
							<div class="flex items-center justify-end gap-1.5">
								<div class="w-2 h-2 rounded-full border border-black bg-green-500"></div>
								<span class="text-[0.65rem] font-black uppercase">Active</span>
							</div>
						</div>
					</div>

					<div class="pt-4 border-t-2 border-black border-dashed flex items-center justify-between">
						<div class="text-[0.55rem] font-bold text-gray-400">
							BERGABUNG: {new Date(admin.created_at).toLocaleDateString()}
						</div>
						<div class="flex gap-2">
							{#if isSuperAdmin || admin.id === auth.user?.id}
								<button class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-white shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5" onclick={() => openEditModal(admin)}>
									<i class="ph-bold ph-pencil-simple text-lg"></i>
								</button>
							{/if}
							{#if isSuperAdmin && admin.id !== auth.user?.id}
								<button class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-white text-red-500 shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5" onclick={() => handleDelete(admin.id)}>
									<i class="ph-bold ph-trash-simple text-lg"></i>
								</button>
							{/if}
						</div>
					</div>
				</div>
			{:else}
				<div class="px-8 py-20 text-center opacity-30">
					<p class="text-xl font-black uppercase tracking-widest">Tidak ada admin ditemukan</p>
				</div>
			{/each}
		</div>
	</div>

	<div
		class="p-6 bg-soft-periwinkle/5 border-2 border-black border-dashed rounded-2xl flex items-center justify-between"
	>
		<p
			class="text-[0.7rem] font-black text-gray-400 uppercase tracking-widest leading-loose"
		>
			<i class="ph-bold ph-info mr-2"></i> Only Super Admins can manage other
			administrator permissions and roles.
		</p>
		<p class="text-[0.7rem] font-black text-gray-400 uppercase">
			Total {admins.length} Administrators
		</p>
	</div>
</div>

<!-- Modal: Create Admin -->
<PDrawer
	isOpen={isCreateModalOpen}
	onClose={() => (isCreateModalOpen = false)}
	title="Daftarkan Admin Baru"
>
	<div class="p-10 space-y-8 pb-16">
		<div class="p-form-group">
			<label class="p-label uppercase text-xs">Nama Lengkap</label>
			<input
				type="text"
				class="p-input !bg-gray-50 focus:!bg-white"
				placeholder="Contoh: Zahra Staff"
				bind:value={newAdminName}
			/>
		</div>
		<div class="p-form-group">
			<label class="p-label uppercase text-xs">Email Address</label>
			<input
				type="email"
				class="p-input !bg-gray-50 focus:!bg-white"
				placeholder="admin@pdkt.id"
				bind:value={newAdminEmail}
			/>
		</div>
		<div class="p-form-group">
			<label class="p-label uppercase text-xs"
				>Password Bawaan (Default)</label
			>
			<div class="relative">
				<input
					type="password"
					class="p-input !bg-gray-50 focus:!bg-white pr-10"
					placeholder="••••••••"
					bind:value={newAdminPassword}
				/>
				<i
					class="ph-bold ph-lock text-gray-400 absolute right-5 top-1/2 -translate-y-1/2"
				></i>
			</div>
		</div>
		<div class="p-form-group">
			<label class="p-label uppercase text-xs">Konfirmasi Password</label>
			<div class="relative">
				<input
					type="password"
					class="p-input !bg-gray-50 focus:!bg-white pr-10"
					placeholder="••••••••"
					bind:value={newAdminConfirmPassword}
				/>
				<i
					class="ph-bold ph-check-square text-gray-400 absolute right-5 top-1/2 -translate-y-1/2"
				></i>
			</div>
			<p class="text-[0.6rem] font-bold text-gray-400 mt-2 uppercase">
				Pastikan password sama dengan di atas.
			</p>
		</div>
		<div class="p-form-group">
			<label class="p-label uppercase text-xs">Akses Role</label>
			<div class="relative">
				<select
					class="p-input appearance-none bg-gray-50 cursor-pointer pr-10"
					bind:value={newAdminRole}
				>
					<option value="Absensi">Staff Absensi</option>
					<option value="Romance">Staff Romantic Room</option>
					<option value="Admin">Admin (Full Access)</option>
					<option value="Super Admin">Super Admin</option>
				</select>
				<i
					class="ph-bold ph-caret-down text-black absolute right-5 top-1/2 -translate-y-1/2 pointer-events-none"
				></i>
			</div>
		</div>

		<div
			class="bg-gray-50 border-2 border-dashed border-black/10 p-6 rounded-3xl flex items-start gap-4"
		>
			<i class="ph-bold ph-warning-circle text-2xl text-orange-400"></i>
			<div>
				<p
					class="text-[0.7rem] font-black text-gray-500 uppercase tracking-widest mb-1 leading-normal"
				>
					Penting!
				</p>
				<p
					class="text-[0.65rem] font-bold text-gray-400 leading-relaxed uppercase"
				>
					Admin yang ditambahkan di sini harus juga didaftarkan
					melalui menu Authentication Supabase agar bisa login.
				</p>
			</div>
		</div>

		<div class="pt-6">
			<PButton variant="primary" fullWidth onclick={handleCreateAdmin}>
				SIMPAN ADMIN DATA <i class="ph-bold ph-check-circle ml-2"></i>
			</PButton>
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
		<div class="p-10 space-y-8 pb-16">
			<div class="p-form-group">
				<label class="p-label uppercase text-xs">Nama Lengkap</label>
				<input
					type="text"
					class="p-input !bg-gray-50 focus:!bg-white"
					bind:value={editingAdmin.name}
				/>
			</div>
			<div class="p-form-group">
				<label class="p-label uppercase text-xs">Email Address</label>
				<input
					type="email"
					class="p-input !bg-gray-200 cursor-not-allowed"
					value={editingAdmin.email}
					disabled
				/>
			</div>

			<!-- Update Password (Hanya untuk diri sendiri) -->
			{#if editingAdmin.id === auth.user?.id}
				<div class="p-form-group">
					<label class="p-label uppercase text-xs"
						>Ganti Password (Opsional)</label
					>
					<div class="relative">
						<input
							type="password"
							class="p-input !bg-gray-50 focus:!bg-white pr-10"
							placeholder="Isi jika ingin ganti password"
							bind:value={editPassword}
						/>
						<i
							class="ph-bold ph-key text-gray-400 absolute right-5 top-1/2 -translate-y-1/2"
						></i>
					</div>
				</div>
				<div class="p-form-group">
					<label class="p-label uppercase text-xs"
						>Konfirmasi Password Baru</label
					>
					<div class="relative">
						<input
							type="password"
							class="p-input !bg-gray-50 focus:!bg-white pr-10"
							placeholder="Ketik ulang password baru"
							bind:value={editConfirmPassword}
						/>
						<i
							class="ph-bold ph-check-square text-gray-400 absolute right-5 top-1/2 -translate-y-1/2"
						></i>
					</div>
					<p
						class="text-[0.6rem] font-bold text-gray-400 mt-2 uppercase"
					>
						Kosongkan keduanya jika tidak ingin mengubah password.
					</p>
				</div>
			{/if}

			<div class="p-form-group">
				<label class="p-label uppercase text-xs">Akses Role</label>
				<div class="relative">
					<select
						class="p-input appearance-none cursor-pointer pr-10 {canEditRole
							? 'bg-gray-50'
							: 'bg-gray-200 cursor-not-allowed'}"
						bind:value={editingAdmin.role}
						disabled={!canEditRole}
					>
						<option value="Absensi">Staff Absensi</option>
						<option value="Romance">Staff Romantic Room</option>
						<option value="Admin">Admin (Full Access)</option>
						<option value="Super Admin">Super Admin</option>
					</select>
					<i
						class="ph-bold ph-caret-down text-black absolute right-5 top-1/2 -translate-y-1/2 pointer-events-none"
					></i>
				</div>
				{#if !canEditRole}
					<p
						class="text-[0.6rem] font-bold text-orange-400 mt-2 uppercase tracking-tighter leading-relaxed"
					>
						{editingAdmin.id === auth.user?.id
							? "Super Admin dilarang mengubah akses role-nya sendiri demi keamanan."
							: "Hanya Super Admin yang dapat mengubah level akses admin lain."}
					</p>
				{/if}
			</div>

			<div class="pt-6">
				<PButton
					variant="primary"
					fullWidth
					onclick={handleUpdateAdmin}
				>
					SIMPAN PERUBAHAN <i class="ph-bold ph-check-circle ml-2"
					></i>
				</PButton>
			</div>
		</div>
	{/if}
</PDrawer>
