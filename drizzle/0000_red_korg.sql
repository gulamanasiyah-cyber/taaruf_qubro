CREATE TABLE "absensi" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"generus_id" uuid,
	"timestamp" timestamp DEFAULT now(),
	"method" text DEFAULT 'Manual',
	"status" text DEFAULT 'Hadir'
);
--> statement-breakpoint
CREATE TABLE "daerah" (
	"id" serial PRIMARY KEY NOT NULL,
	"nama" text NOT NULL,
	"created_at" timestamp DEFAULT now()
);
--> statement-breakpoint
CREATE TABLE "desa" (
	"id" serial PRIMARY KEY NOT NULL,
	"nama" text NOT NULL,
	"daerah_id" integer,
	"created_at" timestamp DEFAULT now()
);
--> statement-breakpoint
CREATE TABLE "generus" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"user_id" uuid,
	"nomor_unik" text NOT NULL,
	"nama" text NOT NULL,
	"tempat_lahir" text,
	"tanggal_lahir" text,
	"jenis_kelamin" text NOT NULL,
	"alamat" text,
	"no_telp" text,
	"pendidikan" text,
	"pekerjaan" text,
	"hobi" text,
	"makanan_minuman_favorit" text,
	"suku" text,
	"foto" text,
	"daerah_id" integer,
	"desa_id" integer,
	"instagram" text,
	"is_generus" boolean DEFAULT true,
	"is_hidden" boolean DEFAULT false,
	"created_at" timestamp DEFAULT now(),
	"updated_at" timestamp DEFAULT now(),
	CONSTRAINT "generus_nomor_unik_unique" UNIQUE("nomor_unik")
);
--> statement-breakpoint
CREATE TABLE "profiles" (
	"id" uuid PRIMARY KEY NOT NULL,
	"name" text NOT NULL,
	"role" text DEFAULT 'Absensi' NOT NULL,
	"created_at" timestamp DEFAULT now()
);
--> statement-breakpoint
CREATE TABLE "romantic_matches" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"requester_id" uuid,
	"target_id" uuid,
	"room_id" text,
	"status" text DEFAULT 'Menunggu',
	"outcome" text,
	"started_at" timestamp,
	"finished_at" timestamp,
	"created_at" timestamp DEFAULT now()
);
--> statement-breakpoint
CREATE TABLE "romantic_queue" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"requester_id" uuid,
	"target_id" uuid,
	"status" text DEFAULT 'Waiting',
	"created_at" timestamp DEFAULT now()
);
--> statement-breakpoint
CREATE TABLE "romantic_rooms" (
	"id" text PRIMARY KEY NOT NULL,
	"status" text DEFAULT 'Kosong',
	"nama" text NOT NULL,
	"lokasi" text,
	"created_at" timestamp DEFAULT now()
);
--> statement-breakpoint
ALTER TABLE "absensi" ADD CONSTRAINT "absensi_generus_id_generus_id_fk" FOREIGN KEY ("generus_id") REFERENCES "public"."generus"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "desa" ADD CONSTRAINT "desa_daerah_id_daerah_id_fk" FOREIGN KEY ("daerah_id") REFERENCES "public"."daerah"("id") ON DELETE cascade ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "generus" ADD CONSTRAINT "generus_daerah_id_daerah_id_fk" FOREIGN KEY ("daerah_id") REFERENCES "public"."daerah"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "generus" ADD CONSTRAINT "generus_desa_id_desa_id_fk" FOREIGN KEY ("desa_id") REFERENCES "public"."desa"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "romantic_matches" ADD CONSTRAINT "romantic_matches_requester_id_generus_id_fk" FOREIGN KEY ("requester_id") REFERENCES "public"."generus"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "romantic_matches" ADD CONSTRAINT "romantic_matches_target_id_generus_id_fk" FOREIGN KEY ("target_id") REFERENCES "public"."generus"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "romantic_matches" ADD CONSTRAINT "romantic_matches_room_id_romantic_rooms_id_fk" FOREIGN KEY ("room_id") REFERENCES "public"."romantic_rooms"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "romantic_queue" ADD CONSTRAINT "romantic_queue_requester_id_generus_id_fk" FOREIGN KEY ("requester_id") REFERENCES "public"."generus"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "romantic_queue" ADD CONSTRAINT "romantic_queue_target_id_generus_id_fk" FOREIGN KEY ("target_id") REFERENCES "public"."generus"("id") ON DELETE no action ON UPDATE no action;