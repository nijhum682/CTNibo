export const SUPPORTED_BATCHES = ["2k22", "2k23", "2k24", "2k25"] as const;
export type Batch = (typeof SUPPORTED_BATCHES)[number];

export const SUPPORTED_ROLES = ["CR", "ACR"] as const;
export type UserRole = (typeof SUPPORTED_ROLES)[number];

export const SUPPORTED_ROOM_NUMBERS = [
  "B-101",
  "B-102",
  "B-105",
  "B-306",
  "B-505",
  "B-501",
  "B-502",
  "D-401",
  "D-402",
] as const;

export const DAYS_OF_WEEK = [
  "Sunday",
  "Monday",
  "Tuesday",
  "Wednesday",
  "Thursday",
  "Friday",
  "Saturday",
] as const;
export type DayOfWeek = (typeof DAYS_OF_WEEK)[number];

/** Asia/Dhaka is permanently UTC+6 (no DST). */
export const DHAKA_OFFSET_MS = 6 * 60 * 60 * 1000;

export interface RoomRecord {
  roomId: string;
  roomNumber: string;
  isActive: boolean;
}

export interface SemesterRecord {
  semesterId: string;
  semesterName: string;
  startDateMs: number;
  endDateMs: number;
  isActive: boolean;
}

export interface CTBookingRecord {
  bookingId: string;
  bookingGroupId: string;
  batch: Batch;
  createdBy: string;
  roomIds: string[];
  date: string; // YYYY-MM-DD in Asia/Dhaka
  startAtMs: number;
  endAtMs: number;
  status: "active" | "cancelled";
  createdAtMs: number;
  cancelledAtMs?: number | null;
}

export interface ClassBookingRecord {
  bookingId: string;
  batch: Batch;
  createdBy: string;
  courseCode: string;
  courseName: string;
  teacherName: string;
  dayOfWeek: DayOfWeek;
  startTime: string; // "HH:mm" in Asia/Dhaka
  endTime: string;   // "HH:mm" in Asia/Dhaka
  roomId: string;
  semesterId: string;
  status: "active" | "cancelled";
  createdAtMs: number;
  cancelledAtMs?: number | null;
}

export interface ValidationResult {
  ok: boolean;
  code?:
    | "INVALID_ARGUMENT"
    | "FAILED_PRECONDITION"
    | "PERMISSION_DENIED"
    | "NOT_FOUND"
    | "ALREADY_EXISTS";
  message?: string;
}

/**
 * Checks whether two half-open intervals [aStart, aEnd) and [bStart, bEnd) overlap.
 * Adjacent intervals (e.g. [10:00, 11:00) and [11:00, 12:00)) do NOT overlap.
 */
export function intervalsOverlap(
  aStart: number,
  aEnd: number,
  bStart: number,
  bEnd: number
): boolean {
  return aStart < bEnd && bStart < aEnd;
}

/**
 * Parses "HH:mm" (24-hour) into minutes since midnight [0, 1439].
 */
export function parseTimeToMinutes(timeStr: string): number | null {
  const match = /^([01]\d|2[0-3]):([0-5]\d)$/.exec(timeStr.trim());
  if (!match) return null;
  const hours = Number(match[1]);
  const minutes = Number(match[2]);
  return hours * 60 + minutes;
}

/**
 * Converts a UTC epoch ms timestamp into Asia/Dhaka (UTC+6) calendar fields.
 */
export function getDhakaComponents(epochMs: number): {
  year: number;
  month: number;
  day: number;
  dayOfWeek: DayOfWeek;
  dateString: string;
  minutesSinceMidnight: number;
} {
  const dhakaDate = new Date(epochMs + DHAKA_OFFSET_MS);
  const year = dhakaDate.getUTCFullYear();
  const month = dhakaDate.getUTCMonth() + 1;
  const day = dhakaDate.getUTCDate();
  const dowIndex = dhakaDate.getUTCDay();
  const hours = dhakaDate.getUTCHours();
  const minutes = dhakaDate.getUTCMinutes();

  const mm = String(month).padStart(2, "0");
  const dd = String(day).padStart(2, "0");

  return {
    year,
    month,
    day,
    dayOfWeek: DAYS_OF_WEEK[dowIndex],
    dateString: `${year}-${mm}-${dd}`,
    minutesSinceMidnight: hours * 60 + minutes,
  };
}

/**
 * Returns true if a CT booking is still active and has not expired at `nowMs`.
 */
export function isCTBookingBlocking(
  booking: CTBookingRecord,
  nowMs: number
): boolean {
  return booking.status === "active" && booking.endAtMs > nowMs;
}

/**
 * Returns true if a Regular Class booking is active and the queried instant falls
 * within its semester's [startDateMs, endDateMs] range.
 */
export function isClassBookingActiveForDate(
  booking: ClassBookingRecord,
  semester: SemesterRecord | undefined,
  queryStartAtMs: number
): boolean {
  if (booking.status !== "active") return false;
  if (!semester || !semester.isActive) return false;
  return (
    queryStartAtMs >= semester.startDateMs &&
    queryStartAtMs <= semester.endDateMs
  );
}

/**
 * Checks whether a CT booking interval [startAtMs, endAtMs) conflicts with a
 * recurring regular class booking on the same Asia/Dhaka day of week within the semester.
 */
export function doesCTConflictWithClass(
  ctStartAtMs: number,
  ctEndAtMs: number,
  classBooking: ClassBookingRecord,
  semester: SemesterRecord | undefined
): boolean {
  if (!isClassBookingActiveForDate(classBooking, semester, ctStartAtMs)) {
    return false;
  }

  const ctStartDhaka = getDhakaComponents(ctStartAtMs);
  const ctEndDhaka = getDhakaComponents(ctEndAtMs - 1); // inclusive end minute check

  if (ctStartDhaka.dayOfWeek !== classBooking.dayOfWeek) {
    return false;
  }

  const classStartMin = parseTimeToMinutes(classBooking.startTime);
  const classEndMin = parseTimeToMinutes(classBooking.endTime);
  if (classStartMin === null || classEndMin === null) return false;

  const ctStartMin = ctStartDhaka.minutesSinceMidnight;
  const ctEndMin =
    ctEndDhaka.dateString === ctStartDhaka.dateString
      ? ctEndDhaka.minutesSinceMidnight + 1
      : 24 * 60;

  return intervalsOverlap(ctStartMin, ctEndMin, classStartMin, classEndMin);
}

/**
 * Validates and checks all rooms for a multi-room CT booking atomically.
 */
export function validateCTBookingCreation(params: {
  roomIds: string[];
  startAtMs: number;
  endAtMs: number;
  nowMs: number;
  roomsById: Map<string, RoomRecord>;
  existingCTBookings: CTBookingRecord[];
  existingClassBookings: ClassBookingRecord[];
  semestersById: Map<string, SemesterRecord>;
}): ValidationResult {
  const {
    roomIds,
    startAtMs,
    endAtMs,
    nowMs,
    roomsById,
    existingCTBookings,
    existingClassBookings,
    semestersById,
  } = params;

  if (!Array.isArray(roomIds) || roomIds.length === 0) {
    return {
      ok: false,
      code: "INVALID_ARGUMENT",
      message: "Select at least one room for the CT booking.",
    };
  }

  const uniqueRoomIds = Array.from(new Set(roomIds));

  if (startAtMs >= endAtMs) {
    return {
      ok: false,
      code: "INVALID_ARGUMENT",
      message: "Start time must be earlier than end time.",
    };
  }

  if (startAtMs < nowMs) {
    return {
      ok: false,
      code: "INVALID_ARGUMENT",
      message: "Cannot create a CT booking in the past.",
    };
  }

  // Ensure all selected rooms exist and are active
  for (const roomId of uniqueRoomIds) {
    const room = roomsById.get(roomId);
    if (!room) {
      return {
        ok: false,
        code: "NOT_FOUND",
        message: `Room ${roomId} does not exist.`,
      };
    }
    if (!room.isActive) {
      return {
        ok: false,
        code: "FAILED_PRECONDITION",
        message: `Room ${room.roomNumber} is currently inactive.`,
      };
    }
  }

  // Check CT vs CT conflicts (only non-expired active CT bookings block)
  for (const existingCT of existingCTBookings) {
    if (!isCTBookingBlocking(existingCT, nowMs)) continue;
    if (!intervalsOverlap(startAtMs, endAtMs, existingCT.startAtMs, existingCT.endAtMs)) {
      continue;
    }
    const conflictingRoom = uniqueRoomIds.find((id) =>
      existingCT.roomIds.includes(id)
    );
    if (conflictingRoom) {
      const roomLabel = roomsById.get(conflictingRoom)?.roomNumber ?? conflictingRoom;
      return {
        ok: false,
        code: "ALREADY_EXISTS",
        message: `Room ${roomLabel} is already booked for another CT during this time.`,
      };
    }
  }

  // Check CT vs Regular Class conflicts
  for (const existingClass of existingClassBookings) {
    if (!uniqueRoomIds.includes(existingClass.roomId)) continue;
    const semester = semestersById.get(existingClass.semesterId);
    if (doesCTConflictWithClass(startAtMs, endAtMs, existingClass, semester)) {
      const roomLabel =
        roomsById.get(existingClass.roomId)?.roomNumber ?? existingClass.roomId;
      return {
        ok: false,
        code: "ALREADY_EXISTS",
        message: `Room ${roomLabel} has a recurring regular class (${existingClass.courseCode}) during this time.`,
      };
    }
  }

  return { ok: true };
}

/**
 * Validates CT booking cancellation permissions and timing.
 */
export function validateCTBookingCancellation(params: {
  booking: CTBookingRecord | undefined;
  userBatch: Batch;
  userRole: UserRole;
  nowMs: number;
}): ValidationResult {
  const { booking, userBatch, userRole, nowMs } = params;
  if (!booking) {
    return {
      ok: false,
      code: "NOT_FOUND",
      message: "CT booking not found.",
    };
  }
  if (!SUPPORTED_ROLES.includes(userRole)) {
    return {
      ok: false,
      code: "PERMISSION_DENIED",
      message: "Only CR or ACR can cancel bookings.",
    };
  }
  if (booking.batch !== userBatch) {
    return {
      ok: false,
      code: "PERMISSION_DENIED",
      message: "Only the CR or ACR of the owning batch can cancel this booking.",
    };
  }
  if (booking.status === "cancelled") {
    return {
      ok: false,
      code: "FAILED_PRECONDITION",
      message: "This booking is already cancelled.",
    };
  }
  if (nowMs >= booking.startAtMs) {
    return {
      ok: false,
      code: "FAILED_PRECONDITION",
      message: "Cancellation is only allowed before the booking starts.",
    };
  }
  return { ok: true };
}

/**
 * Validates Regular Class booking creation against semester boundaries,
 * other regular classes, and active non-expired CT bookings.
 */
export function validateClassBookingCreation(params: {
  roomId: string;
  dayOfWeek: DayOfWeek;
  startTime: string;
  endTime: string;
  semester: SemesterRecord | undefined;
  nowMs: number;
  roomsById: Map<string, RoomRecord>;
  existingClassBookings: ClassBookingRecord[];
  existingCTBookings: CTBookingRecord[];
}): ValidationResult {
  const {
    roomId,
    dayOfWeek,
    startTime,
    endTime,
    semester,
    nowMs,
    roomsById,
    existingClassBookings,
    existingCTBookings,
  } = params;

  const room = roomsById.get(roomId);
  if (!room) {
    return {
      ok: false,
      code: "NOT_FOUND",
      message: `Room ${roomId} does not exist.`,
    };
  }
  if (!room.isActive) {
    return {
      ok: false,
      code: "FAILED_PRECONDITION",
      message: `Room ${room.roomNumber} is currently inactive.`,
    };
  }

  if (!semester || !semester.isActive) {
    return {
      ok: false,
      code: "FAILED_PRECONDITION",
      message: "Selected semester is not active.",
    };
  }

  if (nowMs > semester.endDateMs) {
    return {
      ok: false,
      code: "FAILED_PRECONDITION",
      message: "Cannot create a regular class booking after the semester has ended.",
    };
  }

  const startMin = parseTimeToMinutes(startTime);
  const endMin = parseTimeToMinutes(endTime);
  if (startMin === null || endMin === null || startMin >= endMin) {
    return {
      ok: false,
      code: "INVALID_ARGUMENT",
      message: "Start time must be earlier than end time.",
    };
  }

  // Check Regular Class vs Regular Class conflicts
  for (const existing of existingClassBookings) {
    if (existing.status !== "active") continue;
    if (existing.semesterId !== semester.semesterId) continue;
    if (existing.roomId !== roomId) continue;
    if (existing.dayOfWeek !== dayOfWeek) continue;

    const exStartMin = parseTimeToMinutes(existing.startTime);
    const exEndMin = parseTimeToMinutes(existing.endTime);
    if (exStartMin === null || exEndMin === null) continue;

    if (intervalsOverlap(startMin, endMin, exStartMin, exEndMin)) {
      return {
        ok: false,
        code: "ALREADY_EXISTS",
        message: `Room ${room.roomNumber} is already reserved for ${existing.courseCode} (${existing.batch}) at this time.`,
      };
    }
  }

  // Check Regular Class vs active CT bookings within the semester
  const candidateClass: ClassBookingRecord = {
    bookingId: "candidate",
    batch: "2k23",
    createdBy: "candidate",
    courseCode: "CANDIDATE",
    courseName: "Candidate",
    teacherName: "Candidate",
    dayOfWeek,
    startTime,
    endTime,
    roomId,
    semesterId: semester.semesterId,
    status: "active",
    createdAtMs: nowMs,
  };

  for (const ct of existingCTBookings) {
    if (!isCTBookingBlocking(ct, nowMs)) continue;
    if (!ct.roomIds.includes(roomId)) continue;
    if (doesCTConflictWithClass(ct.startAtMs, ct.endAtMs, candidateClass, semester)) {
      return {
        ok: false,
        code: "ALREADY_EXISTS",
        message: `Room ${room.roomNumber} has a scheduled CT booking on ${ct.date} conflicting with this class slot.`,
      };
    }
  }

  return { ok: true };
}

/**
 * Validates Regular Class booking cancellation.
 */
export function validateClassBookingCancellation(params: {
  booking: ClassBookingRecord | undefined;
  userBatch: Batch;
  userRole: UserRole;
}): ValidationResult {
  const { booking, userBatch, userRole } = params;
  if (!booking) {
    return {
      ok: false,
      code: "NOT_FOUND",
      message: "Regular class booking not found.",
    };
  }
  if (!SUPPORTED_ROLES.includes(userRole)) {
    return {
      ok: false,
      code: "PERMISSION_DENIED",
      message: "Only CR or ACR can cancel bookings.",
    };
  }
  if (booking.batch !== userBatch) {
    return {
      ok: false,
      code: "PERMISSION_DENIED",
      message: "Only the CR or ACR of the owning batch can cancel this reservation.",
    };
  }
  if (booking.status === "cancelled") {
    return {
      ok: false,
      code: "FAILED_PRECONDITION",
      message: "This reservation is already cancelled.",
    };
  }
  return { ok: true };
}

export interface BookedRoomDetail {
  type: "CT" | "Class";
  batch: string;
  title: string;
  timeRange: string;
}

export function formatDhakaTime12h(epochMs: number): string {
  const dhakaDate = new Date(epochMs + DHAKA_OFFSET_MS);
  const hours24 = dhakaDate.getUTCHours();
  const minutes = String(dhakaDate.getUTCMinutes()).padStart(2, "0");
  const period = hours24 >= 12 ? "PM" : "AM";
  const hours12 = hours24 % 12 === 0 ? 12 : hours24 % 12;
  return `${hours12}:${minutes} ${period}`;
}

/**
 * Computes availability for all rooms for a given [startAtMs, endAtMs) window.
 */
export function computeRoomsAvailability(params: {
  rooms: RoomRecord[];
  startAtMs: number;
  endAtMs: number;
  nowMs: number;
  existingCTBookings: CTBookingRecord[];
  existingClassBookings: ClassBookingRecord[];
  semestersById: Map<string, SemesterRecord>;
}): Array<{
  roomId: string;
  roomNumber: string;
  isActive: boolean;
  isAvailable: boolean;
  conflictReason: string | null;
  bookingDetails: BookedRoomDetail | null;
}> {
  const {
    rooms,
    startAtMs,
    endAtMs,
    nowMs,
    existingCTBookings,
    existingClassBookings,
    semestersById,
  } = params;

  return rooms.map((room) => {
    if (!room.isActive) {
      return {
        roomId: room.roomId,
        roomNumber: room.roomNumber,
        isActive: false,
        isAvailable: false,
        conflictReason: "Room is inactive",
        bookingDetails: null,
      };
    }

    for (const ct of existingCTBookings) {
      if (!isCTBookingBlocking(ct, nowMs)) continue;
      if (!ct.roomIds.includes(room.roomId)) continue;
      if (intervalsOverlap(startAtMs, endAtMs, ct.startAtMs, ct.endAtMs)) {
        const timeRange = `${formatDhakaTime12h(ct.startAtMs)} – ${formatDhakaTime12h(ct.endAtMs)}`;
        return {
          roomId: room.roomId,
          roomNumber: room.roomNumber,
          isActive: true,
          isAvailable: false,
          conflictReason: `CT (${ct.batch})`,
          bookingDetails: {
            type: "CT",
            batch: ct.batch,
            title: `CT Booking (${ct.batch})`,
            timeRange,
          },
        };
      }
    }

    for (const cls of existingClassBookings) {
      if (cls.roomId !== room.roomId) continue;
      const semester = semestersById.get(cls.semesterId);
      if (doesCTConflictWithClass(startAtMs, endAtMs, cls, semester)) {
        return {
          roomId: room.roomId,
          roomNumber: room.roomNumber,
          isActive: true,
          isAvailable: false,
          conflictReason: `${cls.courseCode} (${cls.batch})`,
          bookingDetails: {
            type: "Class",
            batch: cls.batch,
            title: `${cls.courseCode} • ${cls.courseName}`,
            timeRange: `${cls.startTime} – ${cls.endTime} (${cls.dayOfWeek})`,
          },
        };
      }
    }

    return {
      roomId: room.roomId,
      roomNumber: room.roomNumber,
      isActive: true,
      isAvailable: true,
      conflictReason: null,
      bookingDetails: null,
    };
  });
}
