import Foundation
import FirebaseAuth
import FirebaseFirestore

enum BookingServiceError: LocalizedError {
    case unauthenticated
    case invalidInput(String)
    case permissionDenied(String)
    case notFound(String)
    case conflict(String)

    var errorDescription: String? {
        switch self {
        case .unauthenticated:
            return "Authentication required. Please sign in again."
        case .invalidInput(let message):
            return message
        case .permissionDenied(let message):
            return message
        case .notFound(let message):
            return message
        case .conflict(let message):
            return message
        }
    }
}

final class BookingService {
    static let shared = BookingService()
    private let firebase = FirebaseService.shared

    private init() {}

    func fetchRooms() async throws -> [Room] {
        let snapshot = try await firebase.db.collection("rooms").getDocuments()
        let fetched = snapshot.documents.compactMap { try? $0.data(as: Room.self) }
        if fetched.isEmpty {
            try? await seedDefaultRoomsIfNeeded()
            return Room.defaultRooms
        }
        return sortRooms(fetched)
    }

    func fetchActiveSemesters() async throws -> [Semester] {
        let snapshot = try await firebase.db
            .collection("semesters")
            .whereField("isActive", isEqualTo: true)
            .getDocuments()
        var fetched = snapshot.documents.compactMap { try? $0.data(as: Semester.self) }
        let selectable = await ensureStandardSemestersExist(existing: fetched)
        let existingIds = Set(fetched.map(\.semesterId))
        for sem in selectable where !existingIds.contains(sem.semesterId) {
            fetched.append(sem)
        }
        return fetched
    }

    func fetchSelectableSemesters() async throws -> [Semester] {
        let allActive = try await fetchActiveSemesters()
        let order = Self.standardSemesterIds
        let byId = Dictionary(uniqueKeysWithValues: allActive.map { ($0.semesterId, $0) })
        return order.compactMap { byId[$0] }
    }

    func checkRoomAvailability(startAt: Date, endAt: Date) async throws -> [RoomAvailabilityItem] {
        guard firebase.auth.currentUser != nil else {
            throw BookingServiceError.unauthenticated
        }
        guard startAt < endAt else {
            throw BookingServiceError.invalidInput("Start time must be earlier than end time.")
        }

        async let roomsTask = fetchRooms()
        async let ctTask = fetchActiveCTBookings()
        async let classTask = fetchActiveClassBookings()
        async let semestersTask = fetchActiveSemesters()

        let rooms = try await roomsTask
        let activeCTs = try await ctTask
        let activeClasses = try await classTask
        let semesters = try await semestersTask
        let semestersById = Dictionary(uniqueKeysWithValues: semesters.map { ($0.semesterId, $0) })

        let now = Date()

        return rooms.map { room in
            if !room.isActive {
                return RoomAvailabilityItem(
                    room: room,
                    isAvailable: false,
                    conflictReason: "Room is inactive",
                    bookedDetail: nil
                )
            }

            for ct in activeCTs {
                guard ct.status == "active", ct.endAt > now else { continue }
                guard ct.roomIds.contains(room.roomId) else { continue }
                if intervalsOverlap(startAt, endAt, ct.startAt, ct.endAt) {
                    let timeRange = "\(FirebaseService.formatDisplayTime(ct.startAt)) – \(FirebaseService.formatDisplayTime(ct.endAt))"
                    return RoomAvailabilityItem(
                        room: room,
                        isAvailable: false,
                        conflictReason: "CT (\(ct.batch.rawValue))",
                        bookedDetail: BookedRoomDetail(
                            type: "CT",
                            batch: ct.batch.rawValue,
                            title: "CT Booking (\(ct.batch.rawValue))",
                            timeRange: timeRange
                        )
                    )
                }
            }

            for cls in activeClasses {
                guard cls.roomId == room.roomId else { continue }
                let semester = semestersById[cls.semesterId]
                if doesCTConflictWithClass(
                    ctStartAt: startAt,
                    ctEndAt: endAt,
                    classBooking: cls,
                    semester: semester
                ) {
                    return RoomAvailabilityItem(
                        room: room,
                        isAvailable: false,
                        conflictReason: "\(cls.courseCode) (\(cls.batch.rawValue))",
                        bookedDetail: BookedRoomDetail(
                            type: "Class",
                            batch: cls.batch.rawValue,
                            title: "\(cls.courseCode) • \(cls.courseName)",
                            timeRange: "\(cls.startTime) – \(cls.endTime) (\(cls.dayOfWeek.rawValue))"
                        )
                    )
                }
            }

            return RoomAvailabilityItem(
                room: room,
                isAvailable: true,
                conflictReason: nil,
                bookedDetail: nil
            )
        }
    }

    func createCTBooking(roomIds: [String], startAt: Date, endAt: Date) async throws -> String {
        let user = try await fetchAuthenticatedUserProfile()

        var seen = Set<String>()
        let uniqueRoomIds = roomIds.filter { seen.insert($0).inserted }

        guard !uniqueRoomIds.isEmpty else {
            throw BookingServiceError.invalidInput("Select at least one room for the CT booking.")
        }
        guard startAt < endAt else {
            throw BookingServiceError.invalidInput("Start time must be earlier than end time.")
        }

        let now = Date()
        guard startAt >= now else {
            throw BookingServiceError.invalidInput("Cannot create a CT booking in the past.")
        }

        async let roomsTask = fetchRooms()
        async let ctTask = fetchActiveCTBookings()
        async let classTask = fetchActiveClassBookings()
        async let semestersTask = fetchActiveSemesters()

        let rooms = try await roomsTask
        let roomsById = Dictionary(uniqueKeysWithValues: rooms.map { ($0.roomId, $0) })
        let existingCTs = try await ctTask
        let existingClasses = try await classTask
        let semesters = try await semestersTask
        let semestersById = Dictionary(uniqueKeysWithValues: semesters.map { ($0.semesterId, $0) })

        for roomId in uniqueRoomIds {
            guard let room = roomsById[roomId] else {
                throw BookingServiceError.notFound("Room \(roomId) does not exist.")
            }
            guard room.isActive else {
                throw BookingServiceError.invalidInput("Room \(room.roomNumber) is currently inactive.")
            }
        }

        for existingCT in existingCTs {
            guard existingCT.status == "active", existingCT.endAt > now else { continue }
            guard intervalsOverlap(startAt, endAt, existingCT.startAt, existingCT.endAt) else { continue }
            if let conflictingRoom = uniqueRoomIds.first(where: { existingCT.roomIds.contains($0) }) {
                let label = roomsById[conflictingRoom]?.roomNumber ?? conflictingRoom
                throw BookingServiceError.conflict("Room \(label) is already booked for another CT during this time.")
            }
        }

        for existingClass in existingClasses {
            guard uniqueRoomIds.contains(existingClass.roomId) else { continue }
            let semester = semestersById[existingClass.semesterId]
            if doesCTConflictWithClass(
                ctStartAt: startAt,
                ctEndAt: endAt,
                classBooking: existingClass,
                semester: semester
            ) {
                let label = roomsById[existingClass.roomId]?.roomNumber ?? existingClass.roomId
                throw BookingServiceError.conflict("Room \(label) has a recurring regular class (\(existingClass.courseCode)) during this time.")
            }
        }

        let bookingRef = firebase.db.collection("ctBookings").document()
        let bookingId = bookingRef.documentID
        let bookingGroupId = UUID().uuidString
        let dhakaDate = FirebaseService.formatDateYYYYMMdd(startAt)

        try await bookingRef.setData([
            "bookingId": bookingId,
            "bookingGroupId": bookingGroupId,
            "batch": user.batch.rawValue,
            "createdBy": user.uid,
            "createdByName": user.fullName,
            "createdByRole": user.role.rawValue,
            "roomIds": uniqueRoomIds,
            "date": dhakaDate,
            "startAt": Timestamp(date: startAt),
            "endAt": Timestamp(date: endAt),
            "status": "active",
            "createdAt": Timestamp(date: now),
            "cancelledAt": NSNull()
        ])

        return bookingId
    }

    func cancelCTBooking(bookingId: String) async throws {
        let user = try await fetchAuthenticatedUserProfile()
        let trimmedId = bookingId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedId.isEmpty else {
            throw BookingServiceError.invalidInput("Booking ID is required.")
        }

        let bookingRef = firebase.db.collection("ctBookings").document(trimmedId)
        let snapshot = try await bookingRef.getDocument()
        guard snapshot.exists, let booking = try? snapshot.data(as: CTBooking.self) else {
            throw BookingServiceError.notFound("CT booking not found.")
        }

        guard booking.batch == user.batch else {
            throw BookingServiceError.permissionDenied("Only the CR or ACR of the owning batch can cancel this booking.")
        }
        guard booking.status == "active" else {
            throw BookingServiceError.invalidInput("This booking is already cancelled.")
        }
        let now = Date()
        guard now < booking.startAt else {
            throw BookingServiceError.invalidInput("Cancellation is only allowed before the booking starts.")
        }

        try await bookingRef.updateData([
            "status": "cancelled",
            "cancelledAt": Timestamp(date: now),
            "cancelledBy": user.uid
        ])
    }

    func createClassBooking(
        courseCode: String,
        courseName: String,
        teacherName: String,
        dayOfWeek: DayOfWeek,
        startTime: String,
        endTime: String,
        roomId: String,
        semesterId: String
    ) async throws -> String {
        let user = try await fetchAuthenticatedUserProfile()

        let trimmedCode = courseCode.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedName = courseName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTeacher = teacherName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedStart = startTime.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEnd = endTime.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedRoomId = roomId.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedSemesterId = semesterId.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedCode.isEmpty,
              !trimmedName.isEmpty,
              !trimmedTeacher.isEmpty,
              !trimmedStart.isEmpty,
              !trimmedEnd.isEmpty,
              !trimmedRoomId.isEmpty,
              !trimmedSemesterId.isEmpty else {
            throw BookingServiceError.invalidInput("All regular class fields are required.")
        }

        guard let startMin = FirebaseService.parseTimeToMinutes(trimmedStart),
              let endMin = FirebaseService.parseTimeToMinutes(trimmedEnd),
              startMin < endMin else {
            throw BookingServiceError.invalidInput("Start time must be earlier than end time.")
        }

        async let roomsTask = fetchRooms()
        async let semesterSnapTask = firebase.db.collection("semesters").document(trimmedSemesterId).getDocument()
        async let classTask = fetchActiveClassBookings()
        async let ctTask = fetchActiveCTBookings()

        let rooms = try await roomsTask
        let roomsById = Dictionary(uniqueKeysWithValues: rooms.map { ($0.roomId, $0) })

        guard let room = roomsById[trimmedRoomId] else {
            throw BookingServiceError.notFound("Room \(trimmedRoomId) does not exist.")
        }
        guard room.isActive else {
            throw BookingServiceError.invalidInput("Room \(room.roomNumber) is currently inactive.")
        }

        let semesterSnap = try await semesterSnapTask
        guard let semester = try? semesterSnap.data(as: Semester.self),
              semester.isActive else {
            throw BookingServiceError.invalidInput("Selected semester is not active.")
        }

        let now = Date()
        guard now <= semester.endDate else {
            throw BookingServiceError.invalidInput("Cannot create a regular class booking after the semester has ended.")
        }

        let existingClasses = try await classTask
        for existing in existingClasses {
            guard existing.status == "active",
                  existing.semesterId == semester.semesterId,
                  existing.roomId == trimmedRoomId,
                  existing.dayOfWeek == dayOfWeek else {
                continue
            }
            guard let exStart = FirebaseService.parseTimeToMinutes(existing.startTime),
                  let exEnd = FirebaseService.parseTimeToMinutes(existing.endTime) else {
                continue
            }
            if startMin < exEnd && exStart < endMin {
                throw BookingServiceError.conflict("Room \(room.roomNumber) is already reserved for \(existing.courseCode) (\(existing.batch.rawValue)) at this time.")
            }
        }

        let candidateClass = ClassBooking(
            documentId: nil,
            bookingId: "candidate",
            batch: user.batch,
            createdBy: user.uid,
            createdByName: user.fullName,
            createdByRole: user.role,
            courseCode: trimmedCode,
            courseName: trimmedName,
            teacherName: trimmedTeacher,
            dayOfWeek: dayOfWeek,
            startTime: trimmedStart,
            endTime: trimmedEnd,
            roomId: trimmedRoomId,
            semesterId: semester.semesterId,
            status: "active",
            createdAt: now,
            cancelledAt: nil
        )

        let existingCTs = try await ctTask
        for ct in existingCTs {
            guard ct.status == "active", ct.endAt > now else { continue }
            guard ct.roomIds.contains(trimmedRoomId) else { continue }
            if doesCTConflictWithClass(
                ctStartAt: ct.startAt,
                ctEndAt: ct.endAt,
                classBooking: candidateClass,
                semester: semester
            ) {
                throw BookingServiceError.conflict("Room \(room.roomNumber) has a scheduled CT booking on \(ct.date) conflicting with this class slot.")
            }
        }

        let bookingRef = firebase.db.collection("classBookings").document()
        let bookingId = bookingRef.documentID

        try await bookingRef.setData([
            "bookingId": bookingId,
            "batch": user.batch.rawValue,
            "createdBy": user.uid,
            "createdByName": user.fullName,
            "createdByRole": user.role.rawValue,
            "courseCode": trimmedCode,
            "courseName": trimmedName,
            "teacherName": trimmedTeacher,
            "dayOfWeek": dayOfWeek.rawValue,
            "startTime": trimmedStart,
            "endTime": trimmedEnd,
            "roomId": trimmedRoomId,
            "semesterId": trimmedSemesterId,
            "status": "active",
            "createdAt": Timestamp(date: now),
            "cancelledAt": NSNull()
        ])

        return bookingId
    }

    func cancelClassBooking(bookingId: String) async throws {
        let user = try await fetchAuthenticatedUserProfile()
        let trimmedId = bookingId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedId.isEmpty else {
            throw BookingServiceError.invalidInput("Booking ID is required.")
        }

        let bookingRef = firebase.db.collection("classBookings").document(trimmedId)
        let snapshot = try await bookingRef.getDocument()
        guard snapshot.exists, let booking = try? snapshot.data(as: ClassBooking.self) else {
            throw BookingServiceError.notFound("Regular class booking not found.")
        }

        guard booking.batch == user.batch else {
            throw BookingServiceError.permissionDenied("Only the CR or ACR of the owning batch can cancel this reservation.")
        }
        guard booking.status == "active" else {
            throw BookingServiceError.invalidInput("This reservation is already cancelled.")
        }

        try await bookingRef.updateData([
            "status": "cancelled",
            "cancelledAt": Timestamp(date: Date()),
            "cancelledBy": user.uid
        ])
    }

    func fetchBatchCTBookings(batch: Batch) async throws -> [CTBooking] {
        let snapshot = try await firebase.db
            .collection("ctBookings")
            .whereField("batch", isEqualTo: batch.rawValue)
            .getDocuments()
        return snapshot.documents
            .compactMap { try? $0.data(as: CTBooking.self) }
            .sorted { $0.startAt > $1.startAt }
    }

    func fetchBatchClassBookings(batch: Batch) async throws -> [ClassBooking] {
        let snapshot = try await firebase.db
            .collection("classBookings")
            .whereField("batch", isEqualTo: batch.rawValue)
            .getDocuments()
        return snapshot.documents
            .compactMap { try? $0.data(as: ClassBooking.self) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    // MARK: - Private Helpers

    private func fetchAuthenticatedUserProfile() async throws -> AppUser {
        guard let uid = firebase.auth.currentUser?.uid else {
            throw BookingServiceError.unauthenticated
        }
        return try await AuthenticationService.shared.fetchUserProfile(uid: uid)
    }

    private func fetchActiveCTBookings() async throws -> [CTBooking] {
        let snapshot = try await firebase.db
            .collection("ctBookings")
            .whereField("status", isEqualTo: "active")
            .getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: CTBooking.self) }
    }

    private func fetchActiveClassBookings() async throws -> [ClassBooking] {
        let snapshot = try await firebase.db
            .collection("classBookings")
            .whereField("status", isEqualTo: "active")
            .getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: ClassBooking.self) }
    }

    private func sortRooms(_ rooms: [Room]) -> [Room] {
        rooms.sorted { a, b in
            let iA = Room.allSupportedRoomNumbers.firstIndex(of: a.roomNumber) ?? Int.max
            let iB = Room.allSupportedRoomNumbers.firstIndex(of: b.roomNumber) ?? Int.max
            return iA < iB
        }
    }

    private func intervalsOverlap(_ aStart: Date, _ aEnd: Date, _ bStart: Date, _ bEnd: Date) -> Bool {
        aStart < bEnd && bStart < aEnd
    }

    private func doesCTConflictWithClass(
        ctStartAt: Date,
        ctEndAt: Date,
        classBooking: ClassBooking,
        semester: Semester?
    ) -> Bool {
        guard classBooking.status == "active",
              let semester,
              semester.isActive,
              ctStartAt >= semester.startDate,
              ctStartAt <= semester.endDate else {
            return false
        }

        let ctStartDay = FirebaseService.dhakaDayOfWeek(ctStartAt)
        guard ctStartDay == classBooking.dayOfWeek else {
            return false
        }

        guard let classStartMin = FirebaseService.parseTimeToMinutes(classBooking.startTime),
              let classEndMin = FirebaseService.parseTimeToMinutes(classBooking.endTime) else {
            return false
        }

        let ctEndInclusive = ctEndAt.addingTimeInterval(-0.001)
        let ctStartDateStr = FirebaseService.formatDateYYYYMMdd(ctStartAt)
        let ctEndDateStr = FirebaseService.formatDateYYYYMMdd(ctEndInclusive)

        let ctStartMin = FirebaseService.dhakaMinutesSinceMidnight(ctStartAt)
        let ctEndMin = (ctEndDateStr == ctStartDateStr)
            ? (FirebaseService.dhakaMinutesSinceMidnight(ctEndInclusive) + 1)
            : (24 * 60)

        return ctStartMin < classEndMin && classStartMin < ctEndMin
    }

    private func seedDefaultRoomsIfNeeded() async throws {
        guard firebase.auth.currentUser != nil else { return }
        let batch = firebase.db.batch()
        for room in Room.defaultRooms {
            let ref = firebase.db.collection("rooms").document(room.roomId)
            batch.setData([
                "roomId": room.roomId,
                "roomNumber": room.roomNumber,
                "isActive": room.isActive
            ], forDocument: ref)
        }
        try await batch.commit()
    }

    static let standardSemesterIds = ["1-1", "1-2", "2-1", "2-2", "3-1", "3-2", "4-1", "4-2"]

    private func ensureStandardSemestersExist(existing: [Semester]) async -> [Semester] {
        let cal = FirebaseService.dhakaCalendar()
        var startComps = DateComponents()
        startComps.timeZone = FirebaseService.dhakaTimeZone
        startComps.year = 2026
        startComps.month = 1
        startComps.day = 1
        startComps.hour = 0
        startComps.minute = 0
        startComps.second = 0

        var endComps = DateComponents()
        endComps.timeZone = FirebaseService.dhakaTimeZone
        endComps.year = 2027
        endComps.month = 12
        endComps.day = 31
        endComps.hour = 23
        endComps.minute = 59
        endComps.second = 59

        let startDate = cal.date(from: startComps) ?? Date()
        let endDate = cal.date(from: endComps) ?? Date().addingTimeInterval(60 * 60 * 24 * 365)
        let existingIds = Set(existing.map(\.semesterId))

        var result: [Semester] = []
        for semId in Self.standardSemesterIds {
            if let match = existing.first(where: { $0.semesterId == semId }) {
                result.append(match)
                continue
            }

            let semester = Semester(
                documentId: semId,
                semesterId: semId,
                semesterName: semId,
                startDate: startDate,
                endDate: endDate,
                isActive: true
            )

            if !existingIds.contains(semId), firebase.auth.currentUser != nil {
                let ref = firebase.db.collection("semesters").document(semId)
                let snap = try? await ref.getDocument()
                if snap?.exists != true {
                    try? await ref.setData([
                        "semesterId": semester.semesterId,
                        "semesterName": semester.semesterName,
                        "startDate": Timestamp(date: semester.startDate),
                        "endDate": Timestamp(date: semester.endDate),
                        "isActive": semester.isActive
                    ])
                }
            }

            result.append(semester)
        }

        return result
    }
}
