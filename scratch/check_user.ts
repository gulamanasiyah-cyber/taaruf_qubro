
import { supabase } from '../src/lib/supabase';

async function checkUser() {
    const { data: { session } } = await supabase.auth.getSession();
    if (!session) {
        console.log("No session found");
        return;
    }
    console.log("Session User ID:", session.user.id);
    
    const { data: generus, error } = await supabase
        .from('generus')
        .select('*')
        .eq('user_id', session.user.id)
        .single();
        
    if (error) {
        console.error("Error fetching generus:", error);
    } else {
        console.log("Generus record:", generus);
    }
}

checkUser();
