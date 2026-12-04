// Stand-ins for the cmem.ai token verifier and Pro projector, which are not published.
import { timingSafeEqual } from "node:crypto";

const token = Buffer.from(process.env.SYNC_TOKEN ?? "");
const userId = process.env.SYNC_USER_ID ?? "";
const port = Number(process.env.STUB_PORT);
if (token.length < 32 || !userId || !port) {
  throw new Error("SYNC_TOKEN, SYNC_USER_ID and STUB_PORT are required");
}

function tokenMatches(header: string | null): boolean {
  const presented = Buffer.from((header ?? "").replace(/^Bearer /, ""));
  return presented.length === token.length && timingSafeEqual(presented, token);
}

Bun.serve({
  hostname: "127.0.0.1",
  port,
  async fetch(req) {
    const { pathname } = new URL(req.url);
    if (pathname === "/verify" && req.method === "GET") {
      if (!tokenMatches(req.headers.get("authorization")) || req.headers.get("x-user-id") !== userId) {
        return Response.json({ error: "invalid token" }, { status: 401 });
      }
      return Response.json({ user_id: userId });
    }
    if (pathname === "/project" && req.method === "POST") {
      const body = await req.json();
      return Response.json({
        protocol_version: 1,
        epoch: body.epoch,
        projected_through_seq: body.through_seq,
      });
    }
    return new Response("not found", { status: 404 });
  },
});
