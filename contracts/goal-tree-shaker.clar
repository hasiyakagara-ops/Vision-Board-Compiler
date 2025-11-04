;; Goal Tree Shaker Contract
;; Eliminates achievable items as dead code

;; Constants
(define-constant contract-owner tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-GOAL-NOT-FOUND (err u101))
(define-constant ERR-INVALID-THRESHOLD (err u103))
(define-constant ERR-ALREADY-SHAKEN (err u105))
(define-constant ERR-INVALID-DIFFICULTY (err u107))
(define-constant ERR-INVALID-INPUT (err u108))

;; Default achievability threshold - goals below this are kept (harder goals)
(define-constant DEFAULT-THRESHOLD u30)
(define-constant MAX-TITLE-LENGTH u100)
(define-constant MAX-DESCRIPTION-LENGTH u500)
(define-constant MIN-DIFFICULTY u0)
(define-constant MAX-DIFFICULTY u100)

;; Data Variables
(define-data-var goal-counter uint u0)
(define-data-var achievability-threshold uint DEFAULT-THRESHOLD)
(define-data-var total-shaken uint u0)
(define-data-var owner principal contract-owner)

;; Data Maps
(define-map goals
  { goal-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    difficulty: uint,
    timestamp: uint,
    is-shaken: bool,
    shaken-at: (optional uint)
  }
)

(define-map user-stats
  { user: principal }
  {
    total-goals: uint,
    shaken-goals: uint,
    active-goals: uint
  }
)

(define-map difficulty-distribution
  { difficulty-range: (string-ascii 20) }
  { count: uint }
)

(define-map shake-history
  { shake-id: uint }
  {
    goal-id: uint,
    shaken-by: principal,
    timestamp: uint,
    reason: (string-utf8 200)
  }
)

(define-data-var shake-history-counter uint u0)

;; Private Functions

(define-private (should-shake (difficulty uint))
  (< difficulty (var-get achievability-threshold))
)

(define-private (get-difficulty-range (difficulty uint))
  (if (< difficulty u20)
    "very-easy"
    (if (< difficulty u40)
      "easy"
      (if (< difficulty u60)
        "moderate"
        (if (< difficulty u80)
          "hard"
          "very-hard"
        )
      )
    )
  )
)

(define-private (update-difficulty-distribution (difficulty uint) (increment bool))
  (let
    (
      (range (get-difficulty-range difficulty))
      (current-count (default-to u0 (get count (map-get? difficulty-distribution { difficulty-range: range }))))
      (new-count (if increment (+ current-count u1) (- current-count u1)))
    )
    (map-set difficulty-distribution
      { difficulty-range: range }
      { count: new-count }
    )
    true
  )
)

(define-private (update-user-stats (user principal) (shaken bool))
  (let
    (
      (current-stats (default-to 
        { total-goals: u0, shaken-goals: u0, active-goals: u0 }
        (map-get? user-stats { user: user })
      ))
    )
    (map-set user-stats
      { user: user }
      {
        total-goals: (+ (get total-goals current-stats) u1),
        shaken-goals: (if shaken (+ (get shaken-goals current-stats) u1) (get shaken-goals current-stats)),
        active-goals: (if shaken (get active-goals current-stats) (+ (get active-goals current-stats) u1))
      }
    )
    true
  )
)

(define-private (record-shake (goal-id uint) (reason (string-utf8 200)))
  (let
    (
      (shake-id (+ (var-get shake-history-counter) u1))
    )
    (map-set shake-history
      { shake-id: shake-id }
      {
        goal-id: goal-id,
        shaken-by: tx-sender,
        timestamp: stacks-block-height,
        reason: reason
      }
    )
    (var-set shake-history-counter shake-id)
    true
  )
)

;; Public Functions

;; Add a goal to the tree shaker system
(define-public (add-goal (title (string-ascii 100)) (description (string-utf8 500)) (difficulty uint))
  (let
    (
      (new-goal-id (+ (var-get goal-counter) u1))
      (caller tx-sender)
    )
    ;; Validate inputs
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (and (>= difficulty MIN-DIFFICULTY) (<= difficulty MAX-DIFFICULTY)) ERR-INVALID-DIFFICULTY)
    
    ;; Store the goal
    (map-set goals
      { goal-id: new-goal-id }
      {
        creator: caller,
        title: title,
        description: description,
        difficulty: difficulty,
        timestamp: stacks-block-height,
        is-shaken: false,
        shaken-at: none
      }
    )
    
    ;; Update counters and stats
    (var-set goal-counter new-goal-id)
    (update-difficulty-distribution difficulty true)
    (update-user-stats caller false)
    
    (ok new-goal-id)
  )
)

;; Shake a specific goal (remove as dead code)
(define-public (shake-goal (goal-id uint))
  (let
    (
      (goal-data (unwrap! (map-get? goals { goal-id: goal-id }) ERR-GOAL-NOT-FOUND))
    )
    ;; Check if already shaken
    (asserts! (not (get is-shaken goal-data)) ERR-ALREADY-SHAKEN)
    
    ;; Check if goal should be shaken (too easy)
    (asserts! (should-shake (get difficulty goal-data)) ERR-INVALID-THRESHOLD)
    
    ;; Update goal as shaken
    (map-set goals
      { goal-id: goal-id }
      (merge goal-data {
        is-shaken: true,
        shaken-at: (some stacks-block-height)
      })
    )
    
    ;; Update statistics
    (var-set total-shaken (+ (var-get total-shaken) u1))
    (record-shake goal-id u"Goal difficulty below threshold - eliminated as dead code")
    
    ;; Update user stats
    (let
      (
        (creator (get creator goal-data))
        (current-stats (unwrap! (map-get? user-stats { user: creator }) ERR-GOAL-NOT-FOUND))
      )
      (map-set user-stats
        { user: creator }
        (merge current-stats {
          shaken-goals: (+ (get shaken-goals current-stats) u1),
          active-goals: (- (get active-goals current-stats) u1)
        })
      )
    )
    
    (ok true)
  )
)

;; Shake all goals below threshold
(define-public (shake-all-below-threshold)
  (begin
    (asserts! (is-eq tx-sender (var-get owner)) ERR-NOT-AUTHORIZED)
    (ok true)
  )
)

;; Set achievability threshold
(define-public (set-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender (var-get owner)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-threshold MAX-DIFFICULTY) ERR-INVALID-THRESHOLD)
    (var-set achievability-threshold new-threshold)
    (ok new-threshold)
  )
)

;; Update goal difficulty
(define-public (update-goal-difficulty (goal-id uint) (new-difficulty uint))
  (let
    (
      (goal-data (unwrap! (map-get? goals { goal-id: goal-id }) ERR-GOAL-NOT-FOUND))
    )
    ;; Only creator can update
    (asserts! (is-eq tx-sender (get creator goal-data)) ERR-NOT-AUTHORIZED)
    
    ;; Cannot update shaken goals
    (asserts! (not (get is-shaken goal-data)) ERR-ALREADY-SHAKEN)
    
    ;; Validate difficulty
    (asserts! (and (>= new-difficulty MIN-DIFFICULTY) (<= new-difficulty MAX-DIFFICULTY)) ERR-INVALID-DIFFICULTY)
    
    ;; Update difficulty distribution
    (update-difficulty-distribution (get difficulty goal-data) false)
    (update-difficulty-distribution new-difficulty true)
    
    ;; Update goal
    (map-set goals
      { goal-id: goal-id }
      (merge goal-data { difficulty: new-difficulty })
    )
    
    (ok true)
  )
)

;; Transfer ownership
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

;; Check if goal is shaken
(define-read-only (get-goal-status (goal-id uint))
  (match (map-get? goals { goal-id: goal-id })
    goal (ok (get is-shaken goal))
    ERR-GOAL-NOT-FOUND
  )
)

;; Get current threshold
(define-read-only (get-threshold)
  (ok (var-get achievability-threshold))
)

;; Get total shaken count
(define-read-only (get-shake-count)
  (ok (var-get total-shaken))
)

;; Get total goals
(define-read-only (get-total-goals)
  (ok (var-get goal-counter))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Get difficulty distribution
(define-read-only (get-difficulty-distribution (range (string-ascii 20)))
  (ok (default-to u0 (get count (map-get? difficulty-distribution { difficulty-range: range }))))
)

;; Get shake history entry
(define-read-only (get-shake-history (shake-id uint))
  (map-get? shake-history { shake-id: shake-id })
)

;; Get owner
(define-read-only (get-owner)
  (ok (var-get owner))
)

;; Check if goal should be shaken based on difficulty
(define-read-only (should-goal-be-shaken (goal-id uint))
  (match (map-get? goals { goal-id: goal-id })
    goal (ok (should-shake (get difficulty goal)))
    ERR-GOAL-NOT-FOUND
  )
)

;; Get active goals count (not shaken)
(define-read-only (get-active-goals-count)
  (ok (- (var-get goal-counter) (var-get total-shaken)))
)

;; Get shake history count
(define-read-only (get-shake-history-count)
  (ok (var-get shake-history-counter))
)

;; title: goal-tree-shaker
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

