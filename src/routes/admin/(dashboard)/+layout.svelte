<script lang="ts">
	import { page } from '$app/stores';
	import { onMount } from 'svelte';
	import { useAuth } from '$lib/auth.svelte';
	import { goto } from '$app/navigation';
	import PToast from '$lib/components/P-Toast.svelte';
	import { toast } from '$lib/toast';

	let { children } = $props();
	let isSidebarOpen = $state(false);
	const auth = useAuth();

	$effect(() => {
		if (auth.isInitialized && auth.isProfileLoaded) {
			if (!auth.isAuthenticated) {
				goto('/admin/login');
				return;
			}

			if (!auth.profile) {
				toast.error("Akses Ditolak: Anda tidak memiliki akses administrator!");
				auth.logout().then(() => {
					goto('/admin/login');
				});
			}
		}
	});

	const navGroups = [
		{
			label: 'Overview',
			items: [
				{ name: 'Dashboard', path: '/admin', icon: 'ph-house-simple' },
			]
		},
		{
			label: 'Peserta',
			items: [
				{ name: 'Katalog Peserta', path: '/admin/catalog', icon: 'ph-users-three' },
				{ name: 'Absensi', path: '/admin/absensi', icon: 'ph-calendar-check' },
			]
		},
		{
			label: 'Romantic Room',
			items: [
				{ name: 'Monitoring Room', path: '/admin/romantic-room', icon: 'ph-heart' },
				{ name: 'Antrian Room', path: '/admin/romantic-room/queue', icon: 'ph-users-list' },
				{ name: 'Laporan Kecocokan', path: '/admin/romantic-room/matches', icon: 'ph-bookmarks' },
			]
		},
		{
			label: 'System',
			items: [
				{ name: 'Kelola Admin', path: '/admin/admins', icon: 'ph-user-gear' },
				{ name: 'Pengaturan', path: '/admin/settings', icon: 'ph-gear-six' },
			]
		}
	];

	function isActive(path: string) {
		return $page.url.pathname === path;
	}

	async function handleLogout() {
		await auth.logout();
		goto('/admin/login');
	}
</script>

<PToast />

<div class="admin-shell min-h-screen flex bg-ghost-white">
	<!-- Desktop Sidebar -->
	<aside class="hidden lg:flex flex-col w-60 fixed h-screen z-20 overflow-hidden sidebar-brutal">
		<!-- Logo -->
		<div class="px-6 pt-7 pb-4">
			<div class="flex items-center gap-2.5">
				<div class="w-8 h-8 rounded-xl bg-primary border-2 border-black flex items-center justify-center shadow-[2px_2px_0px_#000]">
					<i class="ph-bold ph-heart text-white text-sm"></i>
				</div>
				<div>
					<h1 class="text-[0.95rem] font-black text-black tracking-tight leading-none">PDKT<span class="text-primary">.</span></h1>
					<p class="text-[0.55rem] text-gray-500 tracking-widest uppercase font-black mt-0.5">Admin Console</p>
				</div>
			</div>
		</div>

		<!-- Nav Groups -->
		<nav class="flex-1 px-3 py-2 space-y-5 overflow-y-auto no-scrollbar">
			{#each navGroups as group}
				<div>
					<p class="px-3 mb-1.5 text-[0.55rem] font-black tracking-[0.12em] uppercase text-gray-400">{group.label}</p>
					<div class="space-y-1">
						{#each group.items as item}
							<a
								href={item.path}
								class="nav-link flex items-center gap-3 px-3 py-2.5 rounded-xl text-[0.8rem] font-black transition-all relative group
								{isActive(item.path) ? 'nav-link-active' : 'nav-link-default'}"
							>
								<i class="ph-bold {item.icon} text-base flex-shrink-0 {isActive(item.path) ? 'text-white' : 'text-black'}"></i>
								<span class="{isActive(item.path) ? 'text-white' : 'text-black'}">{item.name}</span>
							</a>
						{/each}
					</div>
				</div>
			{/each}
		</nav>

		<!-- Bottom: User profile + logout -->
		<div class="p-3 border-t-2 border-black">
			{#if auth.profile || auth.user}
				{@const name = auth.profile?.name || auth.user?.email?.split('@')[0] || "Admin"}
				{@const role = auth.profile?.role || "Admin"}
				<div class="flex items-center gap-3 px-3 py-2.5 rounded-xl border-2 border-black bg-white shadow-[2px_2px_0px_#000] transition-all group">
					<div class="w-8 h-8 rounded-lg bg-soft-periwinkle border-2 border-black flex items-center justify-center text-white font-black text-xs flex-shrink-0">
						{name[0].toUpperCase()}
					</div>
					<div class="flex-1 min-w-0">
						<p class="text-[0.72rem] font-black text-black truncate leading-snug uppercase">{name}</p>
						<p class="text-[0.58rem] text-gray-500 uppercase font-bold mt-0.5">{role}</p>
					</div>
					<button
						onclick={handleLogout}
						class="w-7 h-7 rounded-lg border-2 border-black bg-white hover:bg-red-50 flex items-center justify-center text-black transition-all cursor-pointer flex-shrink-0"
						title="Logout"
					>
						<i class="ph-bold ph-sign-out text-sm"></i>
					</button>
				</div>
			{:else}
				<div class="px-3 py-3">
					<div class="w-full h-10 rounded-xl bg-white border-2 border-black shadow-[2px_2px_0px_#000] animate-pulse"></div>
				</div>
			{/if}

			<!-- System status -->
			<div class="mt-2 px-3 py-2 border-2 border-black bg-emerald-100 rounded-xl flex items-center gap-2">
				<span class="relative flex h-2 w-2">
					<span class="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75"></span>
					<span class="relative inline-flex rounded-full h-2 w-2 bg-emerald-500"></span>
				</span>
				<span class="text-[0.6rem] font-black text-emerald-800 uppercase tracking-wider">System Online</span>
			</div>
		</div>
	</aside>

	<!-- Mobile Header -->
	<header class="lg:hidden fixed top-0 w-full h-14 z-30 flex items-center justify-between px-5 bg-white border-b-4 border-black">
		<div class="flex items-center gap-2">
			<div class="w-7 h-7 rounded-lg bg-primary border-2 border-black flex items-center justify-center shadow-[1px_1px_0px_#000]">
				<i class="ph-bold ph-heart text-white text-xs"></i>
			</div>
			<h1 class="text-sm font-black text-black tracking-tight">PDKT<span class="text-primary">.</span></h1>
		</div>
		<button
			class="w-8 h-8 rounded-lg border-2 border-black bg-white flex items-center justify-center text-black hover:bg-gray-100 transition-all cursor-pointer"
			onclick={() => isSidebarOpen = !isSidebarOpen}
		>
			<i class="ph-bold {isSidebarOpen ? 'ph-x' : 'ph-list'} text-lg"></i>
		</button>
	</header>

	<!-- Mobile Sidebar Overlay -->
	{#if isSidebarOpen}
		<div
			class="lg:hidden fixed inset-0 bg-black/50 z-40 backdrop-blur-sm"
			onclick={() => isSidebarOpen = false}
		></div>
		<aside class="lg:hidden fixed left-0 top-0 w-60 h-full z-50 flex flex-col pt-14 border-r-4 border-black bg-white">
			<nav class="flex-1 px-3 py-4 space-y-5 overflow-y-auto no-scrollbar">
				{#each navGroups as group}
					<div>
						<p class="px-3 mb-1.5 text-[0.55rem] font-black tracking-[0.12em] uppercase text-gray-400">{group.label}</p>
						<div class="space-y-1">
							{#each group.items as item}
								<a
									href={item.path}
									class="nav-link flex items-center gap-3 px-3 py-2.5 rounded-xl text-[0.8rem] font-black transition-all relative group
									{isActive(item.path) ? 'nav-link-active' : 'nav-link-default'}"
									onclick={() => isSidebarOpen = false}
								>
									<i class="ph-bold {item.icon} text-base flex-shrink-0 {isActive(item.path) ? 'text-white' : 'text-black'}"></i>
									<span class="{isActive(item.path) ? 'text-white' : 'text-black'}">{item.name}</span>
								</a>
							{/each}
						</div>
					</div>
				{/each}
			</nav>
			<div class="p-3 border-t-2 border-black bg-white">
				<button
					onclick={handleLogout}
					class="w-full flex items-center justify-center gap-2 px-4 py-2.5 rounded-xl font-black text-xs bg-red-100 hover:bg-red-200 text-red-650 border-2 border-black shadow-[2px_2px_0px_#000] active:shadow-none active:translate-y-0.5 active:translate-x-0.5 transition-all cursor-pointer"
				>
					<i class="ph-bold ph-sign-out text-base"></i> Logout
				</button>
			</div>
		</aside>
	{/if}

	<!-- Main Content Area -->
	<main class="flex-1 lg:ml-60 pt-14 lg:pt-0 min-w-0 bg-ghost-white">
		<div class="p-5 lg:p-8 max-w-full lg:max-w-7xl mx-auto">
			{@render children()}
		</div>
	</main>
</div>

<style>
	.sidebar-brutal {
		background: var(--color-white);
		border-right: 4px solid var(--color-black);
	}

	.nav-link-active {
		background: var(--color-primary);
		color: white !important;
		border: 2px solid var(--color-black);
		box-shadow: 2px 2px 0px var(--color-black);
	}

	.nav-link-default {
		border: 2px solid transparent;
		color: var(--color-black);
	}

	.nav-link-default:hover {
		background: var(--color-gray-100);
		border: 2px solid var(--color-black);
		box-shadow: 2px 2px 0px var(--color-black);
	}

	.no-scrollbar::-webkit-scrollbar {
		display: none;
	}
	.no-scrollbar {
		-ms-overflow-style: none;
		scrollbar-width: none;
	}

	:global(body) {
		background-color: var(--color-white);
	}
</style>
