import { Hono } from "hono";
import { withDatabase } from "../../database/client";
import { inTransaction } from "../../database/transaction";
import { HttpError } from "../../http/http-error";
import { parseUuid } from "../../http/parse-uuid";
import type { AuthEnv } from "../auth/require-auth";
import { followUser } from "./follow-user";
import { followListPage, listFollows, type FollowListKind } from "./list-follows";
import { unfollowUser } from "./unfollow-user";
import { findProfile } from "../profile/profile-repository";

const followRoutes = new Hono<AuthEnv>();

async function changeFollow(connection: string, viewerId: string, userId: string, following: boolean) {
	return withDatabase(connection, (client) => inTransaction(client, async () => {
		if (following) {
			if (!await followUser(client, viewerId, userId)) {
				throw new HttpError(404, "USER_NOT_FOUND", "User was not found");
			}
		} else {
			await unfollowUser(client, viewerId, userId);
		}
		// Return committed mutation snapshots, so clients need no second read to
		// display the relationship and both users' counts.
		const profile = await findProfile(client, userId, viewerId);
		const viewerProfile = await findProfile(client, viewerId, viewerId);
		return { ok: true, isFollowing: profile?.isFollowing ?? false, profile: profile ?? null, viewerProfile };
	}));
}

for (const kind of ["followers", "following"] satisfies FollowListKind[]) {
	followRoutes.get(`/users/:userId/${kind}`, async (c) => {
		const userId = parseUuid(c.req.param("userId"), "userId");
		const page = followListPage(c.req.query());
		const result = await withDatabase(c.env.HYPERDRIVE.connectionString, (client) =>
			listFollows(client, userId, c.get("userId"), kind, page),
		);
		return c.json({ ok: true, ...result });
	});
}

followRoutes.put("/users/:userId/follow", async (c) => {
	const followerId = c.get("userId");
	const followingId = parseUuid(c.req.param("userId"), "userId");
	if (followingId === followerId) {
		throw new HttpError(400, "INVALID_FOLLOW_TARGET", "You cannot follow yourself");
	}

	return c.json(await changeFollow(c.env.HYPERDRIVE.connectionString, followerId, followingId, true));
});

followRoutes.delete("/users/:userId/follow", async (c) => {
	const followingId = parseUuid(c.req.param("userId"), "userId");
	return c.json(await changeFollow(c.env.HYPERDRIVE.connectionString, c.get("userId"), followingId, false));
});

export default followRoutes;
