import { supabase } from './supabase';
import type { Session, User } from '@supabase/supabase-js';

// Reactive state for the current session and user
let session = $state<Session | null>(null);
let user = $state<User | null>(null);
let profile = $state<any>(null);
let isInitialized = $state(false);

async function refreshProfile(userId: string) {
	const { data } = await supabase.from('profiles').select('*').eq('id', userId).single();
	profile = data;
}

export function useAuth() {
	if (!isInitialized) {
		supabase.auth.getSession().then(({ data }) => {
			session = data.session;
			user = data.session?.user ?? null;
			if (user) refreshProfile(user.id);
			isInitialized = true;
		});

		supabase.auth.onAuthStateChange((event, _session) => {
			session = _session;
			user = _session?.user ?? null;
			if (user) refreshProfile(user.id);
			else profile = null;
		});
	}

	return {
		get session() { return session; },
		get user() { return user; },
		get profile() { return profile; },
		get isAuthenticated() { return !!user; },
		logout: () => supabase.auth.signOut()
	};
}
