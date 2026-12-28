const AUTH_BASE = (process.env.NEON_AUTH_BASE_URL || '').replace(/\/$/, '');
const DATA_API = (process.env.NEON_DATA_API_URL || 'https://ep-dark-resonance-bh5jax3c.apirest.c-10.eu-central-1.aws.neon.tech/spooky/rest/v1').replace(/\/$/, '');
const headers = {
  'content-type': 'application/json; charset=utf-8',
  'access-control-allow-origin': process.env.ALLOWED_ORIGIN || '*',
  'access-control-allow-methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'access-control-allow-headers': 'content-type, cookie, authorization',
  'access-control-allow-credentials': 'true',
};
const json = (body, status = 200) => new Response(JSON.stringify(body), { status, headers });

async function sessionFor(request) {
  const cookie = request.headers.get('cookie');
  if (!cookie || !AUTH_BASE) return null;
  const response = await fetch(AUTH_BASE + '/get-session', { headers: { cookie, accept: 'application/json' } });
  if (!response.ok) return null;
  const data = await response.json();
  if (!data?.user?.id) return null;
  const tokenResponse = await fetch(AUTH_BASE + '/token', { headers: { cookie, accept: 'application/json' } });
  if (!tokenResponse.ok) throw new Error('Could not issue a session token');
  const tokenData = await tokenResponse.json();
  const token = tokenData?.token || tokenData?.data?.token;
  if (!token) throw new Error('Authentication service did not return a JWT');
  await rpc(token, 'spooky_get_profile');
  return { user: data.user, token };
}

async function rpc(token, name, args = {}) {
  const response = await fetch(DATA_API + '/rpc/' + name, {
    method: 'POST',
    headers: { authorization: 'Bearer ' + token, 'content-type': 'application/json', accept: 'application/json' },
    body: JSON.stringify(args),
  });
  const raw = await response.text();
  let result;
  try { result = raw ? JSON.parse(raw) : null; } catch { result = raw; }
  if (!response.ok) {
    const message = result?.message || result?.details || result?.hint || result?.error || 'Database request failed';
    const error = new Error(message);
    error.status = response.status;
    error.code = result?.code;
    throw error;
  }
  return result;
}

export default {
  async fetch(request) {
    if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers });
    if (!['GET', 'POST', 'PUT', 'DELETE'].includes(request.method)) return json({ error: 'Method not allowed.' }, 405);
    let session;
    try { session = await sessionFor(request); }
    catch { return json({ error: 'Authentication service unavailable. Please sign in again.' }, 503); }
    if (!session) return json({ error: 'Please sign in to continue.' }, 401);

    try {
      const url = new URL(request.url);
      const path = url.pathname.replace(/\/+$/, '') || '/';
      const token = session.token;

      if (path === '/profile' && request.method === 'GET') {
        return json({ profile: await rpc(token, 'spooky_get_profile') });
      }
      if (path === '/profile' && request.method === 'PUT') {
        const body = await request.json();
        return json({ profile: await rpc(token, 'spooky_update_profile', {
          p_username: body.username || '', p_display_name: body.displayName || '',
          p_bio: body.bio || '', p_avatar_key: body.avatarKey || 'ghost_default',
        }) });
      }
      if (path === '/posts' && request.method === 'GET') {
        const feed = url.searchParams.get('feed') || 'for-you';
        const limit = Math.min(Math.max(Number(url.searchParams.get('limit') || 40), 1), 50);
        return json({ posts: await rpc(token, 'spooky_feed', { p_feed: feed, p_limit: limit }) });
      }
      if (path === '/posts' && request.method === 'POST') {
        const body = await request.json();
        return json({ post: await rpc(token, 'spooky_create_post', {
          p_body: body.body || '', p_topic: body.topic || 'General', p_is_confession: body.isConfession === true,
        }) }, 201);
      }

      const comments = path.match(/^\/posts\/([0-9a-f-]{36})\/comments$/i);
      if (comments && request.method === 'GET') return json({ comments: await rpc(token, 'spooky_list_comments', { p_post_id: comments[1] }) });
      if (comments && request.method === 'POST') {
        const body = await request.json();
        return json({ comment: await rpc(token, 'spooky_add_comment', { p_post_id: comments[1], p_body: body.body || '' }) }, 201);
      }

      const reaction = path.match(/^\/posts\/([0-9a-f-]{36})\/reaction$/i);
      if (reaction && request.method === 'PUT') {
        const body = await request.json();
        return json(await rpc(token, 'spooky_set_reaction', { p_post_id: reaction[1], p_active: body.active === true }));
      }

      const follow = path.match(/^\/users\/([0-9a-f-]{36})\/follow$/i);
      if (follow && request.method === 'PUT') {
        const body = await request.json();
        return json(await rpc(token, 'spooky_set_follow', { p_user_id: follow[1], p_active: body.active === true }));
      }

      const post = path.match(/^\/posts\/([0-9a-f-]{36})$/i);
      if (post && request.method === 'DELETE') return json(await rpc(token, 'spooky_delete_post', { p_post_id: post[1] }));

      return json({ error: 'Route not found.' }, 404);
    } catch (error) {
      if (error?.code === '23505') return json({ error: 'That username is already taken.' }, 409);
      if (error?.code === '23514' || error?.status === 400) return json({ error: error.message || 'Some submitted details are invalid.' }, 400);
      if (error?.status === 401 || error?.status === 403) return json({ error: 'Your session has expired. Please sign in again.' }, 401);
      if (error?.message?.includes('already exists')) return json({ error: 'That username is already taken.' }, 409);
      return json({ error: 'Could not complete that request right now.' }, 500);
    }
  }
};
