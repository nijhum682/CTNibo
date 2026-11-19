import { initializeApp } from "firebase-admin/app";
import { getFirestore, Timestamp } from "firebase-admin/firestore";
import { onCall, HttpsError } from "firebase-functions/v2/https";
import { randomUUID } from "crypto";
import {
  Batch,
  ClassBookingRecord,
  CTBookingRecord,
  DAYS_OF_WEEK,
  DayOfWeek,
  RoomRecord,
  SemesterRecord,
  SUPPORTED_BATCHES,
  SUPPORTED_ROLES,
  SUPPORTED_ROOM_NUMBERS,
  UserRole,
  ValidationResult,
  computeRoomsAvailability,
  getDhakaComponents,
  validateClassBookingCancellation,
  validateClassBookingCreation,
  validateCTBookingCancellation,
  validateCTBookingCreation,
} from "./bookingLogic";

initializeApp();
const db = getFirestore();

function throwForValidation(result: ValidationResult): never {
  switch (result.code) {
    case "INVALID_ARGUMENT":
      throw new HttpsError("invalid-argument", result.message ?? "Invalid input.");
    case "FAILED_PRECONDITION":
      throw new HttpsError(
        "failed-precondition",
        result.message ?? "Precondition failed."
      );
    case "PERMISSION_DENIED":
      throw new HttpsError("permission-denied", result.message ?? "Permission denied.");
    case "NOT_FOUND":
      throw new HttpsError("not-found", result.message ?? "Resource not found.");
    case "ALREADY_EXISTS":
      throw new HttpsError("already-exists", result.message ?? "Conflict detected.");
    default:
      throw new HttpsError("internal", result.message ?? "Unexpected error.");
  }
}

async function getAuthenticatedUserProfile(uid: string): Promise<{
  uid: string;
  fullName: string;
  username: string;
  rollNumber: string;
  email: string;
  role: UserRole;
  batch: Batch;
}> {
  const userSnap = await db.collection("users").doc(uid).get();
  if (!userSnap.exists) {
    throw new HttpsError(
      "failed-precondition",
      "User profile not found. Please complete registration."
    );
  }
  const data = userSnap.data()!;
  return {
    uid,
    fullName: String(data.fullName ?? ""),
    username: String(data.username ?? ""),
    rollNumber: String(data.rollNumber ?? ""),
    email: String(data.email ?? ""),
    role: data.role as UserRole,
    batch: data.batch as Batch,
  };
}

/**
 * Checks if a username is available before creating a Firebase Auth user.
 */
export const checkUsernameAvailability = onCall(async (request) => {
  const rawUsername = String(request.data?.username ?? "").trim();
  if (rawUsername.length < 3) {
    throw new HttpsError(
      "invalid-argument",
      "Username must be at least 3 characters long."
    );
  }
  const usernameKey = rawUsername.toLowerCase();
  const snap = await db.collection("usernames").doc(usernameKey).get();
  return { available: !snap.exists };
});

/**
 * Atomically claims a unique username in `usernames/{usernameKey}` and creates `users/{uid}`.
 * Must be called immediately after Firebase Auth user creation.
 */
export const registerUserProfile = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }
  const uid = request.auth.uid;
  const fullName = String(request.data?.fullName ?? "").trim();
  const username = String(request.data?.username ?? "").trim();
  const rollNumber = String(request.data?.rollNumber ?? "").trim();
  const email = String(request.data?.email ?? request.auth.token.email ?? "").trim();
  const role = String(request.data?.role ?? "") as UserRole;
  const batch = String(request.data?.batch ?? "") as Batch;

  if (!fullName || !username || !rollNumber || !email) {
    throw new HttpsError("invalid-argument", "All registration fields are required.");
  }
  if (!SUPPORTED_ROLES.includes(role)) {
    throw new HttpsError("invalid-argument", "Role must be CR or ACR.");
  }
  if (!SUPPORTED_BATCHES.includes(batch)) {
    throw new HttpsError("invalid-argument", "Unsupported batch selected.");
  }

  const usernameKey = username.toLowerCase();
  const usernameRef = db.collection("usernames").doc(usernameKey);
  const userRef = db.collection("users").doc(uid);

  await db.runTransaction(async (tx) => {
    const existingUsername = await tx.get(usernameRef);
    if (existingUsername.exists) {
      throw new HttpsError("already-exists", "Username is already taken.");
    }
    const existingUser = await tx.get(userRef);
    if (existingUser.exists) {
      throw new HttpsError("already-exists", "User profile already exists.");
    }

    const now = Timestamp.now();
    tx.set(usernameRef, {
      usernameKey,
      uid,
      email,
      createdAt: now,
    });
    tx.set(userRef, {
      uid,
      fullName,
      username,
      rollNumber,
      email,
      role,
      batch,
      createdAt: now,
    });
  });

  return { success: true };
});

/**
 * Resolves a username to its registered email for Firebase Auth sign-in.
 * Does not expose any other user fields.
 */
export const resolveUsernameToEmail = onCall(async (request) => {
  const rawUsername = String(request.data?.username ?? "").trim();
  if (!rawUsername) {
    throw new HttpsError("invalid-argument", "Username is required.");
  }
  const usernameKey = rawUsername.toLowerCase();
  const snap = await db.collection("usernames").doc(usernameKey).get();
  if (!snap.exists) {
    throw new HttpsError("not-found", "Invalid username or password.");
  }
  const email = snap.data()?.email;
  if (!email) {
    throw new HttpsError("not-found", "Invalid username or password.");
  }
  return { email: String(email) };
});

/**
 * Atomically validates and creates a single- or multi-room CT booking.
 */
export const createCTBooking = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }
  const user = await getAuthenticatedUserProfile(request.auth.uid);

  const roomIds = Array.isArray(request.data?.roomIds)
    ? (request.data.roomIds as string[]).map((r) => String(r))
    : [];
  const startAtMs = Number(request.data?.startAtMs);
  const endAtMs = Number(request.data?.endAtMs);

  if (!Number.isFinite(startAtMs) || !Number.isFinite(endAtMs)) {
    throw new HttpsError("invalid-argument", "Valid start and end timestamps are required.");
  }

  const bookingId = db.collection("ctBookings").doc().id;
  const bookingGroupId = randomUUID();
  const nowMs = Date.now();
  const dhakaDate = getDhakaComponents(startAtMs).dateString;

  await db.runTransaction(async (tx) => {
    const [roomsSnap, ctSnap, classSnap, semestersSnap] = await Promise.all([
      tx.get(db.collection("rooms")),
      tx.get(db.collection("ctBookings").where("status", "==", "active")),
      tx.get(db.collection("classBookings").where("status", "==", "active")),
      tx.get(db.collection("semesters").where("isActive", "==", true)),
    ]);

    const roomsById = new Map<string, RoomRecord>();
    roomsSnap.forEach((doc) => {
      const d = doc.data();
      roomsById.set(doc.id, {
        roomId: doc.id,
        roomNumber: String(d.roomNumber ?? doc.id),
        isActive: Boolean(d.isActive),
      });
    });

    const existingCTBookings: CTBookingRecord[] = ctSnap.docs.map((doc) => {
      const d = doc.data();
      return {
        bookingId: doc.id,
        bookingGroupId: String(d.bookingGroupId ?? ""),
        batch: d.batch as Batch,
        createdBy: String(d.createdBy ?? ""),
        roomIds: Array.isArray(d.roomIds) ? d.roomIds.map(String) : [],
        date: String(d.date ?? ""),
        startAtMs: (d.startAt as Timestamp).toMillis(),
        endAtMs: (d.endAt as Timestamp).toMillis(),
        status: d.status,
        createdAtMs: (d.createdAt as Timestamp).toMillis(),
      };
    });

    const existingClassBookings: ClassBookingRecord[] = classSnap.docs.map((doc) => {
      const d = doc.data();
      return {
        bookingId: doc.id,
        batch: d.batch as Batch,
        createdBy: String(d.createdBy ?? ""),
        courseCode: String(d.courseCode ?? ""),
        courseName: String(d.courseName ?? ""),
        teacherName: String(d.teacherName ?? ""),
        dayOfWeek: d.dayOfWeek as DayOfWeek,
        startTime: String(d.startTime ?? ""),
        endTime: String(d.endTime ?? ""),
        roomId: String(d.roomId ?? ""),
        semesterId: String(d.semesterId ?? ""),
        status: d.status,
        createdAtMs: (d.createdAt as Timestamp).toMillis(),
      };
    });

    const semestersById = new Map<string, SemesterRecord>();
    semestersSnap.forEach((doc) => {
      const d = doc.data();
      semestersById.set(doc.id, {
        semesterId: doc.id,
        semesterName: String(d.semesterName ?? ""),
        startDateMs: (d.startDate as Timestamp).toMillis(),
        endDateMs: (d.endDate as Timestamp).toMillis(),
        isActive: Boolean(d.isActive),
      });
    });

    const validation = validateCTBookingCreation({
      roomIds,
      startAtMs,
      endAtMs,
      nowMs,
      roomsById,
      existingCTBookings,
      existingClassBookings,
      semestersById,
    });

    if (!validation.ok) {
      throwForValidation(validation);
    }

    const bookingRef = db.collection("ctBookings").doc(bookingId);
    tx.set(bookingRef, {
      bookingId,
      bookingGroupId,
      batch: user.batch,
      createdBy: user.uid,
      createdByName: user.fullName,
      createdByRole: user.role,
      roomIds: Array.from(new Set(roomIds)),
      date: dhakaDate,
      startAt: Timestamp.fromMillis(startAtMs),
      endAt: Timestamp.fromMillis(endAtMs),
      status: "active",
      createdAt: Timestamp.fromMillis(nowMs),
      cancelledAt: null,
    });
  });

  return { bookingId, bookingGroupId };
});

/**
 * Cancels a CT booking if owned by the user's batch and before startAt.
 */
export const cancelCTBooking = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }
  const user = await getAuthenticatedUserProfile(request.auth.uid);
  const bookingId = String(request.data?.bookingId ?? "").trim();
  if (!bookingId) {
    throw new HttpsError("invalid-argument", "Booking ID is required.");
  }

  const nowMs = Date.now();
  const bookingRef = db.collection("ctBookings").doc(bookingId);

  await db.runTransaction(async (tx) => {
    const snap = await tx.get(bookingRef);
    const d = snap.data();
    const record: CTBookingRecord | undefined = snap.exists && d
      ? {
          bookingId: snap.id,
          bookingGroupId: String(d.bookingGroupId ?? ""),
          batch: d.batch as Batch,
          createdBy: String(d.createdBy ?? ""),
          roomIds: Array.isArray(d.roomIds) ? d.roomIds.map(String) : [],
          date: String(d.date ?? ""),
          startAtMs: (d.startAt as Timestamp).toMillis(),
          endAtMs: (d.endAt as Timestamp).toMillis(),
          status: d.status,
          createdAtMs: (d.createdAt as Timestamp).toMillis(),
        }
      : undefined;

    const validation = validateCTBookingCancellation({
      booking: record,
      userBatch: user.batch,
      userRole: user.role,
      nowMs,
    });

    if (!validation.ok) {
      throwForValidation(validation);
    }

    tx.update(bookingRef, {
      status: "cancelled",
      cancelledAt: Timestamp.fromMillis(nowMs),
      cancelledBy: user.uid,
    });
  });

  return { success: true };
});

/**
 * Creates a recurring weekly Regular Class booking within an active semester.
 */
export const createClassBooking = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }
  const user = await getAuthenticatedUserProfile(request.auth.uid);

  const courseCode = String(request.data?.courseCode ?? "").trim();
  const courseName = String(request.data?.courseName ?? "").trim();
  const teacherName = String(request.data?.teacherName ?? "").trim();
  const dayOfWeek = String(request.data?.dayOfWeek ?? "") as DayOfWeek;
  const startTime = String(request.data?.startTime ?? "").trim();
  const endTime = String(request.data?.endTime ?? "").trim();
  const roomId = String(request.data?.roomId ?? "").trim();
  const semesterId = String(request.data?.semesterId ?? "").trim();

  if (
    !courseCode ||
    !courseName ||
    !teacherName ||
    !DAYS_OF_WEEK.includes(dayOfWeek) ||
    !startTime ||
    !endTime ||
    !roomId ||
    !semesterId
  ) {
    throw new HttpsError("invalid-argument", "All regular class fields are required.");
  }

  const bookingId = db.collection("classBookings").doc().id;
  const nowMs = Date.now();

  await db.runTransaction(async (tx) => {
    const [roomsSnap, semesterSnap, classSnap, ctSnap] = await Promise.all([
      tx.get(db.collection("rooms")),
      tx.get(db.collection("semesters").doc(semesterId)),
      tx.get(db.collection("classBookings").where("status", "==", "active")),
      tx.get(db.collection("ctBookings").where("status", "==", "active")),
    ]);

    const roomsById = new Map<string, RoomRecord>();
    roomsSnap.forEach((doc) => {
      const d = doc.data();
      roomsById.set(doc.id, {
        roomId: doc.id,
        roomNumber: String(d.roomNumber ?? doc.id),
        isActive: Boolean(d.isActive),
      });
    });

    const semData = semesterSnap.data();
    const semester: SemesterRecord | undefined = semesterSnap.exists && semData
      ? {
          semesterId: semesterSnap.id,
          semesterName: String(semData.semesterName ?? ""),
          startDateMs: (semData.startDate as Timestamp).toMillis(),
          endDateMs: (semData.endDate as Timestamp).toMillis(),
          isActive: Boolean(semData.isActive),
        }
      : undefined;

    const existingClassBookings: ClassBookingRecord[] = classSnap.docs.map((doc) => {
      const d = doc.data();
      return {
        bookingId: doc.id,
        batch: d.batch as Batch,
        createdBy: String(d.createdBy ?? ""),
        courseCode: String(d.courseCode ?? ""),
        courseName: String(d.courseName ?? ""),
        teacherName: String(d.teacherName ?? ""),
        dayOfWeek: d.dayOfWeek as DayOfWeek,
        startTime: String(d.startTime ?? ""),
        endTime: String(d.endTime ?? ""),
        roomId: String(d.roomId ?? ""),
        semesterId: String(d.semesterId ?? ""),
        status: d.status,
        createdAtMs: (d.createdAt as Timestamp).toMillis(),
      };
    });

    const existingCTBookings: CTBookingRecord[] = ctSnap.docs.map((doc) => {
      const d = doc.data();
      return {
        bookingId: doc.id,
        bookingGroupId: String(d.bookingGroupId ?? ""),
        batch: d.batch as Batch,
        createdBy: String(d.createdBy ?? ""),
        roomIds: Array.isArray(d.roomIds) ? d.roomIds.map(String) : [],
        date: String(d.date ?? ""),
        startAtMs: (d.startAt as Timestamp).toMillis(),
        endAtMs: (d.endAt as Timestamp).toMillis(),
        status: d.status,
        createdAtMs: (d.createdAt as Timestamp).toMillis(),
      };
    });

    const validation = validateClassBookingCreation({
      roomId,
      dayOfWeek,
      startTime,
      endTime,
      semester,
      nowMs,
      roomsById,
      existingClassBookings,
      existingCTBookings,
    });

    if (!validation.ok) {
      throwForValidation(validation);
    }

    const bookingRef = db.collection("classBookings").doc(bookingId);
    tx.set(bookingRef, {
      bookingId,
      batch: user.batch,
      createdBy: user.uid,
      createdByName: user.fullName,
      createdByRole: user.role,
      courseCode,
      courseName,
      teacherName,
      dayOfWeek,
      startTime,
      endTime,
      roomId,
      semesterId,
      status: "active",
      createdAt: Timestamp.fromMillis(nowMs),
      cancelledAt: null,
    });
  });

  return { bookingId };
});

/**
 * Cancels a Regular Class booking if owned by the user's batch.
 */
export const cancelClassBooking = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }
  const user = await getAuthenticatedUserProfile(request.auth.uid);
  const bookingId = String(request.data?.bookingId ?? "").trim();
  if (!bookingId) {
    throw new HttpsError("invalid-argument", "Booking ID is required.");
  }

  const nowMs = Date.now();
  const bookingRef = db.collection("classBookings").doc(bookingId);

  await db.runTransaction(async (tx) => {
    const snap = await tx.get(bookingRef);
    const d = snap.data();
    const record: ClassBookingRecord | undefined = snap.exists && d
      ? {
          bookingId: snap.id,
          batch: d.batch as Batch,
          createdBy: String(d.createdBy ?? ""),
          courseCode: String(d.courseCode ?? ""),
          courseName: String(d.courseName ?? ""),
          teacherName: String(d.teacherName ?? ""),
          dayOfWeek: d.dayOfWeek as DayOfWeek,
          startTime: String(d.startTime ?? ""),
          endTime: String(d.endTime ?? ""),
          roomId: String(d.roomId ?? ""),
          semesterId: String(d.semesterId ?? ""),
          status: d.status,
          createdAtMs: (d.createdAt as Timestamp).toMillis(),
        }
      : undefined;

    const validation = validateClassBookingCancellation({
      booking: record,
      userBatch: user.batch,
      userRole: user.role,
    });

    if (!validation.ok) {
      throwForValidation(validation);
    }

    tx.update(bookingRef, {
      status: "cancelled",
      cancelledAt: Timestamp.fromMillis(nowMs),
      cancelledBy: user.uid,
    });
  });

  return { success: true };
});

/**
 * Returns availability for all 9 rooms for a given [startAtMs, endAtMs) window.
 */
export const checkRoomAvailability = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }

  const startAtMs = Number(request.data?.startAtMs);
  const endAtMs = Number(request.data?.endAtMs);
  if (!Number.isFinite(startAtMs) || !Number.isFinite(endAtMs) || startAtMs >= endAtMs) {
    throw new HttpsError("invalid-argument", "Start time must be earlier than end time.");
  }

  const nowMs = Date.now();
  const [roomsSnap, ctSnap, classSnap, semestersSnap] = await Promise.all([
    db.collection("rooms").get(),
    db.collection("ctBookings").where("status", "==", "active").get(),
    db.collection("classBookings").where("status", "==", "active").get(),
    db.collection("semesters").where("isActive", "==", true).get(),
  ]);

  const rooms: RoomRecord[] = roomsSnap.docs.map((doc) => ({
    roomId: doc.id,
    roomNumber: String(doc.data().roomNumber ?? doc.id),
    isActive: Boolean(doc.data().isActive),
  }));

  // Keep consistent ordering of the 9 supported rooms
  rooms.sort(
    (a, b) =>
      SUPPORTED_ROOM_NUMBERS.indexOf(a.roomNumber as (typeof SUPPORTED_ROOM_NUMBERS)[number]) -
      SUPPORTED_ROOM_NUMBERS.indexOf(b.roomNumber as (typeof SUPPORTED_ROOM_NUMBERS)[number])
  );

  const existingCTBookings: CTBookingRecord[] = ctSnap.docs.map((doc) => {
    const d = doc.data();
    return {
      bookingId: doc.id,
      bookingGroupId: String(d.bookingGroupId ?? ""),
      batch: d.batch as Batch,
      createdBy: String(d.createdBy ?? ""),
      roomIds: Array.isArray(d.roomIds) ? d.roomIds.map(String) : [],
      date: String(d.date ?? ""),
      startAtMs: (d.startAt as Timestamp).toMillis(),
      endAtMs: (d.endAt as Timestamp).toMillis(),
      status: d.status,
      createdAtMs: (d.createdAt as Timestamp).toMillis(),
    };
  });

  const existingClassBookings: ClassBookingRecord[] = classSnap.docs.map((doc) => {
    const d = doc.data();
    return {
      bookingId: doc.id,
      batch: d.batch as Batch,
      createdBy: String(d.createdBy ?? ""),
      courseCode: String(d.courseCode ?? ""),
      courseName: String(d.courseName ?? ""),
      teacherName: String(d.teacherName ?? ""),
      dayOfWeek: d.dayOfWeek as DayOfWeek,
      startTime: String(d.startTime ?? ""),
      endTime: String(d.endTime ?? ""),
      roomId: String(d.roomId ?? ""),
      semesterId: String(d.semesterId ?? ""),
      status: d.status,
      createdAtMs: (d.createdAt as Timestamp).toMillis(),
    };
  });

  const semestersById = new Map<string, SemesterRecord>();
  semestersSnap.forEach((doc) => {
    const d = doc.data();
    semestersById.set(doc.id, {
      semesterId: doc.id,
      semesterName: String(d.semesterName ?? ""),
      startDateMs: (d.startDate as Timestamp).toMillis(),
      endDateMs: (d.endDate as Timestamp).toMillis(),
      isActive: Boolean(d.isActive),
    });
  });

  const availability = computeRoomsAvailability({
    rooms,
    startAtMs,
    endAtMs,
    nowMs,
    existingCTBookings,
    existingClassBookings,
    semestersById,
  });

  return { rooms: availability };
});

/**
 * Seeds the 9 KUET CSE rooms and an active semester if missing.
 */
export const seedInitialData = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }
  const batch = db.batch();
  for (const roomNumber of SUPPORTED_ROOM_NUMBERS) {
    const ref = db.collection("rooms").doc(roomNumber);
    batch.set(
      ref,
      {
        roomId: roomNumber,
        roomNumber,
        isActive: true,
      },
      { merge: true }
    );
  }

  const semRef = db.collection("semesters").doc("2026-odd");
  const semStart = Date.UTC(2026, 7, 1, -6, 0, 0); // 2026-08-01 00:00 Asia/Dhaka
  const semEnd = Date.UTC(2026, 11, 31, 17, 59, 59); // 2026-12-31 23:59:59 Asia/Dhaka
  batch.set(
    semRef,
    {
      semesterId: "2026-odd",
      semesterName: "Odd Semester 2026",
      startDate: Timestamp.fromMillis(semStart),
      endDate: Timestamp.fromMillis(semEnd),
      isActive: true,
    },
    { merge: true }
  );

  await batch.commit();
  return { success: true, seededRooms: SUPPORTED_ROOM_NUMBERS.length };
});
