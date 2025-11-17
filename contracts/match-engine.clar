;; title: match-engine
;; version: 1.0.0
;; summary: Matches students with companies offering internships based on verified skills
;; description: This contract implements an intelligent matching system that pairs students
;;              with internship opportunities based on skill requirements, proficiency levels,
;;              and compatibility scoring. It manages the complete lifecycle from listing
;;              to acceptance.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-INTERNSHIP-NOT-FOUND (err u401))
(define-constant ERR-MATCH-NOT-FOUND (err u402))
(define-constant ERR-ALREADY-MATCHED (err u403))
(define-constant ERR-NOT-INITIALIZED (err u404))
(define-constant ERR-ALREADY-INITIALIZED (err u405))
(define-constant ERR-INVALID-STATUS (err u406))
(define-constant ERR-POSITION-FILLED (err u407))
(define-constant ERR-INSUFFICIENT-SKILLS (err u408))

;; Status constants
(define-constant STATUS-PENDING u1)
(define-constant STATUS-ACCEPTED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-COMPLETED u4)
(define-constant STATUS-CANCELLED u5)

;; Data Variables
(define-data-var contract-initialized bool false)
(define-data-var admin principal CONTRACT-OWNER)
(define-data-var next-internship-id uint u1)
(define-data-var next-match-id uint u1)
(define-data-var total-matches uint u0)
(define-data-var total-internships uint u0)

;; Data Maps
(define-map internship-listings
  uint
  {
    company: principal,
    title: (string-ascii 100),
    description: (string-ascii 300),
    required-skill: (string-ascii 50),
    min-proficiency: uint,
    duration-weeks: uint,
    positions-available: uint,
    positions-filled: uint,
    created-at: uint,
    active: bool
  }
)

(define-map registered-companies
  principal
  {
    company-name: (string-ascii 100),
    registered-at: uint,
    total-postings: uint,
    total-hires: uint,
    active: bool
  }
)

(define-map student-matches
  { student: principal, match-id: uint }
  {
    internship-id: uint,
    match-score: uint,
    status: uint,
    matched-at: uint,
    updated-at: uint
  }
)

(define-map internship-matches
  { internship-id: uint, student: principal }
  uint
)

(define-map match-applications
  uint
  {
    student: principal,
    internship-id: uint,
    applied-at: uint,
    status: uint
  }
)

(define-map student-match-count
  principal
  uint
)

(define-map internship-applicants
  { internship-id: uint, applicant-index: uint }
  principal
)

(define-map applicant-counter
  uint
  uint
)

;; Private Functions

(define-private (calculate-match-score (student-level uint) (required-level uint))
  (if (>= student-level required-level)
    (+ u50 (* (- student-level required-level) u10))
    (* student-level u10)
  )
)

(define-private (is-valid-status (status uint))
  (and (>= status STATUS-PENDING) (<= status STATUS-CANCELLED))
)

(define-private (increment-company-postings (company principal))
  (match (map-get? registered-companies company)
    company-data (begin
      (map-set registered-companies company
        (merge company-data { total-postings: (+ (get total-postings company-data) u1) })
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

(define-public (register-company (company-name (string-ascii 100)))
  (let
    (
      (company tx-sender)
      (existing-registration (map-get? registered-companies company))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-none existing-registration) ERR-ALREADY-MATCHED)
    
    (map-set registered-companies company
      {
        company-name: company-name,
        registered-at: stacks-block-height,
        total-postings: u0,
        total-hires: u0,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (create-internship 
    (title (string-ascii 100))
    (description (string-ascii 300))
    (required-skill (string-ascii 50))
    (min-proficiency uint)
    (duration-weeks uint)
    (positions-available uint)
  )
  (let
    (
      (company tx-sender)
      (internship-id (var-get next-internship-id))
      (company-info (map-get? registered-companies company))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-some company-info) ERR-NOT-AUTHORIZED)
    (asserts! (> positions-available u0) ERR-INVALID-STATUS)
    
    (map-set internship-listings internship-id
      {
        company: company,
        title: title,
        description: description,
        required-skill: required-skill,
        min-proficiency: min-proficiency,
        duration-weeks: duration-weeks,
        positions-available: positions-available,
        positions-filled: u0,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    (increment-company-postings company)
    (var-set next-internship-id (+ internship-id u1))
    (var-set total-internships (+ (var-get total-internships) u1))
    
    (ok internship-id)
  )
)

(define-public (apply-for-internship (internship-id uint) (skill-proficiency uint))
  (let
    (
      (student tx-sender)
      (internship (map-get? internship-listings internship-id))
      (existing-match (map-get? internship-matches { internship-id: internship-id, student: student }))
      (match-id (var-get next-match-id))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-some internship) ERR-INTERNSHIP-NOT-FOUND)
    (asserts! (is-none existing-match) ERR-ALREADY-MATCHED)
    
    (match internship
      internship-data (begin
        (asserts! (get active internship-data) ERR-INTERNSHIP-NOT-FOUND)
        (asserts! (< (get positions-filled internship-data) (get positions-available internship-data)) 
                  ERR-POSITION-FILLED)
        
        (let
          (
            (match-score (calculate-match-score skill-proficiency (get min-proficiency internship-data)))
            (student-matches-count (default-to u0 (map-get? student-match-count student)))
          )
          ;; Create match record
          (map-set student-matches { student: student, match-id: match-id }
            {
              internship-id: internship-id,
              match-score: match-score,
              status: STATUS-PENDING,
              matched-at: stacks-block-height,
              updated-at: stacks-block-height
            }
          )
          
          ;; Link internship to student
          (map-set internship-matches { internship-id: internship-id, student: student } match-id)
          
          ;; Track applicants
          (let
            (
              (applicant-index (default-to u0 (map-get? applicant-counter internship-id)))
            )
            (map-set internship-applicants { internship-id: internship-id, applicant-index: applicant-index } student)
            (map-set applicant-counter internship-id (+ applicant-index u1))
          )
          
          ;; Update counters
          (map-set student-match-count student (+ student-matches-count u1))
          (var-set next-match-id (+ match-id u1))
          (var-set total-matches (+ (var-get total-matches) u1))
          
          (ok match-id)
        )
      )
      ERR-INTERNSHIP-NOT-FOUND
    )
  )
)

(define-public (accept-match (student principal) (match-id uint))
  (let
    (
      (company tx-sender)
      (match-record (map-get? student-matches { student: student, match-id: match-id }))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-some match-record) ERR-MATCH-NOT-FOUND)
    
    (match match-record
      match-data (let
        (
          (internship-id (get internship-id match-data))
          (internship (unwrap! (map-get? internship-listings internship-id) ERR-INTERNSHIP-NOT-FOUND))
        )
        (asserts! (is-eq company (get company internship)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status match-data) STATUS-PENDING) ERR-INVALID-STATUS)
        
        ;; Update match status
        (map-set student-matches { student: student, match-id: match-id }
          (merge match-data 
            { 
              status: STATUS-ACCEPTED,
              updated-at: stacks-block-height
            }
          )
        )
        
        ;; Update internship filled positions
        (map-set internship-listings internship-id
          (merge internship { positions-filled: (+ (get positions-filled internship) u1) })
        )
        
        ;; Update company hire count
        (match (map-get? registered-companies company)
          company-data (map-set registered-companies company
            (merge company-data { total-hires: (+ (get total-hires company-data) u1) })
          )
          false
        )
        
        (ok true)
      )
      ERR-MATCH-NOT-FOUND
    )
  )
)

(define-public (reject-match (student principal) (match-id uint))
  (let
    (
      (company tx-sender)
      (match-record (map-get? student-matches { student: student, match-id: match-id }))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-some match-record) ERR-MATCH-NOT-FOUND)
    
    (match match-record
      match-data (let
        (
          (internship-id (get internship-id match-data))
          (internship (unwrap! (map-get? internship-listings internship-id) ERR-INTERNSHIP-NOT-FOUND))
        )
        (asserts! (is-eq company (get company internship)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status match-data) STATUS-PENDING) ERR-INVALID-STATUS)
        
        ;; Update match status
        (map-set student-matches { student: student, match-id: match-id }
          (merge match-data 
            { 
              status: STATUS-REJECTED,
              updated-at: stacks-block-height
            }
          )
        )
        
        (ok true)
      )
      ERR-MATCH-NOT-FOUND
    )
  )
)

(define-public (complete-internship (student principal) (match-id uint))
  (let
    (
      (company tx-sender)
      (match-record (map-get? student-matches { student: student, match-id: match-id }))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-some match-record) ERR-MATCH-NOT-FOUND)
    
    (match match-record
      match-data (let
        (
          (internship-id (get internship-id match-data))
          (internship (unwrap! (map-get? internship-listings internship-id) ERR-INTERNSHIP-NOT-FOUND))
        )
        (asserts! (is-eq company (get company internship)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status match-data) STATUS-ACCEPTED) ERR-INVALID-STATUS)
        
        ;; Update match status to completed
        (map-set student-matches { student: student, match-id: match-id }
          (merge match-data 
            { 
              status: STATUS-COMPLETED,
              updated-at: stacks-block-height
            }
          )
        )
        
        (ok true)
      )
      ERR-MATCH-NOT-FOUND
    )
  )
)

(define-public (close-internship (internship-id uint))
  (let
    (
      (company tx-sender)
      (internship (map-get? internship-listings internship-id))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-some internship) ERR-INTERNSHIP-NOT-FOUND)
    
    (match internship
      internship-data (begin
        (asserts! (is-eq company (get company internship-data)) ERR-NOT-AUTHORIZED)
        (map-set internship-listings internship-id
          (merge internship-data { active: false })
        )
        (ok true)
      )
      ERR-INTERNSHIP-NOT-FOUND
    )
  )
)

;; Read-Only Functions

(define-read-only (get-internship (internship-id uint))
  (ok (map-get? internship-listings internship-id))
)

(define-read-only (get-company-info (company principal))
  (ok (map-get? registered-companies company))
)

(define-read-only (get-student-match (student principal) (match-id uint))
  (ok (map-get? student-matches { student: student, match-id: match-id }))
)

(define-read-only (get-match-by-internship (internship-id uint) (student principal))
  (match (map-get? internship-matches { internship-id: internship-id, student: student })
    match-id (ok (map-get? student-matches { student: student, match-id: match-id }))
    (ok none)
  )
)

(define-read-only (get-student-match-count (student principal))
  (ok (default-to u0 (map-get? student-match-count student)))
)

(define-read-only (get-internship-applicant (internship-id uint) (applicant-index uint))
  (ok (map-get? internship-applicants { internship-id: internship-id, applicant-index: applicant-index }))
)

(define-read-only (get-total-applicants (internship-id uint))
  (ok (default-to u0 (map-get? applicant-counter internship-id)))
)

(define-read-only (get-total-matches)
  (ok (var-get total-matches))
)

(define-read-only (get-total-internships)
  (ok (var-get total-internships))
)

(define-read-only (is-initialized)
  (ok (var-get contract-initialized))
)

