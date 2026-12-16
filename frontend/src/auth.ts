// Access/refresh tokens live in localStorage. The access token lasts an hour;
// it is refreshed (and the refresh token rotated) shortly before it expires.

const KEY = 'schoolms.auth';

type Stored = { accessToken: string; refreshToken: string; expiresAt: number };
export type TokenPayload = { accessToken: string; refreshToken: string; expiresIn: number };

export function getTokens(): Stored | null {
  try {
    return JSON.parse(localStorage.getItem(KEY) ?? 'null');
  } catch {
    return null;
  }
}

export function setTokens(p: TokenPayload) {
  const stored: Stored = {
    accessToken: p.accessToken,
    refreshToken: p.refreshToken,
    expiresAt: Date.now() + p.expiresIn * 1000,
  };
  localStorage.setItem(KEY, JSON.stringify(stored));
}

export function clearTokens() {
  localStorage.removeItem(KEY);
}

let refreshing: Promise<string | null> | null = null;

export async function getAccessToken(): Promise<string | null> {
  const tokens = getTokens();
  if (!tokens) return null;
  if (tokens.expiresAt - Date.now() > 60_000) return tokens.accessToken;

  refreshing ??= refresh(tokens.refreshToken).finally(() => {
    refreshing = null;
  });
  return refreshing;
}

async function refresh(refreshToken: string): Promise<string | null> {
  try {
    const res = await fetch('/api/graphql', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        query:
          'mutation($t:String!){ refreshToken(refreshToken:$t){ accessToken refreshToken expiresIn } }',
        variables: { t: refreshToken },
      }),
    });
    const payload = (await res.json())?.data?.refreshToken as TokenPayload | undefined;
    if (!payload) {
      clearTokens();
      return null;
    }
    setTokens(payload);
    return payload.accessToken;
  } catch {
    return null;
  }
}

/** Saves tokens from login and reloads, so the app boots as the new user. */
export function signIn(p: TokenPayload, path = '/') {
  setTokens(p);
  window.location.href = path;
}
