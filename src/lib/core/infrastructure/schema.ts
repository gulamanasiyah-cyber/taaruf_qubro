import { pgTable, text, integer, timestamp, uuid, boolean, serial } from 'drizzle-orm/pg-core';

// --- Core Entities ---

export const daerah = pgTable('daerah', {
	id: serial('id').primaryKey(),
	nama: text('nama').notNull(),
	createdAt: timestamp('created_at').defaultNow()
});

export const desa = pgTable('desa', {
	id: serial('id').primaryKey(),
	nama: text('nama').notNull(),
	daerahId: integer('daerah_id').references(() => daerah.id, { onDelete: 'cascade' }),
	createdAt: timestamp('created_at').defaultNow()
});

export const generus = pgTable('generus', {
	id: uuid('id').primaryKey().defaultRandom(),
	userId: uuid('user_id'), 
	nomorUnik: text('nomor_unik').notNull().unique(),
	nama: text('nama').notNull(),
	tempatLahir: text('tempat_lahir'),
	tanggalLahir: text('tanggal_lahir'), 
	jenisKelamin: text('jenis_kelamin').notNull(), // 'L', 'P'
	alamat: text('alamat'),
	noTelp: text('no_telp'),
	pendidikan: text('pendidikan'),
	pekerjaan: text('pekerjaan'),
	hobi: text('hobi'),
	makananMinumanFavorit: text('makanan_minuman_favorit'),
	suku: text('suku'),
	foto: text('foto'),
	daerahId: integer('daerah_id').references(() => daerah.id),
	desaId: integer('desa_id').references(() => desa.id),
	instagram: text('instagram'),
	isGenerus: boolean('is_generus').default(true),
	isHidden: boolean('is_hidden').default(false),
	createdAt: timestamp('created_at').defaultNow(),
	updatedAt: timestamp('updated_at').defaultNow()
});

export const profiles = pgTable('profiles', {
	id: uuid('id').primaryKey(), 
	email: text('email').notNull(),
	name: text('name').notNull(),
	role: text('role').notNull(), // 'Super Admin', 'Admin', 'Absensi', 'Romance'
	createdBy: uuid('created_by').references((): any => profiles.id),
	createdAt: timestamp('created_at').defaultNow(),
	updatedAt: timestamp('updated_at').defaultNow()
});

// --- Attendance ---

export const absensi = pgTable('absensi', {
	id: uuid('id').primaryKey().defaultRandom(),
	generusId: uuid('generus_id').references(() => generus.id, { onDelete: 'cascade' }),
	timestamp: timestamp('timestamp').defaultNow(),
	method: text('method').default('Manual'),
	status: text('status').default('Hadir') 
});

// --- Romantic Room Module ---

export const romanticRooms = pgTable('romantic_rooms', {
	id: text('id').primaryKey(), 
	status: text('status').default('Kosong'), 
	nama: text('nama').notNull(),
	lokasi: text('lokasi'),
	createdAt: timestamp('created_at').defaultNow()
});

export const romanticMatches = pgTable('romantic_matches', {
	id: uuid('id').primaryKey().defaultRandom(),
	requesterId: uuid('requester_id').references(() => generus.id),
	targetId: uuid('target_id').references(() => generus.id),
	roomId: text('room_id').references(() => romanticRooms.id),
	status: text('status').default('Menunggu'),
	outcome: text('outcome'), 
	startedAt: timestamp('started_at'),
	finishedAt: timestamp('finished_at'),
	createdAt: timestamp('created_at').defaultNow()
});

export const romanticQueue = pgTable('romantic_queue', {
	id: uuid('id').primaryKey().defaultRandom(),
	requesterId: uuid('requester_id').references(() => generus.id),
	targetId: uuid('target_id').references(() => generus.id),
	status: text('status').default('Waiting'),
	createdAt: timestamp('created_at').defaultNow()
});
