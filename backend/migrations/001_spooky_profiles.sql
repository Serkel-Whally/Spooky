CREATE TABLE IF NOT EXISTS public.spooky_profiles (
  user_id uuid PRIMARY KEY REFERENCES neon_auth."user"(id) ON DELETE CASCADE,
  username varchar(20) NOT NULL,
  display_name varchar(40) NOT NULL DEFAULT '',
  bio varchar(160) NOT NULL DEFAULT '',
  avatar_key varchar(80) NOT NULL DEFAULT 'ghost_default',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT spooky_profiles_username_format CHECK (username ~ '^[a-zA-Z0-9_]{3,20}$'),
  CONSTRAINT spooky_profiles_display_name_length CHECK (char_length(display_name) <= 40),
  CONSTRAINT spooky_profiles_bio_length CHECK (char_length(bio) <= 160)
);

CREATE UNIQUE INDEX IF NOT EXISTS spooky_profiles_username_lower_unique
  ON public.spooky_profiles (lower(username));

CREATE INDEX IF NOT EXISTS spooky_profiles_created_at_idx
  ON public.spooky_profiles (created_at DESC);
