import { supabase } from "$lib/supabase";
import type { RealtimeChannel } from "@supabase/supabase-js";

export interface RRParticipant {
	id: string;           // romantic_queue.id
	db_id: string;        // generus.id (target/requester)
	nomor_peserta: string;
	nama: string;
	usia: number;
	desa: string;
	foto: string;
	session_status: string;
	status_requester: string;
	status_direquest: string;
	is_requester: boolean;
	is_target: boolean;
	created_at: string;
}

class RRStore {
	mySelections = $state<RRParticipant[]>([]);
	incomingRequests = $state<RRParticipant[]>([]);
	isRROpen = $state(false);   // default false — safe until confirmed open
	loading = $state(false);

	// Derived totals
	totalCount = $derived(this.mySelections.length + this.incomingRequests.length);

	// Internal tracking
	private currentProfileId: string | null = null;
	private channel: RealtimeChannel | null = null;
	private initialized = false;

	// ─── Public: call once from layout (or root +page) after auth ────────────
	async initialize(userId: string) {
		// If already initialized for the SAME user, skip
		if (this.initialized && this.currentProfileId) return;

		this.loading = true;

		try {
			// 1. Room status
			const { data: settings } = await supabase
				.from("system_settings")
				.select("rr_enabled, rr_open_at")
				.single();

			if (settings) {
				const isPastOpening =
					settings.rr_open_at &&
					new Date() >= new Date(settings.rr_open_at);
				this.isRROpen = settings.rr_enabled || isPastOpening;
			}

			// 2. Resolve generus profile
			const { data: profile } = await supabase
				.from("generus")
				.select("id")
				.eq("user_id", userId)
				.single();

			if (!profile) {
				console.warn("RRStore: no generus profile for", userId);
				return;
			}

			this.currentProfileId = profile.id;

			// 3. Load data + setup realtime (idempotent)
			await this.refreshData(profile.id);
			this.setupRealtime(profile.id);

			this.initialized = true;
		} catch (err) {
			console.error("RRStore.initialize error:", err);
		} finally {
			this.loading = false;
		}
	}

	// ─── Call on logout to wipe state and allow re-init for next user ─────────
	reset() {
		this.mySelections = [];
		this.incomingRequests = [];
		this.isRROpen = false;
		this.loading = false;
		this.initialized = false;
		this.currentProfileId = null;

		if (this.channel) {
			supabase.removeChannel(this.channel);
			this.channel = null;
		}
	}

	// ─── Refresh both lists (safe to call from anywhere) ─────────────────────
	async refreshData(profileId?: string) {
		const pid = profileId ?? this.currentProfileId;
		if (!pid) return;

		console.group("RRStore Mapping Debug");
		console.log("Profile ID:", pid);

		// Outgoing (me → target)
		const { data: sels, error: selErr } = await supabase
			.from("romantic_queue")
			.select(`*, target:generus!romantic_queue_target_id_fkey(*)`)
			.eq("requester_id", pid);

		if (selErr) {
			console.error("RRStore refreshData [outgoing]:", selErr.message);
		} else if (sels) {
			console.log("Outgoing counts:", sels.length);
			this.mySelections = sels.map((s) => {
				const person = Array.isArray(s.target) ? s.target[0] : s.target;
				return this.mapToParticipant(s, person, true);
			});
		}

		// Incoming (requester → me)
		const { data: incs, error: incErr } = await supabase
			.from("romantic_queue")
			.select(`*, requester:generus!romantic_queue_requester_id_fkey(*)`)
			.eq("target_id", pid);

		if (incErr) {
			console.error("RRStore refreshData [incoming]:", incErr.message);
		} else if (incs) {
			console.log("Incoming counts:", incs.length);
			this.incomingRequests = incs.map((i) => {
				const person = Array.isArray(i.requester) ? i.requester[0] : i.requester;
				return this.mapToParticipant(i, person, false);
			});
		}
		console.groupEnd();
	}

	debug() {
		console.log("=== RRStore Debug ===");
		console.log("Initialized:", this.initialized);
		console.log("Loading:", this.loading);
		console.log("Is Room Open:", this.isRROpen);
		console.log("Current Profile ID:", this.currentProfileId);
		console.log("My Selections:", $state.snapshot(this.mySelections));
		console.log("Incoming Requests:", $state.snapshot(this.incomingRequests));
		console.log("=====================");
	}

	// ─── Convenience: check if a given db_id is already in outgoing list ─────
	hasSelection(dbId: string): boolean {
		return this.mySelections.some((s) => s.db_id === dbId);
	}

	// ─── Private helpers ──────────────────────────────────────────────────────
	private mapToParticipant(
		record: any,
		person: any,
		isRequester: boolean
	): RRParticipant {
		const birthYear = person?.tanggal_lahir
			? new Date(person.tanggal_lahir).getFullYear()
			: null;
		const usia = birthYear ? new Date().getFullYear() - birthYear : 0;

		// Handle photo which can be a string (comma-separated), an array, or null
		let photoUrl = "";
		if (Array.isArray(person?.foto)) {
			photoUrl = person.foto[0] ?? "";
		} else if (typeof person?.foto === "string") {
			photoUrl = person.foto.split(",")[0] ?? "";
		}

		return {
			id: record.id,
			db_id: person?.id ?? "",
			nomor_peserta: person?.nomor_peserta ?? "---",
			nama: person?.nama ?? "Unknown",
			usia,
			foto: photoUrl,
			desa: person?.desa ?? "-",
			session_status: record.session_status,
			status_requester: record.status_requester,
			status_direquest: record.status_direquest,
			is_requester: isRequester,
			is_target: !isRequester,
			created_at: record.created_at,
		};
	}

	private setupRealtime(profileId: string) {
		// Remove any existing channel before creating a new one
		if (this.channel) {
			supabase.removeChannel(this.channel);
			this.channel = null;
		}

		this.channel = supabase
			.channel(`rr-updates-${profileId}`) // unique per user
			.on(
				"postgres_changes",
				{ event: "*", schema: "public", table: "romantic_queue" },
				() => this.refreshData(profileId),
			)
			.on(
				"postgres_changes",
				{ event: "*", schema: "public", table: "romantic_results" },
				() => this.refreshData(profileId),
			)
			.subscribe();
	}
}

export const rrStore = new RRStore();