<script lang="ts">
	import { page } from '$app/stores';
	import { onMount } from 'svelte';
	import { useAuth } from '$lib/auth.svelte';
	import { goto } from '$app/navigation';
	import PToast from '$lib/components/P-Toast.svelte';

	let { children } = $props();
	let isSidebarOpen = $state(false);
	const auth = useAuth();

	const navItems = [
		{ name: 'Dashboard', path: '/admin', icon: 'ph-bold ph-chart-pie' },
		{ name: 'Katalog Peserta', path: '/admin/catalog', icon: 'ph-bold ph-users-three' },
		{ name: 'Romantic Room', path: '/admin/romantic-room', icon: 'ph-bold ph-heart' },
		{ name: 'Antrian Room', path: '/admin/romantic-room/queue', icon: 'ph-bold ph-users-list' },
		{ name: 'Laporan Kecocokan', path: '/admin/romantic-room/matches', icon: 'ph-bold ph-bookmarks' },
		{ name: 'Absensi', path: '/admin/absensi', icon: 'ph-bold ph-calendar-check' },
		{ name: 'Kelola Admin', path: '/admin/admins', icon: 'ph-bold ph-user-gear' },
		{ name: 'Pengaturan Sistem', path: '/admin/settings', icon: 'ph-bold ph-gear' },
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

<div class="admin-shell min-h-screen bg-gray-50 flex">
	<!-- Desktop Sidebar -->
	<aside class="hidden lg:flex flex-col w-72 bg-white border-r-4 border-black fixed h-screen overflow-y-auto z-20">
		<div class="p-8 border-b-4 border-black bg-dusty-grape text-white overflow-hidden">
			<h1 class="text-2xl font-black uppercase tracking-tighter leading-none mb-6">PDKT 2.0<br/><span class="text-xs text-soft-periwinkle tracking-widest uppercase opacity-80">Admin Dashboard</span></h1>
			
			{#if auth.profile}
				<div class="flex items-center gap-4 pt-2">
					<div class="w-10 h-10 rounded-lg bg-white border-2 border-black flex items-center justify-center text-dusty-grape font-black shadow-[3px_3px_0px_#1E293B]">
						{auth.profile.name[0]}
					</div>
					<div class="overflow-hidden">
						<p class="text-[0.65rem] font-black uppercase tracking-widest truncate">{auth.profile.name}</p>
						<p class="text-[0.6rem] font-bold text-soft-periwinkle uppercase tracking-tighter">{auth.profile.role}</p>
					</div>
				</div>
			{:else if auth.user}
				<div class="flex items-center gap-4 pt-2">
					<div class="w-10 h-10 rounded-lg bg-gray-200 border-2 border-black flex items-center justify-center text-gray-500 font-black animate-pulse">?</div>
					<div>
						<p class="text-[0.6rem] font-bold text-gray-400 uppercase tracking-widest">Loading Profile...</p>
					</div>
				</div>
			{/if}
		</div>

		<nav class="flex-1 p-6 space-y-3">
			{#each navItems as item}
				<a
					href={item.path}
					class="flex items-center gap-4 px-5 py-4 border-2 border-transparent font-black uppercase text-[0.8rem] transition-all
					{isActive(item.path)
						? 'bg-soft-periwinkle text-white border-black shadow-[4px_4px_0px_#1E293B] -translate-x-1 -translate-y-1'
						: 'text-gray-500 hover:bg-gray-100'}"
				>
					<i class="{item.icon} text-xl"></i>
					{item.name}
				</a>
			{/each}
		</nav>

		<div class="p-6 border-t-4 border-black mt-auto">
			<button 
				onclick={handleLogout}
				class="btn w-full justify-center !bg-[#F87171] !text-white border-2 border-black shadow-[3px_3px_0px_#1E293B] active:shadow-none active:translate-x-0.5 active:translate-y-0.5 transition-all"
			>
				<i class="ph-bold ph-sign-out mr-2"></i> KELUAR
			</button>
		</div>
	</aside>

	<!-- Mobile Header -->
	<header class="lg:hidden fixed top-0 w-full h-16 bg-white border-b-2 border-black z-30 flex items-center justify-between px-6">
		<h1 class="text-lg font-black uppercase tracking-tight">PDKT <span class="text-primary italic">Admin</span></h1>
		<button
			class="w-10 h-10 border-2 border-black rounded-lg flex items-center justify-center bg-gray-50 active:bg-gray-100"
			onclick={() => isSidebarOpen = !isSidebarOpen}
		>
			<i class="ph-bold {isSidebarOpen ? 'ph-x' : 'ph-list'} text-xl"></i>
		</button>
	</header>

	<!-- Mobile Sidebar Overlay -->
	{#if isSidebarOpen}
		<div
			class="lg:hidden fixed inset-0 bg-black/50 z-40 backdrop-blur-sm"
			onclick={() => isSidebarOpen = false}
		></div>
		<aside class="lg:hidden fixed left-0 top-0 w-64 h-full bg-white border-r-2 border-black z-50 flex flex-col pt-20">
			<nav class="p-6 space-y-3 flex-1 overflow-y-auto">
				{#each navItems as item}
					<a
						href={item.path}
						class="flex items-center gap-4 px-5 py-4 border-2 border-black font-black uppercase text-[0.75rem] transition-all
						{isActive(item.path)
							? 'bg-soft-periwinkle text-white shadow-[3px_3px_0px_#1E293B]'
							: 'bg-white text-gray-500'}"
						onclick={() => isSidebarOpen = false}
					>
						<i class="{item.icon} text-lg"></i>
						{item.name}
					</a>
				{/each}
			</nav>
			<div class="p-6 border-t-2 border-black">
				<button 
					onclick={handleLogout}
					class="btn w-full justify-center !bg-[#F87171] !text-white border-2 border-black shadow-none active:translate-y-0.5 transition-all"
				>
					<i class="ph-bold ph-sign-out mr-2"></i> LOGOUT
				</button>
			</div>
		</aside>
	{/if}

	<!-- Main Content Area -->
	<main class="flex-1 lg:ml-72 pt-16 lg:pt-0 min-w-0">
		<div class="p-4 lg:p-10 max-w-full lg:max-w-7xl mx-auto">
			{@render children()}
		</div>
	</main>
</div>

<style>
	:global(body) {
		background-color: #F8FAFC; /* Gray-50 as base for Admin area */
	}
</style>

