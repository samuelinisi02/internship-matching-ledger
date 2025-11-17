;; title: skill-registry
;; version: 1.0.0
;; summary: Stores verified student skills and achievements for internship matching
;; description: This contract manages student skill profiles, proficiency tracking,
;;              endorsements, and achievement verification. It provides the foundation
;;              for skill-based matching with employers.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-STUDENT-NOT-FOUND (err u301))
(define-constant ERR-SKILL-NOT-FOUND (err u302))
(define-constant ERR-INVALID-LEVEL (err u303))
(define-constant ERR-ALREADY-REGISTERED (err u304))
(define-constant ERR-ALREADY-ENDORSED (err u305))
(define-constant ERR-NOT-INITIALIZED (err u306))
(define-constant ERR-ALREADY-INITIALIZED (err u307))
(define-constant ERR-INVALID-SKILL-ID (err u308))

;; Skill level constants
(define-constant LEVEL-BEGINNER u1)
(define-constant LEVEL-INTERMEDIATE u2)
(define-constant LEVEL-ADVANCED u3)
(define-constant LEVEL-EXPERT u4)

;; Data Variables
(define-data-var contract-initialized bool false)
(define-data-var admin principal CONTRACT-OWNER)
(define-data-var total-students uint u0)
(define-data-var total-skills-registered uint u0)
(define-data-var next-skill-id uint u1)

;; Data Maps
(define-map student-profiles
  principal
  {
    registered-at: uint,
    total-skills: uint,
    total-endorsements: uint,
    active: bool
  }
)

(define-map student-skills
  { student: principal, skill-id: uint }
  {
    skill-name: (string-ascii 50),
    proficiency-level: uint,
    verified: bool,
    endorsement-count: uint,
    added-at: uint
  }
)

(define-map skill-endorsements
  { student: principal, skill-id: uint, endorser: principal }
  bool
)

(define-map authorized-endorsers
  principal
  {
    authorized: bool,
    institution: (string-ascii 100),
    endorsements-given: uint
  }
)

(define-map student-achievements
  { student: principal, achievement-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 200),
    issued-at: uint,
    verified: bool
  }
)

(define-map achievement-counter
  principal
  uint
)

(define-map skill-id-map
  { student: principal, skill-name: (string-ascii 50) }
  uint
)

;; Private Functions

(define-private (is-valid-level (level uint))
  (and (>= level LEVEL-BEGINNER) (<= level LEVEL-EXPERT))
)

(define-private (increment-student-skills (student principal))
  (match (map-get? student-profiles student)
    profile (begin
      (map-set student-profiles student
        (merge profile { total-skills: (+ (get total-skills profile) u1) })
      )
      true
    )
    false
  )
)

;; Public Functions

(define-public (initialize)
  (begin
    (asserts! (not (var-get contract-initialized)) ERR-ALREADY-INITIALIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-initialized true)
    (ok true)
  )
)

(define-public (register-student)
  (let
    (
      (existing-profile (map-get? student-profiles tx-sender))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-none existing-profile) ERR-ALREADY-REGISTERED)
    
    (map-set student-profiles tx-sender
      {
        registered-at: stacks-block-height,
        total-skills: u0,
        total-endorsements: u0,
        active: true
      }
    )
    (var-set total-students (+ (var-get total-students) u1))
    (ok true)
  )
)

(define-public (add-skill (skill-name (string-ascii 50)) (proficiency-level uint))
  (let
    (
      (student tx-sender)
      (skill-id (var-get next-skill-id))
      (profile (map-get? student-profiles student))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-some profile) ERR-STUDENT-NOT-FOUND)
    (asserts! (is-valid-level proficiency-level) ERR-INVALID-LEVEL)
    
    ;; Check if skill already exists for this student
    (asserts! (is-none (map-get? skill-id-map { student: student, skill-name: skill-name })) 
              ERR-ALREADY-REGISTERED)
    
    ;; Register the skill
    (map-set student-skills { student: student, skill-id: skill-id }
      {
        skill-name: skill-name,
        proficiency-level: proficiency-level,
        verified: false,
        endorsement-count: u0,
        added-at: stacks-block-height
      }
    )
    
    ;; Map skill name to ID for this student
    (map-set skill-id-map { student: student, skill-name: skill-name } skill-id)
    
    ;; Update counters
    (increment-student-skills student)
    (var-set next-skill-id (+ skill-id u1))
    (var-set total-skills-registered (+ (var-get total-skills-registered) u1))
    
    (ok skill-id)
  )
)

(define-public (update-skill-level (skill-id uint) (new-level uint))
  (let
    (
      (student tx-sender)
      (skill (map-get? student-skills { student: student, skill-id: skill-id }))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-some skill) ERR-SKILL-NOT-FOUND)
    (asserts! (is-valid-level new-level) ERR-INVALID-LEVEL)
    
    (match skill
      skill-data (begin
        (map-set student-skills { student: student, skill-id: skill-id }
          (merge skill-data { proficiency-level: new-level })
        )
        (ok true)
      )
      ERR-SKILL-NOT-FOUND
    )
  )
)

(define-public (authorize-endorser (endorser principal) (institution (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (map-set authorized-endorsers endorser
      {
        authorized: true,
        institution: institution,
        endorsements-given: u0
      }
    )
    (ok true)
  )
)

(define-public (endorse-skill (student principal) (skill-id uint))
  (let
    (
      (endorser tx-sender)
      (endorser-info (map-get? authorized-endorsers endorser))
      (skill (map-get? student-skills { student: student, skill-id: skill-id }))
      (already-endorsed (map-get? skill-endorsements 
        { student: student, skill-id: skill-id, endorser: endorser }))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-some endorser-info) ERR-NOT-AUTHORIZED)
    (asserts! (get authorized (unwrap! endorser-info ERR-NOT-AUTHORIZED)) ERR-NOT-AUTHORIZED)
    (asserts! (is-some skill) ERR-SKILL-NOT-FOUND)
    (asserts! (is-none already-endorsed) ERR-ALREADY-ENDORSED)
    
    ;; Record endorsement
    (map-set skill-endorsements 
      { student: student, skill-id: skill-id, endorser: endorser } 
      true
    )
    
    ;; Update skill endorsement count
    (match skill
      skill-data (begin
        (map-set student-skills { student: student, skill-id: skill-id }
          (merge skill-data 
            { 
              endorsement-count: (+ (get endorsement-count skill-data) u1),
              verified: (if (>= (+ (get endorsement-count skill-data) u1) u2) true false)
            }
          )
        )
        
        ;; Update student profile endorsement count
        (match (map-get? student-profiles student)
          profile (map-set student-profiles student
            (merge profile { total-endorsements: (+ (get total-endorsements profile) u1) })
          )
          false
        )
        
        ;; Update endorser stats
        (map-set authorized-endorsers endorser
          (merge (unwrap-panic endorser-info) 
            { endorsements-given: (+ (get endorsements-given (unwrap-panic endorser-info)) u1) }
          )
        )
        
        (ok true)
      )
      ERR-SKILL-NOT-FOUND
    )
  )
)

(define-public (add-achievement (title (string-ascii 100)) (description (string-ascii 200)))
  (let
    (
      (student tx-sender)
      (achievement-id (default-to u0 (map-get? achievement-counter student)))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-some (map-get? student-profiles student)) ERR-STUDENT-NOT-FOUND)
    
    (map-set student-achievements { student: student, achievement-id: achievement-id }
      {
        title: title,
        description: description,
        issued-at: stacks-block-height,
        verified: false
      }
    )
    
    (map-set achievement-counter student (+ achievement-id u1))
    (ok achievement-id)
  )
)

(define-public (deactivate-profile)
  (let
    (
      (student tx-sender)
      (profile (map-get? student-profiles student))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-some profile) ERR-STUDENT-NOT-FOUND)
    
    (match profile
      profile-data (begin
        (map-set student-profiles student
          (merge profile-data { active: false })
        )
        (ok true)
      )
      ERR-STUDENT-NOT-FOUND
    )
  )
)

;; Read-Only Functions

(define-read-only (get-student-profile (student principal))
  (ok (map-get? student-profiles student))
)

(define-read-only (get-student-skill (student principal) (skill-id uint))
  (ok (map-get? student-skills { student: student, skill-id: skill-id }))
)

(define-read-only (get-skill-by-name (student principal) (skill-name (string-ascii 50)))
  (match (map-get? skill-id-map { student: student, skill-name: skill-name })
    skill-id (ok (map-get? student-skills { student: student, skill-id: skill-id }))
    (ok none)
  )
)

(define-read-only (is-skill-endorsed (student principal) (skill-id uint) (endorser principal))
  (ok (default-to false (map-get? skill-endorsements 
    { student: student, skill-id: skill-id, endorser: endorser })))
)

(define-read-only (is-authorized-endorser (endorser principal))
  (match (map-get? authorized-endorsers endorser)
    endorser-data (ok (get authorized endorser-data))
    (ok false)
  )
)

(define-read-only (get-endorser-info (endorser principal))
  (ok (map-get? authorized-endorsers endorser))
)

(define-read-only (get-achievement (student principal) (achievement-id uint))
  (ok (map-get? student-achievements { student: student, achievement-id: achievement-id }))
)

(define-read-only (get-total-students)
  (ok (var-get total-students))
)

(define-read-only (get-total-skills-registered)
  (ok (var-get total-skills-registered))
)

(define-read-only (is-initialized)
  (ok (var-get contract-initialized))
)

