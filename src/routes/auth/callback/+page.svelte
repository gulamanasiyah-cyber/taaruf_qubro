<!-- src/routes/auth/callback/+page.svelte -->
<script lang="ts">
	import { onMount } from "svelte";
	import { supabase } from "$lib/supabase";
	import { goto } from "$app/navigation";
	import { toast } from "$lib/toast";

	onMount(async () => {
		const isPanitiaReg = localStorage.getItem("is_panitia_registration");
		const { data: { session } } = await supabase.auth.getSession();

		if (session?.user) {
			// Update user metadata with is_panitia flag
			if (isPanitiaReg === "true") {
				const { error: updateError } = await supabase.auth.updateUser({
					data: { is_panitia: true }
				});

				if (updateError) {
					console.error("Error updating metadata:", updateError);
				}
			}

			// Check if generus record exists
			const { data: existing } = await supabase
				.from("generus")
				.select("id, is_panitia")
				.eq("user_id", session.user.id)
				.single();

			if (!existing) {
				// Create generus record
				const { error: insertError } = await supabase
					.from("generus")
					.insert({
						user_id: session.user.id,
						nama: session.user.user_metadata?.full_name || session.user.user_metadata?.name || "User",
						email: session.user.email,
						foto: session.user.user_metadata?.avatar_url || session.user.user_metadata?.picture,
						is_panitia: isPanitiaReg === "true",
						role: isPanitiaReg === "true" ? "panitia" : "generus"
					});

				if (insertError) {
					console.error("Error creating generus:", insertError);
					toast.error("Gagal menginisialisasi data user");
				}
			} else {
				// Update existing generus if needed
				if (isPanitiaReg === "true" && !existing.is_panitia) {
					await supabase
						.from("generus")
						.update({ is_panitia: true, role: "panitia" })
						.eq("user_id", session.user.id);
				}
			}

			localStorage.removeItem("is_panitia_registration");
		}

		goto("/onboarding");
	});
</script>

<div class="flex items-center justify-center min-h-screen bg-ghost-white">
	<div class="text-center">
		<div class="w-12 h-12 border-4 border-plum border-t-transparent rounded-full animate-spin mx-auto"></div>
		<p class="mt-4 text-sm font-bold text-gray-600">Memproses data...</p>
	</div>
</div>