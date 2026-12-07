
const { initializeApp } = require("firebase-admin/app");
const {
  getFirestore,
  FieldValue,
  Timestamp,
} = require("firebase-admin/firestore");

const { setGlobalOptions } = require("firebase-functions");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");

initializeApp();

const db = getFirestore();

setGlobalOptions({
  maxInstances: 10,
});

const SHARE_COLLECTION = "share_tokens";
const EMERGENCY_COLLECTION = "emergency_access";
const GRANT_COLLECTION = "access_grants";
const ATTEMPT_COLLECTION = "emergency_access_attempts";

const MAX_EMERGENCY_ATTEMPTS = 5;
const ATTEMPT_WINDOW_MS = 15 * 60 * 1000;

const ALLOWED_SCOPES = [
  "medications",
  "reminders",
  "journal_entries",
  "documents",
  "profile",
  "metric_points",
  "appointments",
  "daily_activities",
];

// ==========================================
// AUTHENTICATION
// ==========================================

function requireAuthenticatedUser(request) {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "You must sign in first."
    );
  }

  return request.auth.uid;
}

function normalizeSecret(value) {
  if (typeof value !== "string") {
    return "";
  }

  return value.trim();
}

// ==========================================
// DATE VALIDATION
// ==========================================

function parseExpiry(value) {
  if (value instanceof Timestamp) {
    return value.toDate();
  }

  if (value instanceof Date) {
    return value;
  }

  if (typeof value === "string") {
    const parsed = new Date(value);

    if (!Number.isNaN(parsed.getTime())) {
      return parsed;
    }
  }

  return null;
}

// ==========================================
// ACCESS SCOPE
// ==========================================

function normalizeScope(value) {
  let scopes = [];

  if (Array.isArray(value)) {
    scopes = value;
  } else if (typeof value === "string") {
    const normalized = value.trim().toLowerCase();

    if (normalized === "summary") {
      scopes = ["profile", "medications"];
    } else if (
      normalized === "full" ||
      normalized === "all"
    ) {
      scopes = ALLOWED_SCOPES;
    } else {
      scopes = normalized
        .split(",")
        .map((item) => item.trim());
    }
  }

  return [...new Set(
    scopes.filter(
      (item) =>
        typeof item === "string" &&
        ALLOWED_SCOPES.includes(item)
    )
  )];
}

function validateScope(scope) {
  if (!Array.isArray(scope) || scope.length === 0) {
    throw new HttpsError(
      "failed-precondition",
      "This access code has no valid access scope."
    );
  }
}

// ==========================================
// OWNER AND GRANT HELPERS
// ==========================================

function getOwnerUid(documentRef) {
  return documentRef.parent.parent?.id ?? null;
}

function grantReference(ownerUid, recipientUid) {
  return db
    .collection("users")
    .doc(ownerUid)
    .collection(GRANT_COLLECTION)
    .doc(recipientUid);
}

function validateRecipient(ownerUid, recipientUid) {
  if (!ownerUid || ownerUid === recipientUid) {
    throw new HttpsError(
      "permission-denied",
      "This access cannot be granted to this account."
    );
  }
}

function hasActiveGrant(snapshot) {
  if (!snapshot.exists) {
    return false;
  }

  const data = snapshot.data();
  const expiresAt = data.expiresAt;

  return (
    data.active === true &&
    expiresAt instanceof Timestamp &&
    expiresAt.toMillis() > Date.now()
  );
}

// Menolak token atau kode yang sudah dicabut.
function ensureNotRevoked(data) {
  if (data.deletedAt != null) {
    throw new HttpsError(
      "failed-precondition",
      "This access code has been revoked."
    );
  }
}

// ==========================================
// EMERGENCY RATE LIMIT
// ==========================================

async function reserveEmergencyAttempt(recipientUid) {
  const attemptRef = db
    .collection(ATTEMPT_COLLECTION)
    .doc(recipientUid);

  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(attemptRef);

    const data = snapshot.exists
      ? snapshot.data()
      : {};

    const now = Date.now();

    const previousStart =
      data.windowStart instanceof Timestamp
        ? data.windowStart.toMillis()
        : 0;

    const windowIsActive =
      previousStart > 0 &&
      now - previousStart < ATTEMPT_WINDOW_MS;

    const attempts = windowIsActive
      ? (
          Number.isInteger(data.attempts)
            ? data.attempts
            : 0
        )
      : 0;

    if (attempts >= MAX_EMERGENCY_ATTEMPTS) {
      throw new HttpsError(
        "resource-exhausted",
        "Too many attempts. Try again in 15 minutes."
      );
    }

    transaction.set(attemptRef, {
      attempts: attempts + 1,
      windowStart: windowIsActive
        ? data.windowStart
        : Timestamp.now(),
      updatedAt: FieldValue.serverTimestamp(),
    });
  });
}

// ==========================================
// CREATE ACCESS GRANT
// ==========================================

function grantPayload({
  ownerUid,
  recipientUid,
  scope,
  source,
  expiresAt,
  sourceId,
}) {
  return {
    ownerUid,
    recipientUid,
    scope,
    source,
    sourceId,
    active: true,
    expiresAt: Timestamp.fromDate(expiresAt),
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  };
}

// ==========================================
// 1. REDEEM SHARE TOKEN
// ==========================================

exports.redeemShareToken = onCall(
  {
    enforceAppCheck: true,
  },
  async (request) => {
    const recipientUid = requireAuthenticatedUser(request);
    const token = normalizeSecret(request.data?.token);

    if (!token || token.length > 200) {
      throw new HttpsError(
        "invalid-argument",
        "A valid share token is required."
      );
    }

    try {
      const snapshot = await db
        .collectionGroup(SHARE_COLLECTION)
        .where("token", "==", token)
        .limit(2)
        .get();

      if (snapshot.size !== 1) {
        throw new HttpsError(
          "not-found",
          "Share token is invalid."
        );
      }

      const tokenRef = snapshot.docs[0].ref;
      const ownerUid = getOwnerUid(tokenRef);

      validateRecipient(ownerUid, recipientUid);

      const grantRef = grantReference(
        ownerUid,
        recipientUid
      );

      const result = await db.runTransaction(
        async (transaction) => {
          const freshToken = await transaction.get(tokenRef);
          const existingGrant = await transaction.get(grantRef);

          if (!freshToken.exists) {
            throw new HttpsError(
              "not-found",
              "Share token is invalid."
            );
          }

          const data = freshToken.data();

          // Periksa pencabutan sebelum membuat grant.
          ensureNotRevoked(data);

          if (data.redeemed === true) {
            throw new HttpsError(
              "failed-precondition",
              "Share token has already been used."
            );
          }

          const expiresAt = parseExpiry(data.expiresAt);

          if (
            !expiresAt ||
            expiresAt.getTime() <= Date.now()
          ) {
            throw new HttpsError(
              "deadline-exceeded",
              "Share token has expired."
            );
          }

          const scope = normalizeScope(data.scope);
          validateScope(scope);

          if (hasActiveGrant(existingGrant)) {
            throw new HttpsError(
              "already-exists",
              "This recipient already has an active access grant."
            );
          }

          transaction.update(tokenRef, {
            redeemed: true,
            redeemedAt: FieldValue.serverTimestamp(),
            redeemedBy: recipientUid,
          });

          transaction.set(
            grantRef,
            grantPayload({
              ownerUid,
              recipientUid,
              scope,
              source: "share",
              expiresAt,
              sourceId: tokenRef.id,
            })
          );

          return {
            ownerUid,
            tokenId: tokenRef.id,
            scope,
            expiresAt: expiresAt.toISOString(),
          };
        }
      );

      logger.info("Share token redeemed and grant created", {
        recipientUid,
        ownerUid,
        tokenId: result.tokenId,
      });

      return {
        success: true,
        message: "Share token redeemed successfully.",
        ...result,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      logger.error("Share token redemption failed", error);

      throw new HttpsError(
        "internal",
        "Unable to redeem share token."
      );
    }
  }
);

// ==========================================
// 2. REDEEM EMERGENCY ACCESS
// ==========================================

exports.redeemEmergencyAccess = onCall(
  {
    enforceAppCheck: true,
  },
  async (request) => {
    const recipientUid = requireAuthenticatedUser(request);
    const code = normalizeSecret(request.data?.code);

    if (!/^\d{6}$/.test(code)) {
      throw new HttpsError(
        "invalid-argument",
        "Emergency code must contain exactly six digits."
      );
    }

    try {
      await reserveEmergencyAttempt(recipientUid);

      const snapshot = await db
        .collectionGroup(EMERGENCY_COLLECTION)
        .where("code", "==", code)
        .limit(2)
        .get();

      if (snapshot.size !== 1) {
        throw new HttpsError(
          "not-found",
          "Emergency code is invalid."
        );
      }

      const emergencyRef = snapshot.docs[0].ref;
      const ownerUid = getOwnerUid(emergencyRef);

      validateRecipient(ownerUid, recipientUid);

      const grantRef = grantReference(
        ownerUid,
        recipientUid
      );

      const result = await db.runTransaction(
        async (transaction) => {
          const freshEmergency =
            await transaction.get(emergencyRef);

          const existingGrant =
            await transaction.get(grantRef);

          if (!freshEmergency.exists) {
            throw new HttpsError(
              "not-found",
              "Emergency code is invalid."
            );
          }

          const data = freshEmergency.data();

          // Periksa pencabutan sebelum membuat grant.
          ensureNotRevoked(data);

          if (data.redeemed === true) {
            throw new HttpsError(
              "failed-precondition",
              "Emergency code has already been used."
            );
          }

          const expiresAt = parseExpiry(data.expiresAt);

          if (
            !expiresAt ||
            expiresAt.getTime() <= Date.now()
          ) {
            throw new HttpsError(
              "deadline-exceeded",
              "Emergency code has expired."
            );
          }

          const scope = normalizeScope(data.scope);
          validateScope(scope);

          if (hasActiveGrant(existingGrant)) {
            throw new HttpsError(
              "already-exists",
              "This recipient already has an active access grant."
            );
          }

          transaction.update(emergencyRef, {
            redeemed: true,
            redeemedAt: FieldValue.serverTimestamp(),
            redeemedBy: recipientUid,
          });

          transaction.set(
            grantRef,
            grantPayload({
              ownerUid,
              recipientUid,
              scope,
              source: "emergency",
              expiresAt,
              sourceId: emergencyRef.id,
            })
          );

          return {
            ownerUid,
            emergencyId: emergencyRef.id,
            scope,
            expiresAt: expiresAt.toISOString(),
          };
        }
      );

      logger.info(
        "Emergency access redeemed and grant created",
        {
          recipientUid,
          ownerUid,
          emergencyId: result.emergencyId,
        }
      );

      return {
        success: true,
        message: "Emergency access redeemed successfully.",
        ...result,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      logger.error("Emergency access redemption failed", error);

      throw new HttpsError(
        "internal",
        "Unable to redeem emergency access."
      );
    }
  }
);

// ==========================================
// 3. REVOKE ACCESS GRANT
// Only the data owner can revoke a grant.
// ==========================================

exports.revokeAccessGrant = onCall(
  {
    enforceAppCheck: true,
  },
  async (request) => {
    const ownerUid = requireAuthenticatedUser(request);

    const recipientUid = normalizeSecret(
      request.data?.recipientUid
    );

    if (!recipientUid || recipientUid.length > 128) {
      throw new HttpsError(
        "invalid-argument",
        "A valid recipient UID is required."
      );
    }

    if (recipientUid === ownerUid) {
      throw new HttpsError(
        "invalid-argument",
        "Invalid recipient."
      );
    }

    try {
      const grantRef = grantReference(
        ownerUid,
        recipientUid
      );

      await db.runTransaction(async (transaction) => {
        const snapshot = await transaction.get(grantRef);

        if (!snapshot.exists) {
          throw new HttpsError(
            "not-found",
            "Access grant was not found."
          );
        }

        transaction.update(grantRef, {
          active: false,
          revokedAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        });
      });

      logger.info("Access grant revoked", {
        ownerUid,
        recipientUid,
      });

      return {
        success: true,
        message: "Access grant revoked successfully.",
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      logger.error("Access grant revocation failed", error);

      throw new HttpsError(
        "internal",
        "Unable to revoke access grant."
      );
    }
  }
);
