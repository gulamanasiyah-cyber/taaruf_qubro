<script lang="ts">
	import { goto } from '$app/navigation';

	let name = $state('');
	let email = $state('');
	let password = $state('');
	let securityCode = $state('');
	let role = $state('super_admin');

	function handleAddAdmin() {
		console.log('Adding new admin:', { name, email, role });
		name = '';
		email = '';
		password = '';
		securityCode = '';
		role = 'super_admin';
		alert('Admin user added successfully!');
		goto('/admin/admin-users');
	}
</script>

<div class="space-y-6 max-w-xl pb-20">
	<!-- Header -->
	<header class="flex items-center gap-4">
		<button
			onclick={() => goto('/admin/admin-users')}
			class="w-9 h-9 bg-white border-2 border-black rounded-xl flex items-center justify-center text-black hover:bg-gray-100 transition-all cursor-pointer shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5"
		>
			<i class="ph-bold ph-arrow-left text-sm"></i>
		</button>
		<div>
			<h1 class="text-2xl font-black tracking-tight text-black leading-tight uppercase">Tambah Admin Baru</h1>
			<p class="text-xs text-gray-500 font-bold tracking-wider uppercase mt-1">Create a new administrator account</p>
		</div>
	</header>

	<!-- Form Card -->
	<div class="bg-white rounded-2xl border-4 border-black p-6 shadow-[6px_6px_0px_#1E293B]">
		<!-- Icon header -->
		<div class="flex items-center gap-4 mb-6 pb-6 border-b-2 border-black">
			<div class="w-12 h-12 rounded-xl bg-indigo-100 border-2 border-black flex items-center justify-center shadow-[2px_2px_0px_#000]">
				<i class="ph-bold ph-user-plus text-black text-xl"></i>
			</div>
			<div>
				<h3 class="text-xs font-black text-black uppercase">Create New Admin Account</h3>
				<p class="text-[0.65rem] font-bold text-gray-500 uppercase tracking-wider mt-0.5">Fill in the form to register a new administrator</p>
			</div>
		</div>

		<div class="space-y-5">
			<!-- Full Name -->
			<div class="space-y-1.5">
				<label class="block text-xs font-black text-black uppercase tracking-wider" for="name">Full Name</label>
				<div class="flex items-center px-3.5 py-2.5 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
					<input
						type="text"
						id="name"
						class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400 uppercase"
						placeholder="Administrator Name"
						bind:value={name}
					/>
				</div>
			</div>

			<!-- Email -->
			<div class="space-y-1.5">
				<label class="block text-xs font-black text-black uppercase tracking-wider" for="email">Work Email</label>
				<div class="flex items-center px-3.5 py-2.5 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000]">
					<input
						type="email"
						id="email"
						class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400 animate-none"
						placeholder="name@pdkt.id"
						bind:value={email}
					/>
				</div>
			</div>

			<!-- Password -->
			<div class="space-y-1.5">
				<label class="block text-xs font-black text-black uppercase tracking-wider" for="password">Temporary Password</label>
				<div class="flex items-center px-3.5 py-2.5 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000] relative">
					<input
						type="password"
						id="password"
						class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400 pr-10 animate-none"
						placeholder="••••••••"
						bind:value={password}
					/>
					<i class="ph-bold ph-key absolute right-3.5 top-1/2 -translate-y-1/2 text-black text-sm pointer-events-none"></i>
				</div>
				<p class="text-[0.6rem] font-bold text-gray-400 uppercase tracking-wider">Will be sent to the email</p>
			</div>

			<!-- Security Code -->
			<div class="space-y-1.5">
				<label class="block text-xs font-black text-black uppercase tracking-wider" for="securityCode">Master Security Code</label>
				<div class="flex items-center px-3.5 py-2.5 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000] relative">
					<input
						type="password"
						id="securityCode"
						class="bg-transparent border-none outline-none text-sm w-full font-bold text-black placeholder:text-gray-400 pr-10 animate-none"
						placeholder="••••••••"
						bind:value={securityCode}
					/>
					<i class="ph-bold ph-shield absolute right-3.5 top-1/2 -translate-y-1/2 text-black text-sm pointer-events-none"></i>
				</div>
				<p class="text-[0.6rem] font-bold text-gray-400 uppercase tracking-wider">Required for high-level clearance</p>
			</div>

			<!-- Role -->
			<div class="space-y-1.5">
				<label class="block text-xs font-black text-black uppercase tracking-wider" for="role">Role Level</label>
				<div class="flex items-center px-3.5 py-2.5 bg-white border-2 border-black rounded-xl shadow-[2px_2px_0px_#000] relative">
					<select
						id="role"
						class="w-full bg-transparent border-none outline-none text-sm font-bold text-black cursor-pointer pr-10 appearance-none"
						bind:value={role}
					>
						<option value="super_admin" class="font-bold text-black">Super Admin</option>
						<option value="absensi" class="font-bold text-black">Absensi</option>
						<option value="rr" class="font-bold text-black">Romantic Room (RR)</option>
					</select>
					<i class="ph ph-caret-down absolute right-3.5 top-1/2 -translate-y-1/2 text-black text-sm pointer-events-none"></i>
				</div>
			</div>

			<!-- Submit -->
			<div class="pt-2">
				<button
					class="w-full bg-primary text-white border-2 border-black rounded-xl py-3 text-center font-black text-xs uppercase tracking-wider transition-all shadow-[4px_4px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 flex items-center justify-center gap-2 cursor-pointer"
					onclick={handleAddAdmin}
				>
					<i class="ph-bold ph-paper-plane-tilt text-base"></i> Create Admin Account
				</button>
				<p class="text-center text-[0.65rem] font-bold text-gray-400 uppercase tracking-wider mt-3">
					The new admin will receive an email with login instructions.
				</p>
			</div>
		</div>
	</div>

	<!-- Guidelines -->
	<div class="bg-white border-2 border-black border-dashed p-5 rounded-2xl shadow-[4px_4px_0px_#000]">
		<h4 class="text-xs font-black text-black uppercase tracking-wider mb-3 flex items-center gap-2">
			<i class="ph-bold ph-info text-black text-sm"></i> Guidelines
		</h4>
		<ul class="space-y-2">
			<li class="flex items-start gap-2.5 text-xs text-gray-500 font-bold uppercase tracking-wider">
				<i class="ph ph-info text-black mt-0.5 text-sm shrink-0"></i>
				<span><strong>Master Security Code</strong> is required only for creating super‑admin accounts.</span>
			</li>
			<li class="flex items-start gap-2.5 text-xs text-gray-500 font-bold uppercase tracking-wider">
				<i class="ph ph-warning-circle text-black mt-0.5 text-sm shrink-0"></i>
				<span><strong>Temporary passwords</strong> must be changed on first login.</span>
			</li>
			<li class="flex items-start gap-2.5 text-xs text-gray-500 font-bold uppercase tracking-wider">
				<i class="ph ph-shield-check text-black mt-0.5 text-sm shrink-0"></i>
				<span><strong>Role permissions</strong> define what actions the admin can perform.</span>
			</li>
		</ul>
	</div>
</div>