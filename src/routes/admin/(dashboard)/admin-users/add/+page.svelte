<script lang="ts">
	import { goto } from '$app/navigation';

	let name = $state('');
	let email = $state('');
	let password = $state('');
	let securityCode = $state('');
	let role = $state('super_admin'); // super_admin, absensi, rr

	function handleAddAdmin() {
		console.log('Adding new admin:', { name, email, role });
		// TODO: Integrate with backend API
		// Reset form
		name = '';
		email = '';
		password = '';
		securityCode = '';
		role = 'super_admin';
		// Show success message
		alert('Admin user added successfully!');
		// Redirect back to list
		goto('/admin/admin-users');
	}
</script>

<div class="space-y-8">
	<header class="flex flex-col lg:flex-row lg:items-center justify-between gap-6">
		<div>
			<h2 class="text-3xl font-black uppercase tracking-tight">Tambah Admin Baru</h2>
			<p class="text-[0.75rem] font-bold text-gray-500 uppercase tracking-widest mt-1">Create a new administrator account</p>
		</div>
		<div class="flex gap-3">
			<button
				class="btn !bg-white hover:!bg-gray-50 border-2"
				onclick={() => goto('/admin/admin-users')}
			>
				<i class="ph-bold ph-arrow-left mr-2"></i> Back to Admin List
			</button>
			<button
				class="btn !bg-primary !text-white !border-black shadow-[4px_4px_0px_#1E293B]"
				onclick={() => goto('/admin/admin-users')}
			>
				<i class="ph-bold ph-users mr-2"></i> View All Admins
			</button>
		</div>
	</header>

	<!-- Form Card -->
	<div class="bg-white border-4 border-black p-8 shadow-[8px_8px_0px_#1E293B] max-w-2xl">
		<div class="mb-10 text-left">
			<div class="w-14 h-14 bg-soft-periwinkle border-2 border-black rounded-xl flex items-center justify-center mb-6 shadow-[4px_4px_0px_#1E293B]">
				<i class="ph-bold ph-user-plus text-white text-3xl"></i>
			</div>
			<h3 class="text-2xl font-black uppercase tracking-tighter leading-none mb-3">Create New Admin Account</h3>
			<p class="text-[0.7rem] font-bold text-gray-500 uppercase tracking-widest">Fill the form below to register a new administrator</p>
		</div>

		<div class="space-y-6">
			<div class="p-form-group">
				<label class="p-label" for="name">Full Name</label>
				<input
					type="text"
					id="name"
					class="p-input !bg-gray-50 focus:!bg-white"
					placeholder="Administrator Name"
					bind:value={name}
				/>
			</div>

			<div class="p-form-group">
				<label class="p-label" for="email">Work Email</label>
				<input
					type="email"
					id="email"
					class="p-input !bg-gray-50 focus:!bg-white"
					placeholder="name@pdkt.id"
					bind:value={email}
				/>
			</div>

			<div class="p-form-group">
				<label class="p-label" for="password">Temporary Password</label>
				<div class="relative">
					<input
						type="password"
						id="password"
						class="p-input !bg-gray-100 placeholder:text-gray-400"
						placeholder="••••••••"
						bind:value={password}
					/>
					<i class="ph-bold ph-key absolute right-4 top-1/2 -translate-y-1/2 text-gray-400"></i>
				</div>
				<p class="text-[0.6rem] font-bold text-gray-400 mt-2 italic uppercase">Will be sent to the email</p>
			</div>

			<div class="p-form-group">
				<label class="p-label" for="securityCode">Master Security Code</label>
				<div class="relative">
					<input
						type="password"
						id="securityCode"
						class="p-input !bg-gray-100 placeholder:text-gray-400"
						placeholder="••••••••"
						bind:value={securityCode}
					/>
					<i class="ph-bold ph-shield absolute right-4 top-1/2 -translate-y-1/2 text-gray-400"></i>
				</div>
				<p class="text-[0.6rem] font-bold text-gray-400 mt-2 italic uppercase">Required for high-level clearance</p>
			</div>

			<div class="p-form-group">
				<label class="p-label" for="role">Role Level</label>
				<div class="relative">
					<select
						id="role"
						class="p-input appearance-none cursor-pointer pr-10 bg-white"
						bind:value={role}
					>
						<option value="super_admin">Super Admin</option>
						<option value="absensi">Absensi</option>
						<option value="rr">Romantic Room (RR)</option>
					</select>
					<i class="ph ph-caret-down font-bold text-black absolute right-4 top-1/2 -translate-y-1/2 pointer-events-none"></i>
				</div>
			</div>

			<div class="pt-8 space-y-4">
				<button
					class="wire-btn w-full !bg-plum !border-black !text-white shadow-[6px_6px_0px_#1E293B] active:translate-y-1 active:translate-x-1 active:shadow-none transition-all uppercase font-black tracking-widest"
					onclick={handleAddAdmin}
				>
					CREATE ADMIN ACCOUNT <i class="ph-bold ph-paper-plane-tilt ml-2"></i>
				</button>
				<p class="text-center text-[0.7rem] font-bold text-gray-500 uppercase tracking-widest">
					The new admin will receive an email with login instructions.
				</p>
			</div>
		</div>
	</div>

	<!-- Info Panel -->
	<div class="bg-gray-50 border-2 border-black p-6 max-w-2xl">
		<h4 class="text-lg font-black uppercase tracking-tight mb-4">Guidelines</h4>
		<ul class="text-sm space-y-2">
			<li class="flex items-start gap-3">
				<i class="ph ph-info text-primary mt-0.5"></i>
				<span class="font-bold">Master Security Code</span> is required only for creating super‑admin accounts.
			</li>
			<li class="flex items-start gap-3">
				<i class="ph ph-warning-circle text-amber-500 mt-0.5"></i>
				<span class="font-bold">Temporary passwords</span> must be changed on first login.
			</li>
			<li class="flex items-start gap-3">
				<i class="ph ph-shield-check text-green-600 mt-0.5"></i>
				<span class="font-bold">Role permissions</span> define what actions the admin can perform.
			</li>
		</ul>
	</div>
</div>

<style>
	.p-form-group {
		margin-bottom: 1.5rem;
	}
	.p-label {
		display: block;
		font-size: 0.75rem;
		font-weight: 800;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		color: #4b5563; /* gray-600 */
		margin-bottom: 0.5rem;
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
	.wire-btn {
		padding: 1rem 2rem;
		border: 2px solid;
		border-radius: 0.75rem;
		font-size: 0.875rem;
		cursor: pointer;
		transition: all 0.2s;
	}
</style>