import { supabase } from './supabase';
import type { Session, User } from '@supabase/supabase-js';

// Reactive state for the current session and user
let session = $state<Session | null>(null);
let user = $state<User | null>(null);
let profile = $state<any>(null);
let isInitialized = $state(false);
let isProfileLoaded = $state(false);

async function refreshProfile(userId: string) {
	isProfileLoaded = false;
	const { data } = await supabase.from('profiles').select('*').eq('id', userId).single();
	profile = data;
	isProfileLoaded = true;
}

export function useAuth() {
	if (!isInitialized) {
		supabase.auth.getSession().then(async ({ data }) => {
			session = data.session;
			user = data.session?.user ?? null;
			if (user) {
				await refreshProfile(user.id);
			} else {
				isProfileLoaded = true;
			}
			isInitialized = true;
		});

		supabase.auth.onAuthStateChange(async (event, _session) => {
			session = _session;
			user = _session?.user ?? null;
			if (user) {
				await refreshProfile(user.id);
			} else {
				profile = null;
				isProfileLoaded = true;
			}
		});
	}

	return {
		get session() { return session; },
		get user() { return user; },
		get profile() { return profile; },
		get isAuthenticated() { return !!user; },
		get isInitialized() { return isInitialized; },
		get isProfileLoaded() { return isProfileLoaded; },
		logout: () => supabase.auth.signOut()
	};
}
