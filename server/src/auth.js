import { createHash, randomBytes } from 'node:crypto';
import bcrypt from 'bcryptjs';
import { OAuth2Client } from 'google-auth-library';

export class ApiError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

export const hashToken = (token) =>
  createHash('sha256').update(token).digest('hex');

export function publicUser(user) {
  return {
    id: String(user._id),
    name: user.name,
    email: user.email,
    loginId: user.loginId ?? null,
    provider: user.googleId
      ? 'google'
      : user.demoExpiresAt
        ? 'demo'
        : 'password',
    ...(user.demoExpiresAt
      ? { demoExpiresAt: new Date(user.demoExpiresAt).toISOString() }
      : {}),
  };
}

export function createGoogleVerifier(clientIds) {
  const client = new OAuth2Client();
  return async (idToken) => {
    if (!clientIds.length)
      throw new ApiError(
        503,
        'Google sign-in is not configured on the server yet.',
      );
    try {
      const ticket = await client.verifyIdToken({
        idToken,
        audience: clientIds,
      });
      const profile = ticket.getPayload();
      if (!profile?.sub || !profile.email || profile.email_verified !== true) {
        throw new Error('Unverified Google account');
      }
      return {
        googleId: profile.sub,
        email: profile.email.toLowerCase(),
        name: profile.name || profile.email.split('@')[0],
      };
    } catch {
      throw new ApiError(
        401,
        'Google could not verify your sign-in. Please try again.',
      );
    }
  };
}

export function createAuthService({
  users,
  sessions,
  verifyGoogle,
  sessionDays,
  mobileSessionDays = 90,
}) {
  const dummyHash = bcrypt.hash(randomBytes(32).toString('hex'), 12);

  const lengthFor = ({ mobile } = {}) =>
    mobile ? mobileSessionDays : sessionDays;

  async function newSession(user, days = sessionDays) {
    const token = randomBytes(32).toString('base64url');
    const expiresAt = new Date(Date.now() + days * 86400000);
    await sessions.create({
      tokenHash: hashToken(token),
      userId: String(user._id),
      expiresAt,
      days,
    });
    return { token, expiresAt, user: publicUser(user) };
  }

  /**
   * Sliding sessions: using one pushes its end back to the full length again, at most once a
   * day. Someone who opens LifeOS now and then stays signed in; a session left unused for its
   * whole length still ends. Demo sessions end with their account.
   */
  async function renew(tokenHash, session) {
    const days = session.days ?? sessionDays;
    const left = new Date(session.expiresAt).getTime() - Date.now();
    if (!sessions.extend || days <= 1 || left > (days - 1) * 86400000)
      return { expiresAt: session.expiresAt, renewed: false };
    const expiresAt = new Date(Date.now() + days * 86400000);
    try {
      await sessions.extend(tokenHash, expiresAt);
      return { expiresAt, renewed: true };
    } catch {
      return { expiresAt: session.expiresAt, renewed: false };
    }
  }

  async function currentAccount(token) {
    if (!token || !/^[A-Za-z0-9_-]{43}$/.test(token))
      throw new ApiError(401, 'Please sign in to continue.');
    const tokenHash = hashToken(token);
    const session = await sessions.findActive(tokenHash, new Date());
    const user = session && (await users.findById(session.userId));
    if (!user)
      throw new ApiError(
        401,
        'Your session has expired. Please sign in again.',
      );
    return { user, ...(await renew(tokenHash, session)) };
  }

  return {
    /**
     * "Try the demo": a private, throw-away account (no sign-up), filled with sample data by the
     * caller and deleted automatically after 24 hours. Each visitor gets their own, so nobody
     * sees anyone else's edits.
     */
    async demo() {
      const expires = new Date(Date.now() + 86400000);
      const user = await users.create({
        name: 'Demo visitor',
        email: `demo-${randomBytes(9).toString('hex')}@demo.lifeos.invalid`,
        demoExpiresAt: expires,
      });
      return newSession(user, 1);
    },
    async register(name, email, password, client) {
      const normalizedEmail = email.trim().toLowerCase();
      const duplicateMessage =
        'This email already has an account. Sign in using its existing method.';
      if (await users.findByEmail(normalizedEmail))
        throw new ApiError(409, duplicateMessage);
      const passwordHash = await bcrypt.hash(password, 12);
      let user;
      try {
        user = await users.create({
          name: name.trim(),
          email: normalizedEmail,
          passwordHash,
        });
      } catch (error) {
        if (error.code === 11000) throw new ApiError(409, duplicateMessage);
        throw error;
      }
      return newSession(user, lengthFor(client));
    },
    async login(identifier, password, client) {
      const user = await users.findByIdentifier(
        identifier.trim().toLowerCase(),
      );
      const matches = await bcrypt.compare(
        password,
        user?.passwordHash || (await dummyHash),
      );
      if (!user?.passwordHash || !matches)
        throw new ApiError(401, 'Incorrect ID/email or password.');
      return newSession(user, lengthFor(client));
    },
    async google(idToken, client) {
      const profile = await verifyGoogle(idToken);
      let user = await users.findByGoogleId(profile.googleId);
      if (!user) {
        if (await users.findByEmail(profile.email)) {
          throw new ApiError(
            409,
            'This email already has an account. Use its password; account linking is not available yet.',
          );
        }
        try {
          user = await users.create(profile);
        } catch (error) {
          if (error.code !== 11000) throw error;
          user = await users.findByGoogleId(profile.googleId);
          if (!user)
            throw new ApiError(
              409,
              'This email already has an account. Sign in using its existing method.',
            );
        }
      }
      return newSession(user, lengthFor(client));
    },
    async current(token) {
      const { user, expiresAt, renewed } = await currentAccount(token);
      return { user: publicUser(user), expiresAt, renewed };
    },
    async confirmAccountDeletion(token, { password, idToken }) {
      const { user } = await currentAccount(token);
      // A demo account has no password; the DELETE confirmation is enough.
      if (user.demoExpiresAt && !user.googleId) return String(user._id);
      if (user.googleId) {
        if (!idToken)
          throw new ApiError(400, 'Confirm deletion with your Google account.');
        const profile = await verifyGoogle(idToken);
        if (profile.googleId !== user.googleId)
          throw new ApiError(
            403,
            'Choose the Google account used to sign in to LifeOS.',
          );
      } else {
        if (!password)
          throw new ApiError(
            400,
            'Enter your password to delete your account.',
          );
        const storedUser = await users.findByIdentifier(user.email);
        const matches = await bcrypt.compare(
          password,
          storedUser?.passwordHash || (await dummyHash),
        );
        if (
          !storedUser?.passwordHash ||
          String(storedUser._id) !== String(user._id) ||
          !matches
        )
          throw new ApiError(
            401,
            'Incorrect password. Your account was not deleted.',
          );
      }
      return String(user._id);
    },
    async logout(token) {
      if (token) await sessions.remove(hashToken(token));
    },
  };
}
