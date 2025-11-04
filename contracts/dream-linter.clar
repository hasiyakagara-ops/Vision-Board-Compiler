;; Dream Linter Contract
;; Flags unreachable goals with helpful sighs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-GOAL-NOT-FOUND (err u101))
(define-constant ERR-INVALID-SCORE (err u102))
(define-constant ERR-ALREADY-VALIDATED (err u104))
(define-constant ERR-INVALID-INPUT (err u106))

;; Reachability threshold - goals with score below this are flagged
(define-constant REACHABILITY-THRESHOLD u50)
(define-constant MAX-TITLE-LENGTH u100)
(define-constant MAX-DESCRIPTION-LENGTH u500)

;; Data Variables
(define-data-var goal-counter uint u0)
(define-data-var owner principal contract-owner)

;; Data Maps
(define-map goals
  { goal-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    timestamp: uint,
    reachability-score: (optional uint),
    is-validated: bool
  }
)

(define-map validations
  { goal-id: uint }
  {
    is-reachable: bool,
    score: uint,
    warning-level: (string-ascii 20),
    message: (string-utf8 200),
    validator: principal,
    validated-at: uint
  }
)

(define-map user-goals
  { user: principal }
  { goal-count: uint }
)

(define-map warning-stats
  { level: (string-ascii 20) }
  { count: uint }
)

;; Private Functions

(define-private (get-warning-level (score uint))
  (if (< score u30)
    "critical"
    (if (< score u50)
      "warning"
      (if (< score u70)
        "info"
        "success"
      )
    )
  )
)

(define-private (generate-warning-message (score uint))
  (if (< score u30)
    u"This goal appears highly unreachable. Consider breaking it into smaller, achievable steps."
    (if (< score u50)
      u"This goal may be challenging to reach. Review your resources and timeline."
      (if (< score u70)
        u"This goal is moderately reachable. Stay focused and track your progress."
        u"Great! This goal has a high likelihood of success. Keep up the momentum!"
      )
    )
  )
)

(define-private (increment-warning-stat (level (string-ascii 20)))
  (let
    (
      (current-count (default-to u0 (get count (map-get? warning-stats { level: level }))))
    )
    (map-set warning-stats
      { level: level }
      { count: (+ current-count u1) }
    )
    true
  )
)

(define-private (increment-user-goal-count (user principal))
  (let
    (
      (current-count (default-to u0 (get goal-count (map-get? user-goals { user: user }))))
    )
    (map-set user-goals
      { user: user }
      { goal-count: (+ current-count u1) }
    )
    true
  )
)

;; Public Functions

;; Submit a new goal for validation
(define-public (submit-goal (title (string-ascii 100)) (description (string-utf8 500)))
  (let
    (
      (new-goal-id (+ (var-get goal-counter) u1))
      (caller tx-sender)
    )
    ;; Validate input length
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    
    ;; Store the goal
    (map-set goals
      { goal-id: new-goal-id }
      {
        creator: caller,
        title: title,
        description: description,
        timestamp: stacks-block-height,
        reachability-score: none,
        is-validated: false
      }
    )
    
    ;; Update counters
    (var-set goal-counter new-goal-id)
    (increment-user-goal-count caller)
    
    (ok new-goal-id)
  )
)

;; Validate a goal and assign reachability score
(define-public (validate-goal (goal-id uint) (score uint))
  (let
    (
      (goal-data (unwrap! (map-get? goals { goal-id: goal-id }) ERR-GOAL-NOT-FOUND))
      (warning-level (get-warning-level score))
      (warning-message (generate-warning-message score))
    )
    ;; Check if already validated
    (asserts! (not (get is-validated goal-data)) ERR-ALREADY-VALIDATED)
    
    ;; Validate score range
    (asserts! (<= score u100) ERR-INVALID-SCORE)
    
    ;; Update goal with validation status
    (map-set goals
      { goal-id: goal-id }
      (merge goal-data {
        reachability-score: (some score),
        is-validated: true
      })
    )
    
    ;; Store validation results
    (map-set validations
      { goal-id: goal-id }
      {
        is-reachable: (>= score REACHABILITY-THRESHOLD),
        score: score,
        warning-level: warning-level,
        message: warning-message,
        validator: tx-sender,
        validated-at: stacks-block-height
      }
    )
    
    ;; Update statistics
    (increment-warning-stat warning-level)
    
    (ok {
      goal-id: goal-id,
      is-reachable: (>= score REACHABILITY-THRESHOLD),
      warning-level: warning-level
    })
  )
)

;; Batch validate multiple goals
(define-public (batch-validate (goal-ids (list 10 uint)) (scores (list 10 uint)))
  (begin
    (asserts! (is-eq (len goal-ids) (len scores)) ERR-INVALID-INPUT)
    (ok (map validate-goal-internal goal-ids scores))
  )
)

(define-private (validate-goal-internal (goal-id uint) (score uint))
  (match (validate-goal goal-id score)
    success true
    error false
  )
)

;; Update contract owner
(define-public (update-owner (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get owner)) ERR-NOT-AUTHORIZED)
    (var-set owner new-owner)
    (ok true)
  )
)

;; Read-only Functions

;; Get goal details
(define-read-only (get-goal (goal-id uint))
  (map-get? goals { goal-id: goal-id })
)

;; Get validation results
(define-read-only (get-validation (goal-id uint))
  (map-get? validations { goal-id: goal-id })
)

;; Get complete goal information with validation
(define-read-only (get-goal-with-validation (goal-id uint))
  (let
    (
      (goal (map-get? goals { goal-id: goal-id }))
      (validation (map-get? validations { goal-id: goal-id }))
    )
    (ok {
      goal: goal,
      validation: validation
    })
  )
)

;; Get total number of goals
(define-read-only (get-total-goals)
  (ok (var-get goal-counter))
)

;; Get user's goal count
(define-read-only (get-user-goal-count (user principal))
  (ok (default-to u0 (get goal-count (map-get? user-goals { user: user }))))
)

;; Get warning statistics
(define-read-only (get-warning-stats (level (string-ascii 20)))
  (ok (default-to u0 (get count (map-get? warning-stats { level: level }))))
)

;; Get contract owner
(define-read-only (get-owner)
  (ok (var-get owner))
)

;; Check if goal is validated
(define-read-only (is-goal-validated (goal-id uint))
  (match (map-get? goals { goal-id: goal-id })
    goal (ok (get is-validated goal))
    ERR-GOAL-NOT-FOUND
  )
)

;; Get reachability threshold
(define-read-only (get-reachability-threshold)
  (ok REACHABILITY-THRESHOLD)
)

;; title: dream-linter
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

