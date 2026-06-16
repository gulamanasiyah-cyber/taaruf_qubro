<script lang="ts">
	import { goto } from '$app/navigation';

	// Mock data for admin users
	const admins = [
		{ id: 1, name: 'Super Admin', email: 'super@pdkt.id', role: 'super_admin', status: 'Active', lastLogin: '2024-04-19 14:30' },
		{ id: 2, name: 'Admin Absensi', email: 'absensi@pdkt.id', role: 'absensi', status: 'Active', lastLogin: '2024-04-18 09:15' },
		{ id: 3, name: 'Admin Romantic Room', email: 'rr@pdkt.id', role: 'rr', status: 'Active', lastLogin: '2024-04-10 11:45' },
		{ id: 4, name: 'Super Admin 2', email: 'super2@pdkt.id', role: 'super_admin', status: 'Inactive', lastLogin: '2024-04-19 20:22' },
		{ id: 5, name: 'Admin Absensi 2', email: 'absensi2@pdkt.id', role: 'absensi', status: 'Active', lastLogin: '2024-04-17 16:10' },
	];

	const roleLabel: Record<string, { label: string; color: string; bg: string }> = {
		super_admin: { label: 'Super Admin', color: '#ffffff', bg: '#000000' },
		absensi: { label: 'Absensi', color: '#000000', bg: '#93C5FD' },
		rr: { label: 'Romantic Room', color: '#ffffff', bg: '#db2777' },
	};

	function handleEdit(id: number) {
		console.log('Edit admin', id);
	}

	function handleDelete(id: number) {
		if (confirm('Are you sure you want to delete this admin?')) {
			console.log('Delete admin', id);
		}
	}

	function handleToggleStatus(id: number) {
		console.log('Toggle status', id);
	}
</script>

<div class="space-y-6 pb-20">
	<!-- Header -->
	<header class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
		<div>
			<h1 class="text-2xl font-black tracking-tight text-black leading-tight uppercase">
				Kelola Admin
			</h1>
			<p class="text-xs text-gray-500 font-bold tracking-wider uppercase mt-1">
				Management for administrator accounts
			</p>
		</div>
		<button
			onclick={() => goto('/admin/admin-users/add')}
			class="btn w-full sm:w-auto px-4 bg-primary text-white border-2 border-black rounded-lg text-xs font-black uppercase tracking-wider transition-all shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 flex items-center justify-center gap-2 cursor-pointer h-9 shrink-0"
		>
			<i class="ph-bold ph-plus-circle text-lg"></i> Tambah Admin
		</button>
	</header>

	<!-- Stats mini cards -->
	<div class="grid grid-cols-2 lg:grid-cols-4 gap-4">
		{#each [
			{ label: 'Total Admin', value: '5', detail: 'All Roles', shadowColor: '#93C5FD' },
			{ label: 'Active', value: '4', detail: 'Online / Active', shadowColor: '#86EFAC' },
			{ label: 'Super Admin', value: '1', detail: 'Highest Privilege', shadowColor: '#F472B6' },
			{ label: 'Last Added', value: '2d', detail: 'Since last admin', shadowColor: '#FCD34D' },
		] as card}
			<div class="p-5 rounded-2xl border-4 border-black bg-white shadow-[4px_4px_0px_#000] transition-all hover:translate-x-0.5 hover:translate-y-0.5 hover:shadow-[2px_2px_0px_#000]">
				<p class="text-[0.58rem] font-black uppercase tracking-widest text-gray-500 mb-2">{card.label}</p>
				<div class="flex items-baseline gap-2">
					<h3 class="text-2xl font-black text-black">{card.value}</h3>
					<span class="text-[0.55rem] font-bold px-1.5 py-0.5 border-2 border-black rounded uppercase shadow-[1px_1px_0px_#000]" style="background-color: {card.shadowColor};">
						{card.detail}
					</span>
				</div>
			</div>
		{/each}
	</div>

	<!-- Table Card -->
	<div class="bg-white rounded-2xl border-4 border-black shadow-[6px_6px_0px_#1E293B] overflow-hidden mb-6">
		<!-- Table header bar -->
		<div class="p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-3 border-b-2 border-black bg-gray-50/50">
			<h4 class="text-xs font-black uppercase text-black">Daftar Admin</h4>
			<div class="flex flex-wrap items-center gap-2">
				<!-- Search -->
				<div class="flex items-center gap-2 px-3.5 py-1.5 bg-white border-2 border-black rounded-xl w-56 shadow-[2px_2px_0px_#000]">
					<i class="ph ph-magnifying-glass text-black text-sm"></i>
					<input
						type="text"
						placeholder="Cari nama atau email..."
						class="bg-transparent border-none outline-none text-xs w-full placeholder:text-gray-400 text-black font-bold uppercase"
					/>
				</div>
				<!-- Role filter -->
				<div class="relative flex items-center px-3.5 py-1.5 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
					<select class="appearance-none bg-transparent border-none outline-none text-xs font-bold text-black cursor-pointer pr-6">
						<option value="" class="font-bold text-black">Semua Role</option>
						<option value="super_admin" class="font-bold text-black">Super Admin</option>
						<option value="absensi" class="font-bold text-black">Absensi</option>
						<option value="rr" class="font-bold text-black">Romantic Room</option>
					</select>
					<i class="ph-bold ph-caret-down absolute right-2.5 top-1/2 -translate-y-1/2 text-black text-xs pointer-events-none"></i>
				</div>
			</div>
		</div>

		<div class="overflow-x-auto">
			<table class="w-full text-left border-collapse">
				<thead>
					<tr class="border-b-2 border-black bg-gray-100 text-black">
						<th class="px-5 py-3.5 font-black uppercase text-[0.55rem] tracking-wider">Nama</th>
						<th class="px-5 py-3.5 font-black uppercase text-[0.55rem] tracking-wider">Email</th>
						<th class="px-5 py-3.5 font-black uppercase text-[0.55rem] tracking-wider">Role</th>
						<th class="px-5 py-3.5 font-black uppercase text-[0.55rem] tracking-wider">Status</th>
						<th class="px-5 py-3.5 font-black uppercase text-[0.55rem] tracking-wider">Last Login</th>
						<th class="px-5 py-3.5 font-black uppercase text-[0.55rem] tracking-wider text-right">Actions</th>
					</tr>
				</thead>
				<tbody class="divide-y-2 divide-black">
					{#each admins as admin}
						{@const role = roleLabel[admin.role] || { label: admin.role, color: '#000000', bg: '#ffffff' }}
						<tr class="hover:bg-gray-50 transition-colors">
							<td class="px-5 py-4">
								<div class="flex items-center gap-3">
									<div class="w-8 h-8 rounded-xl bg-white border-2 border-black flex items-center justify-center text-black font-black text-xs shrink-0 shadow-[1px_1px_0px_#000]">
										{admin.name[0]}
									</div>
									<div>
										<p class="text-xs font-black text-black uppercase">{admin.name}</p>
										<p class="text-[0.58rem] font-bold text-gray-500 uppercase mt-0.5">ADM-{admin.id}</p>
									</div>
								</div>
							</td>
							<td class="px-5 py-4">
								<span class="text-xs font-bold text-gray-500 uppercase">{admin.email}</span>
							</td>
							<td class="px-5 py-4">
								<span
									class="px-2.5 py-1 rounded-lg text-[0.58rem] font-black uppercase tracking-wider border-2 border-black shadow-[1px_1px_0px_#000]"
									style="background-color: {role.bg}; color: {role.color}; border-color: #000000;"
								>
									{role.label}
								</span>
							</td>
							<td class="px-5 py-4">
								<div class="flex items-center gap-2">
									<span class="px-2.5 py-1 rounded-lg text-[0.58rem] font-black uppercase tracking-wider border-2 border-black shadow-[1px_1px_0px_#000] {admin.status === 'Active' ? 'bg-emerald-100 text-emerald-800' : 'bg-gray-100 text-gray-500'}">
										{admin.status}
									</span>
									<button
										class="w-6 h-6 rounded-lg flex items-center justify-center hover:bg-gray-100 transition-colors cursor-pointer border border-transparent"
										onclick={() => handleToggleStatus(admin.id)}
										title="Toggle Status"
									>
										<i class="ph-bold {admin.status === 'Active' ? 'ph-toggle-right text-emerald-600' : 'ph-toggle-left text-gray-400'} text-lg"></i>
									</button>
								</div>
							</td>
							<td class="px-5 py-4">
								<p class="text-xs font-bold text-black uppercase">{admin.lastLogin}</p>
								<p class="text-[0.58rem] font-bold text-gray-400 uppercase mt-0.5">UTC+7</p>
							</td>
							<td class="px-5 py-4 text-right">
								<div class="flex justify-end items-center gap-1.5">
									<button
										class="w-7 h-7 rounded-lg flex items-center justify-center bg-white hover:bg-gray-100 text-black transition-all cursor-pointer border-2 border-black shadow-[1px_1px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5"
										onclick={() => handleEdit(admin.id)}
										title="Edit"
									>
										<i class="ph-bold ph-pencil-simple text-xs"></i>
									</button>
									<button
										class="w-7 h-7 rounded-lg flex items-center justify-center bg-red-100 hover:bg-red-200 text-red-750 transition-all cursor-pointer border-2 border-black shadow-[1px_1px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5"
										onclick={() => handleDelete(admin.id)}
										title="Delete"
									>
										<i class="ph-bold ph-trash text-xs"></i>
									</button>
								</div>
							</td>
						</tr>
					{/each}
				</tbody>
			</table>
		</div>

		<!-- Pagination -->
		<div class="px-5 py-4 border-t-2 border-black flex items-center justify-between bg-gray-50/50">
			<p class="text-[0.65rem] font-bold text-gray-500 uppercase">Showing 5 of 5 administrators</p>
			<div class="flex items-center gap-1.5">
				<button class="w-8 h-8 rounded-xl bg-white border-2 border-black flex items-center justify-center text-black hover:bg-gray-100 transition-all shadow-[1px_1px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 disabled:opacity-40 cursor-pointer" disabled>
					<i class="ph-bold ph-caret-left text-xs"></i>
				</button>
				<button class="w-8 h-8 rounded-xl bg-slate-900 text-white border-2 border-black flex items-center justify-center text-xs font-black shadow-[1px_1px_0px_#000] cursor-pointer">1</button>
				<button class="w-8 h-8 rounded-xl bg-white border-2 border-black flex items-center justify-center text-black text-xs font-black hover:bg-gray-100 transition-all shadow-[1px_1px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 cursor-pointer">2</button>
				<button class="w-8 h-8 rounded-xl bg-white border-2 border-black flex items-center justify-center text-black hover:bg-gray-100 transition-all shadow-[1px_1px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 cursor-pointer">
					<i class="ph-bold ph-caret-right text-xs"></i>
				</button>
			</div>
		</div>
	</div>

	<!-- Info Panel -->
	<div class="bg-white border-2 border-black border-dashed p-5 rounded-2xl shadow-[4px_4px_0px_#000]">
		<h4 class="text-xs font-black text-black uppercase tracking-wider mb-3 flex items-center gap-2">
			<i class="ph-bold ph-info text-black text-sm"></i> Guidelines
		</h4>
		<ul class="space-y-2">
			<li class="flex items-start gap-2.5 text-xs text-gray-500 font-bold uppercase tracking-wider">
				<i class="ph ph-shield-check text-black mt-0.5 text-sm shrink-0"></i>
				<span><strong>Super Administrator</strong> can manage all admin accounts and system settings.</span>
			</li>
			<li class="flex items-start gap-2.5 text-xs text-gray-500 font-bold uppercase tracking-wider">
				<i class="ph ph-warning-circle text-black mt-0.5 text-sm shrink-0"></i>
				<span><strong>Deleting an admin</strong> is irreversible. Ensure you have proper authorization.</span>
			</li>
			<li class="flex items-start gap-2.5 text-xs text-gray-500 font-bold uppercase tracking-wider">
				<i class="ph ph-user-x text-black mt-0.5 text-sm shrink-0"></i>
				<span><strong>Status "Inactive"</strong> means the admin cannot log in until reactivated.</span>
			</li>
		</ul>
	</div>
</div>