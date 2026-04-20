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

	function handleEdit(id: number) {
		console.log('Edit admin', id);
		// TODO: Navigate to edit page
	}

	function handleDelete(id: number) {
		if (confirm('Are you sure you want to delete this admin?')) {
			console.log('Delete admin', id);
			// TODO: Delete from backend
		}
	}

	function handleToggleStatus(id: number) {
		console.log('Toggle status', id);
		// TODO: Update status
	}
</script>

<div class="space-y-8">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-6">
		<div>
			<h2 class="text-3xl font-black uppercase tracking-tight">Kelola Admin</h2>
			<p class="text-[0.75rem] font-bold text-gray-500 uppercase tracking-widest mt-1">Management for administrator accounts</p>
		</div>
		<div class="flex gap-3">
			<button
				class="btn !bg-white hover:!bg-gray-50 border-2"
				onclick={() => goto('/admin')}
			>
				<i class="ph-bold ph-arrow-left mr-2"></i> Back to Dashboard
			</button>
			<button
				class="btn !bg-primary !text-white !border-black shadow-[4px_4px_0px_#1E293B]"
				onclick={() => goto('/admin/admin-users/add')}
			>
				<i class="ph-bold ph-plus mr-2"></i> Tambah Admin
			</button>
		</div>
	</header>

	<!-- Stats Cards -->
	<div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
		<div class="bg-white border-4 border-black p-6 shadow-[6px_6px_0px_#1E293B]">
			<p class="text-[0.65rem] font-black text-gray-400 uppercase tracking-[0.2em] mb-4">Total Admin</p>
			<h3 class="text-4xl font-black mb-2">5</h3>
			<p class="text-[0.7rem] font-bold text-soft-periwinkle uppercase tracking-wider">All Roles</p>
		</div>
		<div class="bg-white border-4 border-black p-6 shadow-[6px_6px_0px_#1E293B]">
			<p class="text-[0.65rem] font-black text-gray-400 uppercase tracking-[0.2em] mb-4">Active</p>
			<h3 class="text-4xl font-black mb-2">4</h3>
			<p class="text-[0.7rem] font-bold text-green-600 uppercase tracking-wider">Online / Active</p>
		</div>
		<div class="bg-white border-4 border-black p-6 shadow-[6px_6px_0px_#1E293B]">
			<p class="text-[0.65rem] font-black text-gray-400 uppercase tracking-[0.2em] mb-4">Super Admin</p>
			<h3 class="text-4xl font-black mb-2">1</h3>
			<p class="text-[0.7rem] font-bold text-plum uppercase tracking-wider">Highest Privilege</p>
		</div>
		<div class="bg-white border-4 border-black p-6 shadow-[6px_6px_0px_#1E293B]">
			<p class="text-[0.65rem] font-black text-gray-400 uppercase tracking-[0.2em] mb-4">Last Added</p>
			<h3 class="text-4xl font-black mb-2">2 days</h3>
			<p class="text-[0.7rem] font-bold text-amber-500 uppercase tracking-wider">Since last admin</p>
		</div>
	</div>

	<!-- Table -->
	<div class="bg-white border-4 border-black shadow-[8px_8px_0px_#1E293B] overflow-hidden">
		<div class="p-6 border-b-4 border-black bg-gray-50 flex items-center justify-between">
			<h4 class="text-xl font-black uppercase tracking-tight">Daftar Admin</h4>
			<div class="flex items-center gap-4">
				<div class="p-input !py-2 !px-4 flex items-center gap-3 !w-64 shadow-[2px_2px_0px_#1E293B]">
					<i class="ph ph-magnifying-glass text-gray-500 font-bold"></i>
					<input
						type="text"
						placeholder="Cari nama atau email..."
						class="bg-transparent border-none outline-none font-bold text-[0.8rem] w-full"
					/>
				</div>
				<select class="p-input !py-2 !px-4 !w-48 appearance-none cursor-pointer">
					<option value="">Semua Role</option>
					<option value="superadmin">Super Admin</option>
					<option value="admin">Administrator</option>
					<option value="moderator">Moderator</option>
					<option value="viewer">Viewer</option>
				</select>
			</div>
		</div>

		<div class="overflow-x-auto">
			<table class="w-full">
				<thead>
					<tr class="border-b-2 border-black bg-gray-100 text-left">
						<th class="p-4 font-black uppercase text-[0.7rem] tracking-widest text-gray-500">Nama</th>
						<th class="p-4 font-black uppercase text-[0.7rem] tracking-widest text-gray-500">Email</th>
						<th class="p-4 font-black uppercase text-[0.7rem] tracking-widest text-gray-500">Role</th>
						<th class="p-4 font-black uppercase text-[0.7rem] tracking-widest text-gray-500">Status</th>
						<th class="p-4 font-black uppercase text-[0.7rem] tracking-widest text-gray-500">Last Login</th>
						<th class="p-4 font-black uppercase text-[0.7rem] tracking-widest text-gray-500">Actions</th>
					</tr>
				</thead>
				<tbody>
					{#each admins as admin}
						<tr class="border-b border-gray-200 hover:bg-gray-50 transition-colors">
							<td class="p-4">
								<div class="flex items-center gap-4">
									<div class="w-10 h-10 bg-soft-periwinkle border-2 border-black rounded-lg flex items-center justify-center">
										<i class="ph-bold ph-user text-white"></i>
									</div>
									<div>
										<p class="font-black text-[0.85rem]">{admin.name}</p>
										<p class="text-[0.65rem] font-bold text-gray-400">ID: ADM-{admin.id}</p>
									</div>
								</div>
							</td>
							<td class="p-4">
								<p class="font-bold text-[0.85rem]">{admin.email}</p>
							</td>
							<td class="p-4">
								<span class="p-badge
									{admin.role === 'Super Administrator' ? '!bg-plum !text-white !border-plum' :
									admin.role === 'Administrator' ? '!bg-primary !text-white !border-primary' :
									admin.role === 'Moderator' ? '!bg-amber-500 !text-white !border-amber-500' :
									'!bg-gray-300 !text-gray-700 !border-gray-500'}">
									{admin.role}
								</span>
							</td>
							<td class="p-4">
								<div class="flex items-center gap-2">
									<span class="p-badge {admin.status === 'Active' ? '!bg-green-100 !text-green-700 !border-green-700' : '!bg-gray-100 !text-gray-700 !border-gray-500'}">
										{admin.status}
									</span>
									<button
										class="w-8 h-8 border-2 border-black rounded-lg flex items-center justify-center bg-white hover:bg-gray-100 transition-colors"
										onclick={() => handleToggleStatus(admin.id)}
										title="Toggle Status"
									>
										<i class="ph-bold {admin.status === 'Active' ? 'ph-toggle-right text-green-600' : 'ph-toggle-left text-gray-400'}"></i>
									</button>
								</div>
							</td>
							<td class="p-4">
								<p class="font-bold text-[0.8rem]">{admin.lastLogin}</p>
								<p class="text-[0.65rem] font-bold text-gray-400">UTC+7</p>
							</td>
							<td class="p-4">
								<div class="flex items-center gap-2">
									<button
										class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-white hover:bg-gray-100 transition-colors"
										onclick={() => handleEdit(admin.id)}
										title="Edit"
									>
										<i class="ph-bold ph-pencil text-primary"></i>
									</button>
									<button
										class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-white hover:bg-gray-100 transition-colors"
										onclick={() => handleDelete(admin.id)}
										title="Delete"
									>
										<i class="ph-bold ph-trash text-red-600"></i>
									</button>
									<button
										class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-white hover:bg-gray-100 transition-colors"
										onclick={() => goto(`/admin/admin-users/${admin.id}`)} title="View"
									>
										<i class="ph-bold ph-eye text-gray-700"></i>
									</button>
								</div>
							</td>
						</tr>
					{/each}
				</tbody>
			</table>
		</div>

		<div class="p-6 border-t-4 border-black bg-gray-50 flex items-center justify-between">
			<p class="text-[0.75rem] font-bold text-gray-500">Showing 5 of 5 administrators</p>
			<div class="flex gap-2">
				<button class="btn !bg-white border-2 disabled:opacity-50" disabled>
					<i class="ph-bold ph-caret-left"></i> Prev
				</button>
				<button class="btn !bg-primary !text-white !border-black">1</button>
				<button class="btn !bg-white border-2">2</button>
				<button class="btn !bg-white border-2">
					Next <i class="ph-bold ph-caret-right"></i>
				</button>
			</div>
		</div>
	</div>

	<!-- Info Panel -->
	<div class="bg-gray-50 border-2 border-black p-6">
		<h4 class="text-lg font-black uppercase tracking-tight mb-4">Guidelines</h4>
		<ul class="text-sm space-y-2">
			<li class="flex items-start gap-3">
				<i class="ph ph-info text-primary mt-0.5"></i>
				<span class="font-bold">Super Administrator</span> can manage all admin accounts and system settings.
			</li>
			<li class="flex items-start gap-3">
				<i class="ph ph-warning-circle text-amber-500 mt-0.5"></i>
				<span class="font-bold">Deleting an admin</span> is irreversible. Ensure you have proper authorization.
			</li>
			<li class="flex items-start gap-3">
				<i class="ph ph-shield-check text-green-600 mt-0.5"></i>
				<span class="font-bold">Status "Inactive"</span> means the admin cannot log in until reactivated.
			</li>
		</ul>
	</div>
</div>

<style>
	.btn {
		padding: 0.75rem 1.5rem;
		border: 2px solid #000;
		border-radius: 0.75rem;
		font-weight: 800;
		font-size: 0.875rem;
		background-color: #fff;
		cursor: pointer;
		transition: all 0.2s;
		display: inline-flex;
		align-items: center;
		justify-content: center;
	}
	.btn:hover {
		transform: translateY(-2px);
		box-shadow: 4px 4px 0px #1E293B;
	}
	.p-input {
		width: 100%;
		padding: 0.875rem 1rem;
		border: 2px solid #000;
		border-radius: 0.75rem;
		font-weight: 800;
		font-size: 0.875rem;
		background-color: #fff;
		transition: all 0.2s;
		outline: none;
	}
	.p-input:focus {
		box-shadow: 4px 4px 0px #1E293B;
	}
	.p-badge {
		display: inline-block;
		padding: 0.25rem 0.75rem;
		border: 2px solid;
		border-radius: 9999px;
		font-size: 0.65rem;
		font-weight: 800;
		text-transform: uppercase;
		letter-spacing: 0.05em;
	}
</style>