;; Alarm Escalation Operator
;; Retries alerting with increasing shame until headphones are removed

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-max-escalation (err u105))

(define-constant max-escalation-level u10)
(define-constant shame-increment u15)

;; Data Variables
(define-data-var alarm-counter uint u0)
(define-data-var total-snoozes uint u0)

;; Data Maps
(define-map alarms
  { alarm-id: uint }
  {
    owner: principal,
    message: (string-ascii 200),
    escalation-level: uint,
    shame-score: uint,
    status: (string-ascii 20),
    created-at: uint,
    last-snoozed: uint,
    snooze-count: uint,
    acknowledged: bool
  }
)

(define-map user-alarms
  { user: principal, alarm-index: uint }
  { alarm-id: uint }
)

(define-map user-alarm-count
  { user: principal }
  { count: uint }
)

(define-map user-statistics
  { user: principal }
  {
    total-alarms: uint,
    total-snoozes: uint,
    total-shame: uint,
    average-escalation: uint,
    worst-offender-score: uint
  }
)

(define-map escalation-history
  { alarm-id: uint, escalation-index: uint }
  { level: uint, timestamp: uint, shame-added: uint }
)

(define-map escalation-count
  { alarm-id: uint }
  { count: uint }
)

;; Read-only functions
(define-read-only (get-alarm (alarm-id uint))
  (ok (map-get? alarms { alarm-id: alarm-id }))
)

(define-read-only (get-alarm-count)
  (ok (var-get alarm-counter))
)

(define-read-only (get-total-snoozes)
  (ok (var-get total-snoozes))
)

(define-read-only (get-user-alarm-count (user principal))
  (ok (default-to { count: u0 } (map-get? user-alarm-count { user: user })))
)

(define-read-only (get-user-alarm (user principal) (alarm-index uint))
  (ok (map-get? user-alarms { user: user, alarm-index: alarm-index }))
)

(define-read-only (get-user-statistics (user principal))
  (ok (default-to 
    { total-alarms: u0, total-snoozes: u0, total-shame: u0, average-escalation: u0, worst-offender-score: u0 }
    (map-get? user-statistics { user: user })
  ))
)

(define-read-only (get-escalation-history (alarm-id uint) (escalation-index uint))
  (ok (map-get? escalation-history { alarm-id: alarm-id, escalation-index: escalation-index }))
)

(define-read-only (get-escalation-count (alarm-id uint))
  (ok (default-to { count: u0 } (map-get? escalation-count { alarm-id: alarm-id })))
)

(define-read-only (calculate-next-shame (current-level uint))
  (ok (* current-level shame-increment))
)

;; Public functions
(define-public (create-alarm (message (string-ascii 200)))
  (let
    (
      (new-id (+ (var-get alarm-counter) u1))
      (user-data (default-to { count: u0 } (map-get? user-alarm-count { user: tx-sender })))
      (user-count (get count user-data))
      (user-stats (default-to 
        { total-alarms: u0, total-snoozes: u0, total-shame: u0, average-escalation: u0, worst-offender-score: u0 }
        (map-get? user-statistics { user: tx-sender })
      ))
    )
    (asserts! (> (len message) u0) err-invalid-input)
    
    ;; Create alarm
    (map-set alarms
      { alarm-id: new-id }
      {
        owner: tx-sender,
        message: message,
        escalation-level: u0,
        shame-score: u0,
        status: "active",
        created-at: stacks-block-height,
        last-snoozed: u0,
        snooze-count: u0,
        acknowledged: false
      }
    )
    
    ;; Update user alarm mapping
    (map-set user-alarms
      { user: tx-sender, alarm-index: user-count }
      { alarm-id: new-id }
    )
    
    ;; Update user alarm count
    (map-set user-alarm-count
      { user: tx-sender }
      { count: (+ user-count u1) }
    )
    
    ;; Update user statistics
    (map-set user-statistics
      { user: tx-sender }
      (merge user-stats { total-alarms: (+ (get total-alarms user-stats) u1) })
    )
    
    (var-set alarm-counter new-id)
    (ok new-id)
  )
)

(define-public (snooze-alarm (alarm-id uint))
  (let
    (
      (alarm (unwrap! (map-get? alarms { alarm-id: alarm-id }) err-not-found))
      (new-escalation (+ (get escalation-level alarm) u1))
      (new-shame (+ (get shame-score alarm) (* new-escalation shame-increment)))
      (user-stats (unwrap! (map-get? user-statistics { user: tx-sender }) err-not-found))
      (escalation-data (default-to { count: u0 } (map-get? escalation-count { alarm-id: alarm-id })))
      (escalation-idx (get count escalation-data))
    )
    (asserts! (is-eq tx-sender (get owner alarm)) err-unauthorized)
    (asserts! (is-eq (get status alarm) "active") err-invalid-input)
    (asserts! (not (get acknowledged alarm)) err-invalid-input)
    (asserts! (< new-escalation max-escalation-level) err-max-escalation)
    
    ;; Update alarm
    (map-set alarms
      { alarm-id: alarm-id }
      (merge alarm {
        escalation-level: new-escalation,
        shame-score: new-shame,
        last-snoozed: stacks-block-height,
        snooze-count: (+ (get snooze-count alarm) u1)
      })
    )
    
    ;; Record escalation history
    (map-set escalation-history
      { alarm-id: alarm-id, escalation-index: escalation-idx }
      { level: new-escalation, timestamp: stacks-block-height, shame-added: (* new-escalation shame-increment) }
    )
    
    ;; Update escalation count
    (map-set escalation-count
      { alarm-id: alarm-id }
      { count: (+ escalation-idx u1) }
    )
    
    ;; Update user statistics
    (map-set user-statistics
      { user: tx-sender }
      (merge user-stats {
        total-snoozes: (+ (get total-snoozes user-stats) u1),
        total-shame: (+ (get total-shame user-stats) (* new-escalation shame-increment)),
        worst-offender-score: (if (> new-shame (get worst-offender-score user-stats)) new-shame (get worst-offender-score user-stats))
      })
    )
    
    ;; Update global snooze counter
    (var-set total-snoozes (+ (var-get total-snoozes) u1))
    (ok new-escalation)
  )
)

(define-public (acknowledge-alarm (alarm-id uint))
  (let
    (
      (alarm (unwrap! (map-get? alarms { alarm-id: alarm-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner alarm)) err-unauthorized)
    (asserts! (is-eq (get status alarm) "active") err-invalid-input)
    (asserts! (not (get acknowledged alarm)) err-invalid-input)
    
    (map-set alarms
      { alarm-id: alarm-id }
      (merge alarm { acknowledged: true, status: "acknowledged" })
    )
    (ok true)
  )
)

(define-public (dismiss-alarm (alarm-id uint))
  (let
    (
      (alarm (unwrap! (map-get? alarms { alarm-id: alarm-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner alarm)) err-unauthorized)
    (asserts! (is-eq (get status alarm) "active") err-invalid-input)
    
    (map-set alarms
      { alarm-id: alarm-id }
      (merge alarm { status: "dismissed" })
    )
    (ok true)
  )
)

(define-public (reactivate-alarm (alarm-id uint))
  (let
    (
      (alarm (unwrap! (map-get? alarms { alarm-id: alarm-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner alarm)) err-unauthorized)
    (asserts! (or (is-eq (get status alarm) "dismissed") (is-eq (get status alarm) "acknowledged")) err-invalid-input)
    
    (map-set alarms
      { alarm-id: alarm-id }
      (merge alarm { status: "active", acknowledged: false })
    )
    (ok true)
  )
)

;; title: alarm-escalation-operator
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

