(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-data (err u102))

(define-map student-records
    principal
    {
        student-id: (string-ascii 50),
        grade-level: uint,
        school: (string-ascii 100),
        consent-given: bool,
        registered-at: uint
    }
)

(define-map screening-results
    { student: principal, screening-id: uint }
    {
        risk-level: (string-ascii 20),
        anxiety-score: uint,
        depression-score: uint,
        stress-score: uint,
        screened-at: uint,
        screener: principal
    }
)

(define-map referrals
    uint
    {
        student: principal,
        screening-id: uint,
        provider-type: (string-ascii 50),
        urgency: (string-ascii 20),
        status: (string-ascii 20),
        created-at: uint,
        coordinator: principal
    }
)

(define-map follow-ups
    { referral-id: uint, follow-up-id: uint }
    {
        contact-date: uint,
        outcome: (string-ascii 100),
        next-action: (string-ascii 100),
        completed: bool
    }
)

(define-map outcome-metrics
    uint
    {
        student: principal,
        initial-risk: (string-ascii 20),
        current-risk: (string-ascii 20),
        services-received: uint,
        improvement-score: uint,
        measurement-date: uint
    }
)

(define-data-var next-screening-id uint u1)
(define-data-var next-referral-id uint u1)
(define-data-var next-follow-up-id uint u1)
(define-data-var next-outcome-id uint u1)
(define-data-var total-students uint u0)

(define-public (register-student (student-id (string-ascii 50)) (grade-level uint) (school (string-ascii 100)))
    (let ((student tx-sender))
        (asserts! (is-none (map-get? student-records student)) err-invalid-data)
        (map-set student-records student {
            student-id: student-id,
            grade-level: grade-level,
            school: school,
            consent-given: true,
            registered-at: stacks-block-height
        })
        (var-set total-students (+ (var-get total-students) u1))
        (ok true)
    )
)

(define-public (record-screening 
    (student principal) 
    (risk-level (string-ascii 20)) 
    (anxiety-score uint) 
    (depression-score uint) 
    (stress-score uint))
    (let ((screening-id (var-get next-screening-id)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? student-records student)) err-not-found)
        (map-set screening-results { student: student, screening-id: screening-id } {
            risk-level: risk-level,
            anxiety-score: anxiety-score,
            depression-score: depression-score,
            stress-score: stress-score,
            screened-at: stacks-block-height,
            screener: tx-sender
        })
        (var-set next-screening-id (+ screening-id u1))
        (ok screening-id)
    )
)

(define-public (create-referral 
    (student principal) 
    (screening-id uint) 
    (provider-type (string-ascii 50)) 
    (urgency (string-ascii 20)))
    (let ((referral-id (var-get next-referral-id)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set referrals referral-id {
            student: student,
            screening-id: screening-id,
            provider-type: provider-type,
            urgency: urgency,
            status: "pending",
            created-at: stacks-block-height,
            coordinator: tx-sender
        })
        (var-set next-referral-id (+ referral-id u1))
        (ok referral-id)
    )
)

(define-public (add-follow-up 
    (referral-id uint) 
    (outcome (string-ascii 100)) 
    (next-action (string-ascii 100)))
    (let ((follow-up-id (var-get next-follow-up-id)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? referrals referral-id)) err-not-found)
        (map-set follow-ups { referral-id: referral-id, follow-up-id: follow-up-id } {
            contact-date: stacks-block-height,
            outcome: outcome,
            next-action: next-action,
            completed: false
        })
        (var-set next-follow-up-id (+ follow-up-id u1))
        (ok follow-up-id)
    )
)

(define-public (record-outcome 
    (student principal) 
    (initial-risk (string-ascii 20)) 
    (current-risk (string-ascii 20)) 
    (services-received uint) 
    (improvement-score uint))
    (let ((outcome-id (var-get next-outcome-id)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set outcome-metrics outcome-id {
            student: student,
            initial-risk: initial-risk,
            current-risk: current-risk,
            services-received: services-received,
            improvement-score: improvement-score,
            measurement-date: stacks-block-height
        })
        (var-set next-outcome-id (+ outcome-id u1))
        (ok outcome-id)
    )
)

(define-read-only (get-student-record (student principal))
    (map-get? student-records student)
)

(define-read-only (get-screening-result (student principal) (screening-id uint))
    (map-get? screening-results { student: student, screening-id: screening-id })
)

(define-read-only (get-referral (referral-id uint))
    (map-get? referrals referral-id)
)

(define-read-only (get-follow-up (referral-id uint) (follow-up-id uint))
    (map-get? follow-ups { referral-id: referral-id, follow-up-id: follow-up-id })
)

(define-read-only (get-outcome-metrics (outcome-id uint))
    (map-get? outcome-metrics outcome-id)
)

(define-read-only (get-total-students)
    (ok (var-get total-students))
)

