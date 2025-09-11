;; Academic Performance Tracking Smart Contract
;; This contract manages student academic performance, achievements, and certifications
;; It provides secure and transparent tracking of grades, GPA calculation, and academic milestones

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_STUDENT (err u101))
(define-constant ERR_INVALID_GRADE (err u102))
(define-constant ERR_COURSE_NOT_FOUND (err u103))
(define-constant ERR_ACHIEVEMENT_EXISTS (err u104))
(define-constant ERR_INVALID_GPA (err u105))

;; Data Variables
(define-data-var next-student-id uint u1)
(define-data-var next-course-id uint u1)
(define-data-var next-achievement-id uint u1)

;; Data Maps
;; Student information
(define-map students
    { student-id: uint }
    {
        wallet: principal,
        name: (string-ascii 50),
        enrollment-date: uint,
        status: (string-ascii 20),
        total-credits: uint
    }
)

;; Course information
(define-map courses
    { course-id: uint }
    {
        name: (string-ascii 100),
        credits: uint,
        instructor: principal,
        semester: (string-ascii 20),
        active: bool
    }
)

;; Student grades for specific courses
(define-map student-grades
    { student-id: uint, course-id: uint }
    {
        grade: uint, ;; Grade out of 100
        letter-grade: (string-ascii 2),
        grade-points: uint, ;; Grade points for GPA calculation
        completion-date: uint,
        certified: bool
    }
)

;; Academic achievements
(define-map achievements
    { achievement-id: uint }
    {
        student-id: uint,
        type: (string-ascii 50),
        title: (string-ascii 100),
        description: (string-ascii 200),
        date-earned: uint,
        points: uint
    }
)

;; Student GPA tracking
(define-map student-gpa
    { student-id: uint }
    {
        cumulative-gpa: uint, ;; GPA * 100 for precision
        semester-gpa: uint,
        total-grade-points: uint,
        total-credits: uint,
        last-updated: uint
    }
)

;; Student enrollment in courses
(define-map enrollments
    { student-id: uint, course-id: uint }
    {
        enrollment-date: uint,
        status: (string-ascii 20),
        attendance: uint
    }
)

;; Read-only functions

;; Get student information
(define-read-only (get-student-info (student-id uint))
    (map-get? students { student-id: student-id })
)

;; Get course information
(define-read-only (get-course-info (course-id uint))
    (map-get? courses { course-id: course-id })
)

;; Get student grade for a specific course
(define-read-only (get-student-grade (student-id uint) (course-id uint))
    (map-get? student-grades { student-id: student-id, course-id: course-id })
)

;; Get student GPA
(define-read-only (get-student-gpa (student-id uint))
    (map-get? student-gpa { student-id: student-id })
)

;; Get achievement details
(define-read-only (get-achievement (achievement-id uint))
    (map-get? achievements { achievement-id: achievement-id })
)

;; Check if student is enrolled in course
(define-read-only (is-enrolled (student-id uint) (course-id uint))
    (is-some (map-get? enrollments { student-id: student-id, course-id: course-id }))
)

;; Convert numerical grade to letter grade
(define-read-only (get-letter-grade (numerical-grade uint))
    (if (>= numerical-grade u97)
        "A+"
        (if (>= numerical-grade u93)
            "A"
            (if (>= numerical-grade u90)
                "A-"
                (if (>= numerical-grade u87)
                    "B+"
                    (if (>= numerical-grade u83)
                        "B"
                        (if (>= numerical-grade u80)
                            "B-"
                            (if (>= numerical-grade u77)
                                "C+"
                                (if (>= numerical-grade u73)
                                    "C"
                                    (if (>= numerical-grade u70)
                                        "C-"
                                        (if (>= numerical-grade u67)
                                            "D+"
                                            (if (>= numerical-grade u65)
                                                "D"
                                                "F"
                                            )
                                        )
                                    )
                                )
                            )
                        )
                    )
                )
            )
        )
    )
)

;; Calculate grade points from numerical grade
(define-read-only (calculate-grade-points (numerical-grade uint))
    (if (>= numerical-grade u97)
        u400 ;; 4.0 * 100
        (if (>= numerical-grade u93)
            u400 ;; 4.0 * 100
            (if (>= numerical-grade u90)
                u367 ;; 3.67 * 100
                (if (>= numerical-grade u87)
                    u333 ;; 3.33 * 100
                    (if (>= numerical-grade u83)
                        u300 ;; 3.0 * 100
                        (if (>= numerical-grade u80)
                            u267 ;; 2.67 * 100
                            (if (>= numerical-grade u77)
                                u233 ;; 2.33 * 100
                                (if (>= numerical-grade u73)
                                    u200 ;; 2.0 * 100
                                    (if (>= numerical-grade u70)
                                        u167 ;; 1.67 * 100
                                        (if (>= numerical-grade u67)
                                            u133 ;; 1.33 * 100
                                            (if (>= numerical-grade u65)
                                                u100 ;; 1.0 * 100
                                                u0   ;; 0.0 * 100
                                            )
                                        )
                                    )
                                )
                            )
                        )
                    )
                )
            )
        )
    )
)

;; Public functions

;; Register a new student
(define-public (register-student (wallet principal) (name (string-ascii 50)))
    (let
        (
            (student-id (var-get next-student-id))
        )
        (begin
            (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
            (map-set students
                { student-id: student-id }
                {
                    wallet: wallet,
                    name: name,
                    enrollment-date: block-height,
                    status: "active",
                    total-credits: u0
                }
            )
            (var-set next-student-id (+ student-id u1))
            (ok student-id)
        )
    )
)

;; Create a new course
(define-public (create-course (name (string-ascii 100)) (credits uint) (instructor principal) (semester (string-ascii 20)))
    (let
        (
            (course-id (var-get next-course-id))
        )
        (begin
            (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
            (map-set courses
                { course-id: course-id }
                {
                    name: name,
                    credits: credits,
                    instructor: instructor,
                    semester: semester,
                    active: true
                }
            )
            (var-set next-course-id (+ course-id u1))
            (ok course-id)
        )
    )
)

;; Enroll student in course
(define-public (enroll-student (student-id uint) (course-id uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-some (get-student-info student-id)) ERR_INVALID_STUDENT)
        (asserts! (is-some (get-course-info course-id)) ERR_COURSE_NOT_FOUND)
        (map-set enrollments
            { student-id: student-id, course-id: course-id }
            {
                enrollment-date: block-height,
                status: "enrolled",
                attendance: u0
            }
        )
        (ok true)
    )
)

;; Record a grade for a student in a course
(define-public (record-grade (student-id uint) (course-id uint) (grade uint))
    (let
        (
            (letter-grade (get-letter-grade grade))
            (grade-points (calculate-grade-points grade))
            (course-info (unwrap! (get-course-info course-id) ERR_COURSE_NOT_FOUND))
        )
        (begin
            (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
            (asserts! (is-some (get-student-info student-id)) ERR_INVALID_STUDENT)
            (asserts! (<= grade u100) ERR_INVALID_GRADE)
            (asserts! (is-enrolled student-id course-id) ERR_COURSE_NOT_FOUND)
            
            ;; Record the grade
            (map-set student-grades
                { student-id: student-id, course-id: course-id }
                {
                    grade: grade,
                    letter-grade: letter-grade,
                    grade-points: grade-points,
                    completion-date: block-height,
                    certified: true
                }
            )
            
            ;; Update student's GPA
            (unwrap! (update-student-gpa student-id course-id (get credits course-info) grade-points) ERR_INVALID_GPA)
            (ok true)
        )
    )
)

;; Update student GPA after recording a grade
(define-private (update-student-gpa (student-id uint) (course-id uint) (course-credits uint) (new-grade-points uint))
    (let
        (
            (current-gpa-info (default-to 
                { cumulative-gpa: u0, semester-gpa: u0, total-grade-points: u0, total-credits: u0, last-updated: u0 }
                (get-student-gpa student-id)
            ))
            (new-total-grade-points (+ (get total-grade-points current-gpa-info) (* new-grade-points course-credits)))
            (new-total-credits (+ (get total-credits current-gpa-info) course-credits))
            (new-cumulative-gpa (if (> new-total-credits u0)
                (/ new-total-grade-points new-total-credits)
                u0
            ))
        )
        (begin
            (map-set student-gpa
                { student-id: student-id }
                {
                    cumulative-gpa: new-cumulative-gpa,
                    semester-gpa: new-cumulative-gpa, ;; Simplified for this example
                    total-grade-points: new-total-grade-points,
                    total-credits: new-total-credits,
                    last-updated: block-height
                }
            )
            (ok true)
        )
    )
)

;; Award an achievement to a student
(define-public (award-achievement (student-id uint) (achievement-type (string-ascii 50)) (title (string-ascii 100)) (description (string-ascii 200)) (points uint))
    (let
        (
            (achievement-id (var-get next-achievement-id))
        )
        (begin
            (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
            (asserts! (is-some (get-student-info student-id)) ERR_INVALID_STUDENT)
            
            (map-set achievements
                { achievement-id: achievement-id }
                {
                    student-id: student-id,
                    type: achievement-type,
                    title: title,
                    description: description,
                    date-earned: block-height,
                    points: points
                }
            )
            (var-set next-achievement-id (+ achievement-id u1))
            (ok achievement-id)
        )
    )
)
