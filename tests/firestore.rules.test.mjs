
import { readFileSync } from "node:fs";

import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from "@firebase/rules-unit-testing";

import {
  doc,
  setDoc,
  getDoc,
  updateDoc,
  deleteDoc,
} from "firebase/firestore";

import { before, after, beforeEach, test } from "node:test";

// ==========================================
// CONFIGURATION
// ==========================================

const PROJECT_ID = "demo-flowtime";
const FIRESTORE_HOST = "127.0.0.1";
const FIRESTORE_PORT = 8080;

let testEnv;

// ==========================================
// INITIALIZE TEST ENVIRONMENT
// ==========================================

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      host: FIRESTORE_HOST,
      port: FIRESTORE_PORT,
      rules: readFileSync("firestore.rules", "utf8"),
    },
  });
});

// ==========================================
// CLEANUP
// ==========================================

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

// ==========================================
// HELPER: CREATE REGISTRY
// ==========================================

async function seedRegistry(
  careUserId = "user_001",
  authUid = "alice"
) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), `users/${careUserId}`),
      {
        id: careUserId,
        uid: careUserId,
        authUid,
        userId: authUid,
        fullName: "Alice",
        email: "alice@example.com",
        phone: "08123456789",
        role: "patient",
        status: "active",
        createdAt: "2026-01-01T00:00:00.000Z",
        lastLogin: "2026-01-01T00:00:00.000Z",
        updatedAt: "2026-01-01T00:00:00.000Z",
      }
    );
  });
}

// ==========================================
// TEST 1
// User can read own data
// ==========================================

test("Pengguna dapat membaca data miliknya", async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), "users/alice/medications/med1"),
      {
        id: "med1",
        userId: "alice",
        name: "Vitamin",
      }
    );
  });

  const alice = testEnv.authenticatedContext("alice");

  await assertSucceeds(
    getDoc(doc(alice.firestore(), "users/alice/medications/med1"))
  );
});

// ==========================================
// TEST 2
// User cannot read another user's data
// ==========================================

test("Pengguna tidak dapat membaca data pengguna lain", async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), "users/bob/medications/med1"),
      {
        id: "med1",
        userId: "bob",
        name: "Vitamin",
      }
    );
  });

  const alice = testEnv.authenticatedContext("alice");

  await assertFails(
    getDoc(doc(alice.firestore(), "users/bob/medications/med1"))
  );
});

// ==========================================
// TEST 3
// User cannot change redeemed status
// ==========================================

test("Pengguna tidak dapat mengubah status redeemed", async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), "users/alice/share_tokens/token1"),
      {
        id: "token1",
        userId: "alice",
        token: "TEST-TOKEN",
        doctorName: "Doctor",
        expiresAt: new Date(),
        redeemed: false,
        redeemedAt: null,
      }
    );
  });

  const alice = testEnv.authenticatedContext("alice");

  await assertFails(
    updateDoc(
      doc(alice.firestore(), "users/alice/share_tokens/token1"),
      {
        redeemed: true,
      }
    )
  );
});

// ==========================================
// TEST 4
// User cannot permanently delete documents
// ==========================================

test("Pengguna tidak dapat menghapus dokumen secara permanen", async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), "users/alice/medications/med1"),
      {
        id: "med1",
        userId: "alice",
        name: "Vitamin",
      }
    );
  });

  const alice = testEnv.authenticatedContext("alice");

  await assertFails(
    deleteDoc(
      doc(alice.firestore(), "users/alice/medications/med1")
    )
  );
});

// ==========================================
// TEST 5
// Authenticated user can read counter
// ==========================================

test("Pengguna login dapat membaca counter", async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), "meta/user_counter"),
      {
        next: 4,
      }
    );
  });

  const alice = testEnv.authenticatedContext("alice");

  await assertSucceeds(
    getDoc(doc(alice.firestore(), "meta/user_counter"))
  );
});

// ==========================================
// TEST 6
// Unauthenticated user cannot read counter
// ==========================================

test("Pengguna tanpa login tidak dapat membaca counter", async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), "meta/user_counter"),
      {
        next: 4,
      }
    );
  });

  const anonymous = testEnv.unauthenticatedContext();

  await assertFails(
    getDoc(doc(anonymous.firestore(), "meta/user_counter"))
  );
});

// ==========================================
// TEST 7
// First counter creation with next = 4
// ==========================================

test("Counter pertama dapat dibuat dengan next 4", async () => {
  const alice = testEnv.authenticatedContext("alice");

  await assertSucceeds(
    setDoc(
      doc(alice.firestore(), "meta/user_counter"),
      {
        next: 4,
      }
    )
  );
});

// ==========================================
// TEST 8
// Invalid initial counter creation
// ==========================================

test("Counter pertama dengan next selain 4 ditolak", async () => {
  const alice = testEnv.authenticatedContext("alice");

  await assertFails(
    setDoc(
      doc(alice.firestore(), "meta/user_counter"),
      {
        next: 5,
      }
    )
  );
});

// ==========================================
// TEST 9
// Counter can increase by exactly one
// ==========================================

test("Counter hanya dapat dinaikkan satu angka", async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), "meta/user_counter"),
      {
        next: 4,
      }
    );
  });

  const alice = testEnv.authenticatedContext("alice");

  await assertSucceeds(
    updateDoc(
      doc(alice.firestore(), "meta/user_counter"),
      {
        next: 5,
      }
    )
  );
});

// ==========================================
// TEST 10
// Counter cannot decrease
// ==========================================

test("Counter tidak dapat diturunkan", async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), "meta/user_counter"),
      {
        next: 5,
      }
    );
  });

  const alice = testEnv.authenticatedContext("alice");

  await assertFails(
    updateDoc(
      doc(alice.firestore(), "meta/user_counter"),
      {
        next: 4,
      }
    )
  );
});

// ==========================================
// TEST 11
// Counter cannot be permanently deleted
// ==========================================

test("Counter tidak dapat dihapus secara permanen", async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), "meta/user_counter"),
      {
        next: 4,
      }
    );
  });

  const alice = testEnv.authenticatedContext("alice");

  await assertFails(
    deleteDoc(
      doc(alice.firestore(), "meta/user_counter")
    )
  );
});

// ==========================================
// TEST 12
// Owner can update fullName
// ==========================================

test("Pemilik registry dapat mengubah fullName", async () => {
  await seedRegistry();

  const alice = testEnv.authenticatedContext("alice");

  await assertSucceeds(
    updateDoc(
      doc(alice.firestore(), "users/user_001"),
      {
        fullName: "Alice Updated",
      }
    )
  );
});

// ==========================================
// TEST 13
// Owner can update phone
// ==========================================

test("Pemilik registry dapat mengubah phone", async () => {
  await seedRegistry();

  const alice = testEnv.authenticatedContext("alice");

  await assertSucceeds(
    updateDoc(
      doc(alice.firestore(), "users/user_001"),
      {
        phone: "08987654321",
      }
    )
  );
});

// ==========================================
// TEST 14
// Owner cannot change role
// ==========================================

test("Pemilik registry tidak dapat mengubah role", async () => {
  await seedRegistry();

  const alice = testEnv.authenticatedContext("alice");

  await assertFails(
    updateDoc(
      doc(alice.firestore(), "users/user_001"),
      {
        role: "admin",
      }
    )
  );
});

// ==========================================
// TEST 15
// Owner cannot change status
// ==========================================

test("Pemilik registry tidak dapat mengubah status", async () => {
  await seedRegistry();

  const alice = testEnv.authenticatedContext("alice");

  await assertFails(
    updateDoc(
      doc(alice.firestore(), "users/user_001"),
      {
        status: "suspended",
      }
    )
  );
});

// ==========================================
// TEST 16
// Owner cannot change email
// ==========================================

test("Pemilik registry tidak dapat mengubah email", async () => {
  await seedRegistry();

  const alice = testEnv.authenticatedContext("alice");

  await assertFails(
    updateDoc(
      doc(alice.firestore(), "users/user_001"),
      {
        email: "hacker@example.com",
      }
    )
  );
});

// ==========================================
// TEST 17
// Another user cannot update registry
// ==========================================

test("Pengguna lain tidak dapat mengubah registry", async () => {
  await seedRegistry();

  const bob = testEnv.authenticatedContext("bob");

  await assertFails(
    updateDoc(
      doc(bob.firestore(), "users/user_001"),
      {
        fullName: "Hacked Name",
      }
    )
  );
});
