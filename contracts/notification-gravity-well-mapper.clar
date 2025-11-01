;; notification-gravity-well-mapper
;; Charts how one ping bends time around it into doomscroll orbits
;; This contract maps the gravitational pull of notifications and their tendency
;; to create time-consuming interaction loops that pull users away from productive work.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-NOTIFICATION (err u101))
(define-constant ERR-NOTIFICATION-EXISTS (err u102))
(define-constant ERR-NOTIFICATION-NOT-FOUND (err u103))
(define-constant ERR-INVALID-PARAMETERS (err u104))
(define-constant ERR-ORBIT-NOT-FOUND (err u105))

;; Gravity well strength thresholds
(define-constant GRAVITY-WEAK u10)
(define-constant GRAVITY-MODERATE u50)
(define-constant GRAVITY-STRONG u100)
(define-constant GRAVITY-CRITICAL u200)

;; Time distortion multipliers (in basis points, 100 = 1x)
(define-constant DISTORTION-MINIMAL u110)  ;; 1.1x time loss
(define-constant DISTORTION-MODERATE u150) ;; 1.5x time loss
(define-constant DISTORTION-SEVERE u250)   ;; 2.5x time loss
(define-constant DISTORTION-EXTREME u500)  ;; 5x time loss

;; Data Variables
(define-data-var notification-counter uint u0)
(define-data-var orbit-counter uint u0)
(define-data-var total-time-distorted uint u0)

;; Data Maps

;; Store notification details and their impact scores
(define-map notifications
  { notification-id: uint }
  {
    creator: principal,
    impact-score: uint,
    initial-pull: uint,
    cascade-count: uint,
    total-time-lost: uint,
    created-at: uint,
    is-active: bool
  }
)

;; Map user doomscroll orbits - tracking how users get pulled into notification loops
(define-map doomscroll-orbits
  { orbit-id: uint }
  {
    user: principal,
    notification-id: uint,
    entry-time: uint,
    orbit-depth: uint,
    escape-velocity-required: uint,
    time-trapped: uint,
    orbit-complete: bool
  }
)

;; Track notification clusters - multiple notifications that compound their pull
(define-map notification-clusters
  { cluster-id: uint }
  {
    notification-ids: (list 20 uint),
    cumulative-pull: uint,
    cluster-gravity: uint,
    affected-users: uint,
    created-at: uint
  }
)

;; User notification exposure tracking
(define-map user-exposure
  { user: principal }
  {
    total-notifications-viewed: uint,
    total-orbits-entered: uint,
    total-time-distorted: uint,
    resistance-score: uint,
    last-interaction: uint
  }
)

;; Read-only functions

(define-read-only (get-notification (notification-id uint))
  (map-get? notifications { notification-id: notification-id })
)

(define-read-only (get-orbit (orbit-id uint))
  (map-get? doomscroll-orbits { orbit-id: orbit-id })
)

(define-read-only (get-notification-cluster (cluster-id uint))
  (map-get? notification-clusters { cluster-id: cluster-id })
)

(define-read-only (get-user-exposure (user principal))
  (map-get? user-exposure { user: user })
)

(define-read-only (get-notification-counter)
  (ok (var-get notification-counter))
)

(define-read-only (get-orbit-counter)
  (ok (var-get orbit-counter))
)

(define-read-only (get-total-time-distorted)
  (ok (var-get total-time-distorted))
)

(define-read-only (calculate-gravity-well-strength (impact-score uint) (cascade-count uint))
  (let
    (
      (base-gravity impact-score)
      (cascade-multiplier (+ u100 (* cascade-count u20)))
      (gravity-strength (/ (* base-gravity cascade-multiplier) u100))
    )
    (ok gravity-strength)
  )
)

(define-read-only (calculate-time-distortion (gravity-strength uint))
  (ok
    (if (>= gravity-strength GRAVITY-CRITICAL)
      DISTORTION-EXTREME
      (if (>= gravity-strength GRAVITY-STRONG)
        DISTORTION-SEVERE
        (if (>= gravity-strength GRAVITY-MODERATE)
          DISTORTION-MODERATE
          DISTORTION-MINIMAL
        )
      )
    )
  )
)

(define-read-only (get-escape-velocity (orbit-depth uint) (gravity-strength uint))
  (ok (* orbit-depth gravity-strength))
)

;; Public functions

(define-public (create-notification (impact-score uint) (initial-pull uint))
  (let
    (
      (new-id (+ (var-get notification-counter) u1))
      (current-time stacks-block-height)
    )
    (asserts! (> impact-score u0) ERR-INVALID-PARAMETERS)
    (asserts! (> initial-pull u0) ERR-INVALID-PARAMETERS)
    
    (map-set notifications
      { notification-id: new-id }
      {
        creator: tx-sender,
        impact-score: impact-score,
        initial-pull: initial-pull,
        cascade-count: u0,
        total-time-lost: u0,
        created-at: current-time,
        is-active: true
      }
    )
    
    (var-set notification-counter new-id)
    (ok new-id)
  )
)

(define-public (enter-doomscroll-orbit (notification-id uint))
  (let
    (
      (new-orbit-id (+ (var-get orbit-counter) u1))
      (notification-data (unwrap! (get-notification notification-id) ERR-NOTIFICATION-NOT-FOUND))
      (gravity-strength-result (unwrap-panic (calculate-gravity-well-strength 
        (get impact-score notification-data)
        (get cascade-count notification-data))))
      (escape-vel (unwrap-panic (get-escape-velocity u1 gravity-strength-result)))
      (user-data (default-to 
        { total-notifications-viewed: u0, total-orbits-entered: u0, total-time-distorted: u0, resistance-score: u100, last-interaction: u0 }
        (get-user-exposure tx-sender)))
    )
    (asserts! (get is-active notification-data) ERR-NOTIFICATION-NOT-FOUND)
    
    ;; Create orbit entry
    (map-set doomscroll-orbits
      { orbit-id: new-orbit-id }
      {
        user: tx-sender,
        notification-id: notification-id,
        entry-time: stacks-block-height,
        orbit-depth: u1,
        escape-velocity-required: escape-vel,
        time-trapped: u0,
        orbit-complete: false
      }
    )
    
    ;; Update notification cascade count
    (map-set notifications
      { notification-id: notification-id }
      (merge notification-data { cascade-count: (+ (get cascade-count notification-data) u1) })
    )
    
    ;; Update user exposure
    (map-set user-exposure
      { user: tx-sender }
      (merge user-data {
        total-orbits-entered: (+ (get total-orbits-entered user-data) u1),
        total-notifications-viewed: (+ (get total-notifications-viewed user-data) u1),
        last-interaction: stacks-block-height
      })
    )
    
    (var-set orbit-counter new-orbit-id)
    (ok new-orbit-id)
  )
)

(define-public (deepen-orbit (orbit-id uint))
  (let
    (
      (orbit-data (unwrap! (get-orbit orbit-id) ERR-ORBIT-NOT-FOUND))
      (new-depth (+ (get orbit-depth orbit-data) u1))
      (notification-data (unwrap! (get-notification (get notification-id orbit-data)) ERR-NOTIFICATION-NOT-FOUND))
      (gravity-strength (unwrap-panic (calculate-gravity-well-strength 
        (get impact-score notification-data)
        (get cascade-count notification-data))))
      (new-escape-vel (unwrap-panic (get-escape-velocity new-depth gravity-strength)))
    )
    (asserts! (is-eq (get user orbit-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get orbit-complete orbit-data)) ERR-INVALID-PARAMETERS)
    
    (map-set doomscroll-orbits
      { orbit-id: orbit-id }
      (merge orbit-data {
        orbit-depth: new-depth,
        escape-velocity-required: new-escape-vel
      })
    )
    
    (ok new-depth)
  )
)

(define-public (escape-orbit (orbit-id uint) (time-spent uint))
  (let
    (
      (orbit-data (unwrap! (get-orbit orbit-id) ERR-ORBIT-NOT-FOUND))
      (notification-data (unwrap! (get-notification (get notification-id orbit-data)) ERR-NOTIFICATION-NOT-FOUND))
      (gravity-strength (unwrap-panic (calculate-gravity-well-strength 
        (get impact-score notification-data)
        (get cascade-count notification-data))))
      (distortion-multiplier (unwrap-panic (calculate-time-distortion gravity-strength)))
      (actual-time-lost (/ (* time-spent distortion-multiplier) u100))
      (user-data (unwrap! (get-user-exposure tx-sender) ERR-INVALID-PARAMETERS))
    )
    (asserts! (is-eq (get user orbit-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get orbit-complete orbit-data)) ERR-INVALID-PARAMETERS)
    
    ;; Complete orbit
    (map-set doomscroll-orbits
      { orbit-id: orbit-id }
      (merge orbit-data {
        time-trapped: time-spent,
        orbit-complete: true
      })
    )
    
    ;; Update notification time lost
    (map-set notifications
      { notification-id: (get notification-id orbit-data) }
      (merge notification-data {
        total-time-lost: (+ (get total-time-lost notification-data) actual-time-lost)
      })
    )
    
    ;; Update user exposure and global counter
    (map-set user-exposure
      { user: tx-sender }
      (merge user-data {
        total-time-distorted: (+ (get total-time-distorted user-data) actual-time-lost)
      })
    )
    
    (var-set total-time-distorted (+ (var-get total-time-distorted) actual-time-lost))
    
    (ok actual-time-lost)
  )
)

(define-public (create-notification-cluster (notification-ids (list 20 uint)))
  (let
    (
      (cluster-id (+ u1 (var-get notification-counter)))
      (cumulative-pull (fold calculate-cumulative-pull notification-ids u0))
    )
    (asserts! (> (len notification-ids) u1) ERR-INVALID-PARAMETERS)
    
    (map-set notification-clusters
      { cluster-id: cluster-id }
      {
        notification-ids: notification-ids,
        cumulative-pull: cumulative-pull,
        cluster-gravity: (* cumulative-pull u2),
        affected-users: u0,
        created-at: stacks-block-height
      }
    )
    
    (ok cluster-id)
  )
)

(define-public (deactivate-notification (notification-id uint))
  (let
    (
      (notification-data (unwrap! (get-notification notification-id) ERR-NOTIFICATION-NOT-FOUND))
    )
    (asserts! (is-eq (get creator notification-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active notification-data) ERR-INVALID-PARAMETERS)
    
    (map-set notifications
      { notification-id: notification-id }
      (merge notification-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Private functions

(define-private (calculate-cumulative-pull (notification-id uint) (accumulated uint))
  (match (get-notification notification-id)
    notification-data (+ accumulated (get initial-pull notification-data))
    accumulated
  )
)

;; title: notification-gravity-well-mapper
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

