BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "game_room" (
    "id" bigserial PRIMARY KEY,
    "code" text NOT NULL,
    "status" text NOT NULL DEFAULT 'waiting'::text,
    "hostNickname" text NOT NULL,
    "durationSeconds" bigint NOT NULL DEFAULT 20,
    "startedAt" timestamp without time zone,
    "endedAt" timestamp without time zone,
    "winnerNickname" text,
    "winnerScore" bigint,
    "createdAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "game_room_code_unique_idx" ON "game_room" USING btree ("code");
CREATE INDEX "game_room_status_idx" ON "game_room" USING btree ("status");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "room_player" (
    "id" bigserial PRIMARY KEY,
    "roomCode" text NOT NULL,
    "nickname" text NOT NULL,
    "score" bigint NOT NULL DEFAULT 0,
    "isHost" boolean NOT NULL DEFAULT false,
    "joinedAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "room_player_room_code_idx" ON "room_player" USING btree ("roomCode");
CREATE UNIQUE INDEX "room_player_room_nickname_idx" ON "room_player" USING btree ("roomCode", "nickname");


--
-- MIGRATION VERSION FOR shakesync
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('shakesync', '20261226131509067-shakesync-initial', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261226131509067-shakesync-initial', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20261125164232178', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261125164232178', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20261016112140362', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112140362', "timestamp" = now();


COMMIT;
