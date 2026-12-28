import pg from 'pg';
const { Pool } = pg;
const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 5, idleTimeoutMillis: 10000, connectionTimeoutMillis: 10000 });
const AUTH_BASE = (process.env.NEON_AUTH_BASE_URL || '').replace(/\/$/, '');
const headers = { 'content-type': 'application/json; charset=utf-8', 'access-control-allow-origin': '*', 'access-control-allow-methods': 'GET, PUT, OPTIONS', 'access-control-allow-headers': 'content-type, cookie' };
const json = (body, status = 200) => new Response(JSON.stringify(body), { status, headers });
const validUsername = value => typeof value === 'string' && /^[a-zA-Z0-9_]{3,20}$/.test(value);

async function authenticatedUser(request) {
  const cookie = request.headers.get('cookie');
  if (!cookie || !AUTH_BASE) return null;
  const response = await fetch(`${AUTH_BASE}/get-session`, { headers: { cookie, accept: 'application/json' } });
  if (!response.ok) return null;
  const payload = await response.json();
  const user = payload?.user;
  if (!user?.id || !user?.name) return null;
  return user;
}

async function ensureProfile(user) {
  const proposed = String(user.name).trim();
  const username = validUsername(proposed) ? proposed : `spooky_${String(user.id).replace(/-/g, '').slice(0, 10)}`;
  try {
    const result = await pool.query(
      `INSERT INTO public.spooky_profiles (user_id, username, display_name)
       VALUES ($1, $2, $3)
       ON CONFLICT (user_id) DO UPDATE SET user_id = EXCLUDED.user_id
       RETURNING user_id, username, display_name, bio, avatar_key, created_at, updated_at`,
      [user.id, username, proposed.slice(0, 40)]
    );
    return result.rows[0];
  } catch (error) {
    if (error?.code !== '23505') throw error;
    const fallback = `spooky_${String(user.id).replace(/-/g, '').slice(0, 10)}`;
    const result = await pool.query(
      `INSERT INTO public.spooky_profiles (user_id, username, display_name)
       VALUES ($1, $2, $3)
       ON CONFLICT (user_id) DO UPDATE SET user_id = EXCLUDED.user_id
       RETURNING user_id, username, display_name, bio, avatar_key, created_at, updated_at`,
      [user.id, fallback, proposed.slice(0, 40)]
    );
    return result.rows[0];
  }
}

export default {
  async fetch(request) {
    if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers });
    if (!['GET', 'PUT'].includes(request.method)) return json({ error: 'Method not allowed.' }, 405);
    let user;
    try { user = await authenticatedUser(request); }
    catch { return json({ error: 'Authentication service unavailable.' }, 503); }
    if (!user) return json({ error: 'Please sign in to continue.' }, 401);

    try {
      if (request.method === 'GET') {
        const profile = await ensureProfile(user);
        return json({ profile });
      }
      const body = await request.json();
      const username = typeof body.username === 'string' ? body.username.trim() : '';
      const displayName = typeof body.displayName === 'string' ? body.displayName.trim() : '';
      const bio = typeof body.bio === 'string' ? body.bio.trim() : '';
      const avatarKey = typeof body.avatarKey === 'string' ? body.avatarKey.trim() : 'ghost_default';
      if (!validUsername(username)) return json({ error: 'Username must be 3–20 characters using letters, numbers or underscores.' }, 400);
      if (displayName.length > 40) return json({ error: 'Display name must be 40 characters or fewer.' }, 400);
      if (bio.length > 160) return json({ error: 'Bio must be 160 characters or fewer.' }, 400);
      if (!/^[a-z0-9_]{3,80}$/i.test(avatarKey)) return json({ error: 'Invalid avatar selection.' }, 400);
      const result = await pool.query(
        `INSERT INTO public.spooky_profiles (user_id, username, display_name, bio, avatar_key)
         VALUES ($1, $2, $3, $4, $5)
         ON CONFLICT (user_id) DO UPDATE SET username = EXCLUDED.username, display_name = EXCLUDED.display_name,
           bio = EXCLUDED.bio, avatar_key = EXCLUDED.avatar_key, updated_at = now()
         RETURNING user_id, username, display_name, bio, avatar_key, created_at, updated_at`,
        [user.id, username, displayName, bio, avatarKey]
      );
      return json({ profile: result.rows[0] });
    } catch (error) {
      if (error?.code === '23505') return json({ error: 'That username is already taken. Try another.' }, 409);
      if (error?.code === '23514') return json({ error: 'Some profile details are invalid.' }, 400);
      return json({ error: 'Could not load or save your profile right now.' }, 500);
    }
  }
};
