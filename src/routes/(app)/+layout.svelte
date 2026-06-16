<script lang="ts">
	import { onMount } from "svelte";
	import { supabase } from "$lib/supabase";
	import { rrStore } from "$lib/features/matching/rr_store.svelte";
	import { goto } from "$app/navigation";

	let { children } = $props();

	async function checkParticipantAccess(userId: string) {
		const { data } = await supabase
			.from("generus")
			.select("id")
			.eq("user_id", userId)
			.single();
			
		if (!data) {
			alert("Akses Ditolak: Akun Anda adalah Administrator, tidak bisa mengakses halaman Peserta.");
			await supabase.auth.signOut();
			goto("/login");
			return false;
		}
		return true;
	}

	onMount(() => {
		// Global debug access
		if (typeof window !== "undefined") {
			(window as any).rrStore = rrStore;
		}

		// 1. Init untuk sesi yang sudah ada (page refresh / direct URL)
		supabase.auth.getSession().then(async ({ data: { session } }) => {
			if (session?.user?.id) {
				const isParticipant = await checkParticipantAccess(session.user.id);
				if (isParticipant) {
					rrStore.initialize(session.user.id);
				}
			}
		});

		// 2. Pantau perubahan auth (login baru, logout, token refresh)
		const {
			data: { subscription },
		} = supabase.auth.onAuthStateChange(async (event, session) => {
			if (event === "SIGNED_IN" && session?.user?.id) {
				const isParticipant = await checkParticipantAccess(session.user.id);
				if (isParticipant) {
					rrStore.initialize(session.user.id);
				}
			}
			if (event === "SIGNED_OUT") {
				rrStore.reset();
			}
		});

		// 3. Cleanup saat layout di-destroy
		return () => subscription.unsubscribe();
	});
</script>

<div class="canvas-wrapper">
	<main class="main-container grainy-bg">
		<!-- Global Background Gradient Overlay -->
		<div
			class="absolute inset-0 bg-gradient-to-b from-brand-purple/20 via-brand-pink/10 to-white -z-10 bg-fixed"
		></div>

		<div class="page-content flex flex-col flex-1 w-full">
			{@render children()}
		</div>
	</main>
</div>

<style>
	.canvas-wrapper {
		min-height: 100dvh;
		width: 100%;
		background-color: #f1f5f9;
		display: flex;
		align-items: center;
		justify-content: center;
	}
	.main-container {
		width: 100%;
		max-width: 400px;
		background: white;
		min-height: 100dvh;
		display: flex;
		flex-direction: column;
		position: relative;
		overflow-x: hidden;
		box-shadow: 0 0 100px rgba(30, 46, 95, 0.05);
		border-left: 2px solid #1e293b;
		border-right: 2px solid #1e293b;
	}
	.grainy-bg {
		position: relative;
	}
	.grainy-bg::before {
		content: "";
		position: absolute;
		inset: 0;
		width: 100%;
		height: 100%;
		opacity: 0.15;
		pointer-events: none;
		background-image: url("data:image/svg+xml,%3Csvg viewBox='0 0 200 200' xmlns='http://www.w3.org/2000/svg'%3E%3Cfilter id='noiseFilter'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.65' numOctaves='3' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23noiseFilter)'/%3E%3C/svg%3E");
		z-index: 50;
	}
</style>
