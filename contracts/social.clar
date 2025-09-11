;; Social Engagement Tracking Smart Contract
;; This contract tracks student social development, community service, leadership, and character building
;; It provides a comprehensive system for measuring and rewarding positive social contributions

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_STUDENT (err u201))
(define-constant ERR_INVALID_HOURS (err u202))
(define-constant ERR_ACTIVITY_NOT_FOUND (err u203))
(define-constant ERR_DUPLICATE_LEADERSHIP (err u204))
(define-constant ERR_INVALID_PROJECT (err u205))
(define-constant ERR_INSUFFICIENT_POINTS (err u206))

;; Data Variables
(define-data-var next-activity-id uint u1)
(define-data-var next-leadership-id uint u1)
(define-data-var next-project-id uint u1)
(define-data-var next-social-achievement-id uint u1)

;; Data Maps

;; Community service activities
(define-map community-service
    { student-id: uint, activity-id: uint }
    {
        activity-name: (string-ascii 100),
        hours: uint,
        date: uint,
        organization: (string-ascii 100),
        verified: bool,
        impact-score: uint
    }
)

;; Leadership positions and roles
(define-map leadership-roles
    { leadership-id: uint }
    {
        student-id: uint,
        position: (string-ascii 100),
        organization: (string-ascii 100),
        start-date: uint,
        end-date: uint,
        responsibilities: (string-ascii 200),
        impact-rating: uint,
        active: bool
    }
)

;; Social projects and collaborations
(define-map social-projects
    { project-id: uint }
    {
        name: (string-ascii 100),
        description: (string-ascii 250),
        leader-id: uint,
        participants: (list 10 uint),
        start-date: uint,
        completion-date: uint,
        status: (string-ascii 20),
        impact-points: uint
    }
)

;; Student social achievements and badges
(define-map social-achievements
    { achievement-id: uint }
    {
        student-id: uint,
        badge-type: (string-ascii 50),
        title: (string-ascii 100),
        description: (string-ascii 200),
        requirements: (string-ascii 150),
        date-earned: uint,
        points: uint
    }
)

;; Student social profile and metrics
(define-map social-profiles
    { student-id: uint }
    {
        total-service-hours: uint,
        leadership-score: uint,
        collaboration-score: uint,
        character-points: uint,
        community-impact: uint,
        badges-earned: uint,
        last-updated: uint
    }
)

;; Peer evaluations for character development
(define-map peer-evaluations
    { evaluator-id: uint, evaluated-id: uint, evaluation-date: uint }
    {
        teamwork-rating: uint, ;; 1-10 scale
        leadership-rating: uint,
        communication-rating: uint,
        integrity-rating: uint,
        reliability-rating: uint,
        comments: (string-ascii 200)
    }
)

;; Mentorship relationships
(define-map mentorships
    { mentor-id: uint, mentee-id: uint }
    {
        start-date: uint,
        end-date: uint,
        focus-area: (string-ascii 100),
        meetings-held: uint,
        progress-rating: uint,
        active: bool
    }
)

;; Read-only functions

;; Get student's social profile
(define-read-only (get-social-profile (student-id uint))
    (map-get? social-profiles { student-id: student-id })
)

;; Get community service record
(define-read-only (get-community-service (student-id uint) (activity-id uint))
    (map-get? community-service { student-id: student-id, activity-id: activity-id })
)

;; Get leadership role information
(define-read-only (get-leadership-role (leadership-id uint))
    (map-get? leadership-roles { leadership-id: leadership-id })
)

;; Get social project details
(define-read-only (get-social-project (project-id uint))
    (map-get? social-projects { project-id: project-id })
)

;; Get social achievement details
(define-read-only (get-social-achievement (achievement-id uint))
    (map-get? social-achievements { achievement-id: achievement-id })
)

;; Get peer evaluation
(define-read-only (get-peer-evaluation (evaluator-id uint) (evaluated-id uint) (evaluation-date uint))
    (map-get? peer-evaluations { evaluator-id: evaluator-id, evaluated-id: evaluated-id, evaluation-date: evaluation-date })
)

;; Calculate overall social impact score
(define-read-only (calculate-social-impact (student-id uint))
    (let
        (
            (profile (default-to 
                { total-service-hours: u0, leadership-score: u0, collaboration-score: u0, character-points: u0, community-impact: u0, badges-earned: u0, last-updated: u0 }
                (get-social-profile student-id)
            ))
        )
        (+ 
            (* (get total-service-hours profile) u2)  ;; Service hours weighted x2
            (* (get leadership-score profile) u3)     ;; Leadership weighted x3
            (* (get collaboration-score profile) u2)  ;; Collaboration weighted x2
            (* (get character-points profile) u4)     ;; Character weighted x4
            (get community-impact profile)
        )
    )
)

;; Public functions

;; Initialize student social profile
(define-public (initialize-social-profile (student-id uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set social-profiles
            { student-id: student-id }
            {
                total-service-hours: u0,
                leadership-score: u0,
                collaboration-score: u0,
                character-points: u0,
                community-impact: u0,
                badges-earned: u0,
                last-updated: block-height
            }
        )
        (ok true)
    )
)

;; Log community service hours
(define-public (log-service-hours (student-id uint) (activity-name (string-ascii 100)) (hours uint) (organization (string-ascii 100)) (impact-score uint))
    (let
        (
            (activity-id (var-get next-activity-id))
        )
        (begin
            (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
            (asserts! (> hours u0) ERR_INVALID_HOURS)
            
            ;; Record the community service
            (map-set community-service
                { student-id: student-id, activity-id: activity-id }
                {
                    activity-name: activity-name,
                    hours: hours,
                    date: block-height,
                    organization: organization,
                    verified: false,
                    impact-score: impact-score
                }
            )
            
            ;; Update student's social profile
            (unwrap! (update-service-hours student-id hours impact-score) ERR_INVALID_STUDENT)
            (var-set next-activity-id (+ activity-id u1))
            (ok activity-id)
        )
    )
)

;; Record leadership position
(define-public (record-leadership (student-id uint) (position (string-ascii 100)) (organization (string-ascii 100)) (responsibilities (string-ascii 200)) (impact-rating uint))
    (let
        (
            (leadership-id (var-get next-leadership-id))
        )
        (begin
            (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
            (asserts! (<= impact-rating u10) ERR_INVALID_HOURS) ;; Using existing error for simplicity
            
            (map-set leadership-roles
                { leadership-id: leadership-id }
                {
                    student-id: student-id,
                    position: position,
                    organization: organization,
                    start-date: block-height,
                    end-date: u0, ;; Will be set when position ends
                    responsibilities: responsibilities,
                    impact-rating: impact-rating,
                    active: true
                }
            )
            
            ;; Update leadership score
            (unwrap! (update-leadership-score student-id impact-rating) ERR_INVALID_STUDENT)
            (var-set next-leadership-id (+ leadership-id u1))
            (ok leadership-id)
        )
    )
)

;; Create social project
(define-public (create-social-project (name (string-ascii 100)) (description (string-ascii 250)) (leader-id uint) (participants (list 10 uint)))
    (let
        (
            (project-id (var-get next-project-id))
        )
        (begin
            (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
            
            (map-set social-projects
                { project-id: project-id }
                {
                    name: name,
                    description: description,
                    leader-id: leader-id,
                    participants: participants,
                    start-date: block-height,
                    completion-date: u0,
                    status: "active",
                    impact-points: u0
                }
            )
            
            (var-set next-project-id (+ project-id u1))
            (ok project-id)
        )
    )
)

;; Submit peer evaluation
(define-public (submit-peer-evaluation (evaluated-id uint) (teamwork uint) (leadership uint) (communication uint) (integrity uint) (reliability uint) (comments (string-ascii 200)))
    (begin
        ;; In a real system, we'd verify the evaluator is a peer
        (asserts! (<= teamwork u10) ERR_INVALID_HOURS)
        (asserts! (<= leadership u10) ERR_INVALID_HOURS)
        (asserts! (<= communication u10) ERR_INVALID_HOURS)
        (asserts! (<= integrity u10) ERR_INVALID_HOURS)
        (asserts! (<= reliability u10) ERR_INVALID_HOURS)
        
        (map-set peer-evaluations
            { evaluator-id: u0, evaluated-id: evaluated-id, evaluation-date: block-height } ;; Simplified evaluator-id
            {
                teamwork-rating: teamwork,
                leadership-rating: leadership,
                communication-rating: communication,
                integrity-rating: integrity,
                reliability-rating: reliability,
                comments: comments
            }
        )
        
        ;; Update character points based on evaluation
        (unwrap! (update-character-points evaluated-id (+ teamwork leadership communication integrity reliability)) ERR_INVALID_STUDENT)
        (ok true)
    )
)

;; Award social achievement
(define-public (award-social-achievement (student-id uint) (badge-type (string-ascii 50)) (title (string-ascii 100)) (description (string-ascii 200)) (requirements (string-ascii 150)) (points uint))
    (let
        (
            (achievement-id (var-get next-social-achievement-id))
        )
        (begin
            (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
            
            (map-set social-achievements
                { achievement-id: achievement-id }
                {
                    student-id: student-id,
                    badge-type: badge-type,
                    title: title,
                    description: description,
                    requirements: requirements,
                    date-earned: block-height,
                    points: points
                }
            )
            
            ;; Update badges count and character points
            (unwrap! (update-badges-earned student-id points) ERR_INVALID_STUDENT)
            (var-set next-social-achievement-id (+ achievement-id u1))
            (ok achievement-id)
        )
    )
)

;; Private helper functions

;; Update service hours in social profile
(define-private (update-service-hours (student-id uint) (hours uint) (impact-score uint))
    (let
        (
            (current-profile (default-to 
                { total-service-hours: u0, leadership-score: u0, collaboration-score: u0, character-points: u0, community-impact: u0, badges-earned: u0, last-updated: u0 }
                (get-social-profile student-id)
            ))
        )
        (map-set social-profiles
            { student-id: student-id }
            {
                total-service-hours: (+ (get total-service-hours current-profile) hours),
                leadership-score: (get leadership-score current-profile),
                collaboration-score: (get collaboration-score current-profile),
                character-points: (get character-points current-profile),
                community-impact: (+ (get community-impact current-profile) impact-score),
                badges-earned: (get badges-earned current-profile),
                last-updated: block-height
            }
        )
        (ok true)
    )
)

;; Update leadership score
(define-private (update-leadership-score (student-id uint) (impact-rating uint))
    (let
        (
            (current-profile (default-to 
                { total-service-hours: u0, leadership-score: u0, collaboration-score: u0, character-points: u0, community-impact: u0, badges-earned: u0, last-updated: u0 }
                (get-social-profile student-id)
            ))
        )
        (map-set social-profiles
            { student-id: student-id }
            {
                total-service-hours: (get total-service-hours current-profile),
                leadership-score: (+ (get leadership-score current-profile) (* impact-rating u10)),
                collaboration-score: (get collaboration-score current-profile),
                character-points: (get character-points current-profile),
                community-impact: (get community-impact current-profile),
                badges-earned: (get badges-earned current-profile),
                last-updated: block-height
            }
        )
        (ok true)
    )
)

;; Update character points from peer evaluations
(define-private (update-character-points (student-id uint) (evaluation-score uint))
    (let
        (
            (current-profile (default-to 
                { total-service-hours: u0, leadership-score: u0, collaboration-score: u0, character-points: u0, community-impact: u0, badges-earned: u0, last-updated: u0 }
                (get-social-profile student-id)
            ))
        )
        (map-set social-profiles
            { student-id: student-id }
            {
                total-service-hours: (get total-service-hours current-profile),
                leadership-score: (get leadership-score current-profile),
                collaboration-score: (get collaboration-score current-profile),
                character-points: (+ (get character-points current-profile) evaluation-score),
                community-impact: (get community-impact current-profile),
                badges-earned: (get badges-earned current-profile),
                last-updated: block-height
            }
        )
        (ok true)
    )
)

;; Update badges earned count
(define-private (update-badges-earned (student-id uint) (points uint))
    (let
        (
            (current-profile (default-to 
                { total-service-hours: u0, leadership-score: u0, collaboration-score: u0, character-points: u0, community-impact: u0, badges-earned: u0, last-updated: u0 }
                (get-social-profile student-id)
            ))
        )
        (map-set social-profiles
            { student-id: student-id }
            {
                total-service-hours: (get total-service-hours current-profile),
                leadership-score: (get leadership-score current-profile),
                collaboration-score: (get collaboration-score current-profile),
                character-points: (+ (get character-points current-profile) points),
                community-impact: (get community-impact current-profile),
                badges-earned: (+ (get badges-earned current-profile) u1),
                last-updated: block-height
            }
        )
        (ok true)
    )
)
