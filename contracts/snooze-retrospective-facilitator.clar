;; Snooze Retrospective Facilitator
;; Captures root causes like 'warm blanket' with action items no one does

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var retrospective-counter uint u0)
(define-data-var action-item-counter uint u0)

;; Data Maps
(define-map retrospectives
  { retrospective-id: uint }
  {
    facilitator: principal,
    title: (string-ascii 100),
    root-cause: (string-ascii 200),
    timestamp: uint,
    status: (string-ascii 20),
    participants-count: uint
  }
)

(define-map action-items
  { action-id: uint }
  {
    retrospective-id: uint,
    description: (string-ascii 200),
    assignee: principal,
    created-at: uint,
    completed: bool,
    priority: (string-ascii 10)
  }
)

(define-map participant-retrospectives
  { participant: principal, retrospective-id: uint }
  { joined-at: uint, blocker: (string-ascii 150) }
)

(define-map blocker-history
  { participant: principal, blocker-index: uint }
  { blocker: (string-ascii 150), timestamp: uint, retrospective-id: uint }
)

(define-map participant-blocker-count
  { participant: principal }
  { count: uint }
)

;; Read-only functions
(define-read-only (get-retrospective (retrospective-id uint))
  (ok (map-get? retrospectives { retrospective-id: retrospective-id }))
)

(define-read-only (get-action-item (action-id uint))
  (ok (map-get? action-items { action-id: action-id }))
)

(define-read-only (get-retrospective-count)
  (ok (var-get retrospective-counter))
)

(define-read-only (get-action-item-count)
  (ok (var-get action-item-counter))
)

(define-read-only (get-participant-retrospective (participant principal) (retrospective-id uint))
  (ok (map-get? participant-retrospectives { participant: participant, retrospective-id: retrospective-id }))
)

(define-read-only (get-participant-blocker-count (participant principal))
  (ok (default-to { count: u0 } (map-get? participant-blocker-count { participant: participant })))
)

(define-read-only (get-blocker-history (participant principal) (blocker-index uint))
  (ok (map-get? blocker-history { participant: participant, blocker-index: blocker-index }))
)

;; Public functions
(define-public (create-retrospective (title (string-ascii 100)) (root-cause (string-ascii 200)))
  (let
    (
      (new-id (+ (var-get retrospective-counter) u1))
    )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len root-cause) u0) err-invalid-input)
    (map-set retrospectives
      { retrospective-id: new-id }
      {
        facilitator: tx-sender,
        title: title,
        root-cause: root-cause,
        timestamp: stacks-block-height,
        status: "active",
        participants-count: u0
      }
    )
    (var-set retrospective-counter new-id)
    (ok new-id)
  )
)

(define-public (join-retrospective (retrospective-id uint) (blocker (string-ascii 150)))
  (let
    (
      (retrospective (unwrap! (map-get? retrospectives { retrospective-id: retrospective-id }) err-not-found))
      (current-count (get participants-count retrospective))
      (participant-blocker-data (default-to { count: u0 } (map-get? participant-blocker-count { participant: tx-sender })))
      (blocker-count (get count participant-blocker-data))
    )
    (asserts! (is-eq (get status retrospective) "active") err-invalid-input)
    (asserts! (> (len blocker) u0) err-invalid-input)
    (asserts! (is-none (map-get? participant-retrospectives { participant: tx-sender, retrospective-id: retrospective-id })) err-already-exists)
    
    ;; Add participant to retrospective
    (map-set participant-retrospectives
      { participant: tx-sender, retrospective-id: retrospective-id }
      { joined-at: stacks-block-height, blocker: blocker }
    )
    
    ;; Update blocker history
    (map-set blocker-history
      { participant: tx-sender, blocker-index: blocker-count }
      { blocker: blocker, timestamp: stacks-block-height, retrospective-id: retrospective-id }
    )
    
    ;; Update blocker count
    (map-set participant-blocker-count
      { participant: tx-sender }
      { count: (+ blocker-count u1) }
    )
    
    ;; Update participants count
    (map-set retrospectives
      { retrospective-id: retrospective-id }
      (merge retrospective { participants-count: (+ current-count u1) })
    )
    (ok true)
  )
)

(define-public (create-action-item (retrospective-id uint) (description (string-ascii 200)) (assignee principal) (priority (string-ascii 10)))
  (let
    (
      (new-id (+ (var-get action-item-counter) u1))
      (retrospective (unwrap! (map-get? retrospectives { retrospective-id: retrospective-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get facilitator retrospective)) err-unauthorized)
    (asserts! (> (len description) u0) err-invalid-input)
    (map-set action-items
      { action-id: new-id }
      {
        retrospective-id: retrospective-id,
        description: description,
        assignee: assignee,
        created-at: stacks-block-height,
        completed: false,
        priority: priority
      }
    )
    (var-set action-item-counter new-id)
    (ok new-id)
  )
)

(define-public (complete-action-item (action-id uint))
  (let
    (
      (action-item (unwrap! (map-get? action-items { action-id: action-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get assignee action-item)) err-unauthorized)
    (asserts! (not (get completed action-item)) err-invalid-input)
    (map-set action-items
      { action-id: action-id }
      (merge action-item { completed: true })
    )
    (ok true)
  )
)

(define-public (close-retrospective (retrospective-id uint))
  (let
    (
      (retrospective (unwrap! (map-get? retrospectives { retrospective-id: retrospective-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get facilitator retrospective)) err-unauthorized)
    (asserts! (is-eq (get status retrospective) "active") err-invalid-input)
    (map-set retrospectives
      { retrospective-id: retrospective-id }
      (merge retrospective { status: "closed" })
    )
    (ok true)
  )
)

(define-public (reopen-retrospective (retrospective-id uint))
  (let
    (
      (retrospective (unwrap! (map-get? retrospectives { retrospective-id: retrospective-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get facilitator retrospective)) err-unauthorized)
    (asserts! (is-eq (get status retrospective) "closed") err-invalid-input)
    (map-set retrospectives
      { retrospective-id: retrospective-id }
      (merge retrospective { status: "active" })
    )
    (ok true)
  )
)

;; title: snooze-retrospective-facilitator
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

