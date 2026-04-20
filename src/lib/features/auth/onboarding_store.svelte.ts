
export interface OnboardingData {
	nama: string;
	tanggalLahir: string;
	gender: 'L' | 'P' | '';
	desa: string;
	kelompok: string;
	asalDaerah: string;
	alamat: string;
	pendidikan: string;
	pekerjaan: string;
	status: string;
	suku: string;
	instagram: string;
	noTelp: string;
	hobi: string[];
	photos: string[];
	makananKesukaan: string[];
	isPanitia: boolean;
}

const initialData: OnboardingData = {
	nama: '',
	tanggalLahir: '',
	gender: '',
	desa: '',
	kelompok: '',
	asalDaerah: '',
	alamat: '',
	pendidikan: '',
	pekerjaan: '',
	status: '',
	suku: '',
	instagram: '',
	noTelp: '',
	hobi: [],
	photos: [],
	makananKesukaan: [],
	isPanitia: false
};

class OnboardingStore {
	step = $state(1);
	totalSteps = 5;
	data = $state<OnboardingData>({ ...initialData });

	next() {
		this.step = Math.min(this.step + 1, this.totalSteps);
	}

	prev() {
		this.step = Math.max(this.step - 1, 1);
	}

	updateData(fields: Partial<OnboardingData>) {
		this.data = { ...this.data, ...fields };
	}

	reset() {
		this.step = 1;
		this.data = { ...initialData };
	}
}

export const onboarding = new OnboardingStore();
