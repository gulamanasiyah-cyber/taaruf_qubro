
export interface RRParticipant {
	id: string;
	nama: string;
	usia: number;
	desa: string;
	foto: string;
}

class RRStore {
	selectedParticipants = $state<RRParticipant[]>([]);

	add(participant: RRParticipant) {
		// Don't add if already exists
		if (this.selectedParticipants.find(p => p.id === participant.id)) {
			return;
		}
		// Max 3 participants
		if (this.selectedParticipants.length >= 3) {
			return;
		}
		this.selectedParticipants = [...this.selectedParticipants, participant];
	}

	remove(id: string) {
		this.selectedParticipants = this.selectedParticipants.filter(p => p.id !== id);
	}

	clear() {
		this.selectedParticipants = [];
	}
}

export const rrStore = new RRStore();
