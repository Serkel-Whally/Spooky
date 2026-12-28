import pg from 'pg';

const { Pool } = pg;
const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 8, idleTimeoutMillis: 10000, connectionTimeoutMillis: 10000 });
const AUTH_BASE = (process.env.NEON_AUTH_BASE_URL || '').replace(/\/$/, '');
const headers = {
  'content-type': 'application/json; charset=utf-8',
  'access-control-allow-origin': process.env.ALLOWED_ORIGIN || '*',
  'access-control-allow-methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'access-control-allow-headers': 'content-type, cookie',
  'access-control-allow-credentials': 'true',
};
const json = (body, status = 200) => new Response(JSON.stringify(body), { status, headers });
const validUsername = value => typeof value === 'string' && /^[a-zA-Z0-9_]{3,20}$/.test(value);

async function authenticatedUser(request) {
  const cookie = request.headers.get('cookie');
  if (!cookie || !AUTH_BASE) return null;
  const response = await fetch(`${AUTH_BASE}/get-session`, { headers: { cookie, accept: 'application/json' } });
  if (!response.ok) return null;
  const payload = await response.json();
  const user = payload?.user;
  return user?.id && user?.name ? user : null;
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

const postSelect = `
 SELECT p.id, p.body, p.topic, p.is_confession, p.created_at,
        pr.user_id AS author_id, pr.username, pr.display_name, pr.avatar_key,
        (SELECT count(*)::int FROM public.spooky_comments c WHERE c.post_id=p.id) AS comment_count,
        (SELECT count(*)::int FROM public.spooky_reactions r WHERE r.post_id=p.id) AS reaction_count,
        EXISTS(SELECT 1 FROM public.spooky_reactions mine WHERE mine.post_id=p.id AND mine.user_id=$1) AS is_reacted
 FROM public.spooky_posts p
 JOIN public.spooky_profiles pr ON pr.user_id=p.author_id
`;

async function listPosts(userId, url) {
  const feed = url.searchParams.get('feed') || 'for-you';
  const limit = Math.min(Math.max(Number(url.searchParams.get('limit') || 30), 1), 50);
  let where = 'WHERE p.deleted_at IS NULL';
  let order = 'ORDER BY p.created_at DESC';
  if (feed === 'following') {
    where += ' AND (p.author_id=$1 OR EXISTS (SELECT 1 FROM public.spooky_follows f WHERE f.follower_id=$1 AND f.following_id=p.author_id))';
  } else if (feed === 'trending') {
    order = 'ORDER BY reaction_count DESC, comment_count DESC, p.created_at DESC';
  }
  const result = await pool.query(`${postSelect} ${where} ${order} LIMIT $2`, [userId, limit]);
  return result.rows;
}

async function getPost(userId, postId) {
  const result = await pool.query(`${postSelect} WHERE p.id=$2 AND p.deleted_at IS NULL`, [userId, postId]);
  return result.rows[0] || null;
}

export default {
  async fetch(request) {
    if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers });
    if (!['GET', 'POST', 'PUT', 'DELETE'].includes(request.method)) return json({ error: 'Method not allowed.' }, 405);
    let user;
    try { user = await authenticatedUser(request); }
    catch { return json({ error: 'Authentication service unavailable.' }, 503); }
    if (!user) return json({ error: 'Please sign in to continue.' }, 401);

    try {
      const profile = await ensureProfile(user);
      const url = new URL(request.url);
      const path = url.pathname.replace(/\/+$/, '') || '/';

      if (path === '/profile' && request.method === 'GET') return json({ profile });
      if (path === '/profile' && request.method === 'PUT') {
        const body = await request.json();
        const username = typeof body.username === 'string' ? body.username.trim() : '';
        const displayName = typeof body.displayName === 'string' ? body.displayName.trim() : '';
        const bio = typeof body.bio === 'string' ? body.bio.trim() : '';
        const avatarKey = typeof body.avatarKey === 'string' ? body.avatarKey.trim() : 'ghost_default';
        if (!validUsername(username)) return json({ error: 'Username must be 3–20 characters using letters, numbers or underscores.' }, 400);
        if (displayName.length > 40 || bio.length > 160 || !/^[a-z0-9_]{3,80}$/i.test(avatarKey)) return json({ error: 'Some profile details are invalid.' }, 400);
        const saved = await pool.query(
          `UPDATE public.spooky_profiles SET username=$2, display_name=$3, bio=$4, avatar_key=$5, updated_at=now()
           WHERE user_id=$1 RETURNING user_id, username, display_name, bio, avatar_key, created_at, updated_at`,
          [user.id, username, displayName, bio, avatarKey]
        );
        return json({ profile: saved.rows[0] });
      }

      if (path === '/posts' && request.method === 'GET') {
        const posts = await listPosts(user.id, url);
        return json({ posts });
      }
      if (path === '/posts' && request.method === 'POST') {
        const body = await request.json();
        const text = typeof body.body === 'string' ? body.body.trim() : '';
        const topic = typeof body.topic === 'string' ? body.topic.trim() : 'General';
        const isConfession = body.isConfession === true;
        if (!text || text.length > 1000) return json({ error: 'Posts must contain 1–1,000 characters.' }, 400);
        if (!topic || topic.length > 40) return json({ error: 'Choose a topic of 1–40 characters.' }, 400);
        const created = await pool.query(
          `INSERT INTO public.spooky_posts (author_id, body, topic, is_confession) VALUES ($1,$2,$3,$4) RETURNING id`,
          [user.id, text, topic, isConfession]
        );
        return json({ post: await getPost(user.id, created.rows[0].id) }, 201);
      }

      const commentsMatch = path.match(/^\/posts\/([0-9a-f-]{36})\/comments$/i);
      if (commentsMatch && request.method === 'GET') {
        const post = await getPost(user.id, commentsMatch[1]);
        if (!post) return json({ error: 'Post not found.' }, 404);
        const comments = await pool.query(
          `SELECT c.id,c.body,c.created_at,pr.username,pr.display_name,pr.avatar_key
           FROM public.spooky_comments c JOIN public.spooky_profiles pr ON pr.user_id=c.author_id
           WHERE c.post_id=$1 ORDER BY c.created_at ASC LIMIT 100`, [commentsMatch[1]]
        );
        return json({ comments: comments.rows });
      }
      if (commentsMatch && request.method === 'POST') {
        const post = await getPost(user.id, commentsMatch[1]);
        if (!post) return json({ error: 'Post not found.' }, 404);
        const body = await request.json();
        const text = typeof body.body === 'string' ? body.body.trim() : '';
        if (!text || text.length > 500) return json({ error: 'Comments must contain 1–500 characters.' }, 400);
        const created = await pool.query(
          `INSERT INTO public.spooky_comments (post_id,author_id,body) VALUES ($1,$2,$3)
           RETURNING id,body,created_at`, [commentsMatch[1],user.id,text]
        );
        return json({ comment: { ...created.rows[0], username: profile.username, display_name: profile.display_name, avatar_key: profile.avatar_key } }, 201);
      }

      const reactionMatch = path.match(/^\/posts\/([0-9a-f-]{36})\/reaction$/i);
      if (reactionMatch && request.method === 'PUT') {
        const post = await getPost(user.id, reactionMatch[1]);
        if (!post) return json({ error: 'Post not found.' }, 404);
        const body = await request.json();
        if (body.active === true) {
          await pool.query(`INSERT INTO public.spooky_reactions(post_id,user_id) VALUES($1,$2) ON CONFLICT DO NOTHING`, [reactionMatch[1],user.id]);
        } else {
          await pool.query(`DELETE FROM public.spooky_reactions WHERE post_id=$1 AND user_id=$2`, [reactionMatch[1],user.id]);
        }
        const result = await pool.query(`SELECT count(*)::int AS count FROM public.spooky_reactions WHERE post_id=$1`, [reactionMatch[1]]);
        return json({ active: body.active === true, reactionCount: result.rows[0].count });
      }

      const followMatch = path.match(/^\/users\/([0-9a-f-]{36})\/follow$/i);
      if (followMatch && request.method === 'PUT') {
        if (followMatch[1] === user.id) return json({ error: 'You cannot follow yourself.' }, 400);
        const target = await pool.query(`SELECT user_id FROM public.spooky_profiles WHERE user_id=$1`, [followMatch[1]]);
        if (!target.rowCount) return json({ error: 'User not found.' }, 404);
        const body = await request.json();
        if (body.active === true) {
          await pool.query(`INSERT INTO public.spooky_follows(follower_id,following_id) VALUES($1,$2) ON CONFLICT DO NOTHING`, [user.id,followMatch[1]]);
        } else {
          await pool.query(`DELETE FROM public.spooky_follows WHERE follower_id=$1 AND following_id=$2`, [user.id,followMatch[1]]);
        }
        return json({ following: body.active === true });
      }

      const postMatch = path.match(/^\/posts\/([0-9a-f-]{36})$/i);
      if (postMatch && request.method === 'DELETE') {
        const deleted = await pool.query(
          `UPDATE public.spooky_posts SET deleted_at=now() WHERE id=$1 AND author_id=$2 AND deleted_at IS NULL RETURNING id`,
          [postMatch[1],user.id]
        );
        return deleted.rowCount ? json({ deleted: true }) : json({ error: 'Post not found or you do not own it.' }, 404);
      }

      return json({ error: 'Route not found.' }, 404);
    } catch (error) {
      if (error?.code === '23505') return json({ error: 'That username is already taken.' }, 409);
      if (error?.code === '23514') return json({ error: 'Some submitted details are invalid.' }, 400);
      return json({ error: 'Could not complete that request right now.' }, 500);
    }
  }
};
